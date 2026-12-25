import {readFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
export const demo=JSON.parse(readFileSync(new URL('../fixtures/deney.json',import.meta.url),'utf8'))
export const hour=3600000,day=24*hour
export const digest=(s:string)=>createHash('sha256').update(s).digest('hex')
export class Problem extends Error{
  status:number
  constructor(message:string,status=409){super(message);this.status=status}
}
export function check(ok:any,message:string,status=409):asserts ok { if(!ok) throw new Problem(message,status) }
export function quality(ratings:number[],p=demo.policy){
  return 100*(p.prior+ratings.reduce((t,n)=>t+(n-1)/4,0))/(p.count+ratings.length)
}
export function rank(M:number,Q:number,O:number,E:number,p=demo.policy){
  const F=100*(1-(E+1)/(O+2)),[a,b,c]=p.scoreWeights
  return {M,Q,O,E,F,S:a*M+b*Q+c*F}
}
export function evaluate(r:any,x:any,p=demo.policy) {
  const w=p.weights
  const M=Number((x.skill*w[0]+(r.specialty?x.domain:1)*w[1]+x.calendar*w[2]+x.lang*w[3]).toFixed(5))
  const reason=x.blocked || r.owner===x.id?'Kısıt veya çıkar çatışması':
    x.category!==r.category || !x.skill?'Beceri':!x.proof?'Uzmanlık kanıtı':!x.remote?'Çalışma biçimi':
    !x.lang?'Dil':!x.free?'Müsait değil':x.active>=Math.min(p.capacity,x.capacity)?'Kapasite':
    r.license&&!x.license?'Belge':r.max==null?'Keşif gerekli':
    x.min>r.max||x.max<r.min?'Bütçe':M<p.minM?'Uyum eşiği':'Uygun'
  return {id:x.id,reason,...rank(M,quality(x.ratings,p),x.O,x.E,p),isNew:x.completed<p.newLimit,tie:digest(r.id+'|'+x.id)}
}
export function selectPool(scored:any[],p=demo.policy){
  const pool=scored.filter(x=>x.reason==='Uygun')
  if(!pool.length)return []
  const sorted=pool.map(x=>x.F).sort((a,b)=>a-b),n=sorted.length
  const median=(sorted[Math.floor((n-1)/2)]+sorted[Math.floor(n/2)])/2
  const top=Math.max(...pool.map(x=>x.M))
  const general=(a:any,b:any)=>b.S-a.S||a.tie.localeCompare(b.tie)
  const choice= p.discovery && pool.filter(x=>(x.isNew||x.F>median)&&x.M>=top-p.gap)
    .sort((a,b)=>b.F-a.F||general(a,b))[0]
  const rest=pool.filter(x=>x!==choice).sort(general).map(x=>({...x,lane:'Genel sıra'}))
  return choice ? [{...choice,lane:'Keşif'},...rest] : rest
}
// Dağılımı kalan matrah üzerinden hesaplamak çoklu iadelerdeki kuruş farkını önler.
export function portions(base:number,p=demo.policy) {
  check(Number.isSafeInteger(base)&&base>=0&&base<=10000000000,'Geçersiz kuruş tutarı',422)
  const rate=(n:number,bps:number)=>Math.floor((n*bps+5000)/10000)
  const vat=rate(base,p.vat),gross=base+vat,fee=rate(base,p.commission),feeVat=rate(fee,p.feeVat),tax=rate(base,p.withholding)
  const net=gross-fee-feeVat-tax
  check(net>=0,'Kesinti tutarı yüksek',422)
  return {base,vat,gross,fee,feeVat,tax,net}
}
