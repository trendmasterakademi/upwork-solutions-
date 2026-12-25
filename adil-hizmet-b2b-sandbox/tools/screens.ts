import {readFileSync} from 'node:fs'
import vm from 'node:vm'
import {Store} from '../src/db.ts'
import {example,execute,state} from '../src/service.ts'
import {day} from '../src/rules.ts'
// Salt şablon testi. Ağ, gerçek DOM, tıklama ve CSS ölçümü içermez.
export function screens(){
 const src=readFileSync(new URL('../public/app.js',import.meta.url),'utf8')
 const templates=src.slice(0,src.indexOf('const dialog='))
 const s=new Store(':memory:',()=>Date.UTC(2026,11,23,10))
 example(s)
 const shots:Record<string,string>={}
 let counter=0
 function render(title:string,uid:string,rid=0,page='home'){
  const data={...state(s,uid),actors:s.all('SELECT id,name,role FROM user ORDER BY rowid')}
  shots[title]=vm.runInNewContext(templates+`\nS=data;rid=item;page=tab;work=job()?.form||{};header()+'<main class="wrap">'+(tab==='detail'?detail():tab==='account'?accountView():tab==='edit2'?editor(2):overview())+'</main>'`,{data,item:rid,tab:page},{timeout:3000})
 }
 function run(uid:string,op:string,d:any){execute(s,uid,'render-'+(++counter),op,{rid:1,...d})}
 const i=s.get('SELECT * FROM invitation WHERE id=3')
 render('Müşteri','m1');render('Araştırma','m1',2,'edit2');render('Teklifler','m1',1,'detail')
 render('Uzman',i.uid);render('Profil',i.uid,0,'account')
 run('m1','select',{inv:3,v:1,terms:'Form ve panel çalışır durumda',code:'Tam teslim',repo:'Özel',setup:'Rehber',external:'Ayrı',oss:'Liste',care:'Ayrı'})
 render('Sözleşme','m1',1,'detail')
 for(const who of ['m1',i.uid])run(who,'sign',{v:1,accept:true})
 render('Ödeme','m1',1,'detail')
 run('m1','pay',{mid:1,scenario:'success'});render('Teslim',i.uid,1,'detail')
 run(i.uid,'deliver',{mid:1,note:'Site ve kılavuz iletildi.'})
 run('m1','dispute',{note:'İletişim formu eksik.'});render('İtiraz','m1',1,'detail');render('İnceleme','o1')
 run('o1','judge',{base:0,note:'Form bağlantısı doğrulandı.'})
 run('m1','agree',{});run(i.uid,'agree',{})
 render('Hak ediş',i.uid,1,'detail');render('Finans','f1');render('Yönetim','a1')
 s.db.close()
 return shots
}
