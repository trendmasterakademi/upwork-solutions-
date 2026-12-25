import {readFileSync,writeFileSync} from 'node:fs'
import {screens} from './screens.ts'
const read=(p:string)=>readFileSync(p,'utf8')
const {runs,money}=JSON.parse(read('reports/simulasyon.json')),r=runs[0]
const timing=JSON.parse(read('reports/zaman.json')).results
const shots=screens()
const log=read('reports/test.log')
if(!log.includes('pass 36')||!log.includes('fail 0'))throw Error('Test raporunu yenileyin')
const uris=(s:string)=>'data:font/ttf;base64,'+readFileSync('public/'+s+'.ttf').toString('base64')
const css=read('public/ui.css').replace('url(regular.ttf)','url('+uris('regular')+')').replace('url(bold.ttf)','url('+uris('bold')+')')
const icon=read('public/icons.svg').replace('<svg ','<svg style="display:none" ')
const logo='data:image/svg+xml;base64,'+readFileSync('public/mark.svg').toString('base64')
const esc=(v:any)=>String(v??'—').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const fmt=(n:number)=>n.toLocaleString('tr-TR',{maximumFractionDigits:2}),tl=(n:number)=>fmt(n)+' TL'
const table=(headers:string[],rows:any[])=>`<div class="scroll" tabindex="0"><table><thead><tr>${headers.map(t=>'<th>'+t+'</th>').join('')}</tr></thead><tbody>${rows.map(c=>'<tr>'+c.map((v:any)=>'<td>'+esc(v)+'</td>').join('')+'</tr>').join('')}</tbody></table></div>`
const card=(k:string,t:string,v:string)=>`<div class="panel stack tight"><small>${k}</small><strong class="number">${t}</strong><p>${v}</p></div>`
const controls=[['price','İş bedeli, KDV hariç',5000],['count','Aylık iş sayısı',100],['pay','Ödeme gideri',100],['support','Destek',70],['acq','Edinim payı',60],['refund','İade maliyeti',20],['risk','Ters ibraz riski',10],['fixed','Aylık sabit gider',12000]]
const baseCosts=money.filter((x:any)=>x.label==='Temel')
const costRows=(list:any[])=>list.map((x:any)=>['%'+x.percent,tl(x.split.fee/100),tl(x.split.net/100),tl(x.unit),tl(x.monthly),x.breakEven?x.breakEven+' iş':'Yok'])
const moneyHead=['Oran','Komisyon / iş','Uzmana aktarım','Katkı / iş','Aylık sonuç','Başabaş']
const overview=`<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Adil Hizmet • Pilot karar raporu</title><style>${css}
body{background:#f4f6fb}.report{max-width:1080px;width:calc(100% - 42px);margin:28px auto 50px}.cover{padding:34px 36px;border-radius:22px;background:#20234f;color:white;display:grid;gap:18px;position:relative;overflow:hidden}.cover p{color:#dedff7;font-size:15px;max-width:770px}.cover h1{font-size:clamp(30px,5vw,46px)}.cover .kicker{color:#a6f4d6}.cover .logo{color:white}.guideNav{display:flex;gap:8px;flex-wrap:wrap}.guideNav a{padding:8px 13px;background:#fff;border:1px solid var(--line);border-radius:30px;text-decoration:none;font-weight:600;font-size:13px;color:#353174}.blk{scroll-margin-top:18px}.blk>h2{font-size:24px}.blk>p,.blk>li{line-height:1.7}.blk p b{color:var(--ink)}.blk .scroll{border:1px solid var(--line);border-radius:13px}.blk table{background:white}.blk td:not(:first-child),.blk th:not(:first-child){text-align:right}.blk td:first-child{font-weight:600}.metrics .panel{padding:19px}.metrics p{font-size:13px}.num{color:var(--accent);margin-right:8px}.calc{grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}.calc label{justify-content:flex-end}.bars{display:flex;flex-direction:column;gap:13px}.bars>div{display:grid;grid-template-columns:120px 1fr 77px;align-items:center;gap:12px;font-weight:600}.bars i{display:block;background:#e6e9f6;height:14px;border-radius:9px}.bars i b{display:block;height:100%;border-radius:9px;background:#6554ea}.bars>div:last-child i b{background:#118269}.bars strong{text-align:right}.notice{padding:16px 18px;border-left:4px solid #5948e4;border-radius:4px 10px 10px 4px;background:#f2f1ff;color:#333264}.footnote{font-size:12px;line-height:1.6;color:#5e647e}.tasks{margin:0;padding:0 0 0 20px;display:grid;gap:13px}.tasks li{padding-left:4px}.tasks li::marker{color:var(--accent);font-weight:bold}#gallery{margin:0 auto 32px;overflow:hidden;border:1px solid var(--line);border-radius:16px;background:#f6f8fc}#gallery .mockpage[hidden]{display:none}#gallery .mockpage{padding-bottom:20px}#gallery .nav{gap:20px}#gallery .wrap{width:calc(100% - 42px)}#gallery .nav .tag{display:none}#gallery .hero{min-height:305px}#gallery .hero h1{font-size:40px}#gallery .hero .copy{padding:32px}#gallery .hero .btn{padding:12px}#gallery .jobline{flex-wrap:wrap}#gallery .mockpage :disabled{opacity:1;cursor:default;-webkit-text-fill-color:currentColor}#gallery .mockpage button,#gallery .mockpage input,#gallery .mockpage textarea,#gallery .mockpage select{pointer-events:none}#viewer select{width:min(280px,100%)}#viewer{scroll-margin-top:8px}.shotbar{flex-wrap:wrap}.report>section.panel{padding:26px}.risk{background:#fff6e7;color:#704713}section p{line-height:1.6}summary{line-height:1.6}#gallery h3{letter-spacing:-.03em}.summaryTitle{color:var(--ink)}
@media(max-width:850px){.calc{grid-template-columns:repeat(2,minmax(0,1fr))}.report{width:calc(100% - 28px)}.report>section.panel{padding:18px}.cover{padding:25px}.metrics{grid-template-columns:1fr}.bars>div{grid-template-columns:94px 1fr 62px;gap:8px;font-size:12px}#gallery .nav{flex-wrap:wrap}#gallery .hero h1{font-size:28px}#gallery .hero .copy{padding:20px}#gallery .wrap{width:calc(100% - 24px)}#gallery nav{gap:11px}#gallery nav button{font-size:11px}#gallery .three{grid-template-columns:1fr}.report>section#viewer{padding:10px}.blk>h2{font-size:21px}}
@media print{.report{width:100%;margin:0}.guideNav,#viewer,.calc,#reset,.screenOnly{display:none}body{background:white}.cover,.cover p,.cover .kicker,.cover .logo{background:white;color:#20234f}.scroll{overflow:visible}.blk table td,.blk table th{font-size:9px;padding:5px}.panel{box-shadow:none}.blk h2,.blk h3{break-after:avoid}.blk tr,.metrics,.notice{break-inside:avoid}}
</style></head><body>${icon}<div class="report stack loose">
<section class="cover"><div class="spread"><div class="logo"><img src="${logo}" alt="">Adil Hizmet</div><span class="kicker">23 Aralık 2026</span></div><h1>Yerel pilot karar raporu</h1><p>Türkiye genelinde uzaktan hizmet alan işletmeler için web sitesi, e-ticaret, özel yazılım, mobil uygulama ve UI/UX tasarımı. Bu rapor sentetik verilerle üretilmiştir.</p></section>
<div class="guideNav"><a href="#karar">Öneri</a><a href="#kota">Davetler</a><a href="#denge">Fırsat dağılımı</a><a href="#maliyet">Komisyon hesabı</a><a href="#plan">Efor ve takvim</a><a href="#durum">Kabul ve riskler</a><a href="#viewer">13 örnek ekran ↓</a></div>
<div class="grid three metrics">${card('En az iki teklif alan talepler','%72,80','3 açık yer ve toplam 5 davet varsayımıyla. Toplam 3 davette %41,63.')}${card('Örnek %8 başabaş hacmi','86 iş / ay','5.000 TL iş bedeli, 260 TL değişken ve 12.000 TL aylık sabit giderle.')}${card('Kabul kapsamı','27 / 28','27 kabul ve 9 ek otomatik test geçti. Mobil ve klavye testi açık.')}</div>
<section id="karar" class="panel stack blk"><h2>Önerilen bir sonraki deneme</h2>
<p><b>Aynı anda 3 açık yer ve toplam 5 uzmanla başlayın.</b> İlk üç uzmana davet gönderin. Kapanan yerleri doldururken sınırı koruyun. 12 saatle 24 saatlik davet süresini ayrı deneyin. Uzun sürede daha çok karşılaştırılabilir teklif geliyor, ancak uzmanların toplam hazırlık süresi artıyor.</p>
<p><b>Komisyon kararını gerçek maliyet görülene kadar açık tutun.</b> Temel maliyetlerle %6 ayda 100 işte açığı kapatmıyor. %8 yalnızca 2.000 TL pay bırakıyor. %10 en yüksek katkıyı veriyor. Yüksek oranın uzmanların katılımına etkisi ölçülmedi. Üç oran da aday olarak kalıyor.</p>
<div class="notice">Teklif ücreti 0 TL. Müşteri seçimi serbest. D1 adı verilen örnek kural ticari tarife veya yayın izni değildir. Gerçek para, reklam harcaması, dış ileti ve yayın yoktur.</div></section>
<section id="kota" class="panel stack blk"><div class="kicker">01 · Müşteri seçeneği ve uzman zamanı</div><h2>Kaç davet gerçekten seçenek yaratıyor?</h2>
<p>200 sentetik uzman, kategori başına 40 profil ve 500 talep. Her satırda aynı aday havuzu büyüklükleri ve aynı 30 davranış dizisiyle 15.000 talep denemesi yapıldı. Aşağıdaki oranlar, en az iki geçerli teklif alan taleplerin payını gösterir.</p>
<div class="bars">${[timing[1],timing[2],timing[0],timing[5]].map((x,i)=>`<div><span>${['3 kişi · 12 sa.','4 kişi · 12 sa.','5 kişi · 12 sa.','5 kişi · 24 sa.'][i]}</span><i><b style="width:${x.twoOrMore}%"></b></i><strong>%${fmt(x.twoOrMore)}</strong></div>`).join('')}</div>
<p class="footnote">İlk sayı toplam farklı uzman sınırı, ikinci sayı davetin geçerlilik süresidir. Aynı anda en fazla üç açık yer vardır. D1'de ilk üç davetin yerini yalnızca ret, geri çekme, kapatma veya süre dolması açar.</p>
${table(['Değiştirilen kural','Davet / iş','Teklifsiz %','2+ teklif %','3 teklif %','İlk teklif, sa.','Uzman dk. / iş'],timing.slice(0,6).map((x:any)=>[x.tag==='D1'?'D1 · 3 açık, 5 toplam':x.tag,fmt(x.invitations),fmt(x.noOffer),fmt(x.twoOrMore),fmt(x.three),fmt(x.firstHours),fmt(x.minutes)]))}
<p><b>Karşılığı</b> · Üçten beşe çıkmak en az iki teklif oranını 31,17 yüzde puan yükseltti. Uzmanların toplam teklif süresi talep başına 15,92 dakikadan 24,41 dakikaya çıktı. 24 saatlik davette bu süre 29,61 dakikadır. En az iki teklifte %90,22 oranı görüldü. İlk teklif süreleri yalnızca teklif alan taleplerin ortancasıdır.</p>
<details open><summary>Dağıtım süresi, müşteri sessizliği ve ek karar penceresi</summary>
${table(['Tek değişken','2+ teklif %','Sürede yanıt %','Yanıtsız teklif / 100 talep','30 tekrar aralığı · 2+ %'],[timing[0],...timing.slice(6)].map((x:any)=>[x.tag,fmt(x.twoOrMore),fmt(x.responseInTime),fmt(x.silentBidsPer100),fmt(x.runMin)+'–'+fmt(x.runMax)]))}
<p>D1 için 72 saat dağıtım, ilk tekliften sonra 24 saat sessizlikte duraklama ve 48 saat ek seçim süresi kullanıldı. Dağıtım süresi kısalınca toplam yanıt penceresi de kısalıyor. Bu yüzden tabloda yanıt kaybının ne kadarının dağıtımdan geldiği ayrı ölçülemiyor. Dört ve beş daveti aynı takvimle tekrar sınamak en yararlı karşılaştırmadır.</p></details>
<details><summary>Davranış varsayımları ve sınırlar</summary><p>Bir davette %15 yanıtsızlık, %22 ret ve %63 zamanında olursa teklif varsayıldı. Yanıt süresi 0,25 + 23,75 × U² saat. Alıcının %18 olasılıkla hiç dönmediği, aksi halde ilk tekliften 1 + 135 × U² saat sonra yanıt verdiği varsayıldı. U, 0–1 arası tekdüze örnektir. Geç kalan alıcı dağıtımı yeniden başlatmaz. Her teklif 12 dakika sayıldı. Tüm kollar aynı üretilen davranışlarla sınandı. “Sürede yanıt” tüm taleplerde son tarihe dek gelen alıcı yanıtıdır. Satın alma ölçülmedi. Aralık, 30 sentetik tekrarın en küçük ve en büyük sonucudur. Gerçek pazar güven aralığı yoktur.</p></details></section>
<section id="denge" class="panel stack blk"><div class="kicker">02 · Fırsata erişim</div><h2>Yeni uzmanların 38’i davet aldı</h2>
<p>50 yeni uzmanın 49’u en az bir işe uygundu. Bunların 11’i hiç davet almadı. Uygun yeni uzmanların davet oranı %29,34, deneyimlilerinki %31,40. İlk davete kadar ortanca süre sırasıyla 42 ve 32 saat. Hesapta hiç davet almayanlar süreye dahil edilmedi.</p>
${table(['Dağıtım deneyi','Davet','Yeni erişim %','Deneyimli %','Davet alan yeni','İlk davet · p90 sa.','İlk 20 payı %'],runs.map((x:any)=>[x.name,fmt(x.invites),fmt(x.newcomers.access),fmt(x.others.access),x.newcomers.reached+' / '+x.newcomers.eligible,x.newcomers.p90Hours,fmt(x.top20Share)]))}
<p><b>Yeni uzmana koşulsuz öncelik önerilmiyor.</b> Benzer uyum bandında yeniye öncelik vermek 38 yerine 40 kişiye ulaşırken, yeni uzmanların ilk davet süresinin 90. yüzdeliğini 280 saatten 468 saate çıkardı. Geç davet alanların gruba eklenmesi de bu değeri değiştirebilir. Her iki grubu aynı kişiler üzerinden tekrar izlemek gerekir.</p>
${table(['Kategori','Uygun kişi','Davet alan','Uygun çift','Davet','Erişim %','Ortanca sa.'],Object.entries(r.categories).map(([k,x]:[string,any])=>[k,x.eligible,x.reached,fmt(x.pairs),x.invites,fmt(x.access),x.medianHours]))}
<details><summary>Fırsat deneyi müşteri yanıt deneyinden nasıl ayrılıyor?</summary><p>Bu bölümde 500 talep iki saat arayla üretilir. Her uzman yalnızca bir kategoridedir. Rastgelelik tohumu 23122026. Önce kategoriye göre 20.000 çift incelendi. Müsait olmayan 3.478, kapasitesi dolu 3.770, kanıtı eksik 1.000 ve bütçesi uyumsuz 2.621 çift dışlandı. M eşiği nedeniyle 3.204 çift elendi. Bu tüm çiftlerin %16,02’si, diğer koşulları geçenlerin %35,09’u. 5.927 uygun çifte 1.835 davet oluştu. 380 anlık ret simüle edildi. Kalanlar açık yer sayıldı. Bu bölümde dolu yerler gerçek teklif sayılmaz.</p><p>Fırsat geçmişi aynı kategori ve iş düzeyinde son 28 gündür. D1'de yeni veya az davet edilmiş adaylar en yüksek M'nin 10 puanlık bandında bir keşif yeri için yarışır. Yeni uzman erişimi %0–80,95, deneyimli erişimi %0–70,83 aralığındadır. 19 uzmanda 10'dan az uygun fırsat vardır. İlk 20, davet sayısına göre en yüksek onda birlik gruptur. Karşılaştırmalar tek sentetik havuzla sınırlıdır. Geçmişin sabit tutulması ve işlerin gerçekte tamamlanmaması gecikmeleri etkiler.</p></details></section>
<section class="panel stack blk" id="maliyet"><div class="kicker">03 · Birim ekonomi</div><h2>Hangi maliyetle hangi oran çalışır?</h2>
<p>Örnekleri değiştirerek %6, %8 ve %10'u aynı koşullarda karşılaştırın. Aylık iş sayısı dışında tutarlar TL’dir. Ödeme, destek, müşteri edinimi, iade ve ters ibraz maliyetleri iş başına girilir.</p>
<div class="grid calc">${controls.map(([key,text,val])=>`<label>${text}<input id="${key}" type="number" min="0" max="10000000" step="1" value="${val}"></label>`).join('')}</div>
<div class="spread"><button id="reset" class="btn light sm">Örnek değerlere dön</button><small>Değişiklikler yalnızca bu sayfada kalır.</small></div>
<div id="costs" aria-live="polite">${table(moneyHead,costRows(baseCosts))}</div><div id="outcome" class="notice">Değişken gider 260 TL / iş. %8 örneğinde sabit gider sonrası aylık 2.000 TL kalıyor.</div>
<p>Komisyon kesinleşen KDV hariç tutardan hesaplanır. Örnek hizmet ve komisyon KDV’si %20, uygulanabildiği varsayılan tevkifat %1. Ödeme giderini platform karşılar. 5.000 TL işte müşteri 6.000 TL öder. %8 örneğinde 400 TL komisyon, 80 TL komisyon KDV’si, 50 TL kesinti ve 5.470 TL uzman aktarımı vardır. Aktarım, uzmanın vergiler sonrası kazancını göstermez. Mali müşavir teyidi yoktur.</p>
<h3>Sabit stres senaryoları · Aylık sonuç</h3>
${table(['İlk varsayımlar','İş / ay','%6','%8','%10'],[0,3,6,9].map(i=>[money[i].label,money[i].n,...money.slice(i,i+3).map((z:any)=>tl(z.monthly))]))}
<p class="footnote">Bu ikinci tablo girişlerden bağımsızdır. Temelde aylık 100 iş, 500.000 TL hizmet hacmi, 40.000 TL %8 komisyon ve 10.000 TL ödeme maliyeti vardır. Diğer giderler öncesi 30.000 TL kalır. Yüksek destek satırında 70 yerine 160 TL, risk satırında iade 100 ve ters ibraz 80 TL alınır. Negatif katkıda hacmi artırmak zararı büyütür. Hesap olası tüm yasal ve işletme maliyetlerini kapsamaz.</p></section>`
const tail=`<section id="plan" class="panel stack blk"><div class="kicker">04 · Yalnızca yerel pilot</div><h2>13–18 kişi-gün, yaklaşık 2–3 hafta</h2>
<p>Çalışan paketin kalan kabul ve düzeltme işleri için bir tam zamanlı geliştirici ve haftada 2–3 gün ürün/test desteği varsayıldı. Tek kişiyle 13–18 iş günü öngörülür. Başlangıç, kaynak ve kararlar sağlandığı gündür. Ekip ve takvim taahhüdü yoktur.</p>
${table(['Çalışma','Zaman','Kişi-gün'],[['Kurum yetkisi ve beş kategoride görevler','Gün 1–3','2–3'],['Kotalar, bekleme süresi, tekrar ilanlar','Gün 3–6','3–4'],['Sahte ödeme, iade ve inceleme','Gün 5–9','3–4'],['Mobil, klavye ve kesinti testleri','Gün 8–12','3–4'],['Kurtarma, tekrar test ve karar güncellemesi','Gün 11–15','2–3']])}
<p>Geçici ad Adil Hizmet. Bütçe, onaylanan kişi-gün × rol bazında günlük maliyetle hesaplanabilir. Marka, bütçe, ekip, başlangıç günü ve yayın sorumluları açık bırakılmıştır. Dış servis veya üretim çalışması dahil edilmemiştir.</p></section>
<section class="panel stack blk" id="durum"><div class="kicker">05 · Teslim ve izleme</div><h2>Çalışan kapsam ve açık riskler</h2>
<p>Talep ve özel araştırma, kurumsal yetki, eşleşme, sürümlü teklif, çift taraflı sözleşme, test ödemesi, aşama takibi, metin dosyası, revizyon, ek kapsam, karşılıklı yorum, destek başvurusu, uyuşmazlık, ayrı görevli ve finans defteri aynı yerel veritabanına bağlıdır.</p>
<div class="notice risk"><b>Kabul 27 açık.</b> Çalışma alanındaki tarayıcı yerel sunucuya ulaşamadı. Ekran şablonları veriyle üretildi. Gerçek mobil yerleşim ve yalnızca klavyeyle uçtan uca kullanım doğrulanmadı. Windows başlatıcı da bu Linux ortamında sınanmadı.</div>
<p>27 kabul ve 9 ek kontrol geçti. Sunucu oturumu, rol ve dosya sınırları, dört bağlantıda üç yuva, iki seçimde tek sözleşme, yinelenmiş ödeme, kısmi iade, hesap denkliği ve yedekten geri yükleme kontrol edildi. 500 taleplik eşleşme deneyi kapasite veya gecikme garantisi vermez.</p>
<details><summary>Yerel test komutları ve kaydedilmiş sonuç</summary><pre>node --test tests/core.test.ts tests/templates.test.ts
node tools/simulate.ts
node tools/timing.ts

${esc(log)}</pre></details>
<h3>Kalan görevler ve kabul ölçütleri</h3>
<ol class="tasks">
<li><b>P0 · Ürün/test rolü.</b> Tarayıcı ve telefon erişimi sağlanınca 320, 390 ve 1366 pikselde talep, teklif, ödeme ve itiraz adımlarını klavyeyle tamamlamak. Kabul 27 için odak, hata, taşma ve geri dönüş kanıtı saklamak.</li>
<li><b>P0 · Ürün sahibi.</b> Davet kotasını, süreleri, doğrudan seçim kuralını ve üç oranı raporla değerlendirmek. Karar gelmeden yeni deney sürümü bağlayıcı olmaz.</li>
<li><b>P1 · Geliştirme ve test rolleri.</b> Oturum kesintisi ve yenileme sonrası taslak tekrarını, aynı işi yeniden açmayı, iki hatırlatmayı ve süre aşımı takibini sınamak. Tek talep, doğru uyarı ve cezalandırılmayan kullanıcı ile kapanır.</li>
<li><b>P1 · Operasyon ve finans rolleri.</b> Şikâyet ataması, riskli tekrar, itiraz edilen yorum, ters ibraz kapanışı ve saklama talebi için ayrı örnek dosya izlemek. Her biri gerekçeli karara ve gerektiğinde denk ters kayda bağlanır.</li>
<li><b>P1 · Ürün araştırması.</b> Gerçek davranış ölçümü ayrıca yetkilendirilirse teklif dakikası, yanıt, sözleşme, erişim ve maliyet eşiklerini önceden tanımlamak. Katılımcı izni ve örneklem yeterli olmadan pazar kararı çıkarmamak.</li>
</ol><p>Yerel hesap değiştirme tüm sentetik rolleri gösterir. Gerçek kimlik, kurumsal yetki, hukuki imza, ödeme, vergi, zararlı dosya taraması ve yasal süre denetimi gerçek hizmet değildir. Yalnızca kurgusal veri kullanılır. Gerçek para kabulü, yayına geçiş, banka seçimi ve canlı sorumluluk atamaları bu kapsamın dışındadır.</p>
<p class="footnote">Paket içinde README, teknik tasarım, API sözleşmeleri, karar kaydı, araştırma ve resmî kaynak bağlantıları, ölçüm sözlüğü ve test matrisi bulunur. Onay sonrasında kalan işlerin adımları, tekrar testi ve geri dönüş planı ayrı iş emrine alınabilir.</p></section>
<section class="panel stack blk" id="viewer"><div class="kicker">06 · Ürün görünümü</div><h2>13 örnek ekran</h2><p>Aşağıdaki seçiciden bir ekran açın. Bu bölüm yerel pilotun aynı şablonlarından alınmış salt okunur bir önizlemedir. İşlemler ZIP içindeki sunucuda çalışır.</p>
<div class="spread shotbar"><select id="screen" aria-label="Örnek ekran seçin">${Object.keys(shots).map((x,n)=>`<option value="${n}">${n+1} / 13 · ${x}</option>`).join('')}</select>
<div class="row"><button id="prev" class="btn light sm">← Önceki</button><button class="btn sm" id="next">Sonraki →</button></div></div>
<div id="gallery">${Object.values(shots).map((html,n)=>`<div class="mockpage" ${n?'hidden':''}>${html.replaceAll('/icons.svg#','#').replaceAll('/mark.svg',logo).replaceAll('data-act=', 'data-example=').replaceAll('id="sort"','').replaceAll('<button ','<button disabled ').replaceAll('<input ','<input disabled ').replaceAll('<textarea ','<textarea disabled ').replaceAll('<select ','<select disabled ').replaceAll('<form ','<div ').replaceAll('</form>','</div>')}</div>`).join('')}</div></section>
<footer class="spread"><b>Adil Hizmet · 23 Aralık 2026</b><a href="#karar">Karar özetine dön ↑</a></footer></div>
<script>
const find=id=>document.getElementById(id),select=find('screen'),pages=[...document.querySelectorAll('.mockpage')]
function view(n){n=(n+pages.length)%pages.length;pages.forEach((el,i)=>el.hidden=i!==n);select.value=n}
select.onchange=()=>view(+select.value)
find('prev').onclick=()=>view(+select.value-1)
find('next').onclick=()=>view(+select.value+1)
const keys=${JSON.stringify(controls.map(x=>x[0]))}
const currency=n=>n.toLocaleString('tr-TR',{maximumFractionDigits:2})+' TL'
function refresh(){
 const amounts=keys.map(k=>+find(k).value)
 if(amounts.some((x,i)=>x<0||x>10000000||!Number.isInteger(x)||!find(keys[i]).value)){find('outcome').textContent='0 ile 10.000.000 arasında tam sayılar girin.';find('costs').hidden=true;return}
 find('costs').hidden=false
 const [base,n,pay,support,acq,refund,risk,fixed]=amounts,total=pay+support+acq+refund+risk
 const rows=[6,8,10].map(percent=>{
 const fee=base*percent,net=base*120-fee-Math.round(fee*.2)-base,unit=fee-total*100
 return ['%'+percent,currency(fee/100),currency(net/100),currency(unit/100),currency((n*unit-fixed*100)/100),unit>0?Math.ceil(fixed*100/unit)+' iş':'Yok']
 })
 document.querySelectorAll('#costs tbody tr').forEach((tr,n)=>Array.from(tr.cells).forEach((c,i)=>c.textContent=rows[n][i]))
 const rate=base&&n?Math.ceil((total*n+fixed)*10000/(base*n))/100:null
 find('outcome').textContent='İş başına değişken gider '+currency(total)+'. '+(rate===null?'Pozitif hizmet bedeli ve adet gerekli.':'Bu hacimde giderleri karşılayan en düşük teorik oran %'+rate.toLocaleString('tr-TR',{maximumFractionDigits:2})+'.')+' Bu oran yalnızca karşılaştırma içindir.'
}
keys.forEach(k=>find(k).oninput=refresh)
find('reset').onclick=()=>{keys.forEach(k=>find(k).value=find(k).defaultValue);refresh()}
refresh()
</script></body></html>`
writeFileSync('reports/Adil_Hizmet_Karar_Raporu.html',overview+tail)
