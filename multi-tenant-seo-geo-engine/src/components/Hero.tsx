import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { THEME_CONFIG } from '../tenant/theme.config.ts';
import { ResponsivePicture } from './ResponsivePicture.tsx';

export function Hero() {
  return (
    <section className="relative overflow-hidden pt-12 pb-20 md:pt-20 md:pb-28">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 items-center">
          {/* Left Col: 7 cols */}
          <div className="lg:col-span-7 space-y-6">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-xs font-mono text-[var(--brand-accent)]">
              <span>{BRAND_CONFIG.address.locality}, {BRAND_CONFIG.address.region}</span>
              <span>•</span>
              <span>Mevzuat Uyumlu &amp; Doğrulanmış E-E-A-T</span>
            </div>

            <h1 className="text-3xl sm:text-4xl md:text-5xl lg:text-6xl font-extrabold tracking-tight text-[var(--brand-ink)] leading-tight">
              {BRAND_CONFIG.name}
            </h1>

            {/* Answer-First GEO Summary */}
            <p
              data-geo-summary="true"
              className="text-base sm:text-lg text-[var(--brand-ink-secondary)] leading-relaxed border-l-2 border-[var(--brand-primary)] pl-4 py-1"
            >
              {BRAND_CONFIG.description}
            </p>

            <div className="flex flex-wrap items-center gap-4 pt-2">
              <a
                href="/iletisim"
                className="px-6 py-3.5 rounded-xl font-semibold text-sm bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white shadow-lg transition-all"
              >
                İletişime Geçin &amp; Randevu Alın
              </a>
              <a
                href="/hizmetlerimiz"
                className="px-6 py-3.5 rounded-xl font-semibold text-sm bg-[var(--brand-surface-card)] hover:bg-[var(--brand-surface)] text-[var(--brand-ink)] border border-[var(--brand-rule)] transition-all"
              >
                Hizmet Alanlarını Keşfedin →
              </a>
            </div>

            <div className="pt-6 border-t border-[var(--brand-rule)] grid grid-cols-3 gap-4 text-center sm:text-left">
              <div>
                <p className="text-xl sm:text-2xl font-bold text-[var(--brand-ink)] font-mono">15+</p>
                <p className="text-xs text-[var(--brand-ink-muted)]">Yıllık Kurumsal Tecrübe</p>
              </div>
              <div>
                <p className="text-xl sm:text-2xl font-bold text-[var(--brand-ink)] font-mono">%100</p>
                <p className="text-xs text-[var(--brand-ink-muted)]">Veri Güvenliği &amp; Gizlilik</p>
              </div>
              <div>
                <p className="text-xl sm:text-2xl font-bold text-[var(--brand-ink)] font-mono">24/7</p>
                <p className="text-xs text-[var(--brand-ink-muted)]">Online Randevu Altyapısı</p>
              </div>
            </div>
          </div>

          {/* Right Col: 5 cols */}
          <div className="lg:col-span-5">
            <div className="relative rounded-3xl overflow-hidden border border-[var(--brand-rule-strong)] shadow-2xl bg-[var(--brand-surface-card)]">
              <ResponsivePicture
                srcBase={THEME_CONFIG.branding.heroImage}
                alt={`${BRAND_CONFIG.name} Karşılama`}
                width={800}
                height={600}
                priority={true}
                className="w-full h-auto object-cover"
              />
              <div className="p-6 bg-[var(--brand-surface-card)] border-t border-[var(--brand-rule)]">
                <p className="text-xs font-mono text-[var(--brand-accent)] uppercase tracking-wider mb-1">
                  Doğrulanmış İletişim (NAP)
                </p>
                <p className="text-sm font-semibold text-[var(--brand-ink)]">
                  {BRAND_CONFIG.address.streetAddress} {BRAND_CONFIG.address.unit}
                </p>
                <p className="text-xs text-[var(--brand-ink-muted)] mt-1">
                  Telefon: {BRAND_CONFIG.phone.display}
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
