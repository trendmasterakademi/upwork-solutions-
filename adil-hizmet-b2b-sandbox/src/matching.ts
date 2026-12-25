import {Store,permit,field,amount} from './db.ts'
import {check,day,hour,selectPool,evaluate,demo} from './rules.ts'
export function profile(s:Store,id:string){
 const z=s.get(`SELECT p.*,u.name,u.blocked,c.active,k.level AS skill,
  (SELECT title FROM portfolio_evidence WHERE uid=p.uid AND status='Örnek kanıt doğrulandı' ORDER BY id DESC LIMIT 1) AS example
  FROM provider_profile p JOIN user u ON u.id=p.uid JOIN capacity c ON c.uid=p.uid
  JOIN skill k ON k.uid=p.uid AND k.category=p.category WHERE p.uid=?`,id)
 check(z,'Uzman bulunamadı',404)
 const ratings=s.all('SELECT (quality+communication+scope)/3.0 AS stars FROM review v JOIN contract c USING(rid) JOIN request r ON v.rid=r.id WHERE c.provider=? AND v.uid=r.owner AND v.published IS NOT NULL',id).map(r=>r.stars)
 return {...z,id,min:z.lo,max:z.hi,proof:!!z.example,lang:z.language,free:z.available,ratings}
}
function estimate(s:Store,r:any,id:string){
 const x=profile(s,id)
 const period=r.p.history*day
 const past=s.get(`SELECT count(*) AS O,count(i.id) AS E FROM eligibility_snapshot e LEFT JOIN invitation i ON i.rid=e.rid AND i.uid=e.uid AND i.mode='auto'
 WHERE e.uid=? AND e.reason='Uygun' AND e.category=? AND e.level=? AND e.rid<>? AND e.at>=? AND e.at<=?`,id,r.form.category,r.form.level,r.id,s.clock()-period,s.clock())
 return evaluate({...r.form,id:r.id,owner:r.owner},{...x,...past},r.p)
}
export function snapshot(s:Store,r:any){
 if(s.get('SELECT 1 FROM match_run WHERE rid=?',r.id))return
 s.add('match_run',{rid:r.id,at:s.clock(),category:r.form.category,level:r.form.level,policy:r.policy})
 const all=s.all('SELECT uid FROM provider_profile').map(({uid})=>estimate(s,r,uid))
 const order=selectPool(all,r.p)
 for(const x of all){
   const i=order.findIndex(c=>c.id===x.id)
   s.add('candidate_score',{rid:r.id,uid:x.id,reason:x.reason,score:JSON.stringify(x),seq:i<0?null:i+1,lane:order[i]?.lane??null})
 }
}
export function reserve(s:Store,r:any,uid:string,mode:string){
 const at=s.clock(),rid=r.id,p=r.p
 check(!r.paused&&['open','compare'].includes(r.status)&&at<r.published+p.window*hour,'Davet süreci kapalı')
 const {n,used}=s.get("SELECT count(*) n,coalesce(sum(status IN ('invited','offered')),0) used FROM invitation WHERE rid=?",rid)
 check(n<p.maxInvites&&used<p.slots,'Davet sınırı doldu')
 check(estimate(s,r,uid).reason==='Uygun','Uzman şu anda uygun değil')
 const expires=Math.min(at+p.inviteHours*hour,r.published+p.window*hour)
 s.add('invitation',{rid,uid,at,expires,status:'invited',mode})
 s.notify(uid,rid,'Uzmanlığınıza uygun yeni bir davet var.')
 s.job(rid,'expire-'+uid,expires)
 s.log('system','invite',rid,uid+' / '+mode)
}
export function fill(s:Store,r:any){
 if(r.paused||r.direct||!['open','compare'].includes(r.status)||s.clock()>=r.published+r.p.window*hour)return
 const all=s.all('SELECT * FROM invitation WHERE rid=?',r.id)
 const occupied=all.filter(i=>['invited','offered'].includes(i.status)).length
 let left=Math.min(r.p.slots-occupied,r.p.maxInvites-all.length)
 for(const {uid} of s.all("SELECT uid FROM candidate_score WHERE rid=? AND reason='Uygun' ORDER BY seq",r.id)){
  if(left<=0)break
  if(!all.some(i=>i.uid===uid)&&estimate(s,r,uid).reason==='Uygun'){reserve(s,r,uid,'auto');left--}
 }
}
export function stopOffers(s:Store,rid:number,keep=-1){
 s.run("UPDATE proposal SET status='closed' WHERE id IN (SELECT id FROM invitation WHERE rid=? AND id<>?) AND status='open'",rid,keep)
 s.run("UPDATE invitation SET status='closed' WHERE rid=? AND id<>? AND status IN ('invited','offered')",rid,keep)
}
export function tick(s:Store,rid:number){
 const r=s.req(rid),at=s.clock(),p=r.p
 if(r.status==='done'){
   s.run('UPDATE review SET published=? WHERE rid=? AND published IS NULL AND (SELECT finished FROM project WHERE rid=?)+?<=?',at,rid,rid,p.reviewDays*day,at)
   return
 }
 if(!['open','compare'].includes(r.status))return
 const end=r.published+p.window*hour
 if(at>=end+p.selectHours*hour){
   stopOffers(s,rid);s.run("UPDATE request SET status='expired' WHERE id=?",rid);s.log('system','expired',rid);return
 }
 if(r.first_offer&&!r.paused&&at<end){
   const elapsed=at-r.last_active
   if(elapsed>=p.silent*hour/2&&!r.reminders){
     s.notify(r.owner,rid,'Teklifleri incelemeye devam ediyor musunuz?')
     s.run('UPDATE request SET reminders=1 WHERE id=?',rid)
   }
   if(elapsed>=p.silent*hour){
     s.run('UPDATE request SET paused=1 WHERE id=?',rid);r.paused=1;s.log('system','silent',rid)
   }
 }
 s.run("UPDATE invitation SET status='expired' WHERE rid=? AND status='invited' AND expires<=?",rid,at)
 fill(s,r)
}
export function drain(s:Store){
 s.transaction(()=>{
   const at=s.clock()
   for(const {rid} of s.all('SELECT DISTINCT rid FROM outbox WHERE done IS NULL AND due<=?',at))tick(s,rid)
   for(const j of s.all("SELECT * FROM outbox WHERE done IS NULL AND due<=? AND kind LIKE 'inspect-%'",at)){
     const m=s.get("SELECT * FROM milestone WHERE id=? AND status='review'",Number(j.kind.split('-')[1]))
     if(m&&s.get('SELECT max(at) t FROM deliverable WHERE mid=?',m.id).t===Number(j.kind.split('-')[2]))
       s.notify(s.req(j.rid).owner,j.rid,'Teslim incelemesi bekliyor. Otomatik kabul yapılmadı.')
   }
   s.run('UPDATE outbox SET done=? WHERE due<=? AND done IS NULL',at,at)
   s.run("UPDATE user SET blocked=0 WHERE blocked=1 AND NOT EXISTS(SELECT 1 FROM moderation_action WHERE uid=user.id AND expires>?)",at)
   s.run('UPDATE notification SET sent=? WHERE sent IS NULL',at)
 })
}
export function save(s:Store,u:any,d:any){
 permit(u.role==='buyer');s.organization(u.id)
 const at=s.clock(),v=d.rid?s.req(amount(d.rid)):null
 if(v){permit(v.owner===u.id);check(['research','draft'].includes(v.status),'Açılan talep değiştirilemez')}
 const category=field(d.category,'Hizmet')
 check(demo.categories.includes(category),'Geçersiz hizmet',422)
 const f:any={category,title:field(d.title,'Proje adı',3,100),scope:field(d.scope||'','Kapsam',0,1800),level:d.level==='L'?'L':'S',specialty:d.specialty===true}
 for(const k of ['pages','integration','content','delivery','target']) f[k]=field(d[k]||'',k,0,200)
 for(const k of ['min','max']) f[k]=d[k]?amount(d[k]):null
 const body=JSON.stringify(f),version=v?v.version+1:1,status=d.draft?'draft':'research'
 const rid=v?v.id:s.add('request',{owner:u.id,version,status,body,created:at,policy:s.policy().id})
 if(v)s.run('UPDATE request SET version=?,body=?,status=? WHERE id=?',version,body,status,rid)
 s.add('request_version',{rid,v:version,body,at})
 s.metric(u.id,rid,'started');return {rid}
}
export function matching(s:Store,r:any,u:any,op:string,d:any){
 const rid=r.id,p=r.p,at=s.clock(),f=r.form
 if(op==='publish'){
  permit(r.owner===u.id);s.organization(u.id)
  check(['research','draft'].includes(r.status),'Talep zaten açıldı')
  check(u.verified&&d.confirm===true&&d.authority===true,'İletişim, kapsam ve karar yetkisi teyidi gerekiyor.',422)
  check(f.scope.length>=10&&f.delivery&&f.pages&&f.integration&&f.content,'İşlevleri, teslimatı ve diğer kapsam bilgilerini tamamlayın.',422)
  check(f.min&&f.max&&f.min<=f.max,'Geçerli bir bütçe aralığı gerekli. Bütçe belirsizse ücretli keşif seçebilirsiniz.',422)
  check(/^\d{4}-\d{2}-\d{2}$/.test(f.target)&&Date.parse(f.target+'T20:59:59Z')>at&&new Date(f.target).toISOString().slice(0,10)===f.target,'İleri bir hedef tarih seçin.',422)
  s.add('intent_confirmation',{rid,v:r.version,who:u.id,at,proof:'İletişim simülasyonu, yetki, bütçe, tarih, kapsam'})
  s.add('consent_record',{uid:u.id,purpose:'Talep paylaşımı #'+rid,version:String(r.version),at})
  s.run("UPDATE request SET published=?,last_active=?,status='open',paused=0,policy=? WHERE id=?",at,at,s.policy().id,rid)
  const nr=s.req(rid)
  s.metric(u.id,rid,'verified');s.job(rid,'close',at+nr.p.window*hour);s.job(rid,'expire',at+(nr.p.window+nr.p.selectHours)*hour)
  if(d.direct){field(d.direct,'Uzman',2,25);check(s.get('SELECT uid FROM provider_profile WHERE uid=?',d.direct),'Uzman bulunamadı',404);s.run('UPDATE request SET direct=? WHERE id=?',d.direct,rid);reserve(s,nr,d.direct,'direct')}
  else {snapshot(s,nr);fill(s,nr)}
  return
 }
 if(['cancel','pause','resume','direct'].includes(op)){
  permit(r.owner===u.id)
  check(['open','compare','draft','research'].includes(r.status),'Talep durumu uygun değil')
  if(op==='cancel'){stopOffers(s,rid);s.run("UPDATE request SET status='cancelled' WHERE id=?",rid);return}
  if(op==='pause'){s.run('UPDATE request SET paused=1 WHERE id=?',rid);return}
  if(op==='resume'){
    check(!r.published||at<r.published+(p.window+p.selectHours)*hour,'Süre sona erdi')
    s.run('UPDATE request SET paused=0,last_active=?,reminders=0 WHERE id=?',at,rid)
    if(r.first_offer){s.job(rid,'remind',at+p.silent*hour/2);s.job(rid,'silence',at+p.silent*hour)}
    fill(s,s.req(rid));return
  }
  check(!r.direct&&!r.paused&&r.published&&at<r.published+p.window*hour,'Doğrudan talep açılamıyor')
  const who=field(d.uid,'Uzman',2,25)
  const old=s.get('SELECT * FROM invitation WHERE rid=? AND uid=?',rid,who)
  check(!old||['invited','offered'].includes(old.status),'Kapanan davet tekrar açılamaz')
  stopOffers(s,rid,old?.id)
  if(!old)reserve(s,r,who,'direct')
  s.run('UPDATE request SET direct=? WHERE id=?',who,rid)
  s.log(u.id,'direct_reason',rid,field(d.reason,'Tercih nedeni',2,160));return
 }
 const i=s.get('SELECT * FROM invitation WHERE rid=? AND id=?',rid,amount(d.inv))
 check(i,'Davet bulunamadı',404)
 if(['offer','decline','withdraw'].includes(op))permit(u.id===i.uid)
 else permit(u.id===r.owner)
 check(['open','compare'].includes(r.status),'Teklif süreci kapalı')
 if(['decline','withdraw','close'].includes(op)){
   check(i.status===(op==='decline'?'invited':'offered'),'Bu işlem tamamlanmış')
   s.run('UPDATE invitation SET status=? WHERE id=?',op,i.id)
   s.run("UPDATE proposal SET status='closed' WHERE id=?",i.id)
   if(op==='close'&&r.first_offer){
     s.run('UPDATE request SET last_active=?,reminders=0 WHERE id=?',at,rid)
     s.job(rid,'remind',at+p.silent*hour/2);s.job(rid,'silence',at+p.silent*hour)
   }
   fill(s,r);return
 }
 check(!r.paused,'Talep duraklatıldı')
 const x=profile(s,i.uid)
 if(op==='offer'){
   check((i.status==='invited'&&at<i.expires)||i.status==='offered'&&at<r.published+p.window*hour,'Davetin süresi doldu')
   check(!x.blocked&&x.active<Math.min(x.capacity,p.capacity),'Kapasite dolu')
   const b:any={price:amount(d.price),days:amount(d.days,1,730),revisions:amount(d.revisions,0,20),scope:field(d.scope,'Teslim',5),except:field(d.except,'Hariç işler'),example:field(d.example,'Örnek'),phase:field(d.phase,'İlk aşama',2,180),initial:amount(d.initial,1,d.price)}
   check(b.price>=f.min&&b.price<=f.max,'Teklif müşterinin bütçesiyle uyuşmuyor.',422)
   const prev=s.get('SELECT * FROM proposal WHERE id=?',i.id),v=(prev?.v||0)+1
   if(prev)s.run('UPDATE proposal SET v=? WHERE id=?',v,i.id)
   else s.add('proposal',{id:i.id,v,at,status:'open'})
   s.add('proposal_version',{pid:i.id,v,at,body:JSON.stringify(b)})
   s.run("UPDATE invitation SET status='offered' WHERE id=?",i.id)
   s.run("UPDATE request SET status='compare',first_offer=coalesce(first_offer,?),last_active=CASE WHEN first_offer IS NULL THEN ? ELSE last_active END WHERE id=?",at,at,rid)
   if(!r.first_offer){s.job(rid,'remind',at+p.silent*hour/2);s.job(rid,'silence',at+p.silent*hour)}
   s.notify(r.owner,rid,'Yeni teklif veya teklif güncellemesi var.');s.metric(u.id,rid,'proposal',String(i.id));return
 }
 check(op==='select'&&i.status==='offered'&&at<r.published+(p.window+p.selectHours)*hour,'Teklif seçilemez')
 check(!x.blocked&&x.free&&x.active<Math.min(p.capacity,x.capacity),'Uzman artık uygun değil')
 const offer=s.get('SELECT * FROM proposal JOIN proposal_version ON pid=proposal.id AND proposal.v=proposal_version.v WHERE proposal.id=? AND status=?',i.id,'open')
 check(offer&&d.v===offer.v,'Teklif güncellendi. Yeniden inceleyin.')
 const b=JSON.parse(offer.body)
 const terms={buyer:s.organization(u.id)+' / '+u.name,provider:x.name,request:f,offer:b,policy:p,version:1,terms:field(d.terms,'Teslim ölçütleri',5,1500),
  software:Object.fromEntries(['code','repo','setup','external','oss','care'].map(k=>[k,field(d[k],k,1,250)])),
  legal:'Gizlilik iki taraflıdır. Kullanım ve devir ayrı yazılı onay gerektirir. Her aşama ayrı finanse edilir. İnceleme hedefi 48 saattir. Sessizlik onay sayılmaz. İptal ve uyuşmazlık için gerekçeli inceleme, bağımsız itiraz ve yasal başvuru yolları açıktır.'}
 s.add('contract',{rid,pid:i.id,provider:i.uid,v:1,status:'sign',at})
 s.add('contract_version',{rid,v:1,at,body:JSON.stringify(terms)})
 s.add('milestone',{rid,seq:1,title:b.phase,base:b.initial,status:'waiting'})
 if(b.initial<b.price)s.add('milestone',{rid,seq:2,title:'Son teslim ve kurulum',base:b.price-b.initial,status:'waiting'})
 stopOffers(s,rid,i.id);s.run("UPDATE invitation SET status='selected' WHERE id=?",i.id);s.run("UPDATE proposal SET status='selected' WHERE id=?",i.id)
 s.run("UPDATE request SET status='sign' WHERE id=?",rid);s.notify(i.uid,rid,'Teklifiniz seçildi. Sözleşmeyi inceleyin.')
}
