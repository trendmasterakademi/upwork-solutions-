import {createHmac,timingSafeEqual,randomBytes} from 'node:crypto'
import {amount,field,Store,permit} from './db.ts'
import {check,hour,day,portions} from './rules.ts'
const key=randomBytes(32)
export const sign=(e:any)=>createHmac('sha256',key).update(JSON.stringify(e)).digest('hex')
function journal(s:Store,mid:number,ref:string,entries:Record<string,number>){
 check(Object.values(entries).reduce((a,b)=>a+b,0)===0,'Defter dengesi sağlanamadı')
 for(const [account,value] of Object.entries(entries))if(value!==0)s.add('ledger_entry',{mid,ref,account,amount:value,at:s.clock()})
}
export function requestPayment(s:Store,r:any,m:any){
 check(m.status==='ready','Aşama ödeme beklemiyor')
 const gross=portions(m.base,r.p).gross
 s.run("INSERT OR IGNORE INTO payment(mid,gross,status,at) VALUES(?,?,'pending',?)",m.id,gross,s.clock())
 return gross
}
// Yalnızca yerel test bağdaştırıcısı bu imzayı kullanır.
export function webhook(s:Store,e:any,sig:string){
 check(typeof sig==='string'&&/^[0-9a-f]{64}$/.test(sig)&&timingSafeEqual(Buffer.from(sign(e),'hex'),Buffer.from(sig,'hex')),'İmza geçersiz',403)
 field(e.id,'Olay',1,120);amount(e.seq);amount(e.mid);amount(e.gross)
 const old=s.get('SELECT * FROM payment_event WHERE id=?',e.id)
 if(old){check(old.body===JSON.stringify(e),'Olay içeriği değişti');return 'duplicate'}
 const p=s.get('SELECT * FROM payment WHERE mid=?',e.mid)
 check(p&&p.gross===e.gross&&e.currency==='TRY','Tahsilat doğrulanamadı')
 check(['success','failed','unknown'].includes(e.kind),'Geçersiz ödeme türü',422)
 const m=s.get('SELECT * FROM milestone WHERE id=?',e.mid),r=s.req(m.rid)
 s.add('payment_event',{id:e.id,mid:e.mid,seq:e.seq,kind:e.kind,body:JSON.stringify(e),at:s.clock()})
 if(e.seq<=p.lastseq||m.status!=='ready')return 'ignored'
 if(e.kind!=='success'){
   s.run('UPDATE payment SET lastseq=?,status=? WHERE mid=?',e.seq,e.kind,e.mid)
   s.log('mock','payment_'+e.kind,m.rid);return e.kind
 }
 check(r.status==='fund','Sözleşme ödeme beklemiyor')
 journal(s,m.id,'capture-'+m.id,{tahsilat:p.gross,bekleyen:-p.gross})
 s.run("UPDATE payment SET status='paid',lastseq=? WHERE mid=?",e.seq,m.id)
 const terms=JSON.parse(s.get('SELECT body FROM contract_version WHERE rid=? ORDER BY v DESC LIMIT 1',m.rid).body)
 s.run("UPDATE milestone SET status='working',due=? WHERE id=?",s.clock()+(terms.changes?.[m.seq-(terms.offer.initial<terms.offer.price?3:2)]?.days??terms.offer.days)*day,m.id)
 s.run("UPDATE request SET status='working' WHERE id=?",m.rid)
 s.run('UPDATE project SET opened=coalesce(opened,?) WHERE rid=?',s.clock(),m.rid)
 s.log('mock','captured',m.rid,'#'+m.id)
 s.notify(s.get('SELECT provider FROM contract WHERE rid=?',m.rid).provider,m.rid,'Test ödemesi doğrulandı. Aşama başladı.')
 return 'paid'
}
export function mock(s:Store,r:any,m:any,scenario:string){
 const gross=requestPayment(s,r,m)
 const prev=s.get('SELECT * FROM payment WHERE mid=?',m.id)
 if(scenario==='screen')return 'pending'
 check(['failed','unknown','success','query'].includes(scenario),'Senaryo geçersiz',422)
 if(scenario==='query')check(prev.status==='unknown','Sorgulanacak belirsiz işlem yok')
 const e={id:'demo-'+m.id+'-'+(prev.lastseq+1),mid:m.id,seq:prev.lastseq+1,kind:scenario==='query'?'success':scenario,gross,currency:'TRY'}
 return webhook(s,e,sign(e))
}
function parts(b:any,sign:number){
 return {uzman:b.net*sign,komisyon:b.fee*sign,komisyon_kdv:b.feeVat*sign,tevkifat:b.tax*sign}
}
export function reverse(s:Store,m:any,base:number,reason:string,uid:string){
 const p=s.get('SELECT * FROM payment WHERE mid=?',m.id)
 check(p&&['paid','partial'].includes(p.status),'İade edilebilir bakiye yok')
 const policy=s.req(m.rid).p
 const before=m.base-p.refunded;amount(base,1,before)
 const a=portions(before,policy),b=portions(before-base,policy),delta=a.gross-b.gross
 const id=s.add('refund',{mid:m.id,actor:uid,base,gross:delta,reason:field(reason,'İade nedeni',4),at:s.clock()})
 if(m.status==='accepted'){
   const old=parts(a,1),now=parts(b,1)
   journal(s,m.id,'refund-'+id,{iade:-delta,uzman:old.uzman-now.uzman,komisyon:old.komisyon-now.komisyon,komisyon_kdv:old.komisyon_kdv-now.komisyon_kdv,tevkifat:old.tevkifat-now.tevkifat})
   s.run("UPDATE payout SET net=?,status='adjusted' WHERE mid=?",b.net,m.id)
 } else journal(s,m.id,'refund-'+id,{iade:-delta,bekleyen:delta})
 s.run('UPDATE payment SET refunded=refunded+?, status=? WHERE mid=?',base,base===before?'refunded':'partial',m.id)
 s.log(uid,'refund_posted',m.rid,'#'+id)
}
export function settle(s:Store,r:any,m:any,uid:string){
 const p=s.get('SELECT * FROM payment WHERE mid=?',m.id)
 check(p&&['paid','partial','refunded'].includes(p.status)&&['review','hold'].includes(m.status),'Aşama kesinleştirilemiyor')
 const b=portions(m.base-p.refunded,r.p)
 const rid=r.id
 if(b.base>0){
   journal(s,m.id,'accept-'+m.id,{bekleyen:b.gross,...parts(b,-1)})
   s.add('payout',{mid:m.id,net:b.net,status:'simulated',at:s.clock()})
   s.metric(uid,rid,'stage_completed',String(m.id))
 }
 s.run('UPDATE milestone SET status=? WHERE id=?',b.base?'accepted':'refunded',m.id)
 const next=s.get("SELECT * FROM milestone WHERE rid=? AND status='waiting' ORDER BY seq LIMIT 1",rid)
 if(next&&b.base){
   s.run("UPDATE milestone SET status='ready' WHERE id=?",next.id)
   s.run("UPDATE request SET status='fund' WHERE id=?",rid)
   s.run("UPDATE contract SET status='active' WHERE rid=?",rid)
 }else{
   const status=b.base?'done':'cancelled'
   s.run('UPDATE contract SET status=? WHERE rid=?',status,rid)
   s.run('UPDATE request SET status=? WHERE id=?',status,rid)
   s.run("UPDATE milestone SET status='cancelled' WHERE rid=? AND status='waiting'",rid)
   s.run('UPDATE project SET finished=? WHERE rid=?',s.clock(),rid)
   if(b.base){
    s.run('UPDATE provider_profile SET completed=completed+1 WHERE uid=(SELECT provider FROM contract WHERE rid=?)',rid)
    s.metric(uid,rid,'completed')
    s.job(rid,'publish_reviews',s.clock()+r.p.reviewDays*day)
   }
 }
 s.notify(s.get('SELECT provider FROM contract WHERE rid=?',rid).provider,rid,'Aşama sonuçlandı. Mali dökümü inceleyin.')
}
export function reconcile(s:Store){
 const rows=s.all(`SELECT p.*,m.rid,m.base,m.status AS stage,r.policy,
  coalesce((SELECT sum(amount) FROM ledger_entry WHERE mid=p.mid),0) balance,
  coalesce((SELECT sum(amount) FROM ledger_entry WHERE mid=p.mid AND account IN ('tahsilat','iade')),0) cash,
  (SELECT net FROM payout WHERE mid=p.mid) AS sent
  FROM payment p JOIN milestone m ON p.mid=m.id JOIN request r ON r.id=m.rid ORDER BY p.mid DESC`)
 for(const x of rows){
   const calc=portions(x.base-x.refunded,s.policy(x.policy))
   const collected=['paid','partial','refunded'].includes(x.status)
   const captured=s.get("SELECT 1 FROM payment_event WHERE mid=? AND kind='success'",x.mid)
   x.ok=!x.balance&&x.cash===(collected?calc.gross:0)&&!!captured===collected&&(x.stage!=='accepted'||x.sent===calc.net)&&x.status!=='unknown'
 }
 return rows
}
