import { BRAND_CONFIG } from '../tenant/brand.config.ts';

export function NotFoundPage() {
  return (
    <div className="py-24 text-center">
      <div className="max-w-xl mx-auto px-4">
        <p className="text-xs font-mono font-bold text-[var(--brand-accent)] uppercase tracking-widest mb-3">
          HTTP 404 — SAYFA BULUNAMADI
        </p>
        <h1 className="text-4xl sm:text-5xl font-extrabold text-[var(--brand-ink)] mb-4">
          Aradığınız Sayfa Mevcut Değil
        </h1>
        <p className="text-sm sm:text-base text-[var(--brand-ink-secondary)] leading-relaxed mb-8">
          Ulaşmaya çalıştığınız adres silinmiş, taşınmış veya geçici olarak yayından kaldırılmış olabilir. Ana sayfamız veya hizmetlerimiz üzerinden gezinmeye devam edebilirsiniz.
        </p>
        <div className="flex flex-wrap justify-center gap-4">
          <a
            href="/"
            className="px-6 py-3 rounded-xl font-semibold text-sm bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white shadow-md transition-all"
          >
            Ana Sayfaya Dön
          </a>
          <a
            href="/hizmetlerimiz"
            className="px-6 py-3 rounded-xl font-semibold text-sm bg-[var(--brand-surface-card)] border border-[var(--brand-rule)] text-[var(--brand-ink)] hover:bg-[var(--brand-surface)] transition-all"
          >
            Hizmetlerimizi İnceleyin
          </a>
        </div>
        <p className="mt-8 text-xs font-mono text-[var(--brand-ink-muted)]">
          {BRAND_CONFIG.name} Destek Hattı: {BRAND_CONFIG.phone.display}
        </p>
      </div>
    </div>
  );
}
