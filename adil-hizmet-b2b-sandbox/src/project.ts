import {Store,permit,field,amount,actor} from './db.ts'
import {check,digest,hour,day} from './rules.ts'
import {mock,reverse,settle} from './finance.ts'
function attach(s:Store,rid:number,uid:string,d:any){
 if(!d.file)return null
 const {name,content}=d.file
 check(typeof name==='string'&&/^[\p{L}\d _.-]{1,90}\.(txt|md|csv)$/iu.test(name),'Yalnızca TXT, MD veya CSV yükleyin.',422)
 const value=field(content,'Metin dosyası',1,100000)
 check(Buffer.byteLength(value)<=100000&&!/[\u0000\ufffd]/.test(value),'UTF-8 metin sınırı 100 KB.',422)
 return s.add('attachment',{rid,uid,name,hash:digest(value),bytes:Buffer.from(value),at:s.clock()})
}
export function project(s:Store,r:any,u:any,op:string,d:any){
 const rid=r.id,at=s.clock(),uid=u.id,buyer=uid===r.owner
 const staff=['judge','resolve','refund','chargeback'].includes(op)
 const c=staff?s.get('SELECT * FROM contract WHERE rid=?',rid):actor(s,r,u)
 check(c,'Sözleşme bulunamadı')
 const m=s.get("SELECT * FROM milestone WHERE rid=? AND status IN ('ready','working','review','hold') ORDER BY seq LIMIT 1",rid)
 const terms=JSON.parse(s.get('SELECT body FROM contract_version WHERE rid=? AND v=?',rid,c.v).body)
 const change=s.get("SELECT * FROM change_request WHERE rid=? AND status IN ('requested','priced')",rid)
 const disp=s.get("SELECT * FROM dispute WHERE rid=? AND status!='closed'",rid)
 const provider=uid===c.provider,other=buyer?c.provider:r.owner
 const message=(note:string)=>{s.add('message',{rid,uid,note,at});s.notify(other,rid,'Yeni bir proje mesajı var.')}
 const pending=()=>{check(!change,'Açık değişiklik talebini önce sonuçlandırın.')}
 if(op==='message'){message(field(d.note,'Mesaj'));return}
 if(op==='sign'){
   if(buyer)s.organization(uid)
   check(c.status==='sign'&&d.v===c.v&&d.accept===true,'Geçerli sözleşmeyi onaylayın.')
   check(!s.get('SELECT 1 FROM acceptance WHERE rid=? AND v=? AND uid=?',rid,c.v,uid),'Zaten onaylandı')
   s.add('acceptance',{rid,v:c.v,uid,at})
   if(s.get('SELECT count(*) n FROM acceptance WHERE rid=? AND v=?',rid,c.v).n===2){
     s.run("UPDATE contract SET status='active' WHERE rid=?",rid)
     s.add('project',{rid})
     s.run("UPDATE request SET status='fund' WHERE id=?",rid)
     s.run("UPDATE milestone SET status='ready' WHERE rid=? AND seq=1",rid)
     s.metric(r.owner,rid,'contract')
   }
   s.notify(other,rid,'Sözleşmeye yeni onay verildi.');return
 }
 if(op==='pay'){
   permit(buyer);s.organization(uid);check(r.status==='fund'&&m?.id===d.mid&&c.status==='active','Aşama ödeme beklemiyor')
   return {result:mock(s,r,m,d.scenario)}
 }
 if(op==='deliver'){
   permit(provider)
   check(m?.status==='working'&&r.status==='working'&&m.id===d.mid,'Ödeme onaylanmadan veya kabulden sonra teslim yapılamaz.')
   check(s.get("SELECT 1 FROM payment WHERE mid=? AND status='paid'",m.id),'Tahsilat onayı eksik')
   const file=attach(s,rid,uid,d)
   s.add('deliverable',{mid:m.id,uid,note:field(d.note,'Teslim açıklaması',5),file,at})
   s.run("UPDATE milestone SET status='review' WHERE id=?",m.id)
   s.run("UPDATE request SET status='review' WHERE id=?",rid)
   s.notify(other,rid,'İncelemeniz için teslim geldi.')
   s.job(rid,'inspect-'+m.id+'-'+at,at+48*hour);return
 }
 if(op==='revise'){
   permit(buyer);check(m?.status==='review'&&m.id===d.mid,'İncelemede teslim yok')
   check(d.bug===true||m.revision<terms.offer.revisions,'Revizyon hakkı doldu. Ek kapsam isteyebilirsiniz.')
   message((d.bug?'Kusur düzeltmesi • ':'Kapsam içi revizyon • ')+field(d.note,'Açıklama',4))
   s.run("UPDATE milestone SET revision=revision+?,status='working' WHERE id=?",d.bug?0:1,m.id)
   s.run("UPDATE request SET status='working' WHERE id=?",rid);return
 }
 if(op==='accept'){permit(buyer);pending();check(m?.status==='review'&&m.id===d.mid&&d.v===c.v,'Teslim güncel değil');settle(s,r,m,uid);return}
 if(op==='extra'){
   permit(buyer);pending();check(['working','review'].includes(r.status),'Proje uygun değil')
   s.add('change_request',{rid,scope:field(d.note,'Ek iş',4,240),status:'requested',at});s.notify(other,rid,'Ek kapsam için bedel ve süre belirtin.');return
 }
 if(['price','approve','reject'].includes(op)){
   check(change&&change.id===d.change&&['working','review'].includes(r.status),'Değişiklik talebi etkin değil')
   if(op==='reject'){s.run("UPDATE change_request SET status='rejected' WHERE id=?",change.id);s.notify(other,rid,'Ek kapsam kapatıldı.');return}
   if(op==='price'){
     permit(provider);check(change.status==='requested','Bedel zaten sunuldu')
     s.run("UPDATE change_request SET status='priced',price=?,days=? WHERE id=?",amount(d.price),amount(d.days,1,365),change.id)
     s.notify(other,rid,'Ek iş bedeli ve süre onayı bekleniyor.');return
   }
   permit(buyer);check(change.status==='priced'&&change.price===d.price,'Ek fiyatı kontrol edin.')
   const v=c.v+1,seq=s.get('SELECT max(seq)+1 n FROM milestone WHERE rid=?',rid).n
   const next={...terms,changes:[...terms.changes||[],{...change,status:'approved'}],version:v}
   s.add('contract_version',{rid,v,body:JSON.stringify(next),at})
   s.add('acceptance',{rid,v,uid,at});s.add('acceptance',{rid,v,uid:c.provider,at:s.get("SELECT max(at) t FROM audit_event WHERE rid=? AND kind='price'",rid).t||at})
   s.run("UPDATE change_request SET status='approved' WHERE id=?",change.id)
   s.run('UPDATE contract SET v=? WHERE rid=?',v,rid)
   s.add('milestone',{rid,seq,title:change.scope,base:change.price,status:'waiting'})
   s.notify(other,rid,'Ek iş yeni aşama olarak eklendi.');return
 }
 if(op==='dispute'){
   check(m&&['working','review'].includes(m.status)&&!disp,'İtiraz için aktif aşama gerekli')
   const reason=field(d.note,'İtiraz nedeni',5)
   if(m.due&&at>m.due&&m.status==='working'&&buyer)s.log(uid,'late_refund_review',rid,'Teslim süresi aşıldı')
   s.add('dispute',{rid,mid:m.id,who:uid,reason,at,status:'open'})
   s.run("UPDATE request SET status='hold' WHERE id=?",rid)
   s.run("UPDATE contract SET status='hold' WHERE rid=?",rid)
   s.run("UPDATE milestone SET status='hold' WHERE id=?",m.id)
   if(change)s.run("UPDATE change_request SET status='suspended' WHERE id=?",change.id)
   s.notify(other,rid,'İnceleme açıldı. Kanıt sunabilirsiniz.');return
 }
 if(op==='evidence'){
   check(disp&&['open','appeal'].includes(disp.status),'Kanıt aşaması kapalı')
   s.add('evidence',{case_id:disp.id,uid,note:field(d.note,'Kanıt',3),file:attach(s,rid,uid,d),at});return
 }
 if(op==='judge'||op==='resolve'){
   permit(u.role==='ops')
   const second=op==='resolve'
   check(disp&&disp.status===(second?'appeal':'open'),'Karar aşaması kapalı')
   if(second)permit(disp.agent!==uid)
   const note=field(d.note,'Karar gerekçesi',5)
   const base=amount(d.base,0,m.base)
   if(second){
     s.run('UPDATE appeal SET agent=?,judgment=?,decided=?,base=? WHERE case_id=?',uid,note,at,base,disp.id)
     s.run("UPDATE dispute SET status='closed' WHERE id=?",disp.id)
     if(base)reverse(s,m,base,note,uid)
     settle(s,r,m,uid)
   }else s.run("UPDATE dispute SET status='decision',agent=?,judgment=?,base=?,decided=? WHERE id=?",uid,note,base,at,disp.id)
   for(const to of [r.owner,c.provider])s.notify(to,rid,'Gerekçeli inceleme sonucu hazır.');return
 }
 if(op==='appeal'){
   check(disp?.status==='decision','İtiraz edilebilir karar yok')
   s.add('appeal',{case_id:disp.id,uid,note:field(d.note,'İtiraz',5),at})
   s.run("UPDATE dispute SET status='appeal' WHERE id=?",disp.id);return
 }
 if(op==='agree'){
   check(disp?.status==='decision','Açık karar yok')
   s.run("INSERT OR IGNORE INTO metric VALUES(?,?,?,?,?)",'agree/'+disp.id+'/'+uid,uid,rid,'agreement',at)
   if(s.get("SELECT count(*) n FROM metric WHERE id LIKE ?",'agree/'+disp.id+'/%').n===2){
    if(disp.base)reverse(s,m,disp.base,disp.judgment,uid)
    s.run("UPDATE dispute SET status='closed' WHERE id=?",disp.id)
    settle(s,r,m,uid)
   }
   return
 }
 if(op==='refund'||op==='chargeback'){
   permit(u.role==='finance')
   const stage=s.get("SELECT * FROM milestone WHERE rid=? AND id=? AND status='accepted'",rid,amount(d.mid))
   check(stage,'Kabul edilmiş aşama gerekli.')
   if(op==='refund')reverse(s,stage,d.base,d.note,uid)
   else s.add('chargeback',{mid:stage.id,reason:field(d.note,'Ters ibraz',5),status:'investigate',at})
   return
 }
 if(op==='review'){
   check(r.status==='done'&&at<s.get('SELECT finished FROM project WHERE rid=?',rid).finished+r.p.reviewDays*day,'Değerlendirmeye kapalı')
   check(!s.get('SELECT 1 FROM review WHERE rid=? AND uid=?',rid,uid),'Zaten değerlendirdiniz')
   s.add('review',{rid,uid,quality:amount(d.quality,1,5),communication:amount(d.communication,1,5),scope:amount(d.scope,1,5),note:field(d.note,'Yorum',2,600),at})
   if(s.get('SELECT count(*) n FROM review WHERE rid=?',rid).n===2)s.run('UPDATE review SET published=? WHERE rid=?',at,rid)
   return
 }
 check(false,'Bilinmeyen işlem',404)
}
