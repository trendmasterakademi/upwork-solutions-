# Hız, Kalite, SEO/GEO & Güvenlik Teslim Karnesi (`QUALITY_SCORECARD`)

> **Proje:** `[Proje / Marka Adı]` · **Canlı / Önizleme URL:** `[https://...]` · **Tarih:** `[YYYY-AA-GG]`
> **Standart:** `WEBPASS v1.0` — Final Teslimat Kapısı (0 Taviz)

---

## 1. Lighthouse & Core Web Vitals Ölçümleri

| Metrik | Hedef | Mobil Sonuç | Masaüstü Sonuç | Durum |
| :--- | :--- | :---: | :---: | :---: |
| **Performance** | ≥ 95 | `__/100` | `__/100` | `[PASS/FAIL]` |
| **Accessibility** | ≥ 95 | `__/100` | `__/100` | `[PASS/FAIL]` |
| **Best Practices** | ≥ 95 | `__/100` | `__/100` | `[PASS/FAIL]` |
| **SEO** | 100 | `__/100` | `__/100` | `[PASS/FAIL]` |
| **LCP** | < 1.8s | `__s` | `__s` | `[PASS/FAIL]` |
| **CLS** | < 0.05 | `__` | `__` | `[PASS/FAIL]` |

---

## 2. Gerçek Tarayıcı Görsel & Responsive Denetimi (Chrome DevTools)
- [ ] **375px (Mobil):** 0 yatay taşma, tam okunabilirlik, dokunma hedefleri ≥ 44px.
- [ ] **768px (Tablet):** Kırılımlar ve görsel oranlar dengeli.
- [ ] **1440px (Masaüstü):** Tipografi, negatif alan ve ızgara hizalaması kusursuz.
- [ ] **Konsol & Ağ:** 0 JavaScript hatası, 0 kırık görsel/font, 0 başarısız 4xx/5xx istek.

---

## 3. SEO + GEO (AI Arama Görünürlüğü) Doğrulaması
- [ ] Her sayfada benzersiz `title`, `meta description`, `canonical` ve temiz `h1`–`h3` hiyerarşisi.
- [ ] Dinamik / doğrulanmış Open Graph & Twitter sosyal paylaşım kartları.
- [ ] Geçerli `JSON-LD` Schema.org yapısal verisi (0 schema hatası).
- [ ] `sitemap.xml` ve `robots.txt` yayında ve doğrulanmış.
- [ ] **GEO / AI Bot Erişimi:** `GPTBot`, `ClaudeBot`, `PerplexityBot` erişim testi yapıldı; `llms.txt` eklendi.

---

## 4. Güvenlik & Mühendislik Hijyeni
- [ ] HTTP güvenlik başlıkları aktif (`CSP`, `HSTS`, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`).
- [ ] Form/API uç noktalarında sunucu tarafı doğrulama ve rate-limit aktif.
- [ ] Üretim build'i 0 TypeScript hatası, 0 lint hatası, 0 gizli anahtar/token sızıntısı.
- [ ] `Lorem ipsum`, kırık link veya sahte yer tutucu içerik = 0.
