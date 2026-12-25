import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { THEME_CONFIG } from '../tenant/theme.config.ts';
import { ALL_SERVICE_HUBS } from '../tenant/clusters.config.ts';
import { getSectorPreset } from '../engine/presets/index.ts';

export function Footer() {
  const preset = getSectorPreset(BRAND_CONFIG.preset);

  return (
    <footer className="w-full bg-[var(--brand-surface-dark)] border-t border-[var(--brand-rule)] text-[var(--brand-ink-secondary)] text-sm mt-20">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-16">
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-10">
          {/* Col 1: Brand & NAP */}
          <div className="space-y-4">
            <div className="flex items-center gap-3">
              <img
                src={THEME_CONFIG.branding.logoPath}
                alt={BRAND_CONFIG.name}
                width={36}
                height={36}
                className="w-9 h-9 object-contain rounded-lg"
              />
              <span className="font-bold text-lg text-[var(--brand-ink)]">
                {BRAND_CONFIG.name}
              </span>
            </div>
            <p className="text-xs leading-relaxed text-[var(--brand-ink-muted)]">
              {BRAND_CONFIG.description}
            </p>
            <div className="text-xs space-y-1 text-[var(--brand-ink-secondary)] pt-2">
              <p>📍 {BRAND_CONFIG.address.streetAddress} {BRAND_CONFIG.address.unit}</p>
              <p>{BRAND_CONFIG.address.locality} / {BRAND_CONFIG.address.region} - {BRAND_CONFIG.address.postalCode}</p>
              <p>📞 <a href={`tel:${BRAND_CONFIG.phone.raw}`} className="hover:text-[var(--brand-accent)]">{BRAND_CONFIG.phone.display}</a></p>
              <p>✉️ <a href={`mailto:${BRAND_CONFIG.email}`} className="hover:text-[var(--brand-accent)]">{BRAND_CONFIG.email}</a></p>
            </div>
          </div>

          {/* Col 2: Services / Clusters */}
          <div>
            <h4 className="font-semibold text-[var(--brand-ink)] mb-4 text-base">Hizmetlerimiz</h4>
            <ul className="space-y-2 text-xs sm:text-sm">
              {ALL_SERVICE_HUBS.map((hub) => (
                <li key={hub.id}>
                  <a href={hub.path} className="hover:text-[var(--brand-accent)] transition-colors">
                    {hub.shortTitle}
                  </a>
                </li>
              ))}
              <li>
                <a href="/hizmetlerimiz" className="hover:text-[var(--brand-accent)] transition-colors font-medium">
                  Tüm Hizmetler →
                </a>
              </li>
            </ul>
          </div>

          {/* Col 3: Quick Links & Guides */}
          <div>
            <h4 className="font-semibold text-[var(--brand-ink)] mb-4 text-base">Kurumsal & Rehberler</h4>
            <ul className="space-y-2 text-xs sm:text-sm">
              <li><a href="/hakkimizda" className="hover:text-[var(--brand-accent)]">Hakkımızda</a></li>
              <li><a href="/ekibimiz" className="hover:text-[var(--brand-accent)]">Uzman Kadromuz</a></li>
              <li><a href="/blog" className="hover:text-[var(--brand-accent)]">Bilgi Merkezi & Rehberler</a></li>
              <li><a href="/musteri-rehberi" className="hover:text-[var(--brand-accent)]">Müşteri Süreç Rehberi</a></li>
              <li><a href="/editoryal-ve-etik-ilkeler" className="hover:text-[var(--brand-accent)]">Editoryal İlkeler</a></li>
              <li><a href="/iletisim" className="hover:text-[var(--brand-accent)]">İletişim & Lokasyon</a></li>
            </ul>
          </div>

          {/* Col 4: Regulatory Standard & Policies */}
          <div>
            <h4 className="font-semibold text-[var(--brand-ink)] mb-4 text-base">Yasal Uyum & Standartlar</h4>
            <div className="p-3 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] mb-4 text-xs">
              <span className="block text-[var(--brand-accent)] font-semibold mb-1">Mevzuat Güvencesi:</span>
              <p className="text-[var(--brand-ink-muted)] leading-tight">{preset.regulatory.standardName}</p>
            </div>
            <ul className="space-y-1.5 text-xs">
              <li><a href="/kisisel-verilerin-korunmasi-kanunu" className="hover:text-[var(--brand-accent)]">KVKK Aydınlatma Bildirimi</a></li>
              <li><a href="/gizlilik-bildirimi" className="hover:text-[var(--brand-accent)]">Gizlilik ve Çerez Politikası</a></li>
              <li><a href="/hizmet-ve-iptal-politikasi" className="hover:text-[var(--brand-accent)]">Hizmet ve İptal Koşulları</a></li>
              <li><a href="/iletisim-ve-calisma-politikasi" className="hover:text-[var(--brand-accent)]">İletişim ve Çalışma Sınırları</a></li>
            </ul>
          </div>
        </div>

        {/* Bottom bar */}
        <div className="border-t border-[var(--brand-rule)] mt-12 pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-[var(--brand-ink-muted)]">
          <p>© {BRAND_CONFIG.lastmodDate.slice(0, 4)} {BRAND_CONFIG.legalName}. Tüm hakları saklıdır.</p>
          <p className="flex items-center gap-2">
            <span>Standart: {preset.label}</span>
            <span>•</span>
            <a href="/llms.txt" className="hover:text-[var(--brand-accent)]">llms.txt</a>
            <span>•</span>
            <a href="/sitemap.xml" className="hover:text-[var(--brand-accent)]">sitemap.xml</a>
          </p>
        </div>
      </div>
    </footer>
  );
}
