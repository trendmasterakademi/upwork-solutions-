import type { ClusterHubData } from './types.ts';

export const SAMPLE_MANAGEMENT_CLUSTER: ClusterHubData = {
  id: 'kurumsal-danismanlik',
  slug: 'kurumsal-danismanlik',
  path: '/hizmetlerimiz/kurumsal-danismanlik',
  title: 'Kurumsal Danışmanlık ve Dijital Dönüşüm Hizmetleri',
  shortTitle: 'Kurumsal Danışmanlık',
  metaTitle: 'Kurumsal Danışmanlık & Dijital Dönüşüm Hizmetleri | Profesyonel Çözümler',
  metaDescription: 'Kurumların verimliliğini, dijital yetkinliklerini ve stratejik esnekliğini artıran uçtan uca kurumsal danışmanlık ve dönüşüm programları.',
  heroSummary: 'Büyüyen ve ölçeklenen organizasyonlar için kurumsal çeviklik, veri odaklı karar mekanizmaları ve uçtan uca dijital dönüşüm yol haritaları.',
  answerFirst: 'Kurumsal danışmanlık, şirketlerin organizasyonel yapılarını modernize eden, iş süreçlerini dijitalleştiren ve operasyonel verimliliği artıran stratejik mühendislik desteğidir.',
  faqItems: [
    {
      question: 'Kurumsal dönüşüm programları ne kadar sürede sonuç verir?',
      answer: 'İlk 90 gün içinde hızlı kazanım (quick-wins) çıktıları elde edilirken, kalıcı kültürel ve operasyonel dönüşüm genellikle 6 ila 12 aylık fazlar halinde hayata geçirilir.',
    },
    {
      question: 'Danışmanlık süreci şirket içi ekiplerle nasıl koordine edilir?',
      answer: 'Haftalık çevik (agile) sprint toplantıları, KPI gösterge panoları ve ortak çalışma atölyeleri ile kurum içi liderlik ekibiyle tam entegrasyon sağlanır.',
    },
  ],
  spokes: [
    {
      id: 'yonetim-danismanligi',
      slug: 'yonetim-danismanligi',
      path: '/hizmetlerimiz/kurumsal-danismanlik/yonetim-danismanligi',
      title: 'Stratejik Yönetim ve Liderlik Danışmanlığı',
      shortTitle: 'Yönetim Danışmanlığı',
      metaTitle: 'Stratejik Yönetim & Liderlik Danışmanlığı | Kurumsal Performans',
      metaDescription: 'Üst yönetim ve icra kurullarına özel stratejik yön belirleme, hedef yayılımı (OKR) ve organizasyonel tasarım danışmanlığı.',
      answerFirst: 'Stratejik yönetim danışmanlığı, tepe yöneticilerin pazar belirsizliklerine karşı dirençli iş modelleri geliştirmesini ve kaynaklarını en verimli alanlara yönlendirmesini sağlayan rehberliktir.',
      highlights: [
        'OKR & KPI Hedef Mimarisi Kurulumu',
        'Liderlik ve İcra Kurulu Hizalama Çalıştayları',
        'Uluslararası Büyüme ve Pazar Genişleme Stratejisi',
      ],
      parentHubSlug: 'kurumsal-danismanlik',
      parentHubPath: '/hizmetlerimiz/kurumsal-danismanlik',
      parentHubTitle: 'Kurumsal Danışmanlık',
      faqItems: [
        {
          question: 'Yönetim danışmanlığı hangi ölçekteki şirketler için uygundur?',
          answer: 'KOBİ ölçeğinden çok uluslu holdinglere kadar büyüme veya yeniden yapılanma sürecindeki tüm kurumsal yapılar faydalanabilir.',
        },
      ],
    },
    {
      id: 'surec-optimizasyonu',
      slug: 'surec-optimizasyonu',
      path: '/hizmetlerimiz/kurumsal-danismanlik/surec-optimizasyonu',
      title: 'Operasyonel Süreç Optimizasyonu ve Yalın Yönetim',
      shortTitle: 'Süreç Optimizasyonu',
      metaTitle: 'Operasyonel Süreç Optimizasyonu & Yalın Yönetim | Verimlilik',
      metaDescription: 'Yalın 6 Sigma metodolojisi ile israfları ortadan kaldıran, operasyon maliyetlerini düşüren ve süreç hızını artıran optimizasyon programları.',
      answerFirst: 'Süreç optimizasyonu; şirket içindeki darboğazları, mükerrer iş adımlarını ve katma değersiz süreçleri tespit ederek iş akışlarını otomatik ve hatasız hale getirme disiplinidir.',
      highlights: [
        'Değer Akış Haritalama (VSM) ve İsraf Analizi',
        'İş Süreçleri Otomasyonu (BPA/RPA)',
        'Operasyonel Maliyet Düşürme ve Kalite Standartları',
      ],
      parentHubSlug: 'kurumsal-danismanlik',
      parentHubPath: '/hizmetlerimiz/kurumsal-danismanlik',
      parentHubTitle: 'Kurumsal Danışmanlık',
      faqItems: [
        {
          question: 'Süreç optimizasyonu sonucunda ne kadar verimlilik artışı beklenir?',
          answer: 'Tipik projelerimizde operasyonel işlem sürelerinde %30-%50 kısalma ve birim işlem maliyetlerinde %20-%35 tasarruf sağlanmaktadır.',
        },
      ],
    },
  ],
};
