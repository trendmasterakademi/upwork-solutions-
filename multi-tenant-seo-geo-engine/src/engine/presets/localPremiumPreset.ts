import type { SectorPresetConfig } from './types.ts';

export const LOCAL_PREMIUM_PRESET: SectorPresetConfig = {
  id: 'local-premium',
  label: 'Yerel Prestij & Butik Hizmet (Mimarlık, Eğitim, Butik Hizmetler)',
  schemaType: ['LocalBusiness', 'ProfessionalService'],
  webPageType: 'WebPage',
  articleType: 'Article',
  regulatory: {
    bannerType: 'premium-assurance',
    bannerText: 'Kişiye ve projeye özel butik tasarım, randevulu birebir danışmanlık ve yüksek işçilik standartları sunulmaktadır.',
    standardName: 'Tüketicinin Korunması Kanunu & Şeffaf Fiyatlandırma Standardı',
    restrictedKeywords: [
      'bedava',
      'piyasanın en ucuzu',
      '%100 garantili sonuç',
      'şok indirim',
    ],
    replacementMap: {
      'bedava': 'ön inceleme',
      'piyasanın en ucuzu': 'şeffaf ve öngörülebilir bütçeleme',
    },
  },
  analytics: {
    zeroPiiEnforced: false,
    adPersonalizationFixedDenied: false,
    adUserDataFixedDenied: false,
    allowedEvents: [
      'page_view',
      'maps_direction_click',
      'portfolio_project_view',
      'phone_call_click',
      'consultation_request',
    ],
  },
  hreflangSupport: false,
  customizeOrganizationNode: (baseNode) => {
    return {
      ...baseNode,
      amenityFeature: [
        { '@type': 'LocationFeatureSpecification', name: 'Valet Parking', value: true },
        { '@type': 'LocationFeatureSpecification', name: 'Private Consultation Suite', value: true },
      ],
    };
  },
};
