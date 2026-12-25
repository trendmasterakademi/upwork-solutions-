# SEO + GEO + Güvenlik Çekirdek Mühendislik Omurgası (`_Core_Web_Engine`)

Her projede (en basit blog dahil) görsel tasarım sıfırdan özgün kurulurken aşağıdaki görünmeyen mühendislik katmanı eksiksiz uygulanır:

## 1. Teknik SEO Tabanı
- Her rota için benzersiz `<title>` (50–60 karakter) ve `<meta name="description">` (140–155 karakter).
- Mutlak `canonical` URL ve temiz, anlamlı URL slug yapısı.
- Sayfa başına tek `<h1>`, kesintisiz `<h2>` → `<h3>` semantik hiyerarşi.
- Open Graph (`og:title`, `og:description`, `og:image` 1200×630, `og:type`, `og:url`) ve `twitter:card = summary_large_image`.
- Dinamik `sitemap.xml` ve `robots.txt`.
- Sayfa tipine uygun geçerli **JSON-LD Schema**: `Organization` / `LocalBusiness` / `WebSite` / `Article` / `BreadcrumbList` / `FAQPage` / `SoftwareApplication`.

## 2. GEO (Generative Engine Optimization — AI Arama Hazırlığı)
- Kritik bilgi ve değer önerisi JS-only gizli bloklara değil, SSR/SSG ile doğrudan ham HTML'e işlenir.
- `robots.txt` üzerinde müşteri aksini istemedikçe `GPTBot`, `ClaudeBot`, `PerplexityBot`, `OAI-SearchBot` erişimi açık tutulur.
- Kök dizine temiz, makinece okunabilir `/llms.txt` eklenir (marka özeti, hizmetler, temel URL haritası, iletişim).
- Yayından önce AI tarayıcı görünürlüğü (`Why Won't AI` veya doğrudan crawler testi) doğrulanır.

## 3. Performans & Medya Disiplini
- Tüm görseller `AVIF`/`WebP`, açık `width`/`height` (sıfır layout shift).
- Yalnızca Hero/LCP görselinde `priority` / `fetchpriority="high"`; alt görsellerde `loading="lazy"`.
- Fontlar `next/font` veya self-hosted WOFF2 + `font-display: swap` + subsetting (harici yavaş CDN zinciri yok).
- Üçüncü parti scriptler minimumda ve ertelenmiş (`defer` / worker).

## 4. HTTP Güvenlik Başlıkları (Next.js `next.config` / Cloudflare `_headers` / `vercel.json`)
```text
Strict-Transport-Security: max-age=63072000; includeSubDomains; preload
X-Frame-Options: DENY
X-Content-Type-Options: nosniff
Referrer-Policy: strict-origin-when-cross-origin
Permissions-Policy: camera=(), microphone=(), geolocation=()
Content-Security-Policy: (projeye özel sıkı allowlist)
```
- Tüm formlarda ve API uç noktalarında sunucu tarafı şema doğrulama (Zod vb.), honeypot/Turnstile veya rate-limit uygulanır.
- Hiçbir gizli anahtar `NEXT_PUBLIC_` / `VITE_` ile istemciye sızdırılmaz.
