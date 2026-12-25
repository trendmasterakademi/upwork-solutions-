import type { SectorPresetConfig } from './types.ts';

export const B2B_CORPORATE_PRESET: SectorPresetConfig = {
  id: 'b2b-corporate',
  label: 'B2B Kurumsal, Teknoloji, Danışmanlık & SaaS',
  schemaType: ['Organization', 'ProfessionalService'],
  webPageType: 'WebPage',
  articleType: 'TechArticle',
  regulatory: {
    bannerType: 'corporate-trust',
    bannerText: 'Tüm projelerimizde gizlilik sözleşmesi (NDA), ISO 27001 bilgi güvenliği ve şeffaf KPI yönetim ilkeleri uygulanmaktadır.',
    standardName: 'TTK Dürüst Rekabet & Kurumsal Yönetim İlkeleri',
    restrictedKeywords: [
      'rakipsiz tek lider',
      'rakipleri ezen',
      'sektörün tek büyüğü',
      'tartışmasız en iyisi',
    ],
    replacementMap: {
      'rakipsiz tek lider': 'öncü ve güvenilir çözüm ortağı',
      'rakipleri ezen': 'yüksek performanslı ve ölçeklenebilir',
    },
  },
  analytics: {
    zeroPiiEnforced: false,
    adPersonalizationFixedDenied: false,
    adUserDataFixedDenied: false,
    allowedEvents: [
      'page_view',
      'b2b_lead_submit',
      'proposal_request_click',
      'case_study_read',
      'phone_call_click',
    ],
  },
  hreflangSupport: true,
  customizeOrganizationNode: (baseNode) => {
    return {
      ...baseNode,
      knowsAbout: ['Enterprise Digital Transformation', 'Operational Excellence', 'Strategic Advisory'],
      audience: {
        '@type': 'BusinessAudience',
        audienceType: 'C-Level Executives & Enterprise Leaders',
      },
    };
  },
};
