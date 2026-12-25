# Yeni Müşteri Projesi — 3 Soruluk Mimari Kalibrasyon Protokolü

Yeni bir müşteri projesinde ilk `/plan` oturumuna başlamadan önce yalnızca şu 3 stratejik karar kilitlenir; ardından tüm `WEBPASS` + `ARCHITECTURE_SSOT` boru hattı otomatik tetiklenir:

1. **Hedef Pazar, Veri Yerleşimi & Faturalaşma Rejimi:**
   - Yalnızca Türkiye içi mi? (`iyzico X-IYZ-SIGNATURE-V3 + PayTR`, `Geliver`, `Paraşüt v4 / QNB e-Fatura`, `İYS`, `KVKK 2026/347` + TR barındırma veya KVKK m.9 5 iş günü Standart Sözleşme)
   - Global SaaS / Dijital satış mı? (`Paddle Billing MoR` veya müşterinin kendi `Stripe` hesabı)
   - Türkiye çıkışlı sınır ötesi fiziksel ihracat mı? (`iyzico + Stripe`, `ShipEntegra / Navlungo` + 1 Kasım 2026 AB PID gümrük otomasyonu)
   - Ödeme/fatura gerektirmeyen vitrin, kurumsal veya editorial/blog mu? (`Hat A` — Astro / Next.js 16 SSG/ISR)

2. **Kiracı & Üyelik Topolojisi:**
   - Üyeliksiz vitrin / içerik sitesi mi?
   - Tek markalı B2C üyelik mi?
   - Çok kiracılı B2B organizasyon / SaaS paneli mi? (`Better Auth organization + Drizzle ORM + PostgreSQL RLS`)
   - Komisyon kesip alt satıcılara hakediş dağıtan çok satıcılı pazaryeri mi? (`iyzico subMerchant` / `Stripe Connect`)

3. **Görsel Arketip & Marka Varlıkları (Sıfır-AI Kapısı):**
   - Müşterinin mevcut Figma kütüphanesi var mı? (`@figma/code-connect v2.1+`)
   - Sıfırdan `COMPETITIVE_AUTOPSY.md` + `DESIGN_BRIEF.md` + OKLCH `tokens.json` üretilecekse ana görsel arketip hangisi?
     - *Sessiz Lüks / Editoryal Perakende*
     - *Yüksek Veri Yoğunluklu Teknik Fintech & B2B Paneli*
     - *Endüstriyel Kurumsal Yatırım Platformu*
     - *Sıcak Dokunsal Tüketici Markası*
     - *(veya sektör-dışı özel arketip)*
