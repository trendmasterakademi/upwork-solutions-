import {createServer} from 'node:http'
import {readFileSync,mkdirSync} from 'node:fs'
import {fileURLToPath} from 'node:url'
import {resolve,dirname} from 'node:path'
import {randomBytes} from 'node:crypto'
import {spawn} from 'node:child_process'
import {Store,permit,field,amount} from './src/db.ts'
import {state,example,execute,proposalById,getFile} from './src/service.ts'
import {webhook} from './src/finance.ts'
import {drain} from './src/matching.ts'
import {check,hour,Problem} from './src/rules.ts'
const root=dirname(fileURLToPath(import.meta.url))
const random=()=>randomBytes(24).toString('hex')
const types:Record<string,string>={'index.html':'text/html','app.js':'text/javascript','ui.css':'text/css','regular.ttf':'font/ttf','bold.ttf':'font/ttf','icons.svg':'image/svg+xml','mark.svg':'image/svg+xml'}
export async function local(options:any={}){
 const sessions=new Map<string,any>(),token=random()
 const s:Store=options.store||new Store(options.db)
 if(options.seed!==false&&!s.get('SELECT 1 FROM request'))example(s)
 let origin='',windowStart=0,requests=0
 const server=createServer(async(req,res)=>{
  res.setHeader('Cache-Control','no-store')
  res.setHeader('Content-Security-Policy',"default-src 'self'; base-uri 'none'; object-src 'none'; frame-ancestors 'none'; form-action 'self'; img-src 'self' data:; connect-src 'self'")
  res.setHeader('X-Content-Type-Options','nosniff')
  res.setHeader('Referrer-Policy','no-referrer')
  const send=(value:any,status=200)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'});res.end(JSON.stringify(value))}
  try{
    permit('http://'+req.headers.host===origin)
    const url=new URL(req.url!,origin),path=url.pathname
    if(Date.now()-windowStart>=60000){requests=0;windowStart=Date.now()}
    check(++requests<=600,'Hız sınırı aşıldı. Bir dakika bekleyin.',429)
    if(req.method==='GET'&&!path.startsWith('/api/')){
      const name=path==='/'?'index.html':path.slice(1)
      check(Object.hasOwn(types,name),'Bulunamadı',404)
      res.setHeader('Content-Type',types[name]);res.end(readFileSync(resolve(root,'public',name)));return
    }
    const sid=req.headers.cookie?.match(/(?:^|; *)demo=([a-f0-9]+)/)?.[1]||''
    const a=sessions.get(sid),post=req.method==='POST'
    let body:any={}
    if(post){
      check(req.headers['content-type']?.startsWith('application/json'),'JSON bekleniyor',415)
      if(path!=='/api/webhook')permit(req.headers.origin===origin)
      const chunks=[];let size=0
      for await(const part of req){size+=part.length;check(size<=220000,'İçerik çok büyük',413);chunks.push(part)}
      try{body=JSON.parse(Buffer.concat(chunks).toString('utf8'))}catch{throw new Problem('JSON okunamadı',400)}
      check(body&&typeof body==='object'&&!Array.isArray(body),'Nesne gerekli',400)
      if(path==='/api/webhook'){send({result:s.transaction(()=>webhook(s,body,String(req.headers['x-signature']||'')))});return}
      if(path==='/api/local'){
        permit(body.token===token)
        const id=random()
        if(sid)sessions.delete(sid)
        sessions.set(id,{uid:'m1',csrf:random(),expires:Date.now()+2*hour,files:new Map()})
        res.setHeader('Set-Cookie','demo='+id+'; Path=/; Max-Age=7200; SameSite=Strict; HttpOnly')
        send({ok:true});return
      }
    }
    check(a&&a.expires>Date.now(),'Oturum kapalı. Başlatma penceresindeki yeni bağlantıyı açın.',401)
    if(post){
      permit(req.headers['x-csrf']===a.csrf)
      if(path==='/api/switch'){
        a.uid=s.user(field(body.uid,'Hesap',2,12)).id
        a.files.clear();a.csrf=random();send({ok:true});return
      }
      if(path==='/api/logout'){sessions.delete(sid);res.setHeader('Set-Cookie','demo=; Max-Age=0; Path=/; HttpOnly; SameSite=Strict');send({ok:true});return}
      if(path==='/api/ticket'){
        const row=getFile(s,a.uid,amount(body.file)),ticket=random()
        a.files.set(ticket,{id:row.id,until:Date.now()+60000});send({ticket});return
      }
      if(/^\/api\/[a-z]+$/.test(path)){
        const key=req.headers['idempotency-key']
        send(execute(s,a.uid,field(key,'İşlem anahtarı',6,100),path.slice(5),body));return
      }
    }
    if(req.method==='GET'){
      if(path==='/api/state'){
       send({...state(s,a.uid),csrf:a.csrf,actors:s.all('SELECT id,name,role FROM user ORDER BY rowid')});return
      }
      if(path==='/api/proposal'){send(proposalById(s,a.uid,amount(Number(url.searchParams.get('id')))));return}
      if(path==='/api/file'){
        const ticket=url.searchParams.get('t'),t=a.files.get(ticket)
        permit(t&&Date.now()<t.until)
        a.files.delete(ticket)
        const row=getFile(s,a.uid,t.id)
        res.setHeader('Content-Type','text/plain; charset=utf-8');res.setHeader('Content-Disposition','attachment; filename="belge-'+row.id+'.txt"');res.end(row.bytes);return
      }
    }
    send({error:'Uç bulunamadı'},404)
  }catch(e:any){
    if(!e.status&&options.debug)console.error(e.message)
    send({error:e.status?e.message:'İşlem tamamlanamadı. Durumu yenileyin.'},e.status||500)
  }
 })
 await new Promise<void>((yes,no)=>{server.once('error',no);server.listen(options.port??0,'127.0.0.1',()=>yes())})
 origin='http://127.0.0.1:'+(server.address() as any).port
 const timer=setInterval(()=>{try{drain(s);for(const [id,a] of sessions)if(Date.now()>a.expires)sessions.delete(id)}catch{console.error('İş kuyruğu yeniden denenecek.')}},15000)
 timer.unref()
 return {origin,token,s,server,close:()=>{clearInterval(timer);server.close();s.db.close()}}
}
if(resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 check(!process.env.LIVE_PAYMENTS&&!process.env.PRODUCTION&&process.env.NODE_ENV!=='production','Sadece yerel deney çalıştırılabilir.')
 mkdirSync(resolve(root,'data'),{recursive:true,mode:0o700})
 const app=await local({db:resolve(root,'data','ornek.sqlite'),port:Number(process.env.DEMO_PORT||0)})
 const link=app.origin+'/#'+app.token
 console.log('Yalnızca sentetik veriler • Gerçek ödeme yok • Kapatmak için Ctrl+C\nÖzel yerel bağlantınız (paylaşmayın)\n'+link)
 if(process.argv.includes('--open')){
   const [cmd,...args]=process.platform==='win32'?['rundll32.exe','url.dll,FileProtocolHandler',link]:[process.platform==='darwin'?'open':'xdg-open',link]
   const child=spawn(cmd,args,{stdio:'ignore',detached:true})
   child.on('error',()=>console.log('Bağlantıyı tarayıcınızda açın.'));child.unref()
 }
}
