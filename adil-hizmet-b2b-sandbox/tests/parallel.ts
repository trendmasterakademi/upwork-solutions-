import {workerData,parentPort} from 'node:worker_threads'
import {Store} from '../src/db.ts'
import {execute} from '../src/service.ts'
import {reserve} from '../src/matching.ts'
const {path,job,gate}=workerData
const sync=new Int32Array(gate)
const s=new Store(path)
parentPort!.postMessage('ready')
Atomics.wait(sync,0,0,15000)
try{
 if(job.type==='reserve')s.transaction(()=>reserve(s,s.req(1),job.uid,'auto'))
 else execute(s,job.uid,job.key,job.type,job.data)
 parentPort!.postMessage({status:200})
}catch(e:any){parentPort!.postMessage({status:e.status||500,error:e.message})}
finally{s.db.close()}
