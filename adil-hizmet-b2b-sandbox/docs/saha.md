# Yerel pilot kapsamı, efor ve takip

## Önerilen takvim

Aşağıdaki efor, çalışan yerel paketi kabul edilebilir deneme sürümüne getirmek ve bulgularını kapatmak için ileriye dönük tahmindir. Fiilen harcanan süreyi göstermez. Ekip, başlangıç günü, günlük ücret ve bütçe henüz belirlenmedi. Bir tam zamanlı geliştirici ve haftada 2–3 gün ayırabilen bir ürün/test uzmanı, paralel çalışabilirse 2–3 hafta öngörülür. Tek kişi için 13–18 iş günü. İlk gün T, kabul ve ekibe erişim sonrasındaki ilk iş günüdür.

|Dönem|Kapsam|Efor|Çıkış ölçütü|
|---|---|---:|---|
|T+0–2|Kategoriler, kurum onayı, kapsam ve kullanıcı görevi testleri|2–3 kişi-gün|Beş havuzda örnek iş yayınlanması ve yetkisiz kurumun reddi|
|T+2–5|Eşleştirme, zaman, teklif sürümleri, doğrudan seçim ve seri talep kontrolü|3–4 kişi-gün|Kota ve yeniden deneme sınırlarının doğrulanması, sonuçların karara sunulması|
|T+4–8|Sahte ödeme, ek iş, dosya erişimi, kısmi hak ediş, iade ve itiraz|3–4 kişi-gün|Belirsiz olaylar ve sıralama sorunlarında tek finansal etki|
|T+7–11|Mobil ve klavye testi, erişilebilirlik düzeltmesi, oturum kesilmesi|3–4 kişi-gün|Kabul 27'nin gerçek tarayıcı kanıtı ve yeniden test|
|T+10–14|Geri yükleme, güvenlik kontrolü, tekrar test ve karar güncellemesi|2–3 kişi-gün|Ölçüm dosyaları, kapanmamış riskler ve kullanıcı kararı|

Bütçe formülü, her rolün kişi-günü ile onaylı günlük ücretinin çarpımlarının toplamıdır. Varsayımsal işlem maliyetleri proje bütçesine eklenmez. Gerçek ödeme ve canlı yayın bu süreye dahil değildir. Kullanıcı kararı beklenen günler takvimi uzatabilir.

## Görüşme planı

Sahaya çağrı veya mesaj yok. İzin alınırsa ilk turda kategori başına bir yeni ve bir deneyimli uzman ile iki kurumsal karar verici hedeflenebilir. Bu 20 kişi araştırma taslağıdır. 30 doğrulanmış uzman ve 15 gerçek talep yalnızca ileride karar verilebilecek ayrı bir kohort örneğidir.

- 20 dakikalık görevde uzman daveti inceleyip ücret ve kesintiyi açıklasın, teklif hazırlasın, uygun değilse kapatsın. Son 30 günde kaç ücretli teklif, toplam harcama, aktif dakika, kazanılan ve tahsil edilen iş, yanıt almayan talep sayısı sorulsun.
- Kurumsal alıcı önce araştırma, sonra kapsam ve yetki onayı, karşılaştırma ve ek iş talebi denesin. Görev süresi, anlamadığı maliyet, seçim güveni (1–5), bütçenin ne zaman netleştiği ve vazgeçme nedeni kaydedilsin.
- Her görevde izin, anonim kod, rol, kategori, cihaz, kural sürümü, süre, hata ve sonuç tutulur. Görüşme kayıt izni ayrıca sorulur. Gizli iş bilgisi alınmaz. Küçük gruplarla pazara genelleme yapılmaz.

## Ölçüm sözlüğü

Tekilleştirme anahtarları talep, teklif, sözleşme ve aşama kimlikleridir. Aynı teklifin sürümleri bir kez sayılır. İptal, süresi dolan ve bekleyenler ayrı gösterilir. İptali ilk kohorttan düşürerek oran yükseltilmez. Payda yoksa sonuç “ölçülemedi”. Gecikme verisinde gözlem sonuna kadar olay görmeyen sayısı, ortanca ve p90 ayrı verilir. Dış raporda 10'dan küçük gerçek gruplar birleştirilir veya bastırılır. Bu eşik bir deneme önerisidir.

|Gösterge|Tanım|
|---|---|
|Teyit oranı|verified / started, farklı talep|
|İşe dönüşüm|İki imzalı contract / verified, aynı kohort|
|İlk teklif süresi|İlk geçerli proposal zamanı − verified zamanı|
|Teklifin işe dönüşmesi|Seçilen farklı teklifler / geçerli farklı teklifler|
|İlk davet ve iş|İlk otomatik davet veya imzalı iş − ilk uygunluk zamanı|
|Fırsat erişimi|Aynı havuzdaki tekil otomatik davet / uygun talep, doğrudanlar ayrı|
|Tamamlama|completed / ilk ödemesi doğrulanan proje|
|İptal ve uyuşmazlık|İlgili olay / başlayan işler, neden ve sorumluya göre. İtiraz açılışından kapanışa saat.|
|Edinme maliyeti|Uzman gideri / ilk aktif uzman. Müşteri gideri / ilk sözleşme yapan işletme. Tekrar müşteri ayrıca izlenir.|
|İşlem hacmi|Kesinleşen KDV hariç aşama bedeli − iade edilen matrah|
|Katkı|KDV hariç komisyon − ödeme − destek − iade ve ters ibraz riski. Edinim sonrası katkıda siparişe paylaştırılan edinim maliyeti ayrıca düşülür.|
|Başabaş|Sabit gider / pozitif edinim sonrası birim katkı, yukarı yuvarlanır. Sıfır ve altında sonlu eşik yok.|
|Teklif yükü|Ücret toplamı 0 TL. Tekil teklif başına aktif dakika, yanıtsız teklifler ve sonuçlanan iş başına süre ayrıca izlenir.|

