import { BRAND_CONFIG } from '../../tenant/brand.config.ts';
import { getSectorPreset } from '../presets/index.ts';

declare global {
  interface Window {
    dataLayer: unknown[];
    gtag?: (...args: unknown[]) => void;
  }
}

export type ConsentStatus = 'granted' | 'denied';

export interface ConsentSettings {
  ad_storage: ConsentStatus;
  ad_user_data: ConsentStatus;
  ad_personalization: ConsentStatus;
  analytics_storage: ConsentStatus;
  functionality_storage: ConsentStatus;
  security_storage: ConsentStatus;
}

const CONSENT_STORAGE_KEY = 'tenant_consent_v2_state';

export function getDefaultConsentSettings(): ConsentSettings {
  return {
    ad_storage: 'denied',
    ad_user_data: 'denied',
    ad_personalization: 'denied',
    analytics_storage: 'denied',
    functionality_storage: 'granted',
    security_storage: 'granted',
  };
}

export function initConsentMode(): void {
  if (typeof window === 'undefined') return;

  window.dataLayer = window.dataLayer || [];
  function gtag(...args: unknown[]) {
    window.dataLayer.push(args);
  }
  window.gtag = gtag;

  const saved = getStoredConsent();
  const initial = saved || getDefaultConsentSettings();

  gtag('consent', 'default', {
    ...initial,
    wait_for_update: 500,
  });
}

export function updateConsentState(analyticsGranted: boolean, marketingGranted: boolean): void {
  if (typeof window === 'undefined' || !window.gtag) return;

  const preset = getSectorPreset(BRAND_CONFIG.preset);

  const adPersonalization: ConsentStatus =
    preset.analytics.adPersonalizationFixedDenied || !marketingGranted ? 'denied' : 'granted';

  const adUserData: ConsentStatus =
    preset.analytics.adUserDataFixedDenied || !marketingGranted ? 'denied' : 'granted';

  const settings: ConsentSettings = {
    ad_storage: marketingGranted ? 'granted' : 'denied',
    ad_user_data: adUserData,
    ad_personalization: adPersonalization,
    analytics_storage: analyticsGranted ? 'granted' : 'denied',
    functionality_storage: 'granted',
    security_storage: 'granted',
  };

  try {
    localStorage.setItem(CONSENT_STORAGE_KEY, JSON.stringify(settings));
  } catch {
    // localStorage may be disabled
  }

  window.gtag('consent', 'update', settings);
}

export function getStoredConsent(): ConsentSettings | null {
  if (typeof window === 'undefined') return null;
  try {
    const raw = localStorage.getItem(CONSENT_STORAGE_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

export function trackSafeEvent(eventName: string, params: Record<string, unknown> = {}): void {
  if (typeof window === 'undefined' || !window.gtag) return;

  const preset = getSectorPreset(BRAND_CONFIG.preset);

  // Whitelist check
  if (!preset.analytics.allowedEvents.includes(eventName)) {
    console.warn(`[Analytics] Event "${eventName}" not in allowed preset whitelist.`);
    return;
  }

  // Zero-PII sanitization
  const safeParams: Record<string, unknown> = {};
  for (const [key, val] of Object.entries(params)) {
    if (typeof val === 'string') {
      // Disallow email patterns, phone patterns, or raw input
      if (/@/.test(val) || /\d{10,}/.test(val)) {
        continue;
      }
    }
    safeParams[key] = val;
  }

  window.gtag('event', eventName, safeParams);
}
