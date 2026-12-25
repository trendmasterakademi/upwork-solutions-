import type { ClusterHubData } from '../tenant/clusters/types.ts';
import { FaqSection } from './FaqSection.tsx';

interface ServiceClusterHubPageProps {
  hub: ClusterHubData;
}

export function ServiceClusterHubPage({ hub }: ServiceClusterHubPageProps) {
  return (
    <article className="py-12 md:py-20">
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Breadcrumb nav */}
        <nav aria-label="Breadcrumb" className="text-xs font-mono text-[var(--brand-ink-muted)] mb-8 flex items-center gap-2">
          <a href="/" className="hover:text-[var(--brand-accent)]">Ana Sayfa</a>
          <span>/</span>
          <a href="/hizmetlerimiz" className="hover:text-[var(--brand-accent)]">Hizmetlerimiz</a>
          <span>/</span>
          <span className="text-[var(--brand-ink)] font-semibold">{hub.shortTitle}</span>
        </nav>

        <header className="mb-12">
          <span className="inline-block px-3 py-1 rounded-full text-xs font-mono bg-[var(--brand-primary-wash)] text-[var(--brand-accent)] mb-4">
            Stratejik Çözüm Hub'ı
          </span>
          <h1 className="text-3xl sm:text-4xl md:text-5xl font-extrabold text-[var(--brand-ink)] tracking-tight mb-6">
            {hub.title}
          </h1>

          {/* Answer-First Section */}
          <div
            data-geo-summary="true"
            className="p-6 rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-primary-border)] text-base sm:text-lg text-[var(--brand-ink-secondary)] leading-relaxed shadow-sm"
          >
            <strong className="block text-sm font-mono text-[var(--brand-accent)] mb-2 uppercase tracking-wider">
              Hızlı Yönetici Özeti (Answer-First):
            </strong>
            {hub.answerFirst}
          </div>
        </header>

        {/* Hero description */}
        <div className="prose prose-invert max-w-none text-base text-[var(--brand-ink-secondary)] leading-relaxed mb-16">
          <p>{hub.heroSummary}</p>
        </div>

        {/* Sub-spokes */}
        <section className="mb-20">
          <h2 className="text-2xl font-bold text-[var(--brand-ink)] mb-6">
            Bu Çözüm Alanına Ait Alt Uzmanlık Başlıkları
          </h2>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {hub.spokes.map((spoke) => (
              <div
                key={spoke.id}
                className="p-6 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] hover:border-[var(--brand-primary-border)] transition-all flex flex-col justify-between"
              >
                <div>
                  <h3 className="text-lg font-bold text-[var(--brand-ink)] mb-2">
                    {spoke.title}
                  </h3>
                  <p className="text-xs sm:text-sm text-[var(--brand-ink-secondary)] leading-relaxed mb-4">
                    {spoke.answerFirst}
                  </p>
                </div>
                <a
                  href={spoke.path}
                  className="inline-flex items-center gap-1.5 text-xs font-semibold text-[var(--brand-accent)] hover:underline pt-2 border-t border-[var(--brand-rule)]"
                >
                  <span>Ayrıntılı Rehberi Oku</span>
                  <span>→</span>
                </a>
              </div>
            ))}
          </div>
        </section>

        {/* Hub FAQs */}
        {hub.faqItems && hub.faqItems.length > 0 && (
          <FaqSection
            title={`${hub.shortTitle} ile İlgili Sıkça Sorulan Sorular`}
            items={hub.faqItems}
          />
        )}
      </div>
    </article>
  );
}
