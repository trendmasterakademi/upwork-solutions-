# Ürün gereksinimleri ve teknik kararlar

## Kullanıcı akışı

Talep sahibi araştırma sırasında örnek fiyat aralığının varsayım olduğunu görür. Talep başlatma ve kapsam kaydetme ayrı adımlardır. Bütçe belirsizse ücretli keşif taslağı açılabilir. Açık tarihsiz, düşük ayrıntılı ya da karar yetkisi teyitsiz iş yayınlanmaz. Kapsam ve bütçe uzmanların zamanını korumak, dil ve takvim teslim edilebilirliği kontrol etmek için kullanılır. İlk müşteri ve yeni uzman, sırf geçmişi eksik diye elenmez. Ücretsiz örnek teslim istenmemeli. Görülürse ihlal bildirimi ve insan incelemesi sunulur.

Ana ekran, araştırma, talep ayrıntısı ve karşılaştırma müşteriye aittir. Davet, ücretsiz teklif, müsaitlik ve fırsat geçmişi uzmanındır. Projede iki taraf sürümü ve ayrı maliyetleri görür. Karşılıklı onay, temsili ödeme, çalışma, teslim, inceleme ve yorum sırasıyla ilerler. Doğrudan davet yalnızca açık dağıtımı kapatınca veya ilk yayında yapılır. Aynı talep kimliğine bağlı tek sözleşme sınırı korunur. Mevcut otomatik davet geçmişteki gerçek maruziyet olarak kalır. Yeni doğrudan davetler fırsat sayacına alınmaz.

Tasarım bileşenleri talep kartı, bildirim alanı, süre etiketi, açıklamalı durum, adımlı form, uzman kartı, sürüm ayrıntısı, mali döküm, dosya ve karar kaydıdır. Türkçe ve TRY örneğinde saatler İstanbul zamanıyla görünür. İngilizce çeviri kaynağı, ülke adresleri ve kur uyarlamaları açık. Mobilde tek sütun, masaüstünde ana akış ve yardımcı sütun vardır. Yerel yazı tipleri dışında kaynak isteği yoktur. Yerleşim, hata bölgesi, yükleme metni, görünür odak, etiket ve yerleşik diyalog kullanılır. Fiilî klavye ve telefon kontrolü açık. Tarihler otomatik yenileme veya “Yenile” ile yeniden sorgulanır. Bir kullanıcı çoklu sekmede rol değiştirirse eski CSRF ile yazım reddedilir.

## Eşleştirme sözlüğü

|Bileşen|Deneydeki 0–1 girdisi|Ağırlık|
|---|---|---:|
|Beceri|Aynı kategori ve zorunlu kanıt gerekli. Zorunlu beceri yoksa 0. Sentetik kısmi uyum 0,55–1. Saha için doğrulanan gerekli beceri sayısı / istenen beceri sayısı ölçülecek.|55|
|Alan|Deneyim aranmıyorsa herkese 1. Özel alan istenen sentetik taleplerde 0–1. Sahada geçerli referansla değerlendirilecek.|20|
|Takvim|Örnekte tam uyum 1. Yük deneyinde 0, 0,25, 0,5, 0,75 veya 1. Sahada uygun gün / gereken gün, üst sınır 1.|15|
|Dil|İstenen iletişim dilinin bulunması 1, yokluğu 0 ve eleme.|10|

Ön koşullar ayrıca müsaitlik, kapasite, uzaktan çalışma, gerekli belge, engel ve örtüşen bütçeyi kapsar. Fiyatın ucuzluğu puanı artırmaz. Yerel örnekte çıkar çatışması kendi hesabı ve kısıt bayrağıyla sınırlıdır. Gerçek belge, ilişkili taraf, tatil ve zaman dilimi denetimi açık kalır.

