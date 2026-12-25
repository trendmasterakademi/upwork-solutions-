export function ProcessSection() {
  const steps = [
    {
      step: '01',
      title: 'Ön Değerlendirme & İhtiyaç Analizi',
      desc: 'Kurumunuzun mevcut durumunu, hedeflerini ve darboğazlarını şeffaf bir çerçevede analiz ederek kapsamı netleştiriyoruz.',
    },
    {
      step: '02',
      title: 'Strateji Tasarımı & Yol Haritası',
      desc: 'Metodolojik yaklaşımımızla ölçülebilir KPI hedefleri, fazlandırılmış eylem adımları ve kaynak planlamasını kurguluyoruz.',
    },
    {
      step: '03',
      title: 'Uygulama, Takip & Sürdürülebilirlik',
      desc: 'Ekiplerinizle omuz omuza çalışarak hayata geçirilen çözümlerin kalıcı kurumsal yetkinliğe dönüşmesini güvence altına alıyoruz.',
    },
  ];

  return (
    <section className="py-20 bg-[var(--brand-surface-card)] border-t border-[var(--brand-rule)]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-3xl mx-auto mb-16">
          <p className="text-xs font-mono font-semibold text-[var(--brand-accent)] uppercase tracking-wider mb-2">
            Çalışma Metodolojimiz
          </p>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] tracking-tight">
            Şeffaf ve Adım Adım İlerleyen Süreç
          </h2>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
          {steps.map((s) => (
            <div
              key={s.step}
              className="p-8 rounded-2xl bg-[var(--brand-surface)] border border-[var(--brand-rule)] relative"
            >
              <span className="text-3xl font-extrabold font-mono text-[var(--brand-accent)] mb-4 block">
                {s.step}
              </span>
              <h3 className="text-xl font-bold text-[var(--brand-ink)] mb-3">
                {s.title}
              </h3>
              <p className="text-sm text-[var(--brand-ink-secondary)] leading-relaxed">
                {s.desc}
              </p>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
