import type { SectorPresetConfig } from './types.ts';

export const HEALTH_YMYL_PRESET: SectorPresetConfig = {
  id: 'health-ymyl',
  label: 'Sağlık, Klinik & YMYL (1219 Sayılı Kanun & Sağlık Tanıtım Yönetmeliği)',
  schemaType: ['MedicalBusiness', 'ProfessionalService'],
  webPageType: 'MedicalWebPage',
  articleType: 'MedicalWebPage',
  regulatory: {
    bannerType: 'emergency-112',
    bannerText: 'Acil tıbbi veya psikiyatrik kriz durumlarında lütfen vakit kaybetmeden 112 Acil Çağrı Merkezini arayınız veya en yakın acil servise başvurunuz.',
    standardName: '1219 Sayılı Kanun & Sağlık Tanıtım Yönetmeliği (Zero-Promotional Healthcare Standard)',
    restrictedKeywords: [
      'kesin tanı',
      'garantili tedavi',
      'şifa',
      '%100 çözüm',
      '100% çözüm',
      'tedavi garantisi',
      'en iyi doktor',
      'en iyi psikolog',
      'mucizevi yöntem',
      'kesin iyileşme',
      'ağrısız kesin çözüm',
    ],
    replacementMap: {
      'garantili tedavi': 'bilimsel temelli danışmanlık',
      'şifa': 'psikolojik iyi oluş ve destek',
      '%100 çözüm': 'kanıta dayalı yaklaşım',
      'kesin tanı': 'uzman klinik değerlendirme',
    },
  },
  analytics: {
    zeroPiiEnforced: true,
    adPersonalizationFixedDenied: true,
    adUserDataFixedDenied: true,
    allowedEvents: [
      'page_view',
      'phone_call_click',
      'whatsapp_inquiry_click',
      'appointment_request_init',
      'contact_form_submit',
      'cluster_hub_explore',
    ],
  },
  hreflangSupport: false,
  customizeOrganizationNode: (baseNode) => {
    return {
      ...baseNode,
      isAcceptingNewPatients: true,
      medicalSpecialty: 'PsychologicalCare',
    };
  },
};