- M ağırlıklı toplamdır. Otomatik davet eşiği 70. Q = 100 × (3,75 + Σ((yıldız − 1)/4)) / (5 + n). Yıldız, işin üç boyutunun ortalamasıdır. Yalnızca kapanmış işte müşterinin yayımlanmış tek yorumu sayılır. Önsel Q=75 profilde gerçek yıldız oluşturmaz.
- F = 100 × (1 − (E+1)/(O+2)). O ve E, önceki 28 günde aynı iş düzeyi ve kategorideki uygunluk ve otomatik davet sayılarıdır. Her talep ve aday için tek anlık görüntü, tek davet. Olay penceresi uygunluğun kaydedildiği ana göre çalışır. Dönem sonu sınırındaki geç davetleri ayrıca izlemek gerekir.
- S = 0,75M + 0,15Q + 0,10F. M=80, Q=75, O=10 ve E=2 için F=75, S=78,75. Eşitlik talep ve uzman kimliğinin sabit özetiyle çözülür. En yüksek M'den 10 puandan fazla uzak olmayan, işi 3'ten az veya F'si medyanın üzerindeki adaylar için ilk yer F ve S ile ayrılır. Sonraki yerler S kullanır. Davetin reddi veya sessizlik Q'yu düşürmez.
- Yeni talep, açık yer ve toplam aday sayısı ayrı izlenir. İlk tekliften sonra yarı sürede tek hatırlatma, 24 saatte duraklama örneği bulunur. Süre uzatılmadan yeniden teyit edilebilir. 72 saat dolunca yeni davet kapanır. Sonraki 48 saat yalnızca seçime ayrılır. İki ek teyit hatırlatması, tatil takvimi ve seri ilan kontrolü saha öncesi tasarlanacak.

## Mimari karar kaydı

1. Boş çalışma alanında tek süreçte Node.js 24, yerleşik TypeScript çalıştırma ve SQLite seçildi. Yerel kurulumda paket indirme, dış hesap ve ağ veritabanı gereksinimini kaldırır. Next.js, PostgreSQL ve Prisma önerisi saha için tekrar değerlendirilmeli. SQLite dosyası çok sunuculu dağıtım veya gerçek yük için sınanmadı. Geçişte benzersiz indeksler ve işlem testleri aynı kalır.
2. `src/001.sql` ilk sürüm. Birincil ve yabancı anahtarlar nesne sahipliğini talep, sözleşme ve aşama üzerinden taşır. Kimlik için user, organization, membership, role, verification. Uzman için provider_profile, skill, portfolio_evidence ve availability, capacity görünümleri. request_version ve intent_confirmation teyitli içeriği tutar. match_run ve candidate_score ile eligibility_snapshot geçmişi tekilleştirir. invitation başına bir proposal ve çoklu proposal_version. Her talebe tek contract, sürümler ve kabul kayıtları. project → milestone → deliverable. Değişiklik, mesaj, dosya ve bildirim ayrı. Ödeme, olay, defter, hak ediş, iade, ters ibraz ve karar kanıtları ayrı tablolardadır. Erişim ve kısıtlamaların kaydı audit_event, moderation_action, consent_record ve data_request içindedir. Kişisel kimlik belgesi yoktur.
3. `BEGIN IMMEDIATE` ile davet, seçim, onay, tahsilat, zamanlayıcı ve iade seri yazılır. Kilit 5 saniyede açılamazsa işlem geri alınır. Benzersiz (rid,uid), (rid,v,uid), (uid,k), olay kimliği ve defter referansı tekrarı engeller. Türetilebilir durumlar sunucudan okunur. Aynı işlem anahtarı ve aynı gövde kayıtlı yanıtı döndürür. Farklı gövde 409 üretir. İstemcide ilk talep adımları yeniden yükleme sonrası anahtar tutmaz. Sunucu koruması için anahtarın aynen korunması gerekir.
4. Kalıcı outbox zamanı gelen görevleri 15 saniyede ve durum okumasında işletir. Bildirimler uygulama içi tablodadır. Çalışan süreç kapalıyken görevler bir sonraki açılışta ele alınır. Gecikmiş teslim için müşteri iade incelemesi açabilir. Otomatik kabul yoktur.
5. Sadece deneme rolü. 127.0.0.1, rastgele açılış anahtarı ve 2 saatlik HttpOnly, SameSite=Strict oturumu. Yazmada Origin, gövde boyutu, oturum, CSRF, rol ve sahiplik kontrolü. Hız sınırı yerel sürece dakikada 600 istektir. Yönetici, finans ve operasyon farklı hesap görünümüne sahiptir. Demo değiştiricisi kullanıcının tüm örnek rollere geçmesine izin verir. Canlı kimlik güvencesi sağlamaz.

