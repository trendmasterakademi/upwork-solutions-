# Kapı 2 — Özgün Tasarım Manifestosu (`DESIGN_BRIEF`)

> **Proje:** `[Proje / Marka Adı]` · **Üretim Hattı:** `[Hat A / Hat B]` · **Tarih:** `[YYYY-AA-GG]`
> **Ön Koşul:** `_research/COMPETITIVE_AUTOPSY.md` tamamlandı.

---

## 1. Sektör-Dışı İlham Referansları (En Az 3)
*(Aynı sektörden site kopyalamak yasak — mimari, editoryal basın, müze, endüstriyel tasarım, Mobbin üst segment uygulamalar.)*
1. `[Referans 1 — neyi alıyoruz: ritim / negatif alan / tipografi ölçeği]`
2. `[Referans 2 — neyi alıyoruz: renk disiplini / etkileşim]`
3. `[Referans 3 — neyi alıyoruz: içerik hiyerarşisi / detay işçiliği]`

---

## 2. Tipografi Mimarisi
- **Display / Başlık Fontu:** `[Özgün seçilen font — Inter/Roboto/Arial varsayılanı YASAK]`
- **Body / Gövde Fontu:** `[Yüksek okunabilirlikli eşleşen font]`
- **Mono / Veri / Etiket Fontu:** `[Sayı, etiket, metadata için — varsa]`
- **Ölçek & Ritim:** `[Örn. Fluid clamp H1, sıkı tracking display, rahat 1.65 gövde line-height]`

---

## 3. Renk Mimarisi & Kontrast (WCAG AA+)
- **Ana Zemin (Canvas):** `#......`
- **Yüzey / Kart (Surface):** `#......`
- **Ana Mürekkep (Primary Ink):** `#......`
- **İkincil Mürekkep (Muted Ink):** `#......`
- **Tek Keskin Vurgu (Accent):** `#......`
- **Çizgi / Ayrım (Hairline):** `#......`

---

## 4. Grid, Negatif Alan & Kompozisyon Kuralları
- **Max Container / Grid:** `[Örn. 12 kolon, asimetrik editoryal kırılımlar, keskin dikey ritim]`
- **Negatif Alan Politikası:** `[Bölümler arası cömert nefes alanı; sıkışık kutu yığını yok]`
- **İmza Görsel Detay (Signature Motif):** `[Siteyi tek bakışta benzersiz kılan 1 yapısal detay]`

---

## 5. Motion & Mikro-Etkileşim Grameri
- **Karakter:** `[Örn. Ağırlıklı mimari akış — sıçrayan oyuncak bounce animasyonları yasak]`
- **Easing & Süre:** `[Örn. cubic-bezier(0.22, 1, 0.36, 1), 220ms–650ms]`
- **Reduced Motion:** `prefers-reduced-motion: reduce` tam destekli.

---

## 6. Medya Sanat Yönü & Ses Tonu
- **Görsel Dil:** `[Editoryal fotoğraf / mimari doku / özel SVG — tek tutarlı palet ve ışık]`
- **Copywriting Tonu:** `[Kısa, somut, özgüvenli insan dili — 0 AI klişesi, 0 Lorem ipsum]`

---

## 7. Anti-Slop & Kapı 3 Onay Kontrolü
- [ ] Sektördeki 5–10 rakibin hiçbirine benzemiyor.
- [ ] Jenerik AI mor-mavi gradyan / glow kart / klişe 3'lü ikon kartı yok.
- [ ] Canlı tarayıcıda **Hero + Stil Tahtası (Style Tile)** oluşturuldu ve onaylandı.
