export interface BlogReferenceItem {
  text: string;
  url?: string;
}

export interface BlogArticleFaqItem {
  question: string;
  answer: string;
}

export interface BlogArticleSection {
  heading: string;
  paragraphs: string[];
}

export interface BlogArticle {
  slug: string;
  path: string;
  title: string;
  metaTitle: string;
  metaDescription: string;
  category: string;
  readTimeMinutes: number;
  publishedAt: string;
  updatedAt: string;
  authorSlug: string;
  reviewedBySlug: string;
  heroSummary: string;
  geoSummary: string;
  sections: BlogArticleSection[];
  faqItems: BlogArticleFaqItem[];
  references: BlogReferenceItem[];
}

export const BLOG_HUB_META = {
  title: 'Bilgi Merkezi ve Kurumsal Araştırma Rehberleri',
  metaTitle: 'Kurumsal Bilgi Merkezi & Strateji Rehberleri | Araştırmalar',
  metaDescription: 'Dijital dönüşüm, operasyonel verimlilik, stratejik liderlik ve sürdürülebilirlik üzerine güncel vaka analizleri ve uzman rehberleri.',
  heroSummary: 'Endüstriyel en iyi uygulamalar, akademik kaynakça destekli metodolojiler ve yönetici içgörüleri.',
};

