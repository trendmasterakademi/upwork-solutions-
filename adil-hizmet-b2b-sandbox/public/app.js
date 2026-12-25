'use strict'
const $=q=>document.querySelector(q),esc=v=>String(v??'').replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]))
let S,page='home',rid=0,sort='first',filter='all',busy=false,timer,work={},roleDraft
const roles={buyer:'Kurumsal müşteri',expert:'Uzman',ops:'Operasyon',finance:'Finans',admin:'Yönetici'}
const statuses={draft:'Taslak',research:'Araştırma',open:'Davetler açık',compare:'Teklifler hazır',sign:'İmza bekliyor',fund:'Ödeme bekliyor',working:'Devam ediyor',review:'Teslim incelemesi',hold:'İtirazda',done:'Tamamlandı',cancelled:'İptal edildi',expired:'Süre doldu',waiting:'Sırada',ready:'Ödemeye hazır',accepted:'Kabul edildi',refunded:'İade edildi',invited:'Yeni davet',offered:'Teklif verildi',selected:'Seçildiniz',closed:'Kapandı',withdraw:'Geri çekildi',decline:'Reddedildi',close:'Seçilmedi',failed:'Başarısız',unknown:'Belirsiz',paid:'Ödendi',partial:'Kısmi iade',pending:'Doğrulama bekleniyor',requested:'Fiyat bekleniyor',priced:'Onay bekleniyor',approved:'Onaylandı',suspended:'Askıda',rejected:'Reddedildi',appeal:'İkinci inceleme',decision:'Karar verildi'}
const ic=n=>n?`<svg class="ico" aria-hidden="true"><use href="/icons.svg#${n}"/></svg>`:''
const money=n=>n==null?'Belirsiz':(n/100).toLocaleString('tr-TR',{minimumFractionDigits:n%100?2:0,maximumFractionDigits:2})+' TL'
const dt=t=>t?new Date(t).toLocaleString('tr-TR',{timeZone:'Europe/Istanbul',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}):'—'
const date=t=>t?new Date(t).toLocaleDateString('tr-TR',{day:'numeric',month:'long',year:'numeric'}):'Açık'
const btn=(op,txt,icon='',cls='',id='')=>`<button type="button" class="btn ${cls}" data-act="${op}" data-id="${esc(id)}">${ic(icon)}${esc(txt)}</button>`
const submit=(txt,i='ArrowRight',cls='')=>`<button type="submit" class="btn ${cls}">${esc(txt)}${ic(i)}</button>`
const dot=(op,icon,title,cls='')=>`<button type="button" class="icon ${cls}" data-act="${op}" aria-label="${esc(title)}">${ic(icon)}</button>`
const avatar=(name,n=0)=>`<span class="avatar c${n%5}" aria-hidden="true">${esc(name.split(' ').filter(x=>x!=='•').slice(0,2).map(x=>x[0]).join(''))}</span>`
const badge=(t,c='')=>`<span class="pill ${c}">${esc(t)}</span>`
const status=x=>badge(statuses[x]||x,['compare','working','done','accepted','invited','paid','approved'].includes(x)?'green':['open','offered','selected','review'].includes(x)?'purple':['sign','fund','decision','ready','priced'].includes(x)?'yellow':['hold','appeal','failed'].includes(x)?'red':'')
const hint=(txt,c='',icon='Info')=>`<div class="hint ${c}">${ic(icon)}<span>${esc(txt)}</span></div>`
const inp=(name,title,value='',type='text',extra='required')=>`<label>${esc(title)}<input name="${name}" type="${type}" value="${esc(value)}" ${extra}></label>`
const notes=(n,t,v='',extra='required')=>`<label>${esc(t)}<textarea name="${n}" ${extra}>${esc(v)}</textarea></label>`
const num=(n,t,v,min=1,max=100000000)=>inp(n,t,v,'number',`required min="${min}" max="${max}" step="1"`)
const tl=(n,t,v='',required=true)=>inp(n,t+' (TL)',v===''||v==null?'':v/100,'number',`${required?'required':''} min="0" max="100000000" step="0.01"`)
const opts=(n,t,items,val='')=>`<label>${esc(t)}<select name="${n}">${items.map(item=>{const [k,v]=Array.isArray(item)?item:[item,item];return `<option value="${esc(k)}" ${String(k)===String(val)?'selected':''}>${esc(v)}</option>`}).join('')}</select></label>`
const box=(n,t,must=true)=>`<label class="check"><input type="checkbox" name="${n}" ${must?'required':''}><span>${esc(t)}</span></label>`
const meta=entries=>`<div class="meta">${entries.map(([k,v])=>`<div><small>${esc(k)}</small><b>${esc(v)}</b></div>`).join('')}</div>`
const table=(head,rows)=>rows.length?`<div class="scroll" tabindex="0"><table><thead><tr>${head.map(t=>`<th>${esc(t)}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${r.map(v=>`<td>${esc(v)}</td>`).join('')} </tr>`).join('')}</tbody></table></div>`:empty('Henüz kayıt yok.')
const empty=text=>`<div class="panel empty stack">${ic('Inbox')}<p>${esc(text)}</p></div>`
const section=(title,body,cls='')=>`<section class="panel stack ${cls}"><h3>${esc(title)}</h3>${body}</section>`
const form=(op,html)=>`<form class="stack" data-form="${op}">${html}</form>`
const summary=(title,html)=>`<details><summary>${esc(title)}</summary>${html}</details>`
const actorName=id=>S.actors.find(a=>a.id===id)?.name||id
const account=()=>roles[S.u.role],buyer=()=>S.u.role==='buyer',expert=()=>S.u.role==='expert',job=()=>S.jobs?.find(j=>j.id===rid)
const range=x=>x.min&&x.max?money(x.min)+' – '+money(x.max):'Bütçe belirlenmedi'
const active=j=>j.stages?.find(x=>['ready','working','review','hold'].includes(x.status))
const until=t=>{const mins=Math.ceil((t-S.now)/60000);return mins<=0?'Süre doldu':Math.floor(mins/60)+' sa. '+mins%60+' dk.'}
const compareFees=(n,p)=>summary('Üç komisyon senaryosunu karşılaştır',table(['Oran','Komisyon','Uzmana aktarım'],[600,800,1000].map(commission=>{const x=preview(n,{...p,commission});return ['%'+commission/100,money(x.fee),money(x.net)]}))+'<small>Bu oranlar yalnızca hesap örneği. Ticari tarife belirlenmedi.</small>')
const expenses=(x,customer=false)=>`<div class="stack tight">${[['Hizmet (KDV hariç)',x.base],['Hizmet KDV’si',x.vat],['Müşteri toplamı',x.gross],['Komisyon',x.fee],['Komisyon KDV’si',x.feeVat],['Varsayılan tevkifat',x.tax],['Uzmana aktarım',x.net]].map(([t,a])=>`<div class="spread"><span>${t}</span><b class="money">${money(a)}</b></div>`).join('')}<small>Örnek vergi ve kesintiler. Ödeme gideri platformda. Aktarım tutarı vergi sonrası kazancı göstermez.</small></div>`
const preview=(n,p)=>{const rate=(a,r)=>Math.floor((a*r+5000)/10000),fee=rate(n,p.commission),vat=rate(n,p.vat),feeVat=rate(fee,p.feeVat),tax=rate(n,p.withholding);return{base:n,fee,feeVat,tax,vat,gross:n+vat,net:n+vat-fee-feeVat-tax}}
const fileInput=()=>inp('file','Kanıt dosyası (isteğe bağlı)','','file','accept=".txt,.csv,.md"')+'<small>En fazla 100 KB, düz metin. Gerçek kişisel veri eklemeyin.</small>'
const files=list=>list.map(x=>btn('file',x.name+' · '+x.hash.slice(0,8),'Download','link',x.id)).join('')
const path=(label='Genel bakış',act='home')=>`<button type="button" data-act="${act}" class="trail">${ic('ArrowLeft')}${label}</button>`
const groupTitle=(t,n,action='')=>`<div class="sectionTitle spread"><div class="row"><h2>${t}</h2>${n!=null?`<span class="count">${n}</span>`:''}</div>${action}</div>`
function artwork(){
 const face=(x,y,bg,hair,skin,shirt,h)=>`<g transform="translate(${x} ${y})"><circle r="37" fill="#3922a8" opacity=".25" cy="6"/><circle r="36" fill="${bg}" stroke="white" stroke-width="4"/><g clip-path="url(#head)"><path d="M-13 4Q-22 -26 0 -24Q23 -24 16 5L20 ${h}H-20Z" fill="${hair}"/><path d="M-30 39Q-30 14 0 13Q30 14 30 39Z" fill="${shirt}"/><rect x="-6" y="4" width="12" height="16" rx="5" fill="${skin}"/><path d="M-13 -6L-11 -13Q-1 -10 6 -17L13 -5V1Q10 13 0 13Q-11 12 -13 0Z" fill="${skin}"/><path d="M-6 -4v2m12 -2v2" stroke="#261f3c" stroke-width="2.6" stroke-linecap="round"/><path d="M-3 5q3 3 6 0" stroke="#a04549" fill="none" stroke-width="1.5" stroke-linecap="round"/></g></g>`
 return `<svg class="heroArt" viewBox="0 0 500 350" aria-hidden="true">
 <defs><clipPath id="head"><circle r="34"/></clipPath><linearGradient id="doc" x2="1" y2="1"><stop stop-color="white"/><stop offset="1" stop-color="#e6e5ff"/></linearGradient><linearGradient id="green" x2="0" y2="1"><stop stop-color="#adffdf"/><stop offset="1" stop-color="#57d9b0"/></linearGradient></defs>
 <g fill="none" stroke="#c2bfff" stroke-opacity=".27"><circle cx="237" cy="177" r="144"/><circle cx="237" cy="177" r="197"/><circle cx="237" cy="177" r="244"/></g>
 <path d="M104 76Q224 18 388 84T358 274Q214 331 78 248T104 76Z" stroke="#d6d4ff" stroke-dasharray="5 7" stroke-width="2" fill="none" opacity=".7"/>
 <g transform="translate(132 72) rotate(-11 96 100)"><rect x="0" y="17" width="192" height="220" rx="23" fill="#34239b" opacity=".34"/><rect width="192" height="219" rx="22" fill="#a09bff" stroke="#c5beff" stroke-width="2"/></g>
 <g transform="translate(145 61) rotate(7 95 110)"><rect x="0" y="12" rx="22" width="192" height="224" fill="#31249c" opacity=".3"/><rect y="4" rx="22" width="192" height="224" fill="#c7c2ff"/><rect rx="22" width="192" height="224" fill="url(#doc)" stroke="#fff" stroke-width="2"/>
 <rect x="21" y="24" width="53" height="53" rx="15" fill="#6356ed"/><path d="M42 44l-7 7 7 7m12 -14 7 7 -7 7m-4 -18 -5 22" stroke="white" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
 <path d="M92 41h74M92 56h48M24 100h142M24 115h109" stroke="#cbc9f5" stroke-width="8" stroke-linecap="round"/><path d="M24 100h87" stroke="#8985de" stroke-width="8" stroke-linecap="round"/>
 <rect x="20" y="137" width="151" height="65" rx="12" fill="white"/><path d="M37 157h35m-35 13h67m-67 13h52" stroke="#b6b1ed" stroke-width="6" stroke-linecap="round"/>
 <circle cx="169" cy="193" r="37" fill="#3730a9" opacity=".2"/><circle cx="169" cy="188" r="36" fill="url(#green)" stroke="white" stroke-width="5"/><path d="m155 188 10 10 19 -22" fill="none" stroke="#115949" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round"/></g>
 ${face(95,73,'#ffe29f','#463053','#ecab74','#ff8b62',20)}
 ${face(400,100,'#c6f5e5','#2a2243','#bf794d','#178b85',0)}
 ${face(73,244,'#edceff','#863e2b','#ffbd9e','#9055e5',23)}
 <path d="M366 174l4 14 14 4 -14 4 -4 14 -4 -14 -14 -4 14 -4zM115 161l3 9 9 3 -9 3 -3 9 -3 -9 -9 -3 9 -3z" fill="#acfae0"/><path d="m305 18 3 10 10 3 -10 3 -3 10 -3 -10 -10 -3 10 -3z" fill="#ffe5a1"/></svg>`
}
function header(){
 const links=buyer()||expert()?[['home','Genel bakış'],['jobs',buyer()?'Taleplerim':'Davetlerim'],['projects','Projelerim'],['account',expert()?'Profilim':'Hesabım']]:[['home','Genel bakış'],['account','Hesabım']]
 return `<header><div class="wrap nav"><button data-act="home" class="logo"><img src="/mark.svg" alt=""><span>Adil<span>Hizmet</span></span></button><nav aria-label="Ana menü">${links.map(([k,v])=>`<button data-act="${k}" class="${page===k?'current':''}">${v}</button>`).join('')}</nav>
 <div class="row tools"><span class="tag">${ic('Monitor')} Yerel deneme</span>${dot('alerts','Bell','Bildirimler',S.alerts.length?'dot':'')}
 <button data-act="switch" class="user" aria-label="Deneme hesabını değiştir">${avatar(S.u.name,0)}<span class="who">${esc(S.u.name)}<small>${account()}</small></span>${ic('ChevronDown')}</button></div></div></header>`
}
function tile(j){const i=S.categories.indexOf(j.form.category);return `<span class="tile c${[0,2,3,1,4][i]||0}">${ic(['PanelsTopLeft','ShoppingBag','CodeXml','Smartphone','PenTool'][i]||'Briefcase')}</span>`}
function card(j){
 const items=j.invites.filter(i=>i.status==='offered'),draft=['draft','research'].includes(j.status)
 const state=expert()&&!j.contract?j.invites[0].status:j.status
 return `<article class="panel stack job"><div class="jobline">${tile(j)}<div class="grow"><h3>${esc(j.form.title)}</h3>
 <small>${esc(j.form.category)} &nbsp;·&nbsp; ${esc(range(j.form))} &nbsp;·&nbsp; #${j.id}</small></div>${j.paused?badge('Duraklatıldı','yellow'):status(state)}</div><hr>
 <div class="spread"><div class="row small">${buyer()&&items.length?`<span class="faces">${items.map((x,n)=>avatar(x.name,n+1)).join('')}</span><b class="ink">${items.length} teklif</b>`:draft?ic('LockKeyhole')+' Yalnızca siz görebilirsiniz':expert()&&state==='invited'?ic('Clock')+' Kalan süre '+until(j.invites[0].expires):ic('CalendarDays')+' Hedef '+date(j.form.target)}</div>
 ${btn('detail',draft?'Talebi düzenle':buyer()&&items.length?'Teklifleri karşılaştır':'Ayrıntıları gör','ArrowUpRight','sm '+(items.length?'flat':'light'),j.id)}</div></article>`
}
function guide(){
 const steps=buyer()?[['FileSearch','Önce araştırın','İhtiyacınızı kaydedin. Onay verene kadar kimseye davet gitmez.'],['Users','Teklifleri karşılaştırın','Teslim kapsamını, toplam fiyatı ve süreyi birlikte inceleyin.'],['ShieldCheck','Aşama aşama ilerleyin','Sözleşmeyi onaylayın. Her teslimi ayrı inceleyin.']]:[['BadgeCheck','Uzmanlığınızı gösterin','Deneme profili ve portföyünüzü düzenleyin.'],['Inbox','Davetleri inceleyin','Teklif vermek ücretsiz. Daveti reddetmek itibarınızı etkilemez.'],['HandCoins','Hak edişinizi takip edin','Her teslimin ardından mali dökümü görüntüleyin.']]
 return `<aside class="panel stack loose"><h3>${buyer()?'Nasıl çalışır?':'Uzman rehberi'}</h3>${steps.map(([i,t,x],n)=>`<div class="flow"><span class="tile c${[0,3,1][n]}">${ic(i)}</span><div><b>${t}</b><p>${x}</p></div></div>`).join('')}<hr>${btn('switch','Deneme rolünü değiştir','ArrowLeftRight','link')}</aside>`
}
function overview(){
 if(!buyer()&&!expert())return adminView()
 const home=page==='home',projects=page==='projects'
 const all=S.jobs.filter(x=>projects?!!x.contract:home||!x.contract)
 const list=all.filter(j=>filter==='all'||filter==='draft'&&['research','draft'].includes(j.status)||filter==='open'&&['open','compare'].includes(j.status))
 const heading=projects?'Projelerim':buyer()?'Taleplerim':'Davetlerim'
 const action=buyer()&&!projects?(home?btn('new','Yeni talep','Plus','link'):btn('new','Yeni talep','Plus')):expert()?btn('account','Profilim','UserRound','link'):''
 const v=`<section class="hero"><div class="copy"><h1>Projeniz için doğru<br><span>uzmanı bulun.</span></h1><p>İşletmenizin dijital projesi için Türkiye genelindeki uzmanlardan teklif alın. Kapsamı ve fiyatı karşılaştırın.</p><div class="row">${btn('new','Hizmet almak istiyorum','ArrowRight')}${btn('provider','Hizmet veriyorum','','ghost')}</div></div>${artwork()}</section>`
 const pr=expert()?`<section class="panel stack"><div class="spread"><div class="row">${avatar(S.u.name,1)}<h2>${esc(S.u.name)}</h2>${badge(S.profile.available?'Müsait':'Davetler kapalı',S.profile.available?'green':'yellow')}</div>${btn('availability',S.profile.available?'Şu an uygun değilim':'Davetleri aç',S.profile.available?'Pause':'Play','light')}</div>${meta([['Uzmanlık',S.profile.category],['Aktif proje',S.profile.active+' / '+S.profile.capacity],['Teklif bedeli','0 TL'],['Davet sayısı',S.jobs.length]])}</section>`:''
 return (home&&buyer()?v:'')+`<div class="split"><div class="stack">${home?pr:''}${groupTitle(heading,list.length,action)}
 ${!home&&!projects&&buyer()?`<div class="row">${[['all','Tümü'],['draft','Taslak ve araştırma'],['open','Teklif süreci']].map(([k,t])=>btn('filter',t,'','sm '+(filter===k?'flat':'light'),k)).join('')}</div>`:''}
 ${list.length?list.map(card).join(''):empty('Bu bölümde henüz kayıt yok.')}</div>${guide()}</div>`
}
function editor(step=1){
 const w=work,j=job(),m=step===1,scope=step===2
 const spec=[['Ekranlar ve kullanıcılar','Entegrasyonlar','İçerikleri kim hazırlayacak?','Teslim türü'],['Ürün sayısı ve varyantlar','Ödeme, kargo ve ERP','Ürün verileri hazır mı?','Mağaza ve kurulum teslimi'],['Modüller ve yetkiler','API ve veri aktarımı','Veri hazırlığı','Kod ve teknik belge'],['Ekranlar ve hedef cihazlar','iOS, Android ve API','Tasarım ve mağaza içeriği','Derleme ve kaynak kod teslimi'],['Akışlar ve ekran sayısı','Prototip ve araçlar','Marka dosyaları','Düzenlenebilir tasarım ve lisans']][S.categories.indexOf(w.category)]||[]
 const inputs=m?hint(S.org+' · Yalnızca işletmeler için uzaktan hizmet','green','Building2')+opts('category','Hizmet kategorisi',S.categories,w.category)+inp('title','Projenizin adı',w.title,'text','required minlength="3" maxlength="100" placeholder="Örn. Atölyem için web sitesi"')+notes('scope','Hangi işlevlere ihtiyacınız var?',w.scope,'maxlength="1800" placeholder="Müşterilerim ürünleri inceleyip fiyat teklifi isteyebilsin."')+hint('Araştırma size özeldir. Davetler yalnızca son adımı onayladığınızda gönderilir.','green','LockKeyhole')
 :scope?`<div class="grid">${inp('pages',spec[0],w.pages)}${inp('integration',spec[1],w.integration)}${inp('content',spec[2],w.content)}${inp('delivery',spec[3],w.delivery)}${tl('min','Alt bütçe, KDV hariç',w.min)}${tl('max','Üst bütçe, KDV hariç',w.max)}${inp('target','Hedef tarih',w.target,'date')}${opts('level','İş düzeyi',[['S','Standart'],['L','Kapsamlı']],w.level)}</div>${hint('Bilinmeyen kapsam alanlarına “Belirsiz” yazabilirsiniz. Bütçeniz netleşmediyse taslağı kaydedin veya ayrı bir ücretli keşif talebi açın.')}`:
 summary('Talep ayrıntıları',scopeInfo(w))+meta([['Bütçe',range(w)],['Hedef',date(w.target)]])+opts('direct','Davet yöntemi',[['','Uygun uzmanlar arasından eşleştir'],...experts(w.category)])+
 box('confirm','Örnek iletişim bilgilerimi, kapsamı, bütçeyi ve hedef tarihi doğruluyorum.')+box('authority','İşletme adına karar verme yetkim var. Talebimi paylaşmak istiyorum.')+hint('En fazla '+S.policy.slots+' açık yer ve '+S.policy.maxInvites+' farklı uzman. Talep açmak ücretsizdir. Gerçek bildirim gönderilmez.')
 return `<div class="stack loose">${path()}<div class="split">${section(['İhtiyacınızı anlatın','Kapsam ve bütçe','Talebi doğrulayın'][step-1],`<div class="progress">${[1,2,3].map(i=>`<span class="${step>=i?'done':''}"></span>`).join('')}</div><small>Adım ${step} / 3</small>`+form('step'+step,inputs+`<div class="spread">${m?btn('draft','Taslak kaydet','FileText','light'):btn('prev','Geri','ArrowLeft','light')}${submit(step===3?'Talebi yayınla':m?'Araştırmayı kaydet':'Kontrol et')}</div>`))}
 <aside class="stack">${section('Örnek fiyat aralığı',`<b class="number">5.000 – 15.000 TL</b><p>Örnek bir tanıtım sitesi için KDV hariç varsayım. Gerçek piyasa fiyatları henüz ölçülmedi.</p><hr><b>Örnek kapsam</b><p>5 sayfa, mobil uyum, iletişim formu ve temel kurulum. Barındırma ayrıca değerlendirilir.</p>${m?btn('example','Örnek bilgileri doldur','FileText','flat'):''}`)}
 ${m?'':btn('discovery','Ücretli keşif taslağı oluştur','Search','light')}</aside></div></div>`
}
function scopeInfo(f){return `<div class="stack"><p>${esc(f.scope)}</p>${meta([['Ekranlar',f.pages||'Belirsiz'],['Bağlantılar',f.integration||'Belirsiz'],['İçerikler',f.content||'Belirsiz'],['Teslim',f.delivery||'Belirsiz']])}</div>`}
function experts(cat){return (S.experts||[]).filter(x=>x.category===cat).map(x=>[x.uid,'Doğrudan • '+x.name])}
function offerCard(i,n,j){
 const o=i.offer
 return `<div class="panel stack offer"><div class="row">${avatar(i.name,n+1)}<div class="grow"><h3>${esc(i.name)}</h3><small>${i.experience} örnek iş · ${i.ratings.length?'★ '+(i.ratings.reduce((x,y)=>x+y)/i.ratings.length).toFixed(1)+' / 5':'Henüz değerlendirme yok'}</small></div></div>
 <div><small>KDV dahil toplam</small><div class="number">${money(i.split.gross)}</div></div>
 <div class="row">${badge(o.days+' gün','purple')}${badge(o.revisions+' revizyon')}</div>
 <p class="scope">${esc(o.scope)}</p><hr><div class="stack tight"><small>Aşama planı</small><b>${esc(o.phase)} · ${money(o.initial)}</b>${o.initial<o.price?'Son teslim · '+money(o.price-o.initial):''}<small>Hariç işler</small>${esc(o.except)}<small>Portföy örneği</small>${esc(o.example)}</div>
 ${summary('Kesintiler ve sürümler',expenses(i.split)+compareFees(i.split.base,j.p)+i.versions.map(v=>`<p>v${v.v} · ${dt(v.at)} · ${money(v.price)} · ${esc(v.scope)}</p>`).join(''))}
 <div class="grow"></div>${buyer()&&!j.paused?btn('select','Teklifi seç','Check','',i.id)+btn('close','Teklifi kapat','','link',i.id):expert()?btn('offer','Teklifi güncelle','Pencil','light',i.id)+btn('withdraw','Geri çek','','link',i.id):''}</div>`
}
function detail(){
 const j=job();if(!j)return empty('Talep bulunamadı.')
 const f=j.form,draft=['research','draft'].includes(j.status),own=j.invites[0],open=['open','compare'].includes(j.status)
 const offers=j.invites.filter(i=>i.status==='offered')
 if(sort==='first')offers.sort((a,b)=>a.offer.at-b.offer.at)
 if(sort==='price')offers.sort((a,b)=>a.split.gross-b.split.gross)
 if(sort==='time')offers.sort((a,b)=>a.offer.days-b.offer.days)
 if(sort==='experience')offers.sort((a,b)=>b.experience-a.experience)
 const top=`<div class="spread">${path()}${btn('refresh','Yenile','RefreshCw','link')}</div>
 <section class="panel stack"><div class="spread"><div class="row">${tile(j)}<div class="grow"><small>${esc(f.category)} · #${j.id} · ${j.policy}</small><h2>${esc(f.title)}</h2></div></div>${j.paused?badge('Duraklatıldı','yellow'):status(j.status)}</div>
 ${meta([['KDV hariç bütçe',range(f)],['Hedef tarih',date(f.target)],['İşletme',j.organization],['Teklif bedeli','0 TL']])}
 ${summary('Kapsam ve teslim türü',scopeInfo(f))}
 ${buyer()&&open?`<hr><div class="spread"><small>${j.direct?'Doğrudan seçim':j.invites.filter(i=>['invited','offered'].includes(i.status)).length+' / '+j.p.slots+' açık yer · '+j.invites.length+' / '+j.p.maxInvites+' davet'} · Yeni davetler için ${until(j.published+j.p.window*3600000)} · Seçim sonu ${dt(j.published+(j.p.window+j.p.selectHours)*3600000)}</small><div class="row">${btn('resume',j.paused?'Devam et':'İnceliyorum','Play','flat sm')}${j.paused?'':btn('pause','Duraklat','Pause','light sm')}${!j.direct&&!j.paused?btn('direct','Doğrudan seç','UserRound','light sm'):''}${btn('cancel','İptal et','','red sm')}</div></div>`:''}</section>`
 if(j.contract)return `<div class="stack loose">${top}${workspace(j)}</div>`
 if(draft)return `<div class="stack">${top}${section('Araştırmanız kayıtlı',hint('Taslak size özel. Herhangi bir uzmana bildirim gitmedi.','green','LockKeyhole')+`<div class="row">${btn('continue','Kapsam ve bütçeye geç','ArrowRight')}${btn('edit','Düzenle','Pencil','light')}${btn('cancel','İptal et','','red')}</div>`)}</div>`
 const asExpert=expert()?section('Davet ayrıntıları',meta([['Durum',statuses[own.status]],['Neden ben?',j.lane?j.lane+' · '+j.fit+'/100 uyum':'Müşterinin tercihi'],['Davet süresi',until(own.expires)],['Beklenen teslim',f.delivery]])+hint('Beceri, bütçe ve müsaitlik uyumu kontrol edildi. Daveti reddetmeniz puanınızı etkilemez.')+(own.status==='invited'&&!j.paused?`<div class="row">${btn('offer','Ücretsiz teklif ver','Send','',own.id)}${btn('decline','Reddet','','light',own.id)}</div>`:'')):''
 const order=`<select class="compact" id="sort" aria-label="Teklif sırası">${[['first','Geliş sırası'],['price','Toplam tutar'],['time','En erken teslim'],['experience','İş deneyimi']].map(([k,t])=>`<option value="${k}" ${k===sort?'selected':''}>${t}</option>`).join('')}</select>`
 const invites=j.invites.filter(i=>i.status==='invited')
 return `<div class="stack">${top}${asExpert}${offers.length?groupTitle(buyer()?'Teklifleri karşılaştır':'Teklifim',offers.length,buyer()?order:'')+`<div class="grid three">${offers.map((i,n)=>offerCard(i,n,j)).join('')}</div>`:''}
 ${buyer()&&invites.length?section('Yanıt bekleyen davetler',invites.map(i=>`<div class="spread"><div class="row">${avatar(i.name)}<b>${esc(i.name)}</b> <small>${until(i.expires)}</small></div>${btn('as','Uzman olarak dene','ArrowLeftRight','flat sm',i.uid)}</div>`).join('')):''}
 ${buyer()&&open&&!invites.length&&!offers.length?empty('Uygun açık davet kalmadı. Kapsamı değerlendirin veya talebi kapatın.'):''}</div>`
}
function termsText(t){
 const f=t.request,o=t.offer,q=t.software,p=t.policy
 return [`ÖRNEK SÖZLEŞME • v${t.version} / ${p.id}`,t.buyer+' ↔ '+t.provider,f.title,f.scope,o.scope,'Ölçütler • '+t.terms,'Hariç • '+o.except,'İlk aşama • '+o.phase+' / '+money(o.initial),'Toplam • '+money(o.price)+' + KDV, '+o.days+' gün, '+o.revisions+' revizyon','Komisyon %'+p.commission/100+' + KDV, hizmet KDV %'+p.vat/100+', komisyon KDV %'+p.feeVat/100+', örnek tevkifat %'+p.withholding/100,'Ödeme gideri platformda. İade edilen kısma ilişkin komisyon ters kayıtla düzeltilir.',
 'Kaynak kod • '+q.code,'Depo • '+q.repo,'Kurulum • '+q.setup,'Üçüncü taraf • '+q.external,'Açık kaynak • '+q.oss,'Bakım • '+q.care,...(t.changes||[]).map(x=>'Ek • '+x.scope+' / '+money(x.price)+' / '+x.days+' gün'),t.legal].join('\n')
}
function workspace(j){
 const c=j.contract,t=c.terms,m=active(j),cases=j.dispute,sign=j.status==='sign'
 const who=buyer()?c.provider:S.actors.find(a=>a.name===j.buyer)?.id
 const signed=c.approvals.some(a=>a.uid===S.u.id&&a.v===c.v)
 let next=''
 if(sign)next=section('Sözleşme onayı',`<pre>${esc(termsText(t))}</pre>${expenses(preview(t.offer.price,j.p))}${signed?hint('Sizin onayınız kayıtlı. Karşı tarafın onayı bekleniyor.','green'):form('sign',box('accept','Örnek sözleşmenin bu sürümünü okudum ve onaylıyorum.')+submit('Sözleşmeyi onayla','Check'))}`)
 if(m?.status==='ready')next=section('Aşama ödemesi',expenses(m.split)+compareFees(m.split.base,j.p)+hint('Yerel ödeme simülasyonu. Gerçek para alınmaz. Ekran mesajı tek başına aşamayı başlatmaz.','yellow','ShieldCheck')+(m.payment?status(m.payment):'')+(buyer()?form('pay',opts('scenario','Test senaryosu',[['success','Başarılı bildirim'],['screen','Sadece tarayıcı mesajı'],['failed','Başarısız tahsilat'],['unknown','Belirsiz sonuç'],['query','Belirsiz sonucu sistemden sorgula']])+submit('Ödemeyi simüle et','CreditCard')):hint('Müşteri ödemesi doğrulanınca teslim açılır.')))
 if(['working','review'].includes(m?.status)){
 const last=m.files.at(-1)
 const now=m.status==='working'?(expert()?form('deliver',notes('note','Teslim açıklaması')+fileInput()+submit('Teslimi gönder','CloudUpload')):hint('Uzmanın teslimi bekleniyor.','green')):(buyer()?`<div class="row">${btn('accept','Teslimi kabul et','Check')}${btn('revise','Düzeltme iste','Pencil','light')}</div>`:hint('Teslimi müşteri inceliyor. Sessizlik otomatik kabul oluşturmaz.'))
 const change=j.changes.find(x=>['requested','priced'].includes(x.status))
 next=section(m.title,meta([['Hedef',dt(m.due)],['Kullanılan revizyon',m.revision+' / '+t.offer.revisions]])+(last?`<b>Son teslim</b><p>${esc(last.note)}</p>${files(j.attachments.filter(x=>x.id===last.file))}`:'')+now+`<hr><div class="row">${buyer()&&!change?btn('extra','Ek kapsam iste','Plus','light'):''}${btn('dispute',S.now>m.due&&buyer()&&m.status==='working'?'Teslim gecikti • İade incelemesi':'İtiraz aç','Scale','red')}</div>`)
 if(change)next+=section('Ek iş talebi',`<p>${esc(change.scope)}</p>${status(change.status)}${change.price?meta([['Ek bütçe',money(change.price)],['Ek süre',change.days+' gün']]):''}<div class="row">${change.status==='requested'&&expert()?btn('price','Süre ve bedel sun'):change.status==='priced'&&buyer()?btn('approve','Ek işi onayla'):''}${btn('reject','Vazgeç','','light')}</div>`)
 }
 if(cases)next+=section('İnceleme dosyası',caseInfo(cases)+`<div class="row">${['open','appeal'].includes(cases.status)?btn('evidence','Kanıt sun','Paperclip'):cases.status==='decision'?(cases.agreed.includes(S.u.id)?badge('Karara katıldınız'):btn('agree','Karara katıl','Check'))+btn('appeal','İkinci inceleme iste','Scale','light'):''}</div>${hint('Yargı ve uygulanabilir tüketici başvuru hakları saklıdır.')}`)
 if(j.status==='done'){
  const filled=j.reviews.some(x=>x.uid===S.u.id)
  next+=section('Karşılıklı değerlendirme',j.reviews.map(x=>`<div><b>${esc(actorName(x.uid))} · ${x.quality} / 5</b><p>${esc(x.note)}</p></div>`).join('')+hint('Yorumlar iki taraf da yazınca veya '+j.p.reviewDays+' gün sonunda görünür.')+(!filled&&S.now<j.finished+j.p.reviewDays*86400000?form('review',num('quality',buyer()?'Teslim kalitesi':'Talep açıklığı',5,1,5)+num('communication',buyer()?'İletişim':'Zamanında yanıt',5,1,5)+num('scope',buyer()?'Kapsama uyum':'İş birliği',5,1,5)+notes('note','Yorum')+submit('Değerlendirmeyi kaydet')):''))
 }
 const panel=section('Aşamalar',j.stages.map(x=>`<div class="stack tight"><div class="spread"><b>${x.seq}. ${esc(x.title)}</b>${status(x.status)}</div><p>${money(x.split.gross)} · KDV dahil</p>${x.credited!=null?`<b class="good">Hak ediş ${money(x.credited)}</b>`:''}${summary('Mali döküm',expenses(x.split))}</div>`).join('<hr>'))
 const messages=section('Proje mesajları',j.messages.map(x=>`<div class="bubble ${x.uid===S.u.id?'mine':''}"><small>${esc(actorName(x.uid))} · ${dt(x.at)}</small><div>${esc(x.note)}</div></div>`).join('')+form('message',notes('note','Yeni mesaj')+submit('Gönder','Send','flat')))
 return `<div class="split"><div class="stack">${next}${messages}</div><aside class="stack">${section('Deneme hesabı',`<b>${esc(S.u.name)} · ${account()}</b>${btn('as',actorName(who)+' olarak devam et','ArrowLeftRight','flat',who)}${j.status==='hold'?btn('as','İnceleme görevlisine geç','Scale','light',cases?.status==='appeal'?'o2':'o1'):''}`)}${panel}
 ${section('Sözleşme ve dosyalar',c.past.map(v=>summary('Sürüm '+v.v+' · '+dt(v.at),`<pre>${esc(termsText(JSON.parse(v.body)))}</pre>`+btn('download','Kopyasını indir','Download','link',v.v))).join('')+c.approvals.map(x=>`<small>v${x.v} ✔ ${esc(actorName(x.uid))} · ${dt(x.at)}</small>`).join('')+files(j.attachments))}</aside></div>`
}
function caseInfo(x){
 return status(x.status)+`<p>${esc(x.reason)}</p>`+x.proof.map(e=>`<div><small>${esc(actorName(e.uid))} · ${dt(e.at)}</small><p>${esc(e.note)}</p></div>`).join('')+
 (x.judgment?`<b>İlk karar · İade matrahı ${money(x.base)}</b><p>${esc(x.judgment)}</p>`:'')+(x.appeal?`<b>İtiraz</b><p>${esc(x.appeal.note)}</p><p>${esc(x.appeal.judgment)}</p><p>${x.appeal.decided?'Son iade matrahı '+money(x.appeal.base):''}</p>`:'')
}
function accountView(){
 const x=S.profile
 const bio=x?section('Uzman profili',meta([['Uzmanlık',x.category],['Uygun işler',S.history.filter(v=>v.reason==='Uygun').length],['Davetler',S.history.filter(v=>v.status).length]])+form('bio',`<div class="grid">${tl('lo','En düşük bütçe',x.lo)}${tl('hi','En yüksek bütçe',x.hi)}</div>`+num('capacity','Eşzamanlı proje sınırı',x.capacity,1,S.policy.capacity)+inp('example','Yeni portföy kanıtı','','text','maxlength="160"')+submit('Profili güncelle','Check'))+S.verification.map(v=>`<div class="spread">${esc(v.kind)} ${badge(v.status,'green')}</div>`).join('')+S.proof.map(v=>`<div class="spread">${esc(v.title)} ${badge(v.status)}</div>`).join(''))+
 section('Fırsat geçmişi',table(['Zaman','Uygunluk','Sıra','Davet','Kural'],S.history.map(h=>[dt(h.at),h.reason,h.lane||'—',statuses[h.status]||'—',h.policy]))):''
 return `<div class="stack">${path()}<h1>${esc(S.u.name)}</h1><div class="split"><div class="stack">${bio}${section('Başvurularım',S.limits.map(x=>hint(x.reason+' · '+dt(x.expires)+' · '+x.path,'yellow')).join('')+table(['Konu','Durum','Zaman'],S.help.map(h=>[h.kind,h.status,dt(h.at)]))+form('data',opts('kind','Başvuru türü',['İnsan incelemesi','İhlal bildirimi','Erişim','Silme','Kısıtlamaya itiraz','Yoruma itiraz'])+notes('note','Açıklama')+submit('İncelemeye ilet')))}</div>
 <aside class="stack">${section('Yerel deneme',hint('Kişisel bilgi girmeyin. Tüm profiller, kimlik kontrolleri ve ödemeler temsilidir.')+btn('switch','Rol değiştir','ArrowLeftRight','flat')+btn('logout','Oturumu kapat','LogOut','light'))}</aside></div></div>`
}
function adminView(){
 let html=''
 if(S.u.role==='admin'){
   html=section('Talep ve eşleşme',table(['Talep','Kategori','Kural','Aday','Uygun','Davet','Yeni uzman'],S.runs.map(x=>[x.rid,x.category,x.policy,x.n,x.eligible,x.invited,x.fresh])))+
   `<div class="grid">${section('Kural sürümleri',hint('Yalnızca sonraki deneme yayınlarına uygulanır.')+table(['Sürüm','Tarih','Komisyon'],S.policies.map(p=>[p.id,dt(p.at),'%'+JSON.parse(p.body).commission/100]))+btn('policy','Yeni deneme kuralı','SlidersHorizontal','light'))}
   ${section('İşlem sayıları',table(['Olay','Tekil kayıt'],S.metrics.map(x=>[x.kind,x.n])))}</div>`+
   section('Geçici kısıtlamalar',table(['Hesap','Gerekçe','Bitiş','İtiraz'],S.actions.map(x=>[actorName(x.uid),x.reason,dt(x.expires),x.path]))+btn('restrict','Gerekçeli kısıtlama','Shield','light'))+section('Denetim kayıtları',table(['Saat','Aktör','İşlem','Talep','Gerekçe'],S.log.map(x=>[dt(x.at),actorName(x.uid),x.kind,x.rid,x.detail])))
 }else if(S.u.role==='finance'){
   html=section('Mutabakat',S.money.some(x=>!x.ok)?hint('Fark veya belirsiz kayıt var. İşlemi inceleyin.','red'):hint('Bekleyen mutabakat farkı yok. Yalnızca yerel kayıtlar incelenir.','green')+'' )+
   S.money.map(x=>section('Talep #'+x.rid+' · Aşama #'+x.mid,status(x.status)+meta([['Tahsilat − iade',money(x.cash)],['Hak ediş',money(x.sent)],['Bakiye farkı',money(x.balance)],['Kontrol',x.ok?'Eşleşti':'İncele']])+(x.stage==='accepted'&&x.refunded<x.base?`<div class="row">${btn('refund','İade kaydet','RotateCcw','light',x.mid)}${btn('chargeback','Ters ibraz incelemesi','Scale','light',x.mid)}</div>`:''))).join('')+
   section('Ödeme olayları',table(['Olay','Aşama','Sıra','Durum','Tarih'],S.events.map(x=>[x.id,x.mid,x.seq,x.kind,dt(x.at)])))+
   section('Muhasebe defteri',table(['Referans','Aşama','Hesap','Tutar','Zaman'],S.ledger_entry.map(x=>[x.ref,x.mid,x.account,money(x.amount),dt(x.at)])))+
   section('İade ve ters ibraz',table(['Aşama','Durum','Gerekçe','Zaman'],[...S.refund,...S.chargeback].map(x=>[x.mid,x.gross?money(x.gross):'İncelemede',x.reason,dt(x.at)])))
 }else{
   html=groupTitle('İnceleme kuyruğu',S.cases.length)+(S.cases.length?S.cases.map(x=>section(x.title,caseInfo({...x,base:x.proposed})+summary('Sözleşme, teslimler ve ilgili mesajlar','<pre>'+esc(termsText(x.terms))+'</pre>'+x.deliveries.concat(x.messages).map(v=>`<p>${esc(v.note)}</p>`).join(''))+files(x.files)+(x.status==='open'?btn('judge','Gerekçeli karar ver','Scale','',x.rid):x.status==='appeal'?(x.agent===S.u.id?hint('İlk kararı siz verdiniz. Başka bir görevli gerekli.','yellow'):btn('resolve','İkinci incelemeyi tamamla','Check','',x.rid)):hint('Tarafların yanıtı bekleniyor.')))).join(''):empty('Açık uyuşmazlık yok.'))+
    section('Portföy doğrulaması',S.proof.map(x=>`<div class="spread">${esc(actorName(x.uid))} · ${esc(x.title)} ${btn('verify','İncele','Eye','light',x.id)}</div>`).join('')||'<p>Bekleyen kanıt yok.</p>')+section('Destek ve veri talepleri',table(['Hesap','Tür','Açıklama','Durum'],S.queue.map(x=>[actorName(x.uid),x.kind,x.reason,x.status])))
 }
 return `<div class="stack loose"><div class="spread"><h1>${account()} paneli</h1>${btn('refresh','Yenile','RefreshCw','light')}</div>${hint('Bu hesap yalnızca yerel deneme içindir. İşlemler kayda alınır.')}${html}</div>`
}
const dialog=$('#dialog')
function modal(title,body){
 $('#modal').innerHTML=`<div class="stack loose"><div class="spread"><h2>${esc(title)}</h2>${dot('dismiss','X','Kapat')}</div>${body}<div id="modalError" role="alert" class="warn"></div></div>`
 if(!dialog.open)dialog.showModal()
 dialog.scrollTop=0
}
function actionModal(a,id){
 const j=job(),f=j?.form,i=j?.invites.find(x=>x.id===id),o=i?.offer,p=S.policy
 const note=notes('note','Gerekçe','','required minlength="5"')
 const confirm=(title,description)=>modal(title,form(a,hint(description,'yellow')+submit('Onayla','Check')))
 roleDraft={id}
 if(a==='offer'){
  modal('Ücretsiz teklif',form(a,`<div class="grid">${tl('price','KDV hariç toplam',o?.price??f.min)}${tl('initial','İlk aşama',o?.initial??f.min)}${num('days','Teslim (gün)',o?.days||14,1,730)}${num('revisions','Revizyon',o?.revisions??2,0,20)}</div>`+inp('phase','İlk aşama',o?.phase||'Geliştirme ve teslim')+notes('scope','Teslim kapsamı',o?.scope||f.scope)+inp('except','Hariç işler',o?.except||'Alan adı ve barındırma')+inp('example','İlgili örnek',o?.example||S.profile.example)+`<div id="calc">${expenses(preview(o?.price??f.min,j.p))+compareFees(o?.price??f.min,j.p)}</div>`+hint('Teklif ücretsizdir. Kesinleşen hizmette örnek komisyon %'+j.p.commission/100+'. Kalan bedel varsa ayrı son aşama oluşturulur. Oran seçimi henüz açık.')+submit('Teklifi gönder','Send')))
 }else if(a==='select'){
  modal('Sözleşme taslağı',form(a,`<h3>${esc(i.name)} · ${money(i.split.gross)}</h3>`+notes('terms','Teslim ve kabul ölçütleri',o.scope)+inp('code','Kaynak kod','Son teslimde tam kaynak kod')+inp('repo','Depo erişimi','Özel depoya davet')+inp('setup','Kurulum belgesi','Kurulum ve yapılandırma rehberi')+inp('external','Üçüncü taraf lisansları','Ücretli bileşenler ayrıca onaylanır')+inp('oss','Açık kaynak','Bileşen ve lisans listesi teslim edilir')+inp('care','Bakım','Ayrı kapsam')+hint('Diğer davetler ve teklifler kapanacak. İki taraf da sözleşmeyi ayrıca onaylayacak.')+submit('Seçimi kesinleştir')))
 }else if(a==='direct')modal('Doğrudan uzman seçimi',form(a,opts('uid','Uzman',experts(f.category))+notes('reason','Tercih nedeni')+hint('Diğer davet ve teklifler kapanır. Toplam kota korunur.','yellow')+submit('Bire bir daveti başlat')))
 else if(a==='price')modal('Ek iş teklifi',form(a,tl('price','Ek ücret')+num('days','Ek gün',3)+submit('Onay için sun')))
 else if(['evidence','dispute','extra','appeal','revise'].includes(a)){
   const t={evidence:'Kanıt sun',dispute:'İtiraz aç',extra:'Ek kapsam iste',appeal:'İkinci inceleme iste',revise:'Düzeltme iste'}
   modal(t[a],form(a,notes('note','Açıklama','','required minlength="5"')+(a==='evidence'?fileInput():'')+(a==='revise'?box('bug','Bir kusurun giderilmesini istiyorum.',false):'')+submit('Kaydet','Check')))
 }else if(['judge','resolve'].includes(a)){
   const x=S.cases.find(x=>x.rid===id)
   modal('Gerekçeli inceleme',form(a,hint('Aşama matrahı '+money(x.base)+'. İadesiz kararda 0 girin. Kalan kısım hak edişe dönüşür.')+tl('base','KDV hariç iade',0)+note+submit(a==='judge'?'İlk kararı kaydet':'Kararı uygula')))
 }else if(['refund','chargeback'].includes(a)){
   const x=S.money.find(z=>z.mid===id)
   modal(a==='refund'?'İade kaydı':'Ters ibraz',form(a,(a==='refund'?tl('base','KDV hariç iade',x.base-x.refunded):'')+note+submit('Kaydet')))
 }else if(a==='restrict')modal('Geçici kısıtlama',form(a,opts('uid','Hesap',S.actors.filter(x=>['expert','buyer'].includes(x.role)).map(x=>[x.id,x.name]))+num('hours','Saat',1,1,72)+note+submit('Kaydet')))
 else if(a==='policy')modal('Yeni deneme sürümü',form(a,num('slots','Açık yer',p.slots,1,3)+num('maxInvites','Davet üst sınırı',p.maxInvites,1,5)+num('inviteHours','Davet süresi (saat)',p.inviteHours,1,48)+opts('commission','Komisyon',[[600,'%6'],[800,'%8'],[1000,'%10']],p.commission)+note+submit('Sürümü oluştur')))
 else if(a==='verify')modal('Kanıt incelemesi',form(a,box('approve','Onayla (işaretlenmezse eksik kabul edilir)',false)+note+submit('Sonucu kaydet')))
 else{
   const texts={cancel:['Talebi iptal et','Davetler kapanır. Herhangi bir teklifi kabul etmek zorunda değilsiniz.'],decline:['Daveti reddet','Puanınız etkilenmez. Uygun başka bir kişi davet edilebilir.'],withdraw:['Teklifi geri çek','Müşteri teklifinizi seçemez.'],close:['Teklifi kapat','Yer açılırsa yeni uzman davet edilebilir.'],accept:['Teslimi kabul et','Bu sürüm kesinleşir ve temsili hak ediş oluşur.'],approve:['Ek işi onayla','Ek bedel ve süre yeni sözleşme sürümüne eklenir.'],reject:['Değişikliği kapat','Mevcut kapsam korunur.'],agree:['Kararı kabul et','İki taraf da kabul ettiğinde simülasyon sonucu uygulanır.']}
   if(texts[a])confirm(...texts[a])
 }
}
function switcher(only=false){
 const groups=only?['expert']:['buyer','ops','finance','admin','expert']
 modal(only?'Uzman olarak deneyin':'Deneme hesabını değiştir',hint('Yalnızca bu yerel örnekte hesaplar arası geçiş açıktır. Gerçek kişi ve ödeme yoktur.')+groups.map(k=>`<div class="stack"><h3>${roles[k]}</h3><div class="grid">${S.actors.filter(x=>x.role===k).map((x,n)=>`<button class="pick" data-act="switchto" data-id="${esc(x.id)}">${avatar(x.name,n)}<span>${esc(x.name)}<small>${k==='expert'?esc(S.categories[Math.floor((Number(x.id.slice(1))-1)/6)]):roles[k]}</small></span></button>`).join('')}</div></div>`).join(''))
}
function toast(t,err=false){
 if(err&&dialog.open){$('#modalError').textContent=t;$('#modalError').scrollIntoView({block:'nearest'});return}
 clearTimeout(timer);$('#failure').textContent='';$('#toast').textContent=''
 const el=$(err?'#failure':'#toast');el.textContent=t;timer=setTimeout(()=>el.textContent='',err?6500:3100)
}
function render(scroll=true){
 const html=page==='detail'?detail():page.startsWith('edit')?editor(+page.at(-1)):page==='account'?accountView():overview()
 $('#app').innerHTML=header()+`<main class="wrap" id="main" tabindex="-1">${S.u.blocked?hint('Hesap geçici olarak kısıtlandı. Hesabım bölümünden itiraz edebilirsiniz.','red'):''}${html}</main><footer class="wrap spread"><div class="row">${ic('ShieldCheck')} Türkiye · B2B · Uzaktan · Yerel deneme · Profiller ve ödemeler temsilidir.</div>${btn('switch','Rol değiştir','ArrowLeftRight','link')}</footer>`
 if(scroll){window.scrollTo(0,0);$('#main').focus({preventScroll:true})}
}
async function api(op,data,key){
 const options=data!==undefined?{method:'POST',headers:{'Content-Type':'application/json','X-CSRF':S?.csrf||'','Idempotency-Key':key||crypto.randomUUID()},body:JSON.stringify(data)}:{}
 const res=await fetch('/api/'+op,options)
 const v=await res.json()
 if(!res.ok){
   if(res.status===401){dialog.close();$('#app').innerHTML=`<div class="center"><h2>Yerel oturum kapalı</h2><p>Başlatma penceresindeki özel bağlantıyı açın.</p></div>`}
   throw new Error(v.error)
 }
 return v
}
async function loadState(){S=await api('state')}
async function locked(fn){
 if(busy)return;busy=true
 document.body.setAttribute('aria-busy','true')
 const button=document.activeElement?.tagName==='BUTTON'?document.activeElement:null
 if(button)button.disabled=true
 try{await fn()}catch(e){toast(e instanceof TypeError?'Bağlantıyı kontrol edin ve tekrar deneyin.':e.message,true)}
 finally{if(button)button.disabled=false;busy=false;document.body.removeAttribute('aria-busy')}
}
async function run(op,d,key){
 const r=await api(op,d,key)
 dialog.close()
 await loadState()
 if(r.rid&&S.jobs){rid=r.rid;page='detail'}
 if(op==='save'){rid=r.rid;page='detail'}
 render()
 toast(r.result?({paid:'Test ödemesi doğrulandı.',unknown:'Sonuç belirsiz. Durumu sorgulayın.',failed:'Ödeme başarısız. Aşama başlamadı.',pending:'Sunucu doğrulaması yok. Aşama başlamadı.'}[r.result]||'İşlendi.'):'İşlem kaydedildi.')
}
function edits(j){work={...j.form,rid:j.id}}
document.addEventListener('click',e=>{
 const b=e.target.closest('button[data-act]');if(!b)return
 const a=b.dataset.act,id=b.dataset.id,k=Number(id),j=job()
 locked(async()=>{
  if(a==='dismiss'){dialog.close();return}
  if(['home','jobs','projects','account'].includes(a)){page=a;rid=0;filter='all';await loadState();render();return}
  if(a==='new'){rid=0;work={};page='edit1';render();return}
  if(a==='filter'){filter=id;render(false);return}
  if(a==='switch'||a==='provider'){switcher(a==='provider');return}
  if(a==='alerts'){modal('Bildirimler',S.alerts.map(x=>`<div><small>${dt(x.at)} · #${x.rid}</small><p>${esc(x.note)}</p></div>`).join('')||empty('Yeni bildirim yok.'));return}
  if(a==='switchto'||a==='as'){
    await api('switch',{uid:id});dialog.close();await loadState()
    if(a==='switchto'||!S.jobs?.some(j=>j.id===rid)){page='home';rid=0}
    filter='all';render();return
  }
  if(a==='logout'){await api('logout',{});location.reload();return}
  if(a==='refresh'){await loadState();render(false);toast('Kayıtlar yenilendi.');return}
  if(a==='detail'){rid=k;page='detail';sort='first';await loadState();render();return}
  if(a==='prev'){Object.assign(work,await values(b.form));page='edit'+(Number(page.at(-1))-1);render();return}
  if(a==='draft'){const data=await values(b.form);if(!b.form.reportValidity())return;await run('save',{...work,...data,draft:true});return}
  if(a==='example'){
   const category=$('select[name="category"]').value
   const [title,scope,pages,integration,content,delivery]=[
     ['Ürün kataloğu ve iletişim sitesi','Mobil uyumlu ürün kataloğu, teklif formu ve içerik yönetimi.','5 sayfa, ziyaretçi ve yönetici','E-posta','Müşteri','Kaynak kod ve kurulum'],
     ['Kurumsal satış mağazası','Bayiler giriş yapıp ürün siparişi verebilsin.','120 ürün, 3 varyant','Kargo ve ERP','CSV hazır','Kurulu mağaza ve kılavuz'],
     ['Stok yönetim paneli','Depolar arası stok sorgulama ve uyarı modülü.','2 yetki grubu, 3 depo','REST ve CSV','Veri sözlüğü hazır','Özel depo ve kurulum'],
     ['Mobil saha uygulaması','Çevrimdışı ziyaret kaydı ve bağlantı gelince eşitleme.','8 ekran, telefonlar','Android ve iOS, mevcut API','Tasarım hazır','Test derlemesi ve kaynak kod'],
     ['Bayi portalı kullanıcı deneyimi','Sipariş ve iade akışlarının prototip ve erişilebilirlik çalışması.','12 ekran, 2 kullanıcı akışı','Figma','Kurumsal kimlik hazır','Düzenlenebilir prototip ve bileşenler']
   ][S.categories.indexOf(category)]
   work={...work,category,title,scope,pages,integration,content,delivery,min:500000,max:1500000,target:new Date(S.now+35*86400000).toISOString().slice(0,10)};render();return}
  if(a==='discovery'){const {rid:old,...rest}=work;await run('save',{...rest,title:'Ücretli keşif • '+work.title,scope:'İhtiyaç analizi ve proje kapsam belgesi. '+work.scope,delivery:'İş planı ve teknik kapsam',min:null,max:null,draft:true});return}
  if(a==='edit'||a==='continue'){if(a==='edit'||work.rid!==rid)edits(j);page=a==='edit'?'edit1':'edit2';render();return}
  if(a==='availability'){await run(a,{available:!S.profile.available});return}
  if(a==='pause'||a==='resume'){await run(a,{rid});return}
  if(a==='file'){const r=await api('ticket',{file:k});location.href='/api/file?t='+r.ticket;return}
  if(a==='download'){
   const t=JSON.parse(j.contract.past.find(x=>x.v===k).body)
   const link=document.createElement('a')
   link.href=URL.createObjectURL(new Blob([termsText(t)+'\n'+j.contract.approvals.filter(x=>x.v===k).map(x=>actorName(x.uid)+' · '+dt(x.at)).join('\n')],{type:'text/plain'}));link.download='Ornek-sozlesme-'+rid+'-v'+k+'.txt';link.click();setTimeout(()=>URL.revokeObjectURL(link.href),1000);return
  }
  actionModal(a,k)
 })
})
async function values(formEl){
 const d={}
 for(const [k,v] of new FormData(formEl)){
  if(k==='file'){if(v.size){if(v.size>100000)throw new Error('Metin dosyası en fazla 100 KB olabilir.');d.file={name:v.name,content:await v.text()}}}
  else if(['min','max','price','initial','base','lo','hi'].includes(k))d[k]=v===''?null:Math.round(100*Number(v))
  else if(['days','revisions','quality','communication','capacity','hours','slots','maxInvites','commission','inviteHours'].includes(k)||k==='scope'&&formEl.dataset.form==='review')d[k]=Number(v)
  else d[k]=v
 }
 for(const box of formEl.querySelectorAll('input[type=checkbox]'))d[box.name]=box.checked
 return d
}
document.addEventListener('submit',e=>{
 e.preventDefault()
 const el=e.target,op=el.dataset.form
 locked(async()=>{
  const data=await values(el),j=job(),id=roleDraft?.id
  if(op==='step1'||op==='step2'){
    Object.assign(work,data)
    const change=JSON.stringify(work)
    if(el.memo!==change){el.memo=change;el.tx=crypto.randomUUID()}
    const out=await api('save',work,el.tx);rid=work.rid=out.rid;await loadState()
    page=op==='step1'?'detail':'edit3';render();toast('Araştırma kaydedildi. Davet gönderilmedi.');return
  }
  if(op==='step3'){
    if(el.memo!==JSON.stringify(data)){el.memo=JSON.stringify(data);el.tx=crypto.randomUUID()}
    await run('publish',{rid,...data},el.tx);return
  }
  if(['offer','select','withdraw','close','decline'].includes(op))data.inv=id
  if(op==='select')data.v=j.invites.find(x=>x.id===id).offer.v
  if(['sign','accept'].includes(op))data.v=j.contract.v
  if(['deliver','accept','revise','pay'].includes(op))data.mid=active(j).id
  if(['approve','reject','price'].includes(op)){const x=j.changes.find(x=>['requested','priced'].includes(x.status));data.change=x.id;if(op==='approve')data.price=x.price}
  if(['judge','resolve'].includes(op))data.rid=id
  if(['refund','chargeback'].includes(op)){data.mid=id;data.rid=S.money.find(x=>x.mid===id).rid}
  if(op==='verify')data.evidence=id
  if(op==='data'&&!['Erişim','Silme'].includes(data.kind))return run('help',data)
  const payload={...(page==='detail'?{rid}:{}),...data},current=JSON.stringify(payload)
  if(el.memo!==current){el.memo=current;el.tx=crypto.randomUUID()}
  await run(op,payload,el.tx)
 })
})
document.addEventListener('input',e=>{
 if(e.target.name==='price'&&$('#calc'))$('#calc').innerHTML=expenses(preview(Math.round(100*Number(e.target.value)),job().p))+compareFees(Math.round(100*Number(e.target.value)),job().p)
})
document.addEventListener('change',e=>{if(e.target.id==='sort'){sort=e.target.value;render(false);$('#sort').focus()}})
window.addEventListener('offline',()=>toast('Bağlantı kesildi. Kayıt durumunu yenileyin.',true))
window.addEventListener('online',()=>toast('Bağlantı geri geldi. Kayıtları yenileyebilirsiniz.'))
locked(async()=>{
 const token=location.hash.slice(1)
 if(/^[a-f0-9]{48}$/.test(token)){history.replaceState(null,'','/');await api('local',{token})}
 await loadState();render(false)
})