## Durum ve geçişler

|Nesne|Geçiş ve yetki|Ön koşul ve başarısızlık|
|---|---|---|
|Talep|Sahibi taslak / araştırma → teyit → açık → karşılaştırma. Sonra sözleşme, finansman, çalışma, inceleme, tamamlanma veya itiraz.|Eksikler 422, yanlış sıra 409. Duraklatma ayrı bayraktır. İptal ve süre sonu dağıtımı kapatır.|
|Davet|Sistem → açık. Uzman → ret, teklif veya geri çekme. Müşteri → kapatma ve seçim. Saat → süre sonu.|Yuva ve toplam aday kontrolü aynı işlemde. Müsaitlik ve kapasite seçimde yeniden sınanır.|
|Teklif|Uzman → sürümlü açık teklif. Sahibi → kapalı veya seçili.|Seçilen sürüm güncel olmalıdır. Rakip okuması 403 ve olay kaydı.|
|Sözleşme|İki taraf onayı → aktif. Uyuşmazlık → askıda. Karar → etkin, kapanmış veya iptal.|Kabul, kullanıcı ve sürüm başına tektir. Ek işte uzmanın fiyat teklifi ve alıcının açık kabulü yeni sürüm oluşturur.|
|Aşama|Bekliyor → ödemeye hazır → çalışılıyor → inceleme → düzeltme veya kabul.|Aşama başına ayrı sahte tahsilat. Kabul edilen teslim değişmez. Kusur revizyon kotasını tüketmez.|
|Ödeme|Bekliyor → başarısız, belirsiz veya doğrulanmış → kısmi ya da tam iade.|İmza, sıra, tutar ve para birimi ön koşuldur. Tekrar kayıt üretmez. Ters ibraz incelemesi ayrı bekler.|
|İtiraz|Taraf → açık. Operasyon → gerekçeli karar. İki taraf kabulü veya farklı görevli incelemesi → kapanış.|İkinci görevli ilk karar sahibiyse 403. Kısmi iade ve kalan hak ediş birlikte hesaplanır.|

Her değişiklikte işlem zamanı ve aktör kaydedilir. Teslim, davet ve teklif sürümleri saklanır. Mali düzeltmeler ters kayıttır. Denetim günlüğü yerelde fiziksel değişikliğe karşı korumalı değildir.

## HTTP sözleşmesi

Kök `/api/`. JSON. Başarılı istekler 200. Hatalar `{"error":"açıklama"}` biçiminde, 400 bozuk JSON, 401 oturum, 403 yetki veya imza, 404 nesne, 409 durum ve tekrar çakışması, 413 boyut, 415 tür, 422 doğrulama, 429 hız sınırı. `GET state` içindeki csrf değeri `X-CSRF` başlığıyla gönderilir. İşlem uçları `Idempotency-Key` ister. Her yazmada aynı köken gerekir, yalnızca imzalı webhook hariç. Tutarlar tam sayı kuruştur. Kimlikler sayısal, kullanıcı kodu metindir. Aşağıdaki satırlarda özel olarak belirtilmedikçe POST ve rid gerekir.

