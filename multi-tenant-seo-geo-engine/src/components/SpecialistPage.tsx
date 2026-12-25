import type { TeamMember } from '../tenant/team.config.ts';
import { ResponsivePicture } from './ResponsivePicture.tsx';

interface SpecialistPageProps {
  member: TeamMember;
}

export function SpecialistPage({ member }: SpecialistPageProps) {
  return (
    <article className="py-12 md:py-20">
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Breadcrumb nav */}
        <nav aria-label="Breadcrumb" className="text-xs font-mono text-[var(--brand-ink-muted)] mb-8 flex items-center gap-2">
          <a href="/" className="hover:text-[var(--brand-accent)]">Ana Sayfa</a>
          <span>/</span>
          <a href="/ekibimiz" className="hover:text-[var(--brand-accent)]">Ekibimiz</a>
          <span>/</span>
          <span className="text-[var(--brand-ink)] font-semibold">{member.name}</span>
        </nav>

        <div className="grid grid-cols-1 md:grid-cols-12 gap-10 items-start">
          {/* Avatar Col (4 cols) */}
          <div className="md:col-span-4">
            <div className="rounded-2xl overflow-hidden bg-[var(--brand-surface-card)] border border-[var(--brand-rule-strong)] shadow-lg">
              <ResponsivePicture
                srcBase={member.image}
                alt={member.name}
                width={500}
                height={500}
                className="w-full aspect-square object-cover"
              />
              <div className="p-4 bg-[var(--brand-surface-card)] border-t border-[var(--brand-rule)]">
                <span className="text-xs font-mono text-emerald-400 block mb-1">
                  ✓ Doğrulanmış Profil (E-E-A-T)
                </span>
                <p className="text-xs text-[var(--brand-ink-muted)]">
                  Randevu Kabul Durumu: {member.acceptingAppointments ? 'Aktif' : 'Dolu'}
                </p>
              </div>
            </div>
          </div>

          {/* Bio & Details (8 cols) */}
          <div className="md:col-span-8 space-y-8">
            <div>
              <span className="inline-block px-3 py-1 rounded-full text-xs font-mono bg-[var(--brand-primary-wash)] text-[var(--brand-accent)] mb-3">
                {member.jobTitle}
              </span>
              <h1 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight mb-4">
                {member.name}
              </h1>
              <p
                data-geo-summary="true"
                className="text-base text-[var(--brand-ink-secondary)] leading-relaxed border-l-2 border-[var(--brand-primary)] pl-4 py-1"
              >
                {member.bio}
              </p>
            </div>

            {/* Academic Alumni */}
            {member.alumniOf && member.alumniOf.length > 0 && (
              <section className="p-6 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)]">
                <h2 className="text-base font-bold text-[var(--brand-ink)] mb-3 font-mono">
                  Akademik Mezuniyet &amp; Üniversiteler
                </h2>
                <ul className="space-y-2 text-xs sm:text-sm text-[var(--brand-ink-secondary)]">
                  {member.alumniOf.map((al, idx) => (
                    <li key={idx} className="flex items-center gap-2">
                      <span className="text-[var(--brand-accent)]">🎓</span>
                      <span className="font-semibold text-[var(--brand-ink)]">{al.name}</span>
                      {al.degree && <span className="text-[var(--brand-ink-muted)]">— {al.degree}</span>}
                    </li>
                  ))}
                </ul>
              </section>
            )}

            {/* Certifications */}
            {member.certifications && member.certifications.length > 0 && (
              <section className="p-6 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)]">
                <h2 className="text-base font-bold text-[var(--brand-ink)] mb-3 font-mono">
                  Uluslararası Sertifikasyonlar
                </h2>
                <ul className="space-y-1.5 text-xs sm:text-sm text-[var(--brand-ink-secondary)]">
                  {member.certifications.map((cert, idx) => (
                    <li key={idx} className="flex items-center gap-2">
                      <span className="text-emerald-400">✓</span>
                      <span>{cert}</span>
                    </li>
                  ))}
                </ul>
              </section>
            )}

            {/* Expertise / knowsAbout */}
            {member.knowsAbout && member.knowsAbout.length > 0 && (
              <section className="p-6 rounded-xl bg-[var(--brand-surface-card)] border border-[var(--brand-rule)]">
                <h2 className="text-base font-bold text-[var(--brand-ink)] mb-3 font-mono">
                  Uzmanlık ve Danışmanlık Alanları
                </h2>
                <div className="flex flex-wrap gap-2">
                  {member.knowsAbout.map((item, idx) => (
                    <span
                      key={idx}
                      className="px-3 py-1 rounded-lg text-xs bg-[var(--brand-surface)] border border-[var(--brand-rule)] text-[var(--brand-ink-secondary)]"
                    >
                      {item}
                    </span>
                  ))}
                </div>
              </section>
            )}

            {/* Action CTA */}
            <div className="pt-4 flex items-center gap-4">
              <a
                href="/iletisim"
                className="px-6 py-3 rounded-xl text-sm font-semibold bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white shadow-md transition-all"
              >
                {member.name} ile Görüşme Talep Edin
              </a>
              <a
                href="/ekibimiz"
                className="text-sm font-semibold text-[var(--brand-accent)] hover:underline"
              >
                ← Tüm Ekibi İncele
              </a>
            </div>
          </div>
        </div>
      </div>
    </article>
  );
}
