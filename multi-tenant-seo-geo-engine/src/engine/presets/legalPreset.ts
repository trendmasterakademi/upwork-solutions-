import type { SectorPresetConfig } from './types.ts';

export const LEGAL_PRESET: SectorPresetConfig = {
  id: 'legal',
  label: 'Avukatlık Ortaklığı & Hukuk Bürosu (TBB Reklam Yasağı Yönetmeliği)',
  schemaType: ['LegalService', 'ProfessionalService'],
  webPageType: 'WebPage',
  articleType: 'Article',
  regulatory: {
    bannerType: 'legal-disclaimer',
    bannerText: 'Bu web sitesinde sunulan bilgiler yalnızca genel hukuki bilgilendirme amaçlıdır; TBB Reklam Yasağı uyarınca avukat-müvekkil ilişkisi oluşturmaz.',
    standardName: 'Türkiye Barolar Birliği (TBB) Reklam Yasağı Yönetmeliği',
    restrictedKeywords: [
      'kesin kazanırız',
      'garantili dava sonucu',
      'en iyi ceza avukatı',
      'en iyi boşanma avukatı',
      'en iyi avukat',
      'ücretsiz danışma',
      'dava kazanma garantisi',
      'en başarılı avukat',
      'tazminat garantisi',
      'kesin tahliye garantisi',
    ],
    replacementMap: {
      'kesin kazanırız': 'hukuki delil ve risk analizi yapılır',
      'ücretsiz danışma': 'hukuki danışmanlık talebi',
      'garantili dava': 'titiz yargı süreci takibi',
    },
  },
  analytics: {
    zeroPiiEnforced: true,
    adPersonalizationFixedDenied: true,
    adUserDataFixedDenied: false,
    allowedEvents: [
      'page_view',
      'legal_consultation_request',
      'phone_call_click',
      'contact_form_submit',
      'article_read_complete',
    ],
  },
  hreflangSupport: false,
  customizeOrganizationNode: (baseNode) => {
    return {
      ...baseNode,
      knowsAbout: ['Türk Hukuku', 'Ticaret Hukuku', 'İş Hukuku', 'Uyuşmazlık Çözümü'],
    };
  },
};
