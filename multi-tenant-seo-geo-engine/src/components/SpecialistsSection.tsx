import { TEAM_MEMBERS } from '../tenant/team.config.ts';
import { ResponsivePicture } from './ResponsivePicture.tsx';

export function SpecialistsSection() {
  return (
    <section className="py-20">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-3xl mx-auto mb-16">
          <p className="text-xs font-mono font-semibold text-[var(--brand-accent)] uppercase tracking-wider mb-2">
            Yetkinlik &amp; Liderlik
          </p>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight">
            Uzman Kadromuz
          </h2>
          <p className="mt-4 text-base text-[var(--brand-ink-secondary)]">
            Akademik geçmişleri, uluslararası sertifikasyonları ve sektör tecrübeleriyle alanında güvenilir profesyoneller.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8 justify-center">
          {TEAM_MEMBERS.map((member) => (
            <div
              key={member.slug}
              className="rounded-2xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] overflow-hidden shadow-sm hover:border-[var(--brand-primary-border)] transition-all flex flex-col"
            >
              <div className="aspect-square bg-[var(--brand-surface-dark)] overflow-hidden relative">
                <ResponsivePicture
                  srcBase={member.image}
                  alt={member.name}
                  width={500}
                  height={500}
                  className="w-full h-full object-cover"
                />
              </div>

              <div className="p-6 flex-1 flex flex-col justify-between">
                <div>
                  <h3 className="text-xl font-bold text-[var(--brand-ink)] mb-1">
                    {member.name}
                  </h3>
                  <p className="text-xs sm:text-sm font-medium text-[var(--brand-accent)] mb-4">
                    {member.jobTitle}
                  </p>
                  <p className="text-xs sm:text-sm text-[var(--brand-ink-secondary)] leading-relaxed mb-4">
                    {member.bio}
                  </p>
                </div>

                <div className="pt-4 border-t border-[var(--brand-rule)]">
                  <a
                    href={`/ekibimiz/${member.slug}`}
                    className="inline-flex items-center text-xs sm:text-sm font-semibold text-[var(--brand-accent)] hover:underline"
                  >
                    Detaylı Özgeçmiş &amp; Sertifikalar →
                  </a>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
