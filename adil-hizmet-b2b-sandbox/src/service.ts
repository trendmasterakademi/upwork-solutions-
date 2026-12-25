import {Store,field,amount,permit,actor} from './db.ts'
import {matching,profile,save,tick,drain} from './matching.ts'
import {project} from './project.ts'
import {reconcile} from './finance.ts'
import {digest,check,demo,hour,day,portions} from './rules.ts'
export function execute(s:Store,uid:string,key:string,op:string,d:any){
 field(key,'İşlem anahtarı',6,100)
 check(d&&typeof d==='object'&&!Array.isArray(d),'Geçersiz içerik',422)
 const h=digest(JSON.stringify([op,d]))
 const rid=Number.isSafeInteger(d.rid)?d.rid:null
 try{
  return s.transaction(()=>{
    const u=s.user(uid),at=s.clock()
    const previous=s.get('SELECT * FROM idempotency WHERE uid=? AND k=?',uid,key)
    if(previous){check(h===previous.h,'Aynı işlem anahtarı farklı içerik taşıyor');return JSON.parse(previous.response)}
    if(u.blocked&&!['help','data'].includes(op))permit(false)
    let result:any
    if(op==='save')result=save(s,u,d)
    else if(op==='availability'||op==='bio'){
      permit(u.role==='expert')
      if(op==='availability'){
       check(typeof d.available==='boolean','Müsaitlik gerekli',422)
       s.run('UPDATE provider_profile SET available=? WHERE uid=?',+d.available,uid)
      }else{
       const lo=amount(d.lo),hi=amount(d.hi,lo),cap=amount(d.capacity,1,s.policy().capacity)
       s.run('UPDATE provider_profile SET lo=?,hi=?,capacity=? WHERE uid=?',lo,hi,cap,uid)
       if(d.example)s.add('portfolio_evidence',{uid,title:field(d.example,'Kanıt',3,160),status:'İnceleme bekliyor'})
      }
    }else if(op==='data'||op==='help'){
      permit(!!u.verified&&(!d.uid||d.uid===u.id))
      check(['Erişim','Silme','İnsan incelemesi','İhlal bildirimi','Kısıtlamaya itiraz','Yoruma itiraz'].includes(d.kind),'Geçersiz başvuru',422)
      s.add('data_request',{uid,kind:d.kind,reason:field(d.note,'Gerekçe',2,500),status:op==='data'?'Kimlik ve saklama kontrolü':'İnsan incelemesi bekliyor',at})
    }else if(op==='restrict'){
      permit(u.role==='admin')
      const who=s.user(d.uid)
      permit(['expert','buyer'].includes(who.role))
      const reason=field(d.note,'Kısıtlama gerekçesi',5),expires=at+amount(d.hours,1,72)*hour
      s.run('UPDATE user SET blocked=1 WHERE id=?',who.id)
      s.add('moderation_action',{uid:who.id,agent:uid,reason,at,expires,path:'Hesabım → Kısıtlamaya itiraz'})
    }else if(op==='policy'){
      permit(u.role==='admin')
      const {id,...p}=s.policy()
      const version='D'+(1+s.get('SELECT count(*) n FROM policy_version').n)
      check(demo.fees.includes(d.commission),'Yalnızca %6, %8 ve %10 senaryoları açıktır.',422)
      const slots=amount(d.slots,1,3)
      const body={...p,slots,maxInvites:amount(d.maxInvites,slots,5),commission:amount(d.commission,600,1000),inviteHours:amount(d.inviteHours,1,48)}
      field(d.note,'Değişiklik nedeni',5)
      s.add('policy_version',{id:version,body:JSON.stringify(body),at,actor:uid})
    }else if(op==='verify'){
      permit(u.role==='ops');field(d.note,'Gerekçe',4)
      const ev=s.get("SELECT * FROM portfolio_evidence WHERE id=? AND status='İnceleme bekliyor'",amount(d.evidence));check(ev,'Kanıt bulunamadı')
      s.run('UPDATE portfolio_evidence SET status=? WHERE id=?',d.approve?'Örnek kanıt doğrulandı':'Eksik kanıt',ev.id)
    }else {
      amount(rid);tick(s,rid!)
      const r=s.req(rid!)
      if(['publish','pause','resume','cancel','direct','offer','close','withdraw','decline','select'].includes(op))matching(s,r,u,op,d)
      else result=project(s,r,u,op,d)
    }
    const out={ok:true,rid:result?.rid??rid,...result}
    s.log(uid,op,out.rid,['policy','verify','restrict'].includes(op)?d.note:'')
    s.add('idempotency',{uid,k:key,h,response:JSON.stringify(out)})
    return out
  })
 }catch(e:any){if(e.status===403)s.log(uid,'denied',rid,op);throw e}
}
function fileList(s:Store,rid:number){return s.all('SELECT id,name,hash,at FROM attachment WHERE rid=?',rid)}
function offerData(s:Store,i:any,r:any){
 const user=profile(s,i.uid)
 const versions=s.all('SELECT v,at,body FROM proposal_version WHERE pid=? ORDER BY v DESC',i.id).map(v=>({...JSON.parse(v.body),v:v.v,at:v.at}))
 const offer=versions[0]
 return {...i,name:user.name,experience:user.completed,ratings:user.ratings,example:user.example,versions,offer,split:offer?portions(offer.price,r.p):null}
}
export function proposalById(s:Store,uid:string,id:number){
 const item=s.get('SELECT i.*,r.owner FROM invitation i JOIN request r ON r.id=i.rid WHERE i.id=?',id)
 if(!item||![item.owner,item.uid].includes(uid)){s.log(uid,'denied',item?.rid||null,'proposal');permit(false)}
 return offerData(s,item,s.req(item.rid))
}
export function getFile(s:Store,uid:string,id:number){
 const row=s.get('SELECT a.*,r.owner,c.provider FROM attachment a JOIN request r ON r.id=a.rid JOIN contract c USING(rid) WHERE a.id=?',id)
 const ops=row&&s.user(uid).role==='ops'&&s.get("SELECT id FROM dispute WHERE rid=? AND status!='closed'",row.rid)
 if(!row||(![row.owner,row.provider].includes(uid)&&!ops)){s.log(uid,'denied',row?.rid||null,'attachment');permit(false)}
 s.log(uid,'file_read',row.rid,String(id));return row
}
function conflict(s:Store,rid:number){
 const x=s.get('SELECT * FROM dispute WHERE rid=? ORDER BY id DESC LIMIT 1',rid)
 if(!x)return
 return {...x,appeal:s.get('SELECT * FROM appeal WHERE case_id=?',x.id),proof:s.all('SELECT * FROM evidence WHERE case_id=?',x.id),agreed:s.all("SELECT uid FROM metric WHERE id LIKE ?",'agree/'+x.id+'/%').map(x=>x.uid)}
}
function details(s:Store,uid:string,rid:number){
 const r=s.req(rid),u=s.user(uid)
 const c=s.get('SELECT * FROM contract WHERE rid=?',rid)
 const inv=s.all('SELECT * FROM invitation WHERE rid=? AND (uid=? OR ?=?) ORDER BY at,id',rid,uid,uid,r.owner)
 permit(uid===r.owner||inv.length)
 const score=s.get('SELECT reason,lane,score FROM candidate_score WHERE rid=? AND uid=?',rid,uid)
 const out:any={id:rid,form:r.form,status:r.status,paused:r.paused,policy:r.policy,p:r.p,version:r.version,created:r.created,published:r.published,direct:r.direct,
   invites:inv.map(i=>offerData(s,i,r)),lane:score?.lane,fit:score?JSON.parse(score.score).M:null,buyer:s.user(r.owner).name,organization:s.get('SELECT o.title FROM membership m JOIN organization o ON m.org=o.id WHERE m.uid=?',r.owner)?.title}
 if(c&&(c.provider===uid||r.owner===uid)){
   out.contract={...c,terms:JSON.parse(s.get('SELECT body FROM contract_version WHERE rid=? AND v=?',rid,c.v).body),
     past:s.all('SELECT v,at,body FROM contract_version WHERE rid=? ORDER BY v DESC',rid),approvals:s.all('SELECT * FROM acceptance WHERE rid=?',rid)}
   out.stages=s.all(`SELECT m.*,p.status AS payment,p.refunded,q.net AS credited FROM milestone m LEFT JOIN payment p ON p.mid=m.id LEFT JOIN payout q ON q.mid=m.id WHERE rid=? ORDER BY seq`,rid)
     .map(m=>({...m,split:portions(m.base-(m.refunded||0),r.p),files:s.all('SELECT * FROM deliverable WHERE mid=?',m.id)}))
   out.changes=s.all('SELECT * FROM change_request WHERE rid=?',rid)
   out.dispute=conflict(s,rid)
   out.reviews=s.all('SELECT * FROM review WHERE rid=? AND (uid=? OR published IS NOT NULL)',rid,uid)
   out.messages=s.all('SELECT * FROM message WHERE rid=?',rid)
   out.attachments=fileList(s,rid)
   out.finished=s.get('SELECT finished FROM project WHERE rid=?',rid)?.finished
 }
 return out
}
export function state(s:Store,uid:string){
 drain(s)
 const u=s.user(uid),base:any={now:s.clock(),u,policy:s.policy(),categories:demo.categories,brand:demo.label,locale:demo.locale,
  alerts:s.all('SELECT * FROM notification WHERE uid=? ORDER BY id DESC LIMIT 25',uid),help:s.all('SELECT * FROM data_request WHERE uid=? ORDER BY id DESC',uid),
  limits:s.all('SELECT * FROM moderation_action WHERE uid=? ORDER BY id DESC',uid)}
 if(u.role==='buyer'||u.role==='expert'){
   if(u.role==='buyer')base.org=s.get('SELECT o.title FROM membership m JOIN organization o ON m.org=o.id WHERE m.uid=?',uid)?.title
   const list=u.role==='buyer'?s.all('SELECT id FROM request WHERE owner=? ORDER BY id DESC',uid):s.all('SELECT rid AS id FROM invitation WHERE uid=? ORDER BY id DESC',uid)
   base.jobs=list.map(x=>details(s,uid,x.id))
   if(u.role==='buyer')base.experts=s.all('SELECT p.uid,u.name,p.category FROM provider_profile p JOIN user u ON p.uid=u.id WHERE p.available=1 AND u.blocked=0')
   else{
     base.profile=profile(s,uid)
     base.proof=s.all('SELECT * FROM portfolio_evidence WHERE uid=? ORDER BY id DESC',uid)
     base.verification=s.all('SELECT * FROM verification WHERE uid=?',uid)
     base.history=s.all(`SELECT e.at,e.policy,e.reason,e.lane,e.category,e.level,i.status FROM eligibility_snapshot e LEFT JOIN invitation i ON e.rid=i.rid AND e.uid=i.uid AND i.mode='auto' WHERE e.uid=? AND e.category=? ORDER BY e.at DESC`,uid,base.profile.category)
   }
 }else if(u.role==='finance'){
   base.money=reconcile(s)
   for(const tab of ['ledger_entry','refund','chargeback'])base[tab]=s.all('SELECT * FROM '+tab+' ORDER BY id DESC LIMIT 100')
   base.events=s.all('SELECT id,mid,seq,kind,at FROM payment_event ORDER BY at DESC LIMIT 100')
 }else if(u.role==='ops'){
   base.cases=s.all("SELECT rid,mid FROM dispute WHERE status!='closed' ORDER BY at").map(x=>({...conflict(s,x.rid),proposed:conflict(s,x.rid)?.base,base:s.get('SELECT base FROM milestone WHERE id=?',x.mid).base,
     title:s.req(x.rid).form.title,terms:JSON.parse(s.get('SELECT body FROM contract_version WHERE rid=? ORDER BY v DESC LIMIT 1',x.rid).body),
     deliveries:s.all('SELECT * FROM deliverable WHERE mid=?',x.mid),files:fileList(s,x.rid),messages:s.all('SELECT * FROM message WHERE rid=?',x.rid)}))
   base.proof=s.all("SELECT * FROM portfolio_evidence WHERE status='İnceleme bekliyor'")
   base.queue=s.all('SELECT * FROM data_request ORDER BY id DESC')
 }else if(u.role==='admin'){
   base.policies=s.all('SELECT * FROM policy_version ORDER BY at DESC')
   base.log=s.all('SELECT * FROM audit_event ORDER BY id DESC LIMIT 100')
   base.actions=s.all('SELECT * FROM moderation_action ORDER BY id DESC')
   base.metrics=s.all('SELECT kind,count(*) n FROM metric GROUP BY kind')
   base.runs=s.all(`SELECT e.rid,e.category,e.policy,count(*) AS n,sum(e.reason='Uygun') AS eligible,count(i.id) AS invited,
    sum(CASE WHEN json_extract(e.score,'$.isNew') AND i.id IS NOT NULL THEN 1 ELSE 0 END) fresh
    FROM eligibility_snapshot e LEFT JOIN invitation i ON i.rid=e.rid AND i.uid=e.uid AND i.mode='auto' WHERE e.reason!='Beceri' GROUP BY e.rid ORDER BY e.rid DESC`)
 }
 return base
}
export function example(s:Store){
 const call=(uid:string,op:string,d:any)=>execute(s,uid,'example-'+op+'-'+uid+'-'+(d.rid||d.title),op,d)
 const f={title:'Atölye için kurumsal web sitesi',scope:'Ürün koleksiyonlarını sergileyen mobil uyumlu bir site, yönetim paneli ve iletişim formu.',category:demo.categories[0],pages:'5 sayfa',integration:'E-posta',content:'Müşteri hazırlıyor',delivery:'Kaynak kod ve kurulum',target:new Date(s.clock()+35*day).toISOString().slice(0,10),min:400000,max:1500000}
 const rid=call('m1','save',f).rid
 call('m1','publish',{rid,authority:true,confirm:true})
 const invites=s.all('SELECT * FROM invitation WHERE rid=? ORDER BY id',rid)
 invites.forEach((i,n)=>{
   call(i.uid,'offer',{rid,inv:i.id,scope:['Mobil uyumlu site, form ve panel. İki haftalık destek.','Özel tasarım, yönetim paneli, eğitim ve 30 gün destek.','Hazır tema uyarlama, form, panel ve kurulum.'][n],price:[800000,1050000,500000][n],initial:[400000,550000,500000][n],days:[14,18,10][n],revisions:[2,3,1][n],except:'Alan adı ve barındırma',phase:n===2?'Site ve kurulum':'Tasarım ve prototip',example:profile(s,i.uid).example})
 })
 call('m1','save',{...f,title:'Butik mağaza için satış altyapısı',category:demo.categories[1],scope:'Ürün listesi, sepet ve ödeme entegrasyonu.'})
}
