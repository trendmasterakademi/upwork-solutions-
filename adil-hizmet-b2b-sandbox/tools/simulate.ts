import {evaluate,selectPool,demo,portions} from '../src/rules.ts'
import {writeFileSync,mkdirSync} from 'node:fs'
const seed=23122026
function random(s:number){return ()=>{s=(Math.imul(1664525,s)+1013904223)>>>0;return s/4294967296}}
const round=(x:number)=>Math.round(x*100)/100
const pct=(a:number,b:number)=>b?round(100*a/b):null
function percentile(data:number[],fraction:number){
  if(!data.length)return null
  const order=[...data].sort((a,b)=>a-b)
  return round(order[Math.floor((order.length-1)*fraction)])
}
function experiment(name:string,p:any){
  const rng=random(seed), between=(lo:number,hi:number)=>lo+Math.floor(rng()*(hi-lo+1))
  const providers=Array.from({length:200},(_,i)=>{
    const completed=i%4===0?between(0,2):between(3,23)
    const min=between(2,20), max=min+between(8,35)
    return {id:'U'+(i+1),category:demo.categories[i%demo.categories.length],completed,remote:true,free:true,proof:rng()>0.04,
      active:0,capacity:between(1,2),lang:1,skill:0.55+rng()*.45,domain:rng(),calendar:1,min,max,
      ratings:Array.from({length:completed},()=>between(3,5)),events:[] as any[],first:null as number|null,
      firstInvite:null as number|null,O:0,E:0}
  })
  let pairs=0,eligible=0,invites=0,filled=0,short=0,declined=0,explore=0,topLoss=0
  const reasons:Record<string,number>={},weekly:any={},trace:any[]=[]
  for(let j=0;j<500;j++){
    const t=j*2, runRng=random(seed+13*j)
    const min=between(3,35),r={id:'T'+(j+1),category:demo.categories[between(0,demo.categories.length-1)],min,max:min+between(4,15),specialty:j%3!==0}
    const level=min<16?'S':'L'
    const scored=providers.map(u=>{
      const events=u.events.filter(e=>e.t>=t-p.history*24&&e.level===level)
      const x=evaluate(r,{...u,O:events.length,E:events.filter(e=>e.invited).length,calendar:between(0,4)/4,free:rng()>0.18,active:between(0,1)},p)
      if(r.category===u.category){
        pairs++; reasons[x.reason]=(reasons[x.reason]||0)+1
        if(x.reason==='Uygun'){eligible++; u.first??=t}
      }
      return x
    })
    const order=selectPool(scored,p), invited=new Set<string>()
    // Yalnızca karşılaştırma kolunda. Yerel ürünün dağıtımını değiştirmez.
    if(name==='Yeni önceliği'&&order.length){
      const top=Math.max(...order.map(x=>x.M))
      const pick=order.filter(x=>x.isNew&&x.M>=top-p.gap).sort((a,b)=>b.F-a.F||b.S-a.S||a.tie.localeCompare(b.tie))[0]
      if(pick){
        order.splice(order.indexOf(pick),1)
        order.sort((a,b)=>b.S-a.S||a.tie.localeCompare(b.tie))
        for(const x of order)x.lane='Genel sıra'
        order.unshift({...pick,lane:'Keşif'})
      }
    }
    let open=0
    for(const x of order){
      if(open>=p.slots||invited.size>=p.maxInvites)break
      invited.add(x.id)
      invites++; if(x.lane==='Keşif')explore++
      topLoss+=Math.max(...order.map(o=>o.M))-x.M
      if(runRng()<.22){declined++} else open++
    }
    if(open===p.slots)filled++
    if(!open)short++
    for(const x of order){
      const u=providers[Number(x.id.slice(1))-1],did=invited.has(x.id)
      if(did)u.firstInvite??=t
      u.events.push({t,level,invited:did})
      const key=[Math.floor(t/168)+1,r.category,x.isNew?'Yeni':'Deneyimli'].join(' / ')
      const w=weekly[key]??={O:0,E:0}
      w.O++; if(did)w.E++
      trace.push([r.id,t,level,u.id,x.O,x.E,round(x.M),round(x.Q),round(x.F),round(x.S),x.lane,+did].join(','))
    }
  }
  const rows=providers.map(u=>{
    const ev=u.events.length,iv=u.events.filter(e=>e.invited).length
    return {id:u.id,category:u.category,new:u.completed<p.newLimit,eligible:ev,invites:iv,
      accessPercent:pct(iv,ev),waitHours:u.firstInvite==null?null:u.firstInvite-(u.first||0)}
  })
  function stats(group:typeof rows){
    const active=group.filter(r=>r.eligible>0), e=active.reduce((a,b)=>a+b.invites,0),o=active.reduce((a,b)=>a+b.eligible,0)
    const waits=active.flatMap(r=>r.waitHours==null?[]:[r.waitHours]),shares=active.map(r=>r.accessPercent!)
    return {all:group.length,eligible:active.length,reached:waits.length,neverReached:active.length-waits.length,
      pairs:o,invites:e,access:pct(e,o),medianHours:percentile(waits,.5),p90Hours:percentile(waits,.9),
      minAccess:percentile(shares,0),medianAccess:percentile(shares,.5),maxAccess:percentile(shares,1),smallSample:active.filter(r=>r.eligible<10).length}
  }
  if(name==='D1'){
    writeFileSync('reports/eslesme.csv','request,hour,level,provider,O,E,M,Q,F,S,route,invited\n'+trace.join('\n')+'\n')
    writeFileSync('reports/uzmanlar.csv',Object.keys(rows[0]).join(',')+'\n'+rows.map(o=>Object.values(o).join(',')).join('\n')+'\n')
    writeFileSync('reports/haftalar.json',JSON.stringify(weekly,null,2)+'\n')
  }
  const concentration=rows.map(x=>x.invites).sort((a,b)=>b-a).slice(0,20).reduce((a,b)=>a+b,0)
  return {name,requests:500,pairs,eligible,invites,filled,short,declined,explore,top20Share:pct(concentration,invites),meanGap:round(topLoss/invites),
    lowFitAll:pct(reasons['Uyum eşiği'],pairs),lowFitPassed:pct(reasons['Uyum eşiği'],eligible+reasons['Uyum eşiği']),reasons,
    newcomers:stats(rows.filter(r=>r.new)),others:stats(rows.filter(r=>!r.new)),categories:Object.fromEntries(demo.categories.map((cat:string)=>[cat,stats(rows.filter(r=>r.category===cat))]))}
}
mkdirSync('reports',{recursive:true})
const base=demo.policy
const runs=[experiment('D1',base),experiment('Keşifsiz',{...base,discovery:false}),experiment('En çok 3 davet',{...base,maxInvites:3}),experiment('Yeni önceliği',base)]
const scenarios=[['Temel',100,100,70,60,20,10,12000],['Düşük hacim',25,100,70,60,20,10,12000],['Yüksek destek',100,100,160,60,20,10,12000],['İade ve ters ibraz baskısı',100,100,70,60,100,80,12000]] as const
const money=scenarios.flatMap(([label,n,pay,support,cac,refund,risk,fixed])=>[6,8,10].map(percent=>{
  const split=portions(500000,{...base,commission:percent*100})
  const unit=split.fee/100-pay-support-cac-refund-risk
  return {label,n,percent,pay,support,cac,refund,risk,fixed,unit,monthly:unit*n-fixed,breakEven:unit<=0?null:Math.ceil(fixed/unit),split}
}))
writeFileSync('reports/simulasyon.json',JSON.stringify({seed,runs,money},null,2)+'\n')
console.table(runs.map(({name,invites,eligible,filled,top20Share,meanGap,newcomers:n,others:e,lowFitPassed})=>({name,invites,eligible,filled,top20Share,meanGap,lowFitPassed,newAccess:n.access,oldAccess:e.access,newReached:n.reached,newWait:n.medianHours})))
console.table(money.map(({label,percent,unit,monthly,breakEven})=>({label,percent,unit,monthly,breakEven})))
