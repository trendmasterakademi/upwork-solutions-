import { BRAND_CONFIG } from '../tenant/brand.config.ts';

interface PolicyPageProps {
  title: string;
  description: string;
  path: string;
}

export function PolicyPage({ title, description }: PolicyPageProps) {
  return (
    <article className="py-12 md:py-20">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <nav aria-label="Breadcrumb" className="text-xs font-mono text-[var(--brand-ink-muted)] mb-8 flex items-center gap-2">
          <a href="/" className="hover:text-[var(--brand-accent)]">Ana Sayfa</a>
          <span>/</span>
          <span className="text-[var(--brand-ink)] font-semibold">Kurumsal İlkeler &amp; Politikalar</span>
        </nav>

        <header className="mb-10 pb-6 border-b border-[var(--brand-rule)]">
          <h1 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight mb-4">
            {title}
          </h1>
          <p className="text-sm text-[var(--brand-ink-secondary)] leading-relaxed">
            {description}
          </p>
          <div className="mt-4 text-xs font-mono text-[var(--brand-ink-muted)]">
            Son Güncelleme: {BRAND_CONFIG.lastmodDate} • {BRAND_CONFIG.legalName}
          </div>
        </header>

        <div className="space-y-8 text-sm sm:text-base text-[var(--brand-ink-secondary)] leading-relaxed">
          <section className="space-y-3">
            <h2 className="text-xl font-bold text-[var(--brand-ink)]">
              1. Kapsam ve Amaç
            </h2>
            <p>
              Bu politika belgesi, {BRAND_CONFIG.legalName} (“Kurum”) tarafından sunulan tüm danışmanlık, iletişim ve web sitesi etkileşimlerinde geçerli olan temel prensipleri ve yasal yükümlülükleri düzenler.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-xl font-bold text-[var(--brand-ink)]">
              2. Veri Güvenliği ve Mahremiyet İlkesi
            </h2>
            <p>
              Kurumumuz; 6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) ve uluslararası bilgi güvenliği standartları çerçevesinde danışan verilerinin gizliliğini en üst düzeyde korumayı taahhüt eder. Üçüncü taraflarla hiçbir kişisel veya kurumsal veri paylaşılmaz.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-xl font-bold text-[var(--brand-ink)]">
              3. İletişim ve Hakların Kullanımı
            </h2>
            <p>
              Politika kapsamındaki haklarınızı kullanmak, randevu ve süreç güncellemelerini bildirmek için resmi kanallarımız üzerinden iletişime geçebilirsiniz:
            </p>
            <div className="p-4 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-xs font-mono space-y-1">
              <p>E-Posta: {BRAND_CONFIG.email}</p>
              <p>Telefon: {BRAND_CONFIG.phone.display}</p>
              <p>Adres: {BRAND_CONFIG.address.streetAddress} {BRAND_CONFIG.address.unit}, {BRAND_CONFIG.address.locality} / {BRAND_CONFIG.address.region}</p>
            </div>
          </section>
        </div>
      </div>
    </article>
  );
}
