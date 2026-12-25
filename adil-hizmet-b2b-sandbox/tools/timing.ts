import {readFileSync,writeFileSync} from 'node:fs'
const groups=new Map<string,number>()
for(const row of readFileSync('reports/eslesme.csv','utf8').trim().split('\n').slice(1)){
 const id=row.split(',')[0];groups.set(id,(groups.get(id)||0)+1)
}
const pools=Array.from({length:500},(_,i)=>groups.get('T'+(i+1))||0)
function rng(seed:number){return ()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}}
const reps=30
const base={slots:3,cap:5,expiry:12,window:72,pause:24,decision:48}
const scenarios=[
 ['D1',{}],['3 toplam',{cap:3}],['4 toplam',{cap:4}],['2 açık',{slots:2}],['8 saat davet',{expiry:8}],
 ['24 saat davet',{expiry:24}],['24 saat dağıtım',{window:24}],['48 saat dağıtım',{window:48}],
 ['12 saat sessizlik',{pause:12}],['48 saat sessizlik',{pause:48}],['24 saat ek karar',{decision:24}],
 ['72 saat ek karar',{decision:72}]] as const
const rounded=(n:number)=>Number(n.toFixed(2))
function run(tag:string,params:object){
 const p={...base,...params}
 let invites=0,bids=0,none=0,compare=0,three=0,stopped=0,seen=0,wasted=0,delayed=0
 const first:number[]=[],distribution:number[]=[]
 for(let rep=0;rep<reps;rep++){
  const rand=rng(731567+rep*5837)
  let compared=0
  for(const pool of pools){
   // Her kol aynı rastgele davranış ve aynı aday sayısıyla karşılaştırılır.
   const buyerDelay=rand()<.18?Infinity:1+rand()**2*135
   const choices=Array.from({length:5},()=>({mode:rand(),hours:.25+rand()**2*23.75}))
   const pending:{t:number,bid:boolean}[]=[]
   let t=0,sent=0,offers=0,firstAt=Infinity
   const topUp=()=>{
    while(sent<Math.min(p.cap,pool)&&pending.length+offers<p.slots&&t<p.window){
     const a=choices[sent++],duration=a.mode<.15?Infinity:a.hours
     pending.push({t:Math.min(p.window,t+Math.min(p.expiry,duration)),bid:a.mode>=.37&&duration<p.expiry&&t+duration<p.window})
    }
   }
   topUp()
   while(pending.length){
    pending.sort((a,b)=>a.t-b.t)
    const action=pending.shift()!;t=action.t
    if(t>=firstAt+p.pause&&buyerDelay>p.pause){stopped++;break}
    if(action.bid){offers++;if(!Number.isFinite(firstAt)){firstAt=t;first.push(t)}}
    topUp()
   }
   const considered=firstAt+buyerDelay<=p.window+p.decision
   invites+=sent;bids+=offers
   if(!offers)none++
   if(offers>=2){compare++;compared++}
   if(offers===3)three++
   if(considered)seen++;else wasted+=offers
   if(Number.isFinite(buyerDelay)&&offers>0&&!considered)delayed++
  }
  distribution.push(compared/5)
 }
 const n=500*reps,percent=(v:number)=>rounded(v*100/n)
 first.sort((a,b)=>a-b)
 return {tag,...p,invitations:rounded(invites/n),bids:rounded(bids/n),noOffer:percent(none),twoOrMore:percent(compare),three:percent(three),
  firstHours:rounded(first[Math.floor(first.length/2)]),responseInTime:percent(seen),late:percent(delayed),haltedPending:percent(stopped),
  silentBidsPer100:rounded(wasted*100/n),minutes:rounded(bids*12/n),runMin:Math.min(...distribution),runMax:Math.max(...distribution)}
}
const results=scenarios.map(([k,p])=>run(k,p))
writeFileSync('reports/zaman.json',JSON.stringify({reps,requests:500,results},null,2)+'\n')
for(const r of results)console.log(r.tag, r.invitations,r.bids,r.noOffer,r.twoOrMore,r.three,r.firstHours,r.responseInTime,r.silentBidsPer100,r.minutes,r.runMin,r.runMax)
