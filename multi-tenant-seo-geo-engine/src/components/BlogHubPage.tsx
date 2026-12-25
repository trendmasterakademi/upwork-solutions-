import { BLOG_ARTICLES, BLOG_HUB_META } from '../tenant/blog.config.ts';

export function BlogHubPage() {
  return (
    <div className="py-12 md:py-20">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-3xl mx-auto mb-16">
          <p className="text-xs font-mono font-semibold text-[var(--brand-accent)] uppercase tracking-wider mb-2">
            Araştırmalar &amp; Analizler
          </p>
          <h1 className="text-3xl sm:text-4xl md:text-5xl font-extrabold text-[var(--brand-ink)] tracking-tight">
            {BLOG_HUB_META.title}
          </h1>
          <p className="mt-4 text-base text-[var(--brand-ink-secondary)]">
            {BLOG_HUB_META.heroSummary}
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
          {BLOG_ARTICLES.map((article) => (
            <article
              key={article.slug}
              className="p-8 rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] hover:border-[var(--brand-primary-border)] transition-all flex flex-col justify-between"
            >
              <div>
                <div className="flex items-center gap-3 text-xs font-mono text-[var(--brand-ink-muted)] mb-3">
                  <span className="px-2.5 py-0.5 rounded-full bg-[var(--brand-primary-wash)] text-[var(--brand-accent)]">
                    {article.category}
                  </span>
                  <span>{article.readTimeMinutes} dk okuma</span>
                  <span>•</span>
                  <span>{article.publishedAt}</span>
                </div>

                <h2 className="text-xl sm:text-2xl font-bold text-[var(--brand-ink)] mb-3 leading-snug">
                  <a href={article.path} className="hover:text-[var(--brand-accent)] transition-colors">
                    {article.title}
                  </a>
                </h2>

                <p className="text-sm text-[var(--brand-ink-secondary)] leading-relaxed mb-6">
                  {article.heroSummary}
                </p>
              </div>

              <div className="pt-4 border-t border-[var(--brand-rule)]">
                <a
                  href={article.path}
                  className="inline-flex items-center gap-2 text-xs sm:text-sm font-semibold text-[var(--brand-accent)] hover:underline"
                >
                  <span>Makalenin Tamamını Oku</span>
                  <span>→</span>
                </a>
              </div>
            </article>
          ))}
        </div>
      </div>
    </div>
  );
}