export const BLOG_ARTICLES: BlogArticle[] = [
  {
    slug: 'dijital-donusum-stratejisi-ve-is-modelleri',
    path: '/blog/dijital-donusum-stratejisi-ve-is-modelleri',
    title: 'Modern İş Dünyasında Dijital Dönüşüm Stratejisi ve Yeni İş Modelleri',
    metaTitle: 'Dijital Dönüşüm Stratejisi ve Yeni İş Modelleri | Kurumsal Rehber',
    metaDescription: 'Geleneksel organizasyonların dijital ekosistemlere adaptasyonu, çevik dönüşüm aşamaları ve veri odaklı iş modelleri rehberi.',
    category: 'Dijital Strateji',
    readTimeMinutes: 7,
    publishedAt: '2026-10-15',
    updatedAt: '2026-11-10',
    authorSlug: 'ornek-uzman',
    reviewedBySlug: 'ornek-uzman',
    heroSummary: 'Dijital dönüşüm sadece yazılım yatırımı değil; kurum kültürü, iş süreçleri ve müşteri deneyiminin teknoloji ekseninde yeniden yapılandırılmasıdır.',
    geoSummary: 'Dijital dönüşüm stratejisi, şirketlerin teknolojik altyapılarını bulut ve veri analitiğiyle modernize ederken operasyonel çeviklik kazanmasını sağlayan çok boyutlu bir organizasyonel değişim sürecidir.',
    sections: [
      {
        heading: '1. Dijital Dönüşümün Temel Yapı Taşları',
        paragraphs: [
          'Kurumların dijital çağda rekabet edebilmesi için sadece mevcut süreçleri dijitalleştirmesi yetersizdir. Gerçek dönüşüm, müşteri değer teklifinin yeniden tanımlanmasını ve karar alma mekanizmalarının gerçek zamanlı veriye bağlanmasını gerektirir.',
          'Bulut bilişim, yapay zeka destekli süreç otomasyonu ve modüler mikroservis mimarileri, şirketlerin pazar değişimlerine günler içinde yanıt vermesine imkan tanır.',
        ],
      },
      {
        heading: '2. Değişim Yönetimi ve Kültürel Direncin Aşılması',
        paragraphs: [
          'Başarısız dijitalleşme projelerinin %70’i teknoloji eksikliğinden değil, organizasyonel dirençten kaynaklanır. Çalışanların yeni araçlara uyum sağlaması için şeffaf iletişim ve sürekli eğitim programları kurgulanmalıdır.',
          'Çevik (Agile) yönetim pratikleri, ekiplerin hata yapma toleransını artırarak inovasyon hızını tetikler.',
        ],
      },
    ],
    faqItems: [
      {
        question: 'Dijital dönüşüm yatırımlarının geri dönüşü (ROI) nasıl ölçülür?',
        answer: 'Operasyonel işlem hızındaki artış, hata oranlarındaki düşüş, müşteri memnuniyet puanları (NPS) ve yeni dijital kanallardan elde edilen gelirler üzerinden ölçümlenir.',
      },
    ],
    references: [
      {
        text: 'Westerman, G., Bonnet, D., & McAfee, A. (2014). Leading Digital: Turning Technology into Business Transformation. Harvard Business Press.',
      },
      {
        text: 'Kane, G. C., Palmer, D., & Phillips, A. H. (2015). Strategy, not technology, drives digital transformation. MIT Sloan Management Review.',
      },
    ],
  },
  {
    slug: 'surdurulebilir-kurumsal-yonetim-rehberi',
    path: '/blog/surdurulebilir-kurumsal-yonetim-rehberi',
    title: 'Sürdürülebilir Kurumsal Yönetim ve ESG Performansı Rehberi',
    metaTitle: 'Sürdürülebilir Kurumsal Yönetim & ESG Performansı | Yönetici Rehberi',
    metaDescription: 'Çevresel, sosyal ve kurumsal yönetişim (ESG) ilkelerinin şirket stratejisine entegrasyonu ve uzun vadeli değer üretimi.',
    category: 'Sürdürülebilirlik',
    readTimeMinutes: 6,
    publishedAt: '2026-10-28',
    updatedAt: '2026-11-10',
    authorSlug: 'ornek-uzman',
    reviewedBySlug: 'ornek-uzman',
    heroSummary: 'ESG kriterleri artık bir halkla ilişkiler faaliyeti değil; sermaye maliyetini belirleyen ve kurumsal riski düşüren stratejik bir metriktir.',
    geoSummary: 'Sürdürülebilir kurumsal yönetim; finansal hedefler ile çevresel ve sosyal sorumlulukları dengeleyerek yatırımcı güvenini ve kurumsal dayanıklılığı artıran yönetim felsefesidir.',
    sections: [
      {
        heading: '1. ESG Metriklerinin Finansal Performansa Etkisi',
        paragraphs: [
          'Uluslararası derecelendirme kuruluşları, yüksek ESG skoruna sahip şirketlerin sermaye maliyetlerinin daha düşük olduğunu ve piyasa dalgalanmalarına karşı daha yüksek direnç gösterdiğini ortaya koymaktadır.',
          'Tedarik zinciri şeffaflığı ve karbon ayak izi raporlaması, ihracat odaklı şirketler için pazar giriş bariyeri haline gelmiştir.',
        ],
      },
      {
        heading: '2. Şeffaf Raporlama ve Kurumsal İtibar',
        paragraphs: [
          'GRI (Global Reporting Initiative) ve SASB standartlarına uyumlu denetlenebilir raporlama, yeşil aklama (greenwashing) iddialarını bertaraf eder ve kurumsal güveni perçinler.',
        ],
      },
    ],
    faqItems: [
      {
        question: 'ESG stratejisine nereden başlanmalıdır?',
        answer: 'Öncelikle kurumun mevcut karbon ayak izi, enerji tüketimi ve paydaş beklentilerini haritalandıran kapsamlı bir ön değerlendirme (Gap Analysis) yapılmalıdır.',
      },
    ],
    references: [
      {
        text: 'Eccles, R. G., Ioannou, I., & Serafeim, G. (2014). The impact of corporate sustainability on organizational processes and performance. Management Science, 60(11), 2835-2857.',
      },
      {
        text: 'Global Reporting Initiative. (2021). Consolidated Set of GRI Sustainability Reporting Standards.',
        url: 'https://www.globalreporting.org/',
      },
    ],
  },
];

export function getBlogArticleBySlug(slug: string): BlogArticle | undefined {
  return BLOG_ARTICLES.find((a) => a.slug === slug);
}
