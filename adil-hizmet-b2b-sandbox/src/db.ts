import {DatabaseSync} from 'node:sqlite'
import {readFileSync} from 'node:fs'
import {check,demo,digest,hour} from './rules.ts'
export const names=['Deniz Acar','Ece Soylu','Ozan Kaya','Ada Akın','Mert Uçar','Bora Taş','Ekin Güneş','Pelin Gün','Can Uzun','Ezgi Uslu','Onur Turan','İpek Aksu','Derya Ay','Ali Yurt','Sena Erol','Barış Efe','Ayla Kılıç','Burak Şen','Eren Can','Banu Polat','Lale İlhan','Umut Gök','Selin Koç','Tolga Yalın','Özge Çelik','Suat Alp','Zeynep Dinç','Kerem Işık','Melis Er','Doruk Han']
export class Store{
 db:DatabaseSync
 clock:()=>number
 constructor(path=':memory:',clock=Date.now){
  this.clock=clock
  this.db=new DatabaseSync(path)
  this.db.exec('PRAGMA busy_timeout=5000;PRAGMA journal_mode=WAL;PRAGMA foreign_keys=ON;')
  this.db.exec(readFileSync(new URL('001.sql',import.meta.url),'utf8'))
  this.transaction(()=>{if(!this.get('SELECT id FROM user LIMIT 1'))this.seed()})
 }
 get(sql:string,...args:any[]):any{return this.db.prepare(sql).get(...args)}
 all(sql:string,...args:any[]):any[]{return this.db.prepare(sql).all(...args)}
 run(sql:string,...args:any[]){return Number(this.db.prepare(sql).run(...args).lastInsertRowid)}
 add(tab:string,values:any){
  const keys=Object.keys(values)
  return this.run(`INSERT INTO ${tab} (${keys.join(',')}) VALUES (${keys.map(()=>'?')})`,...Object.values(values))
 }
 transaction(fn:()=>any){
  this.db.exec('BEGIN IMMEDIATE')
  try {const out=fn();this.db.exec('COMMIT');return out}
  catch(e){this.db.exec('ROLLBACK');throw e}
 }
 seed(){
   const at=this.clock()
   this.add('organization',{id:'org',title:'Mavi Atölye Ltd. • Test',billing:'Kurgusal işletme'})
   for(const id of ['buyer','expert','ops','finance','admin'])this.add('role',{id})
   for(const [id,name,role] of [['m1','Nil Yılmaz','buyer'],['m2','Emre Ekin','buyer'],['o1','Aslı • İnceleme','ops'],['o2','Kaan • İtiraz','ops'],['f1','Işıl • Finans','finance'],['a1','Arda • Yönetim','admin']])
     this.add('user',{id,name,role})
   this.add('membership',{org:'org',uid:'m1',approve:1,spend:1})
   this.add('organization',{id:'org2',title:'Kuzey Tasarım AŞ • Test',billing:'Kurgusal işletme'})
   this.add('membership',{org:'org2',uid:'m2',approve:1,spend:1})
   this.add('policy_version',{id:demo.version,body:JSON.stringify(demo.policy),at,actor:'a1'})
   demo.categories.forEach((category:string,k:number)=>{
     for(let i=0;i<6;i++){
       const index=k*6+i,uid='u'+(index+1)
       this.add('user',{id:uid,name:names[index]||'Uzman '+index,role:'expert'})
       this.add('provider_profile',{uid,category,lo:50000,hi:9900000000,remote:1,language:1,capacity:demo.policy.capacity,available:1,completed:[12,0,7,2,4,17][i],domain:.9,calendar:1})
       this.add('skill',{uid,category,level:[1,.97,.92,.9,.86,.8][i]})
       const examples=[
         ['Ürün kataloğu','Rezervasyon sayfası','Çok dilli arayüz','Stok takibi','Randevu ekranı','Üye portalı'],
         ['Ürün varyantları','B2B bayi mağazası','Kargo modülü','Ödeme sayfası','Tekrar sipariş','Stok bağlantısı'],
         ['CRM paneli','Depo otomasyonu','Raporlama API','ERP bağlantısı','Veri aktarımı','İzin yönetimi'],
         ['iOS saha ekibi','Android sipariş','Mobil rezervasyon','Bildirim modülü','Çevrimdışı stok','Mobil kontrol paneli'],
         ['Kullanıcı araştırması','Tasarım sistemi','Erişilebilir form','Figma prototipi','Mobil akış','Kullanılabilirlik testi']]
       this.add('portfolio_evidence',{uid,title:examples[k][i],status:'Örnek kanıt doğrulandı'})
       for(const kind of ['Kimlik','Uzmanlık','Ödeme'])this.add('verification',{uid,kind,status:'Test onayı',at})
     }
   })
 }
 user(uid:string){
  const u=this.get('SELECT * FROM user WHERE id=?',uid)
  check(u,'Oturum geçersiz',401);return u
 }
 organization(uid:string){
   const m=this.get('SELECT o.title,m.approve,m.spend FROM membership m JOIN organization o ON m.org=o.id WHERE m.uid=?',uid)
   permit(m&&m.approve===1&&m.spend===1)
   return m.title
 }
 policy(id?:string){
  const c=id?this.get('SELECT * FROM policy_version WHERE id=?',id):this.get('SELECT * FROM policy_version ORDER BY rowid DESC LIMIT 1')
  return {id:c.id,...JSON.parse(c.body)}
 }
 log(uid:string,kind:string,rid:number|null,detail=''){
   this.add('audit_event',{uid,kind,rid,detail,at:this.clock()})
 }
 notify(uid:string,rid:number,note:string){
   this.add('notification',{uid,rid,note,at:this.clock()})
 }
 metric(uid:string,rid:number,kind:string,part=''){
  this.run('INSERT OR IGNORE INTO metric VALUES(?,?,?,?,?)',[rid,kind,part].join('/'),uid,rid,kind,this.clock())
 }
 job(rid:number,kind:string,due:number){
   this.run('INSERT OR IGNORE INTO outbox(id,rid,kind,due) VALUES(?,?,?,?)',digest([rid,kind,due].join('/')),rid,kind,due)
 }
 req(rid:number){
   const r=this.get('SELECT * FROM request WHERE id=?',rid)
   check(r,'Talep bulunamadı',404)
   return {...r,form:JSON.parse(r.body),p:this.policy(r.policy)}
 }
}
export function field(value:unknown,label:string,min=1,max=1200){
 check(typeof value==='string'&&value.trim().length>=min&&value.trim().length<=max,label+' alanını kontrol edin.',422)
 return value.trim()
}
export function amount(x:any,min=1,max=10000000000){
 check(Number.isSafeInteger(x)&&x>=min&&x<=max,'Tutar veya sayı geçersiz',422)
 return Number(x)
}
export function permit(test:unknown){ check(test,'Bu kayıt için yetkiniz yok.',403)}
export function actor(s:Store,r:any,u:any){
 const c=s.get('SELECT * FROM contract WHERE rid=?',r.id)
 permit(u.id===r.owner||u.id===c?.provider)
 return c
}
