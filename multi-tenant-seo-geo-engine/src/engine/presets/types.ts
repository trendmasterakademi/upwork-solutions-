import type { SectorPreset, BrandConfig } from '../../tenant/brand.config.ts';

export interface SectorRegulatoryRules {
  bannerType: 'emergency-112' | 'legal-disclaimer' | 'corporate-trust' | 'premium-assurance';
  bannerText: string;
  restrictedKeywords: string[];
  replacementMap: Record<string, string>;
  standardName: string;
}

export interface SectorAnalyticsRules {
  zeroPiiEnforced: boolean;
  adPersonalizationFixedDenied: boolean;
  adUserDataFixedDenied: boolean;
  allowedEvents: string[];
}

export interface SectorPresetConfig {
  id: SectorPreset;
  label: string;
  schemaType: string[];
  webPageType: string;
  articleType: string;
  regulatory: SectorRegulatoryRules;
  analytics: SectorAnalyticsRules;
  hreflangSupport: boolean;
  customizeOrganizationNode: (baseNode: Record<string, unknown>, brand: BrandConfig) => Record<string, unknown>;
}
