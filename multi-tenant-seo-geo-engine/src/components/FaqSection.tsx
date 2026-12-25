import { useState } from 'react';

interface FaqItem {
  question: string;
  answer: string;
}

interface FaqSectionProps {
  title?: string;
  subtitle?: string;
  items?: FaqItem[];
}

const DEFAULT_FAQS: FaqItem[] = [
  {
    question: 'Danışmanlık süreci ne kadar sürmektedir?',
    answer: 'Proje kapsamına bağlı olarak odaklı hızlandırma programları 4-8 hafta, kurumsal dönüşüm ve entegrasyon süreçleri ise 6-12 ay arasında planlanmaktadır.',
  },
  {
    question: 'Hizmetler yüz yüze mi yoksa online mı yürütülmektedir?',
    answer: 'Merkez ofisimizde yüz yüze toplantıların yanı sıra uçtan uca şifreli ve güvenli dijital platformlar üzerinden hibrit olarak yürütülmektedir.',
  },
  {
    question: 'Kurumsal gizlilik nasıl güvence altına alınmaktadır?',
    answer: 'İlk temas anından itibaren karşılıklı bağlayıcı Gizlilik Sözleşmesi (NDA) ve ISO 27001 bilgi güvenliği protokolleri devreye alınmaktadır.',
  },
  {
    question: 'İlk görüşme ve ön analiz ücretli midir?',
    answer: 'Kurumunuzun hedeflerini anlamak ve yol haritasını değerlendirmek üzere gerçekleştirilen ilk 30 dakikalık istişare toplantısı ücretsizdir.',
  },
];

export function FaqSection({
  title = 'Sıkça Sorulan Sorular',
  subtitle = 'Süreçlerimiz, gizlilik politikalarımız ve çalışma şartlarımız hakkında merak edilenler.',
  items = DEFAULT_FAQS,
}: FaqSectionProps) {
  const [openIdx, setOpenIdx] = useState<number | null>(0);

  return (
    <section className="py-20">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-12">
          <h2 className="text-3xl font-extrabold text-[var(--brand-ink)] tracking-tight">
            {title}
          </h2>
          <p className="mt-3 text-base text-[var(--brand-ink-secondary)]">
            {subtitle}
          </p>
        </div>

        <div className="space-y-4">
          {items.map((item, idx) => {
            const isOpen = openIdx === idx;
            return (
              <div
                key={item.question}
                className="rounded-xl border border-[var(--brand-rule)] bg-[var(--brand-surface-card)] overflow-hidden transition-all"
              >
                <button
                  type="button"
                  onClick={() => setOpenIdx(isOpen ? null : idx)}
                  className="w-full px-6 py-4 text-left flex items-center justify-between gap-4 font-semibold text-sm sm:text-base text-[var(--brand-ink)] hover:text-[var(--brand-accent)]"
                >
                  <span>{item.question}</span>
                  <span className="font-mono text-lg text-[var(--brand-accent)]">
                    {isOpen ? '−' : '+'}
                  </span>
                </button>
                {isOpen && (
                  <div className="px-6 pb-5 text-xs sm:text-sm text-[var(--brand-ink-secondary)] leading-relaxed border-t border-[var(--brand-rule)] pt-3">
                    {item.answer}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
