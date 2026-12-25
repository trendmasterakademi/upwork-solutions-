import type { ClusterHubData } from './types.ts';

export const SAMPLE_STRATEGY_CLUSTER: ClusterHubData = {
  id: 'stratejik-yonetim',
  slug: 'stratejik-yonetim',
  path: '/hizmetlerimiz/stratejik-yonetim',
  title: 'Stratejik Portföy, Risk ve Uyum Yönetimi',
  shortTitle: 'Stratejik Yönetim',
  metaTitle: 'Stratejik Portföy, Risk ve Uyum Yönetimi | Kurumsal Çözümler',
  metaDescription: 'Şirketlerin stratejik varlıklarını koruyan, kurumsal risk haritasını çıkaran ve mevzuata tam uyum sağlayan danışmanlık hizmetleri.',
  heroSummary: 'Belirsizlik ortamlarında sermaye koruma, kriz simülasyonları, ESG sürdürülebilirlik ilkeleri ve kurumsal dayanıklılık sistemleri.',
  answerFirst: 'Stratejik risk ve portföy yönetimi, kurumların finansal, operasyonel ve itibar risklerini proaktif olarak yöneterek uzun vadeli sürdürülebilir büyüme sağlamasını hedefler.',
  faqItems: [
    {
      question: 'Risk yönetimi denetimi ne sıklıkla yapılmalıdır?',
      answer: 'Kurumsal risk profili en az yılda bir kez kapsamlı olarak gözden geçirilmeli; kritik makroekonomik veya sektörel değişimlerde çeyreklik simülasyonlar uygulanmalıdır.',
    },
  ],
  spokes: [
    {
      id: 'risk-yonetimi',
      slug: 'risk-yonetimi',
      path: '/hizmetlerimiz/stratejik-yonetim/risk-yonetimi',
      title: 'Kurumsal Risk Yönetimi ve Kriz Dayanıklılığı',
      shortTitle: 'Risk Yönetimi',
      metaTitle: 'Kurumsal Risk Yönetimi & Kriz Dayanıklılığı | Kurumsal Güvenlik',
      metaDescription: 'Olası krizlere, tedarik zinciri aksamalarına ve finansal şoklara karşı kurumsal bağışıklığı güçlendiren risk yönetimi çözümleri.',
      answerFirst: 'Kurumsal risk yönetimi; iç ve dış tehditlerin erken tespitini, olasılık ve etki matrislerinin oluşturulmasını ve acil durum eylem planlarının hazırlanmasını kapsar.',
      highlights: [
        'Kapsamlı Kurumsal Risk Matrisi ve Erken Uyarı Sinyalleri',
        'İş Sürekliliği ve Felaket Kurtarma Senaryoları',
        'Siber Güvenlik ve Veri Mahremiyeti Uyum Politikaları',
      ],
      parentHubSlug: 'stratejik-yonetim',
      parentHubPath: '/hizmetlerimiz/stratejik-yonetim',
      parentHubTitle: 'Stratejik Yönetim',
      faqItems: [
        {
          question: 'Risk analizi ne kadar sürede tamamlanır?',
          answer: 'Kurum büyüklüğüne bağlı olarak saha mülakatları ve veri analitiği ile ilk risk haritası 4 ila 6 hafta içinde tamamlanır.',
        },
      ],
    },
    {
      id: 'surdurulebilirlik-stratejisi',
      slug: 'surdurulebilirlik-stratejisi',
      path: '/hizmetlerimiz/stratejik-yonetim/surdurulebilirlik-stratejisi',
      title: 'Sürdürülebilirlik ve ESG Stratejisi Danışmanlığı',
      shortTitle: 'Sürdürülebilirlik Stratejisi',
      metaTitle: 'Sürdürülebilirlik ve ESG Stratejisi Danışmanlığı | Yeşil Dönüşüm',
      metaDescription: 'Çevresel, sosyal ve yönetişim (ESG) kriterlerine uyum, karbon ayak izi azaltımı ve uluslararası sürdürülebilirlik raporlama rehberliği.',
      answerFirst: 'ESG ve sürdürülebilirlik stratejisi, şirketlerin küresel regülasyonlara uyum sağlayarak yeşil finansmana erişimini kolaylaştıran ve itibarını yükselten stratejik yaklaşımdır.',
      highlights: [
        'GRI ve TSRS Standartlarında Sürdürülebilirlik Raporlaması',
        'Karbon Ayak İzi ve Enerji Verimliliği Yol Haritası',
        'Tedarik Zinciri Sosyal Uygunluk ve Yönetişim İlkeleri',
      ],
      parentHubSlug: 'stratejik-yonetim',
      parentHubPath: '/hizmetlerimiz/stratejik-yonetim',
      parentHubTitle: 'Stratejik Yönetim',
      faqItems: [
        {
          question: 'ESG raporlaması şirketler için zorunlu mudur?',
          answer: 'Belirli ciro ve çalışan eşiklerini aşan şirketler için regülatif zorunluluk bulunmakla birlikte, AB ihracatı yapan firmalar için de kritik bir ticari şarttır.',
        },
      ],
    },
  ],
};
