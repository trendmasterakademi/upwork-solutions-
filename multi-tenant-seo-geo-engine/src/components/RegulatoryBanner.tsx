import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { getSectorPreset } from '../engine/presets/index.ts';

export function RegulatoryBanner() {
  const preset = getSectorPreset(BRAND_CONFIG.preset);
  const { bannerType, bannerText } = preset.regulatory;

  if (bannerType === 'emergency-112') {
    return (
      <aside
        role="alert"
        className="w-full bg-red-950 text-red-100 border-b border-red-800 text-xs sm:text-sm py-2 px-4 text-center font-medium"
      >
        <span className="inline-block mr-1 font-bold">⚠️ Acil Durum Bilgilendirmesi:</span>{' '}
        {bannerText}
      </aside>
    );
  }

  if (bannerType === 'legal-disclaimer') {
    return (
      <aside
        role="note"
        className="w-full bg-amber-950 text-amber-100 border-b border-amber-800 text-xs sm:text-sm py-2 px-4 text-center font-medium"
      >
        <span className="inline-block mr-1 font-bold">⚖️ Hukuki Bildirim:</span>{' '}
        {bannerText}
      </aside>
    );
  }

  if (bannerType === 'corporate-trust') {
    return (
      <aside
        role="note"
        className="w-full bg-[var(--brand-surface-card)] text-[var(--brand-ink-secondary)] border-b border-[var(--brand-rule)] text-xs sm:text-sm py-2 px-4 text-center"
      >
        <span className="inline-block mr-1 text-[var(--brand-accent)] font-semibold">🔒 Güven ve Gizlilik:</span>{' '}
        {bannerText}
      </aside>
    );
  }

  return (
    <aside
      role="note"
      className="w-full bg-[var(--brand-surface-card)] text-[var(--brand-ink-secondary)] border-b border-[var(--brand-rule)] text-xs sm:text-sm py-2 px-4 text-center"
    >
      <span className="inline-block mr-1 text-[var(--brand-accent)] font-semibold">✨ Kalite Taahhüdü:</span>{' '}
      {bannerText}
    </aside>
  );
}