|Uç|Girdi|Yetki ve sonuç|
|---|---|---|
|local, switch, logout|token veya uid, çıkışta boş nesne|Yerel deneme anahtarıyla oturum. Rol değişikliği CSRF'yi yeniler.|
|GET state, GET proposal?id=|Oturum, teklif kimliği|Rol görünümü. Teklif yalnızca taraflara.|
|save, publish|İsteğe bağlı rid, category, title, scope, pages, integration, content, delivery, min, max, target, level. Yayın için confirm, authority ve isteğe bağlı direct.|Sahip taslak açar, teyitle yayınlar.|
|pause, resume, cancel, direct|rid. Doğrudan işlemde uid ve reason|Sahip, izinli durum.|
|decline, withdraw, close|inv|İlk ikisi davetli, sonuncusu müşteri.|
|offer|inv, price, initial, days, revisions, scope, phase, except, example|Davetli, açık zaman.|
|select|inv, v, terms, code, repo, setup, external, oss, care|Müşteri, geçerli sürüm ve kapasite.|
|sign, pay|v ve accept. Ödeme için mid, scenario|Taraflar imza. Müşteri screen, success, failed, unknown veya query.|
|webhook|id, mid, seq, kind, gross, currency ve X-Signature|Sadece deneme bağdaştırıcısı. Ham JSON karşılığı HMAC doğrulaması. Gerçek kuruluş anahtarı yok.|
|deliver, revise, accept|mid. Teslim note ve isteğe bağlı file={name,content}. Revizyon note ve bug. Kabul v.|Uzman teslim, sahip düzeltme ve kabul.|
|extra, price, approve, reject|note. Fiyat için change, price, days. Kabul change, price. Ret change.|Müşteri ister, uzman sunar, müşteri onaylar.|
|message, dispute, evidence, appeal, agree|note, kanıtta file isteğe bağlı. Anlaşmada sadece rid.|Sözleşme tarafları.|
|judge, resolve|base, note|Yetkili operasyon, ikinci kişi farklı.|
|refund, chargeback|mid, note. İadede base|Finans, kabul edilmiş aşama.|
|review|quality, communication, scope 1–5 ve note|Tamamlanmış iş, taraf başına bir kayıt.|
|ticket, GET file?t=|file kimliği, tek kullanımlık bilet|Taraf veya açık dosyaya bakan operasyon. 60 saniye.|
|availability, bio|available veya lo, hi, capacity, example|Uzman, kendi profili. rid yok.|
|data, help|kind, note|Oturum sahibi başvuru. Kimlik ve saklama incelemesi kuyruğu.|
|restrict, policy, verify|uid, hours, note veya slots, maxInvites, commission (baz puan), inviteHours, note veya evidence, approve, note|Yönetim süreli kısıt ve yeni sürüm. Operasyon kanıt doğrular.|

## Finans ve kurtarma

Ödemeyi açan gösterge sunucunun doğruladığı olaydır. Her aşamada tahsilat ve bekleyen karşılığı dengelenir. Kabulde bekleyen tutar kapanır, uzman, komisyon, komisyon KDV’si ve vergi ayrı alt hesaplarda oluşur. Hizmet KDV’si matrah ve brütten izlenir. İade, kalan matrahın yeniden hesaplanmasıyla kuruş hassasiyetinde eski ve yeni tutarın farkını ters işler. Ters ibraz kaydı inceleme açar, banka sonucunu kendiliğinden varsaymaz. Bilinmeyen senaryodaki sorgu yerel kurgudur.

Yedek için sunucuyu kapatıp data klasörünü WAL ve SHM dâhil birlikte kopyalayın. Geri dönerken mevcut klasörü arşivleyin. Önce ayrı bir dizinde yedekten açın, SQLite integrity_check ve foreign_key_check sonuçlarını, proje durumunu ve finans toplamını doğrulayın. Ek 03 testi çevrimiçi SQLite backup kopyasını tekrar açar. Canlı sistemde erişim sınırlı şifreli yedek, kurtarma hedefleri ve dönüş tatbikatını güvenlik sorumlusu belirlemeli.
