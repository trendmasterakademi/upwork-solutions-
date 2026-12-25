import { useState, type FormEvent } from 'react';
import { BRAND_CONFIG } from '../tenant/brand.config.ts';

export function ContactSection() {
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault();
    setSubmitted(true);
  };

  return (
    <section className="py-20 bg-[var(--brand-surface-card)] border-t border-[var(--brand-rule)]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12">
          {/* Col 1: NAP & Hours (5 cols) */}
          <div className="lg:col-span-5 space-y-6">
            <div>
              <p className="text-xs font-mono font-semibold text-[var(--brand-accent)] uppercase tracking-wider mb-2">
                İletişim &amp; Lokasyon
              </p>
              <h2 className="text-3xl font-extrabold text-[var(--brand-ink)] tracking-tight">
                Bizimle İletişime Geçin
              </h2>
              <p className="mt-3 text-sm text-[var(--brand-ink-secondary)]">
                Projeleriniz, danışmanlık ihtiyaçlarınız veya kurum içi değerlendirme talepleriniz için uzman ekibimize ulaşın.
              </p>
            </div>

            <div className="space-y-4 pt-4 text-xs sm:text-sm text-[var(--brand-ink-secondary)] border-t border-[var(--brand-rule)]">
              <div>
                <p className="font-semibold text-[var(--brand-ink)] mb-1">📍 Merkez Adres:</p>
                <p>{BRAND_CONFIG.address.streetAddress} {BRAND_CONFIG.address.unit}</p>
                <p>{BRAND_CONFIG.address.locality} / {BRAND_CONFIG.address.region} - {BRAND_CONFIG.address.postalCode}</p>
              </div>

              <div>
                <p className="font-semibold text-[var(--brand-ink)] mb-1">📞 Telefon:</p>
                <p>
                  Sabit: <a href={`tel:${BRAND_CONFIG.phone.raw}`} className="text-[var(--brand-accent)] hover:underline">{BRAND_CONFIG.phone.display}</a>
                </p>
                <p>
                  Mobil: <a href={`tel:${BRAND_CONFIG.phone.mobileRaw}`} className="text-[var(--brand-accent)] hover:underline">{BRAND_CONFIG.phone.mobileDisplay}</a>
                </p>
              </div>

              <div>
                <p className="font-semibold text-[var(--brand-ink)] mb-1">✉️ E-Posta:</p>
                <a href={`mailto:${BRAND_CONFIG.email}`} className="text-[var(--brand-accent)] hover:underline">
                  {BRAND_CONFIG.email}
                </a>
              </div>

              <div>
                <p className="font-semibold text-[var(--brand-ink)] mb-1">⏰ Çalışma Saatleri:</p>
                <p>Pazartesi – Cuma: 09:00 – 18:00 (Hafta Sonu: Kapalı)</p>
              </div>
            </div>

            <div className="pt-2">
              <a
                href={BRAND_CONFIG.maps.googleMapsUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-2 text-xs font-semibold px-4 py-2.5 rounded-lg bg-[var(--brand-surface)] border border-[var(--brand-rule)] hover:border-[var(--brand-primary-border)] text-[var(--brand-ink)]"
              >
                <span>🗺️ Google Haritalar'da Aç</span>
                <span>↗</span>
              </a>
            </div>
          </div>

          {/* Col 2: Contact Form (7 cols) */}
          <div className="lg:col-span-7">
            <div className="p-8 rounded-2xl bg-[var(--brand-surface)] border border-[var(--brand-rule)]">
              <h3 className="text-xl font-bold text-[var(--brand-ink)] mb-6">
                Danışmanlık Talep Formu
              </h3>

              {submitted ? (
                <div className="p-6 rounded-xl bg-emerald-950 border border-emerald-800 text-emerald-200 text-sm">
                  <p className="font-bold mb-1">✓ Talebiniz Başarıyla Alındı</p>
                  <p>Danışmanlık ekibimiz 1 iş günü içerisinde belirttiğiniz iletişim adresi üzerinden sizinle irtibata geçecektir.</p>
                </div>
              ) : (
                <form onSubmit={handleSubmit} className="space-y-4">
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div>
                      <label htmlFor="name" className="block text-xs font-semibold text-[var(--brand-ink)] mb-1">
                        Adınız &amp; Soyadınız *
                      </label>
                      <input
                        id="name"
                        type="text"
                        required
                        className="w-full px-4 py-2.5 rounded-lg bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] text-sm focus:outline-none focus:border-[var(--brand-primary-border)]"
                      />
                    </div>
                    <div>
                      <label htmlFor="company" className="block text-xs font-semibold text-[var(--brand-ink)] mb-1">
                        Kurum / Şirket Adı
                      </label>
                      <input
                        id="company"
                        type="text"
                        className="w-full px-4 py-2.5 rounded-lg bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] text-sm focus:outline-none focus:border-[var(--brand-primary-border)]"
                      />
                    </div>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div>
                      <label htmlFor="email" className="block text-xs font-semibold text-[var(--brand-ink)] mb-1">
                        E-Posta Adresiniz *
                      </label>
                      <input
                        id="email"
                        type="email"
                        required
                        className="w-full px-4 py-2.5 rounded-lg bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] text-sm focus:outline-none focus:border-[var(--brand-primary-border)]"
                      />
                    </div>
                    <div>
                      <label htmlFor="phone" className="block text-xs font-semibold text-[var(--brand-ink)] mb-1">
                        Telefon Numaranız *
                      </label>
                      <input
                        id="phone"
                        type="tel"
                        required
                        className="w-full px-4 py-2.5 rounded-lg bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] text-sm focus:outline-none focus:border-[var(--brand-primary-border)]"
                      />
                    </div>
                  </div>

                  <div>
                    <label htmlFor="message" className="block text-xs font-semibold text-[var(--brand-ink)] mb-1">
                      Danışmanlık İhtiyacınız veya Mesajınız *
                    </label>
                    <textarea
                      id="message"
                      rows={4}
                      required
                      className="w-full px-4 py-2.5 rounded-lg bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] text-sm focus:outline-none focus:border-[var(--brand-primary-border)]"
                    ></textarea>
                  </div>

                  <div className="text-xs text-[var(--brand-ink-muted)]">
                    Bilgileriniz KVKK Aydınlatma Metni kapsamında korunmakta olup yalnızca talebiniz doğrultusunda kullanılacaktır.
                  </div>

                  <button
                    type="submit"
                    className="w-full py-3.5 px-6 rounded-xl font-semibold text-sm bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white shadow-md transition-all"
                  >
                    Talebi İletin →
                  </button>
                </form>
              )}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
