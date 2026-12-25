import { useState } from 'react';
import { getStoredConsent, updateConsentState } from '../engine/analytics/consentMode.ts';
import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { getSectorPreset } from '../engine/presets/index.ts';

export function ConsentBanner() {
  const [visible, setVisible] = useState(() => {
    if (typeof window === 'undefined') return false;
    return !getStoredConsent();
  });
  const preset = getSectorPreset(BRAND_CONFIG.preset);

  if (!visible) return null;

  const handleAcceptAll = () => {
    updateConsentState(true, true);
    setVisible(false);
  };

  const handleRejectAll = () => {
    updateConsentState(false, false);
    setVisible(false);
  };

  return (
    <div
      role="dialog"
      aria-label="Gizlilik ve Çerez Tercihleri"
      className="fixed bottom-4 left-4 right-4 md:left-auto md:right-6 md:max-w-md z-50 bg-[var(--brand-surface-card)] border border-[var(--brand-rule-strong)] text-[var(--brand-ink)] p-5 rounded-2xl shadow-2xl backdrop-blur-md animate-fadeIn"
    >
      <div className="flex items-start justify-between gap-3 mb-2">
        <h3 className="text-base font-semibold text-[var(--brand-ink)]">
          Gizlilik ve Çerez Tercihleri
        </h3>
        <span className="text-xs px-2 py-0.5 rounded bg-[var(--brand-primary-wash)] text-[var(--brand-accent)] font-mono">
          Consent v2
        </span>
      </div>

      <p className="text-xs sm:text-sm text-[var(--brand-ink-secondary)] leading-relaxed mb-4">
        Deneyiminizi geliştirmek ve anonim site performansını analiz etmek amacıyla çerezler kullanmaktayız.
        {preset.analytics.zeroPiiEnforced && (
          <span className="block mt-1 text-[var(--brand-accent)] font-medium">
            (KVKK Madde 6 uyarınca kişiselleştirilmiş reklam profillemesi yapılmamaktadır.)
          </span>
        )}
      </p>

      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={handleAcceptAll}
          className="flex-1 bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white text-xs sm:text-sm font-semibold py-2 px-3 rounded-lg transition-colors"
        >
          Kabul Et
        </button>
        <button
          type="button"
          onClick={handleRejectAll}
          className="flex-1 bg-transparent hover:bg-[var(--brand-surface)] border border-[var(--brand-rule)] text-[var(--brand-ink-secondary)] text-xs sm:text-sm font-medium py-2 px-3 rounded-lg transition-colors"
        >
          Yalnızca Zorunlu
        </button>
      </div>
    </div>
  );
}
