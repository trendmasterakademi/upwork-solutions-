import type { ClusterSpokeData } from '../tenant/clusters/types.ts';
import { FaqSection } from './FaqSection.tsx';

interface ServiceClusterSpokePageProps {
  spoke: ClusterSpokeData;
}

export function ServiceClusterSpokePage({ spoke }: ServiceClusterSpokePageProps) {
  return (
    <article className="py-12 md:py-20">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Breadcrumb nav */}
        <nav aria-label="Breadcrumb" className="text-xs font-mono text-[var(--brand-ink-muted)] mb-8 flex flex-wrap items-center gap-2">
          <a href="/" className="hover:text-[var(--brand-accent)]">Ana Sayfa</a>
          <span>/</span>
          <a href="/hizmetlerimiz" className="hover:text-[var(--brand-accent)]">Hizmetlerimiz</a>
          <span>/</span>
          <a href={spoke.parentHubPath} className="hover:text-[var(--brand-accent)]">{spoke.parentHubTitle}</a>
          <span>/</span>
          <span className="text-[var(--brand-ink)] font-semibold">{spoke.shortTitle}</span>
        </nav>

        <header className="mb-10">
          <span className="inline-block px-3 py-1 rounded-full text-xs font-mono bg-[var(--brand-primary-wash)] text-[var(--brand-accent)] mb-3">
            Uzmanlık Spoke Sayfası
          </span>
          <h1 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight mb-6">
            {spoke.title}
          </h1>

          {/* Answer-First Section */}
          <div
            data-geo-summary="true"
            className="p-6 rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-primary-border)] text-base sm:text-lg text-[var(--brand-ink-secondary)] leading-relaxed shadow-sm"
          >
            <strong className="block text-sm font-mono text-[var(--brand-accent)] mb-2 uppercase tracking-wider">
              Özet Bilgi &amp; Metodolojik Yaklaşım:
            </strong>
            {spoke.answerFirst}
          </div>
        </header>

        {/* Highlights */}
        {spoke.highlights && spoke.highlights.length > 0 && (
          <section className="mb-12 p-6 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)]">
            <h2 className="text-lg font-bold text-[var(--brand-ink)] mb-4">
              Öne Çıkan Süreç ve Kazanımlar
            </h2>
            <ul className="space-y-2.5">
              {spoke.highlights.map((h, i) => (
                <li key={i} className="flex items-start gap-2.5 text-sm text-[var(--brand-ink-secondary)]">
                  <span className="text-[var(--brand-accent)] font-bold">✓</span>
                  <span>{h}</span>
                </li>
              ))}
            </ul>
          </section>
        )}

        {/* FAQs */}
        {spoke.faqItems && spoke.faqItems.length > 0 && (
          <FaqSection
            title={`${spoke.shortTitle} Hakkında Sorular`}
            items={spoke.faqItems}
          />
        )}

        {/* Back to Hub link */}
        <div className="mt-16 pt-8 border-t border-[var(--brand-rule)] flex justify-between items-center text-sm">
          <a
            href={spoke.parentHubPath}
            className="text-[var(--brand-accent)] hover:underline font-semibold flex items-center gap-1.5"
          >
            <span>←</span>
            <span>{spoke.parentHubTitle} Ana Sayfasına Dön</span>
          </a>
          <a
            href="/iletisim"
            className="px-4 py-2 rounded-lg bg-[var(--brand-primary)] text-white text-xs font-semibold hover:bg-[var(--brand-primary-hover)] transition-all"
          >
            Danışmanlık Talep Edin
          </a>
        </div>
      </div>
    </article>
  );
}
