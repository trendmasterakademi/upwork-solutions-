import type { BlogArticle } from '../tenant/blog.config.ts';
import { getTeamMemberBySlug } from '../tenant/team.config.ts';
import { FaqSection } from './FaqSection.tsx';

interface BlogArticlePageProps {
  article: BlogArticle;
}

export function BlogArticlePage({ article }: BlogArticlePageProps) {
  const author = getTeamMemberBySlug(article.authorSlug);
  const reviewer = getTeamMemberBySlug(article.reviewedBySlug);

  return (
    <article className="py-12 md:py-20">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Breadcrumb nav */}
        <nav aria-label="Breadcrumb" className="text-xs font-mono text-[var(--brand-ink-muted)] mb-8 flex items-center gap-2">
          <a href="/" className="hover:text-[var(--brand-accent)]">Ana Sayfa</a>
          <span>/</span>
          <a href="/blog" className="hover:text-[var(--brand-accent)]">Bilgi Merkezi</a>
          <span>/</span>
          <span className="text-[var(--brand-ink)] font-semibold">{article.category}</span>
        </nav>

        <header className="mb-10">
          <div className="flex items-center gap-3 text-xs font-mono text-[var(--brand-ink-muted)] mb-3">
            <span className="px-2.5 py-0.5 rounded-full bg-[var(--brand-primary-wash)] text-[var(--brand-accent)]">
              {article.category}
            </span>
            <span>{article.readTimeMinutes} dk okuma</span>
            <span>•</span>
            <span>Yayın: {article.publishedAt}</span>
            <span>•</span>
            <span>Güncelleme: {article.updatedAt}</span>
          </div>

          <h1 className="text-3xl sm:text-4xl md:text-5xl font-extrabold text-[var(--brand-ink)] tracking-tight mb-6">
            {article.title}
          </h1>

          {/* E-E-A-T Reviewer & Author Badge */}
          <div className="flex flex-wrap items-center gap-4 p-4 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-xs text-[var(--brand-ink-secondary)] mb-8">
            {author && (
              <div>
                <span className="text-[var(--brand-ink-muted)] block text-[10px] uppercase font-mono">Yazar:</span>
                <a href={`/ekibimiz/${author.slug}`} className="font-semibold text-[var(--brand-ink)] hover:text-[var(--brand-accent)]">
                  {author.name} ({author.jobTitle})
                </a>
              </div>
            )}
            {reviewer && (
              <div className="border-l border-[var(--brand-rule)] pl-4">
                <span className="text-[var(--brand-ink-muted)] block text-[10px] uppercase font-mono">Bilimsel / Uzman İncelemesi:</span>
                <span className="font-semibold text-emerald-400">✓ {reviewer.name} tarafından onaylanmıştır</span>
              </div>
            )}
          </div>

          {/* GEO Answer-First Summary */}
          <div
            data-geo-summary="true"
            className="p-6 rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-primary-border)] text-base text-[var(--brand-ink-secondary)] leading-relaxed shadow-sm"
          >
            <strong className="block text-sm font-mono text-[var(--brand-accent)] mb-2 uppercase tracking-wider">
              Yapay Zeka &amp; Yönetici Özeti (Answer-First):
            </strong>
            {article.geoSummary}
          </div>
        </header>

        {/* Article Body Sections */}
        <div className="space-y-10 text-base text-[var(--brand-ink-secondary)] leading-relaxed mb-16">
          {article.sections.map((section, idx) => (
            <section key={idx} className="space-y-4">
              <h2 className="text-2xl font-bold text-[var(--brand-ink)]">
                {section.heading}
              </h2>
              {section.paragraphs.map((p, pIdx) => (
                <p key={pIdx} className="leading-relaxed">
                  {p}
                </p>
              ))}
            </section>
          ))}
        </div>

        {/* FAQs */}
        {article.faqItems && article.faqItems.length > 0 && (
          <div className="mb-16">
            <FaqSection
              title="Bu Makale ile İlgili Sorular"
              items={article.faqItems}
            />
          </div>
        )}

        {/* Academic / APA References */}
        {article.references && article.references.length > 0 && (
          <section className="p-6 rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] mb-12">
            <h3 className="text-sm font-mono font-bold text-[var(--brand-accent)] uppercase tracking-wider mb-3">
              Akademik ve Resmi Kaynakça (APA 7)
            </h3>
            <ul className="space-y-2 text-xs text-[var(--brand-ink-muted)]">
              {article.references.map((ref, rIdx) => (
                <li key={rIdx} className="leading-relaxed">
                  {ref.url ? (
                    <a href={ref.url} target="_blank" rel="noopener noreferrer" className="hover:text-[var(--brand-accent)] underline">
                      {ref.text}
                    </a>
                  ) : (
                    ref.text
                  )}
                </li>
              ))}
            </ul>
          </section>
        )}

        {/* Back Link */}
        <div className="pt-6 border-t border-[var(--brand-rule)]">
          <a href="/blog" className="text-sm font-semibold text-[var(--brand-accent)] hover:underline flex items-center gap-1.5">
            <span>←</span>
            <span>Tüm Bilgi Merkezi Makalelerine Dön</span>
          </a>
        </div>
      </div>
    </article>
  );
}