Yerel metric tablosu ana olayları tutar. Kaynak ve insan davranışı verisi yoktur. Simülasyon gerçek işe dönüşüm, edinim maliyeti veya kârlılık kanıtı üretmez. Doğrulanmış talep, uygun uzman ve tamamlanan gerçek işlem adedi mevcut değildir.

## Deney düzeni ve edinim

Dört haftalık ölçüm önerisi onaya bağlıdır. İlk hafta davranış tabanı, ikinci hafta yalnızca davet kotası, üçüncü hafta yalnızca niyet teyidi, dördüncü hafta yalnızca komisyonun anlaşılabilirliği sınanabilir. Her deneyi eş dönemli kontrolle, kategori ve kıdeme göre dengeleyin. Başlangıç ve bitiş zamanını, örneklem büyüklüğünü ve kabul edilebilir farkı önceden belirleyin. Örneklem yetmiyorsa karar vermeyin. Yanlış erişim, çift kayıt veya açık ücret çıkarsa durdurun, önceki sürüme yeni işler için dönün. Mevcut sözleşmeler kendi sürümünde kalır. Gerçek müşteri çalışması şu aşamada planın dışındadır.

Talep sahibi ile uzman edinimi ayrı raporlanır. /web-sitesi, /e-ticaret, /ozel-yazilim, /mobil-uygulama ve /ui-ux yalnızca ileride değerlendirilebilecek içerik yollarıdır. Aynı içeriği şehir adlarıyla çoğaltmayın. Her sayfada kapsam, hariç işler, teslim örneği, gerçek bölge ve hangi aşamada paylaşım yapıldığı açıklanır. Organik sorgu görünürlüğünü nitelikli taleple, yapay zekâ yanıtlarında kaynak görünümünü aynı soru paneliyle ayrı izleyin. Gelecekte kampanya onayı alınırsa arama ortakları, görüntülü genişletme ve otomatik uygulama kapalı kontrol edilir. Konumda fiziksel veya düzenli bulunma seçeneği kullanılır. Nitelikli talep ve sözleşme arasından yeterli hacimli tek ana hedef seçilir. Form başlangıcı yalnızca gözlemdir, özel hedefe girmez. “Ücretsiz kod örneği”, “iş ilanı”, “maaş” gibi sorguların ticari alıcı trafiğini etkileyip etkilemediği gerçek arama terimi ve açılış sayfasıyla sınanır. Hesap, lokasyon, bütçe, hedef edinim maliyeti ve reklam izni olmadan gönderim ve harcama yapılmaz.

## Yerel işletim ve kapsam dışı riskler

- Finans denemesinde her gün açılışta işlem, olay, iade ve defter toplamını karşılaştırın. Fark varsa işlem numarasını saklayıp otomatik ilerlemeyi durdurun. İhtilaflı aşamayı ayrı inceleyin. Kurum hareketi, iş günü tetikleyicisi ve ikinci onay burada simüle edilmiş sayılmaz.
- Operasyon denemesinde yeni dosyayı 1 iş günü içinde ilk incelemeye almak ve 2 iş gününde durum bilgisi vermek yalnızca kapasite önerisidir. Gerekçe, iki tarafın kanıtı, karar ve farklı itiraz inceleyicisi kaydedilir. İnceleme ataması, gecikme alarmı ve riskli tekrar taraması açık.
- Gizli kart, kimlik veya banka verisi toplamayın. Yerel dosyalar sadece küçük düz metin, DB içi özel alan ve süreli biletle sınırlı. Canlı depoda tür doğrulaması, karantina ve içerik taraması gerekir. Hesap güvenliğinde kişiye özgü kimlik, yönetici için MFA, HTTPS, Secure çerez, oturum iptali, asgari yetki ve yetkili erişim günlükleri gereklidir.
- Veri sızıntısı veya beklenmeyen para etkisinde denemeyi durdurun, örnek veriyi ayırın, kayıtları koruyun, etkilenmiş sürümleri saptayın. Yedeği ayrı dizinde açıp bütünlük ve defter kontrolünden sonra tekrar test edin. Sorumlu isimleri açık bırakıldı.
- Gelecekte ayrıca karar verilirse kontrol başlıkları 6563 ve ETBİS, KEP, 6493 izin sınırı, 6698 aydınlatma ve saklama, yurt dışı aktarım, sözleşme ve fikri haklar, satıcı belgesi, KDV ve tevkifat, rekabet, çalışma ilişkisi, İYS, destek ve güvenliktir. Tüketicilere açılacaksa ön bilgilendirme, ödeme yükümlülüğü, cayma ve iade ayrıca incelenir. Her yeni ülke için mevzuat ve dil değerlendirmesi ayrı yapılır. Hukuki uygunluk veya canlıya hazırlık beyanı yoktur.
