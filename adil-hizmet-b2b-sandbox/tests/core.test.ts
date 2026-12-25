import {test} from 'node:test'
import assert from 'node:assert/strict'
import {Worker} from 'node:worker_threads'
import {mkdtempSync,rmSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
import {backup} from 'node:sqlite'
import {Store} from '../src/db.ts'
import {state,execute,getFile,proposalById,example} from '../src/service.ts'
import {rank,selectPool,quality,hour,day,portions,demo} from '../src/rules.ts'
import {profile,drain,reserve,fill,snapshot} from '../src/matching.ts'
import {webhook,sign,reconcile} from '../src/finance.ts'
import {local} from '../server.ts'
const {equal,deepEqual,throws,ok}=assert
const demand={title:'Örnek web sitesi',scope:'Ürün kataloğu ve talep formu',pages:'5',delivery:'Kaynak kodu',content:'Müşteri',integration:'Belirsiz',target:'2099-08-21',min:300000,max:2000000,category:demo.categories[0]}
const bid={scope:'Katalog ve form',price:500000,initial:500000,days:10,revisions:1,except:'Hosting',example:'Örnek mağaza',phase:'Son teslim'}
const approval={confirm:true,authority:true}
const terms={v:1,terms:'İşlev testleri',code:'Evet',repo:'Evet',setup:'Var',external:'Yok',oss:'Liste',care:'Yok'}
function fixture(path=':memory:',real=false){
 let time=real?Date.now():Date.UTC(2026,11,23,7)
 const s=new Store(path,()=>time)
 let key=0
 const call=(uid:string,op:string,params:any={},k='test-'+(++key))=>execute(s,uid,k,op,op==='save'?params:{rid:1,...params})
 const buyer=(op:string,d:any={})=>call('m1',op,d)
 const invites=()=>s.all('SELECT * FROM invitation WHERE rid=1 ORDER BY id')
 const open=()=>invites().filter(x=>['invited','offered'].includes(x.status))
 const setup=()=>{buyer('save',demand);buyer('publish',approval)}
 const offer=()=>{const i=open()[0];call(i.uid,'offer',{inv:i.id,...bid});return i}
 const contract=(partial=false)=>{
   setup();const i=open()[0]
   call(i.uid,'offer',{inv:i.id,...bid,initial:partial?250000:500000})
   buyer('select',{inv:i.id,...terms});buyer('sign',{accept:true,v:1});call(i.uid,'sign',{accept:true,v:1});return i.uid
 }
 const pay=(scenario='success',mid=1)=>buyer('pay',{mid,scenario})
 const working=()=>{const uid=contract();pay();return uid}
 const deliver=(uid:string,mid=1)=>call(uid,'deliver',{mid,note:'Örnek kurulum teslimi',file:{name:'notlar.md',content:'Kurulum kılavuzu'}})
 const finish=()=>{const uid=working();deliver(uid);buyer('accept',{mid:1,v:1});return uid}
 const jump=(h:number)=>{time+=h*hour;drain(s)}
 return {s,call,buyer,invites,open,setup,offer,contract,pay,working,deliver,finish,jump}
}
const tmp=()=>mkdtempSync(join(tmpdir(),'adil-'))
async function race(path:string,jobs:any[]){
 const gate=new SharedArrayBuffer(4),waits:any[]=[]
 const result=jobs.map(job=>new Promise<any>((resolve,reject)=>{
   const w=new Worker(new URL('parallel.ts',import.meta.url),{workerData:{path,gate,job}})
   waits.push(new Promise<void>((ready,failed)=>{w.on('message',r=>r==='ready'?ready():resolve(r));w.on('error',failed)}))
   w.on('error',reject)
 }))
 await Promise.all(waits);Atomics.store(new Int32Array(gate),0,1);Atomics.notify(new Int32Array(gate),0)
 return await Promise.all(result)
}
test('01 Araştırma yayılmaz',()=>{
 const x=fixture();x.buyer('save',demand);x.jump(200);equal(x.invites().length,0);equal(x.s.all('SELECT * FROM notification').length,0)
})
test('02 Eksik kapsam ve yetki',()=>{
 const x=fixture();x.buyer('save',{...demand,scope:''})
 throws(()=>x.buyer('publish'),{status:422});throws(()=>x.buyer('publish',approval),{status:422});equal(x.open().length,0)
})
test('03 Ücretsiz teklif ve sürümü',()=>{
 const x=fixture();x.setup();const i=x.offer()
 x.call(i.uid,'offer',{inv:i.id,...bid,price:550000})
 const a=x.s.get('SELECT * FROM proposal');equal(a.fee,0);equal(a.v,2);equal(x.s.all('SELECT * FROM ledger_entry').length,0)
 throws(()=>x.buyer('select',{inv:i.id,...terms}),{status:409})
})
test('04 Dört ayrı bağlantı aynı anda davet ayırır',async t=>{
 const dir=tmp(),path=join(dir,'test.db'),x=fixture(path,true)
 t.after(()=>{x.s.db.close();rmSync(dir,{recursive:true,force:true})})
 x.buyer('save',demand);x.s.run("UPDATE request SET status='open',published=? WHERE id=1",Date.now())
 snapshot(x.s,x.s.req(1))
 const results=await race(path,['u1','u2','u3','u4'].map(uid=>({type:'reserve',uid})))
 deepEqual(results.map(r=>r.status).sort(),[200,200,200,409]);equal(x.open().length,3)
})
test('05 Altıncı farklı davet reddedilir',()=>{
 const x=fixture();x.setup()
 for(let n=0;n<3;n++){const i=x.open()[0];x.call(i.uid,'decline',{inv:i.id})}
 equal(x.invites().length,5);equal(x.open().length,2)
 throws(()=>reserve(x.s,x.s.req(1),'u6','auto'),{status:409})
})
test('06 Süre dolunca yeni aday, 72 saatte kapanış',()=>{
 const x=fixture();x.setup();x.jump(12);equal(x.open().length,2);equal(x.invites().length,5)
 x.jump(60);equal(x.open().length,0);x.jump(48);equal(x.s.req(1).status,'expired')
})
test('07 Duraklat ve iptal et',()=>{
 for(const op of ['pause','cancel']){const x=fixture();x.setup();x.buyer(op);x.jump(13);equal(x.invites().length,3);equal(x.open().length,0)}
})
test('08 Ret sonrası aynı kalite ve yeni davet',()=>{
 const x=fixture();x.setup();const i=x.open()[0],q=quality(profile(x.s,i.uid).ratings)
 x.call(i.uid,'decline',{inv:i.id});equal(x.invites().length,4);equal(x.open().length,3);equal(quality(profile(x.s,i.uid).ratings),q)
})
test('09 Yanlış beceri ve düşük bütçe gerekçeleri',()=>{
 const x=fixture();x.s.run("UPDATE provider_profile SET lo=2300000 WHERE uid='u1'");x.setup()
 equal(x.s.get("SELECT reason FROM candidate_score WHERE uid='u1'").reason,'Bütçe')
 equal(x.s.get("SELECT reason FROM candidate_score WHERE uid='u7'").reason,'Beceri')
})
test('10 Keşif ve puan formülü',()=>{
 const x=fixture();x.setup();const i=x.open()[0]
 ok(profile(x.s,i.uid).completed<3);equal(x.s.get("SELECT lane FROM candidate_score WHERE uid=?",i.uid).lane,'Keşif')
 equal(rank(80,75,10,2).S,78.75);equal(rank(70,75,0,0).F,50);equal(quality([]),75)
})
test('11 Eşitlik tekrarı ve yeniden eşleştirme',()=>{
 const x=fixture();x.s.run('UPDATE skill SET level=1');x.setup()
 const list=x.s.all('SELECT * FROM candidate_score').map(x=>JSON.parse(x.score))
 deepEqual(selectPool(list),selectPool(list.reverse()))
 for(let n=0;n<4;n++){snapshot(x.s,x.s.req(1));fill(x.s,x.s.req(1))}
 equal(x.open().length,3);equal(x.s.all('SELECT * FROM match_run').length,1);equal(x.s.all('SELECT * FROM candidate_score').length,30)
})
test('12 Doğrudan yol eski dağıtımı durdurur',()=>{
 const x=fixture();x.setup();x.buyer('direct',{uid:'u6',reason:'Portföy tercihi'})
 equal(x.open().length,1);equal(x.open()[0].mode,'direct')
 const i=x.offer();x.buyer('select',{inv:i.id,...terms});equal(x.s.all('SELECT * FROM contract').length,1)
 const y=fixture();y.buyer('save',demand);y.buyer('publish',{...approval,direct:'u2'})
 equal(y.s.all('SELECT * FROM match_run').length,0)
})
test('13 Aynı alıcının iki oturumu iki teklif seçer',async t=>{
 const dir=tmp(),path=join(dir,'test.db'),x=fixture(path,true)
 t.after(()=>{x.s.db.close();rmSync(dir,{recursive:true,force:true})})
 x.setup();const a=x.open().slice(0,2);for(const i of a)x.call(i.uid,'offer',{inv:i.id,...bid})
 const result=await race(path,a.map(i=>({uid:'m1',key:'select-'+i.id,type:'select',data:{rid:1,inv:i.id,...terms}})))
 deepEqual(result.map(x=>x.status).sort(),[200,409]);equal(x.s.all('SELECT * FROM contract').length,1)
 throws(()=>x.call('m2','select',{inv:a[0].id,...terms}),{status:403})
})
test('14 Yabancı müşteri dosyaya erişemez',()=>{
 const x=fixture();x.deliver(x.working())
 throws(()=>getFile(x.s,'m2',1),{status:403});ok(x.s.get("SELECT 1 FROM audit_event WHERE kind='denied'"));equal(getFile(x.s,'m1',1).name,'notlar.md')
})
test('15 Rakip teklifi gizli',()=>{
 const x=fixture();x.setup();const a=x.offer(),other=x.open()[1].uid
 throws(()=>proposalById(x.s,other,a.id),{status:403})
 equal(state(x.s,other).jobs[0].invites.length,1);equal(state(x.s,other).jobs[0].invites[0].offer,undefined)
})
test('16 Tarayıcı mesajı ve belirsiz ödeme',()=>{
 const x=fixture();const u=x.contract()
 x.pay('screen');throws(()=>x.deliver(u),{status:409});x.pay('failed');x.pay('unknown')
 equal(x.s.req(1).status,'fund');equal(reconcile(x.s)[0].ok,false);x.pay('query');equal(x.s.req(1).status,'working')
})
test('17 İmza, tekrar ve sırası bozuk ödeme olayı',()=>{
 const x=fixture();x.contract();x.pay('screen')
 const e={id:'test-1',mid:1,seq:2,gross:600000,currency:'TRY',kind:'success'}
 throws(()=>webhook(x.s,e,'bad'),{status:403})
 equal(webhook(x.s,e,sign(e)),'paid');equal(webhook(x.s,e,sign(e)),'duplicate')
 const delayed={...e,id:'test-2',seq:1,kind:'failed'}
 equal(webhook(x.s,delayed,sign(delayed)),'ignored')
 equal(x.s.all("SELECT * FROM ledger_entry WHERE account='tahsilat'").length,1);equal(reconcile(x.s)[0].ok,true)
})
test('18 Kısmi ve kalan iade, ters kayıtlar',()=>{
 const x=fixture();x.finish();x.call('f1','refund',{mid:1,base:130011,note:'Kısmi geri ödeme'})
 equal(reconcile(x.s)[0].sent,portions(369989).net)
 x.call('f1','refund',{mid:1,base:369989,note:'Kalan iade'})
 const m=reconcile(x.s)[0];equal(m.ok,true);equal(m.sent,0);equal(m.cash,0)
 equal(x.s.get("SELECT sum(amount) n FROM ledger_entry WHERE account='komisyon'").n,0)
 throws(()=>x.call('f1','refund',{mid:1,base:1,note:'Taşma'}),{status:409})
})
test('19 Revizyon ile ek kapsam ayrımı',()=>{
 const x=fixture(),uid=x.working();x.deliver(uid);x.buyer('revise',{mid:1,note:'Renk düzeltmesi'})
 x.buyer('extra',{note:'İkinci dil eklensin'})
 throws(()=>x.buyer('approve',{change:1,price:10000}),{status:409})
 x.call(uid,'price',{change:1,price:10000,days:1});equal(x.s.all('SELECT * FROM milestone').length,1)
 x.buyer('approve',{change:1,price:10000});x.deliver(uid);x.buyer('accept',{mid:1,v:2})
 equal(x.s.req(1).status,'fund');equal(x.s.all('SELECT * FROM acceptance WHERE v=2').length,2)
 throws(()=>x.deliver(uid,2),{status:409})
})
test('20 İki kanıt, gerekçeli karar, bağımsız inceleme',()=>{
 const x=fixture(),uid=x.working();x.deliver(uid)
 x.buyer('dispute',{note:'İşlevler eksik'});x.buyer('evidence',{note:'Ekran örneği'});x.call(uid,'evidence',{note:'Teslim notları'})
 equal(state(x.s,'o1').cases[0].proof.length,2)
 x.call('o1','judge',{note:'Kısmi teslim',base:100000});x.call(uid,'appeal',{note:'Tamamı hazır'})
 const d={note:'Son inceleme tamamlandı',base:50000}
 throws(()=>x.call('o1','resolve',d),{status:403});x.call('o2','resolve',d)
 equal(x.s.req(1).status,'done');equal(reconcile(x.s)[0].sent,portions(450000).net)
})
test('21 Yanıtsız müşteri ve otomatik kabul engeli',()=>{
 const x=fixture();x.setup();const i=x.offer();x.jump(24);equal(x.s.req(1).paused,1)
 equal(x.invites().length,3);equal(quality(profile(x.s,i.uid).ratings),75)
 const b=fixture(),uid=b.working();b.deliver(uid);b.jump(720);equal(b.s.req(1).status,'review');equal(b.s.all('SELECT * FROM payout').length,0)
})
test('22 İki taraflı gizli değerlendirme',()=>{
 const x=fixture(),uid=x.finish(),v={quality:4,communication:4,scope:5,note:'İyi çalışma'}
 x.buyer('review',v);equal(state(x.s,uid).jobs[0].reviews.length,0)
 x.call(uid,'review',v);equal(state(x.s,uid).jobs[0].reviews.length,2)
 const y=fixture(),provider=y.finish();y.buyer('review',v);y.jump(14*24);equal(state(y.s,provider).jobs[0].reviews.length,1)
})
test('23 Yetki, süre, gerekçe ve itiraz',()=>{
 const x=fixture(),d={uid:'u1',note:'Örnek inceleme gerekçesi',hours:4}
 throws(()=>x.call('o1','restrict',d),{status:403});throws(()=>x.call('a1','restrict',{...d,note:''}),{status:422})
 x.call('a1','restrict',d);const m=x.s.get('SELECT * FROM moderation_action')
 equal(m.agent,'a1');ok(m.at);ok(m.path);equal(x.s.user('u1').blocked,1)
 x.call('u1','help',{kind:'Kısıtlamaya itiraz',note:'İnceleyin'});x.jump(4);equal(x.s.user('u1').blocked,0)
})
test('24 Müsaitlik ve dolu kapasite',()=>{
 const x=fixture();x.call('u1','availability',{available:false});x.s.run("UPDATE provider_profile SET capacity=0 WHERE uid='u2'")
 x.setup();ok(!x.invites().some(i=>['u1','u2'].includes(i.uid)))
 const y=fixture();y.setup();const i=y.offer();y.s.run("UPDATE provider_profile SET capacity=0 WHERE uid=?",i.uid)
 throws(()=>y.buyer('select',{inv:i.id,...terms}),{status:409})
})
test('25 Tam sayı kuruş ve mutabakat',()=>{
 deepEqual(portions(500000),{base:500000,vat:100000,gross:600000,fee:40000,feeVat:8000,tax:5000,net:547000})
 for(let i=1;i<20000;i+=13){const b=portions(i);equal(b.net+b.fee+b.feeVat+b.tax,b.gross)}
 const x=fixture();x.finish();equal(reconcile(x.s)[0].ok,true)
 x.s.run('UPDATE ledger_entry SET amount=amount+1 WHERE id=1');equal(reconcile(x.s)[0].ok,false)
})
test('26 Başvuru ve saklama kontrolü',()=>{
 const x=fixture(),d={kind:'Silme',note:'Veri talebi'}
 throws(()=>x.call('m1','data',{...d,uid:'m2'}),{status:403})
 x.call('m1','data',d);equal(x.s.get('SELECT status FROM data_request').status,'Kimlik ve saklama kontrolü')
 ok(x.s.user('m1'));x.s.run("UPDATE user SET verified=0 WHERE id='m2'")
 throws(()=>x.call('m2','data',d),{status:403})
})
test('28 Kural geçmişi korunur',()=>{
 const x=fixture();x.setup();x.call('a1','policy',{slots:2,maxInvites:3,commission:600,inviteHours:10,note:'Deneysel ayar'})
 x.buyer('save',demand);x.buyer('publish',{...approval,rid:2})
 equal(x.s.req(1).p.commission,800);equal(x.s.req(2).p.commission,600);equal(x.s.all('SELECT * FROM invitation WHERE rid=2').length,2)
})
test('Ek 01 Gecikmiş teslim ve anlaşmalı tam iade',()=>{
 const x=fixture(),uid=x.working()
 x.jump(11*24);x.buyer('dispute',{note:'Teslim yapılmadı. İade talebim var.'})
 ok(x.s.get("SELECT id FROM audit_event WHERE kind='late_refund_review'"))
 x.call('o2','judge',{base:500000,note:'Eser ulaşmadı'})
 x.call(uid,'agree');equal(x.s.req(1).status,'hold');x.buyer('agree')
 equal(x.s.req(1).status,'cancelled');equal(reconcile(x.s)[0].cash,0);ok(reconcile(x.s)[0].ok)
})
test('Ek 02 İki aşama ayrı ödeme ve değişmez teslim',()=>{
 const x=fixture(),uid=x.contract(true)
 x.pay();x.deliver(uid);x.buyer('accept',{mid:1,v:1})
 equal(x.s.req(1).status,'fund');throws(()=>x.deliver(uid,1),{status:409})
 x.pay('success',2);x.deliver(uid,2);x.buyer('accept',{mid:2,v:1});equal(x.s.req(1).status,'done')
 ok(reconcile(x.s).every(m=>m.ok))
 equal(x.s.get('SELECT sum(net) n FROM payout').n,547000)
})
test('Ek 03 Gerçek dosya yedeği ve geri yükleme',async t=>{
 const dir=tmp(),path=join(dir,'a.db'),copy=join(dir,'b.db'),x=fixture(path)
 t.after(()=>rmSync(dir,{recursive:true,force:true}))
 x.finish();await backup(x.s.db,copy);x.s.db.close()
 const s=new Store(copy)
 equal(s.get('PRAGMA integrity_check').integrity_check,'ok');equal(s.all('PRAGMA foreign_key_check').length,0)
 equal(s.req(1).status,'done');equal(reconcile(s)[0].sent,547000);ok(reconcile(s)[0].ok);s.db.close()
})
test('Ek 04 HTTP oturumu, CSRF, işlem tekrarı, dosya bileti, çıkış',async t=>{
 const x=fixture();x.finish()
 const app=await local({store:x.s,seed:false,debug:true});t.after(()=>app.close())
 const headers:Record<string,string>={'Content-Type':'application/json',Origin:app.origin}
 const get=(url:string)=>fetch(app.origin+url,{headers})
 const post=(route:string,body:any)=>fetch(app.origin+'/api/'+route,{method:'POST',headers,body:JSON.stringify(body)})
 equal((await get('/')).status,200);equal((await get('/api/state')).status,401)
 equal((await post('local',{token:'wrong'})).status,403)
 const r=await post('local',{token:app.token});equal(r.status,200)
 headers.Cookie=r.headers.get('set-cookie')!.split(';')[0];const a=await(await get('/api/state')).json()
 equal(a.u.id,'m1');equal((await post('save',demand)).status,403)
 headers['X-CSRF']=a.csrf;headers['Idempotency-Key']='unique-abc'
 const b=await(await post('save',demand)).json();equal(b.rid,2)
 equal((await(await post('save',demand)).json()).rid,b.rid)
 equal((await post('save',{...demand,title:'Farklı'})).status,409)
 const file=await(await post('ticket',{file:1})).json()
 equal(await(await get('/api/file?t='+file.ticket)).text(),'Kurulum kılavuzu')
 equal((await get('/api/file?t='+file.ticket)).status,403)
 equal((await post('switch',{uid:'m2'})).status,200)
 equal((await(await get('/api/state')).json()).jobs.length,0)
 equal((await post('save',demand)).status,403)
 headers['X-CSRF']=(await(await get('/api/state')).json()).csrf
 equal((await post('logout',{})).status,200);equal((await get('/api/state')).status,401)
})
test('Ek 05 28 gün, tekilleştirme, doğrudan akış hariç',()=>{
 const x=fixture();x.setup()
 const uid=x.open()[0].uid
 for(let n=2;n<=4;n++){
   if(n===4)x.jump(29*24)
   x.buyer('save',demand);x.buyer('publish',{...approval,rid:n,...(n===2?{direct:uid}:{})})
 }
 const hist=x.s.all('SELECT * FROM candidate_score WHERE uid=? ORDER BY rid',uid).map(x=>JSON.parse(x.score))
 deepEqual(hist.map(y=>[y.O,y.E]),[[0,0],[1,1],[0,0]])
})
test('Ek 06 Yetki ayrımı ve geçersiz ek',()=>{
 const x=fixture(),u=x.working()
 throws(()=>x.call(u,'deliver',{mid:1,note:'Dosya örneği',file:{name:'app.exe',content:'test'}}),{status:422})
 equal(x.s.req(1).status,'working');equal(x.s.all('SELECT * FROM attachment').length,0)
 throws(()=>x.call('o1','refund',{mid:1,base:1000,note:'İstek'}),{status:403})
 equal(state(x.s,'a1').money,undefined);equal(state(x.s,'f1').cases,undefined)
})
test('Ek 07 Yeniden deneme ve seçim penceresi',()=>{
 const x=fixture();x.setup();const i=x.offer();x.jump(12)
 equal(x.s.all("SELECT * FROM notification WHERE note LIKE 'Teklifleri%'").length,1);x.jump(12)
 equal(x.s.req(1).paused,1);x.buyer('resume');x.jump(49)
 x.buyer('resume');x.buyer('select',{inv:i.id,...terms});equal(x.s.req(1).status,'sign')
})
test('Ek 09 Türkiye B2B yetkisi ve beş ayrı havuz',()=>{
 const x=fixture()
 equal(demo.categories.length,5)
 for(const [i,category] of demo.categories.entries()){
  const rid=x.buyer('save',{...demand,category}).rid
  x.buyer('publish',{...approval,rid});const matches=x.s.all('SELECT p.category FROM invitation i JOIN provider_profile p USING(uid) WHERE rid=?',rid)
  equal(matches.length,3);ok(matches.every(m=>m.category===category))
 }
 x.s.run("UPDATE membership SET approve=0 WHERE uid='m1'")
 throws(()=>x.buyer('save',demand),{status:403})
 throws(()=>x.call('a1','policy',{slots:3,maxInvites:5,commission:900,inviteHours:12,note:'Onaysız oran'}),{status:422})
})
