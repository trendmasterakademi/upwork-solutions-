import { ALL_SERVICE_HUBS } from '../tenant/clusters.config.ts';

export function ServicesSection() {
  return (
    <section className="py-20 bg-[var(--brand-surface-card)] border-y border-[var(--brand-rule)]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-3xl mx-auto mb-16">
          <p className="text-xs font-mono font-semibold text-[var(--brand-accent)] uppercase tracking-wider mb-2">
            Hizmet &amp; Çözüm Alanlarımız
          </p>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight">
            İhtiyacınıza Özel Stratejik Çözümler
          </h2>
          <p className="mt-4 text-base text-[var(--brand-ink-secondary)]">
            Kanıtlanmış metodolojiler ve alanında yetkin danışmanlarımızla kurumunuza değer katan yapılandırılmış hizmet programları.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
          {ALL_SERVICE_HUBS.map((hub) => (
            <div
              key={hub.id}
              className="p-8 rounded-2xl bg-[var(--brand-surface)] border border-[var(--brand-rule)] hover:border-[var(--brand-primary-border)] transition-all flex flex-col justify-between"
            >
              <div>
                <span className="inline-block px-3 py-1 rounded-full text-xs font-mono bg-[var(--brand-primary-wash)] text-[var(--brand-accent)] mb-4">
                  Hub Modülü
                </span>
                <h3 className="text-xl sm:text-2xl font-bold text-[var(--brand-ink)] mb-3">
                  {hub.title}
                </h3>
                <p className="text-sm text-[var(--brand-ink-secondary)] leading-relaxed mb-6">
                  {hub.heroSummary}
                </p>

                {/* Sub Spoke Links */}
                <div className="space-y-2 mb-6 border-t border-[var(--brand-rule)] pt-4">
                  <p className="text-xs font-mono uppercase text-[var(--brand-ink-muted)] mb-2">
                    Alt Uzmanlık Başlıkları:
                  </p>
                  <ul className="space-y-2">
                    {hub.spokes.map((spoke) => (
                      <li key={spoke.id}>
                        <a
                          href={spoke.path}
                          className="text-xs sm:text-sm font-medium text-[var(--brand-accent)] hover:underline flex items-center gap-1.5"
                        >
                          <span>•</span>
                          <span>{spoke.title}</span>
                          <span className="text-[10px] text-[var(--brand-ink-muted)]">→</span>
                        </a>
                      </li>
                    ))}
                  </ul>
                </div>
              </div>

              <div>
                <a
                  href={hub.path}
                  className="inline-flex items-center gap-2 text-sm font-semibold text-[var(--brand-ink)] hover:text-[var(--brand-accent)] transition-colors"
                >
                  <span>{hub.shortTitle} İncele</span>
                  <span>→</span>
                </a>
              </div>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
