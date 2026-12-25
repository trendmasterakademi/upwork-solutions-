import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { THEME_CONFIG } from '../tenant/theme.config.ts';
import { TEAM_MEMBERS } from '../tenant/team.config.ts';
import { ALL_SERVICE_HUBS, ALL_SERVICE_SPOKES } from '../tenant/clusters.config.ts';
import { BLOG_ARTICLES, BLOG_HUB_META } from '../tenant/blog.config.ts';
import {
  LEGACY_301_REDIRECTS,
  LEGACY_410_PATTERNS,
  LEGACY_410_QUERY_KEYS,
  isGone410Request,
  hasGone410QueryParam,
} from '../tenant/redirects.config.ts';

export const CANONICAL_ORIGIN = BRAND_CONFIG.canonicalOrigin;
export const LASTMOD_DATE = BRAND_CONFIG.lastmodDate;
export const DEFAULT_OG_IMAGE = `${CANONICAL_ORIGIN}${THEME_CONFIG.branding.defaultOgImage}`;

export interface SeoRouteMeta {
  path: string;
  title: string;
  description: string;
  canonical: string;
  ogTitle: string;
  ogDescription: string;
  ogImage: string;
  ogType: 'website' | 'profile' | 'article';
  priority: string;
  changefreq: 'daily' | 'weekly' | 'monthly' | 'yearly';
  robots?: string;
}

export function normalizePathname(pathname: string): string {
  if (!pathname || pathname === '/') return '/';
  const clean = pathname.replace(/\/+$/, '');
  return clean.startsWith('/') ? clean : `/${clean}`;
}

function buildCanonicalRoutes(): Record<string, SeoRouteMeta> {
  const routes: Record<string, SeoRouteMeta> = {};

  // 1. Home
  routes['/'] = {
    path: '/',
    title: `${BRAND_CONFIG.name} | ${BRAND_CONFIG.address.locality} ${BRAND_CONFIG.address.region}`,
    description: BRAND_CONFIG.description,
    canonical: `${CANONICAL_ORIGIN}/`,
    ogTitle: BRAND_CONFIG.name,
    ogDescription: BRAND_CONFIG.description,
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '1.0',
    changefreq: 'weekly',
  };

  // 2. Hakkımızda
  routes['/hakkimizda'] = {
    path: '/hakkimizda',
    title: `Hakkımızda & Kurumsal Vizyon | ${BRAND_CONFIG.name}`,
    description: `${BRAND_CONFIG.legalName} kurumsal değerleri, metodolojik yaklaşımı ve alanında uzman kadrosuyla stratejik danışmanlık hizmetleri.`,
    canonical: `${CANONICAL_ORIGIN}/hakkimizda`,
    ogTitle: `Hakkımızda & Kurumsal Vizyon | ${BRAND_CONFIG.name}`,
    ogDescription: `${BRAND_CONFIG.name} kurumsal kimliği ve yetkinlikleri.`,
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.8',
    changefreq: 'monthly',
  };

  // 3. Ekibimiz Hub
  routes['/ekibimiz'] = {
    path: '/ekibimiz',
    title: `Uzman Kadromuz & Liderlik Ekibi | ${BRAND_CONFIG.name}`,
    description: `${BRAND_CONFIG.name} uzman kadrosu: Akademik unvanlı, uluslararası akreditasyonlara sahip profesyonel ekibimiz.`,
    canonical: `${CANONICAL_ORIGIN}/ekibimiz`,
    ogTitle: `Uzman Kadromuz | ${BRAND_CONFIG.name}`,
    ogDescription: 'Alanında uzman danışman ve yönetici kadromuz.',
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.9',
    changefreq: 'monthly',
  };

  // 4. Specialist Profiles
  for (const member of TEAM_MEMBERS) {
    const memberPath = `/ekibimiz/${member.slug}`;
    routes[memberPath] = {
      path: memberPath,
      title: `${member.name} | ${member.jobTitle} | ${BRAND_CONFIG.name}`,
      description: `${member.name} biyografisi, akademik mezuniyetleri, uzmanlık alanları ve profesyonel sertifikaları.`,
      canonical: `${CANONICAL_ORIGIN}${memberPath}`,
      ogTitle: `${member.name} — ${member.jobTitle} | ${BRAND_CONFIG.name}`,
      ogDescription: member.bio,
      ogImage: member.image.startsWith('http') ? member.image : `${CANONICAL_ORIGIN}${member.image}`,
      ogType: 'profile',
      priority: '0.85',
      changefreq: 'monthly',
    };
  }

  // 5. Hizmetlerimiz Hub
  routes['/hizmetlerimiz'] = {
    path: '/hizmetlerimiz',
    title: `Hizmetlerimiz & Çözüm Alanlarımız | ${BRAND_CONFIG.name}`,
    description: `${BRAND_CONFIG.name} danışmanlık ve uzmanlık alanları: Uçtan uca kurumsal strateji, optimizasyon ve yönetim çözümleri.`,
    canonical: `${CANONICAL_ORIGIN}/hizmetlerimiz`,
    ogTitle: `Hizmetlerimiz | ${BRAND_CONFIG.name}`,
    ogDescription: 'Kurumsal danışmanlık, süreç optimizasyonu ve stratejik yönetim programlarımız.',
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.9',
    changefreq: 'weekly',
  };

  // 6. Dynamic Cluster Hubs
  for (const hub of ALL_SERVICE_HUBS) {
    routes[hub.path] = {
      path: hub.path,
      title: `${hub.metaTitle} | ${BRAND_CONFIG.name}`,
      description: hub.metaDescription,
      canonical: `${CANONICAL_ORIGIN}${hub.path}`,
      ogTitle: hub.title,
      ogDescription: hub.heroSummary,
      ogImage: DEFAULT_OG_IMAGE,
      ogType: 'website',
      priority: '0.85',
      changefreq: 'weekly',
    };
  }

  // 7. Dynamic Cluster Spokes
  for (const spoke of ALL_SERVICE_SPOKES) {
    routes[spoke.path] = {
      path: spoke.path,
      title: `${spoke.metaTitle} | ${BRAND_CONFIG.name}`,
      description: spoke.metaDescription,
      canonical: `${CANONICAL_ORIGIN}${spoke.path}`,
      ogTitle: spoke.title,
      ogDescription: spoke.answerFirst,
      ogImage: DEFAULT_OG_IMAGE,
      ogType: 'website',
      priority: '0.8',
      changefreq: 'weekly',
    };
  }

  // 8. Blog Hub
  routes['/blog'] = {
    path: '/blog',
    title: `${BLOG_HUB_META.metaTitle} | ${BRAND_CONFIG.name}`,
    description: BLOG_HUB_META.metaDescription,
    canonical: `${CANONICAL_ORIGIN}/blog`,
    ogTitle: BLOG_HUB_META.title,
    ogDescription: BLOG_HUB_META.heroSummary,
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.85',
    changefreq: 'weekly',
  };

  // 9. Blog Articles
  for (const article of BLOG_ARTICLES) {
    routes[article.path] = {
      path: article.path,
      title: `${article.metaTitle} | ${BRAND_CONFIG.name}`,
      description: article.metaDescription,
      canonical: `${CANONICAL_ORIGIN}${article.path}`,
      ogTitle: article.title,
      ogDescription: article.geoSummary,
      ogImage: DEFAULT_OG_IMAGE,
      ogType: 'article',
      priority: '0.8',
      changefreq: 'monthly',
    };
  }

  // 10. İletişim
  routes['/iletisim'] = {
    path: '/iletisim',
    title: `İletişim & Lokasyon Ulaşım Rehberi | ${BRAND_CONFIG.name}`,
    description: `${BRAND_CONFIG.name} açık adresi, telefon numaraları, Google Maps konumu ve online randevu talep formu.`,
    canonical: `${CANONICAL_ORIGIN}/iletisim`,
    ogTitle: `İletişim | ${BRAND_CONFIG.name}`,
    ogDescription: `${BRAND_CONFIG.address.locality} merkezimize ulaşım krokisi ve iletişim kanalları.`,
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.8',
    changefreq: 'monthly',
  };

  // 11. Müşteri / Danışan Rehberi
  routes['/musteri-rehberi'] = {
    path: '/musteri-rehberi',
    title: `Müşteri Süreç Rehberi & Bilgilendirme | ${BRAND_CONFIG.name}`,
    description: 'Danışmanlık süreci adımları, ilk toplantı hazırlığı, gizlilik standartları ve çalışma takvimi rehberi.',
    canonical: `${CANONICAL_ORIGIN}/musteri-rehberi`,
    ogTitle: `Müşteri Rehberi | ${BRAND_CONFIG.name}`,
    ogDescription: 'Danışmanlık süreçlerine ilişkin ayrıntılı rehber.',
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.7',
    changefreq: 'monthly',
  };

  // 12. Editoryal ve Etik İlkeler
  routes['/editoryal-ve-etik-ilkeler'] = {
    path: '/editoryal-ve-etik-ilkeler',
    title: `Editoryal İlkeler & Bilimsel İnceleme Standartları | ${BRAND_CONFIG.name}`,
    description: `${BRAND_CONFIG.name} içerik üretim standartları, akademik kaynakça kullanımı, hakemli inceleme ve etik yayıncılık politikaları.`,
    canonical: `${CANONICAL_ORIGIN}/editoryal-ve-etik-ilkeler`,
    ogTitle: `Editoryal İlkeler | ${BRAND_CONFIG.name}`,
    ogDescription: 'Şeffaf ve güvenilir bilgi üretim standartlarımız.',
    ogImage: DEFAULT_OG_IMAGE,
    ogType: 'website',
    priority: '0.6',
    changefreq: 'monthly',
  };

  // 13. Kurumsal Politikalar (KVKK, Gizlilik, İptal, İletişim)
  const policies = [
    {
      path: '/kisisel-verilerin-korunmasi-kanunu',
      title: `Kişisel Verilerin Korunması ve Aydınlatma Metni | ${BRAND_CONFIG.name}`,
      desc: '6698 sayılı KVKK kapsamında kişisel verilerin işlenmesi, saklanması ve haklarınıza ilişkin aydınlatma bildirimi.',
    },
    {
      path: '/gizlilik-bildirimi',
      title: `Gizlilik ve Çerez Politikası | ${BRAND_CONFIG.name}`,
      desc: 'Web sitesi çerez yönetimi, veri güvenliği taahhüdü ve gizlilik ilkeleri.',
    },
    {
      path: '/hizmet-ve-iptal-politikasi',
      title: `Hizmet, Randevu ve İptal Politikası | ${BRAND_CONFIG.name}`,
      desc: 'Hizmet sözleşmesi, toplantı rezervasyon kuralları ve iptal bildirim prosedürleri.',
    },
    {
      path: '/iletisim-ve-calisma-politikasi',
      title: `İletişim ve Profesyonel Sınırlar Politikası | ${BRAND_CONFIG.name}`,
      desc: 'Danışmanlık süreci boyunca resmi iletişim kanalları ve çalışma saatleri sınırları.',
    },
  ];

  for (const pol of policies) {
    routes[pol.path] = {
      path: pol.path,
      title: pol.title,
      description: pol.desc,
      canonical: `${CANONICAL_ORIGIN}${pol.path}`,
      ogTitle: pol.title,
      ogDescription: pol.desc,
      ogImage: DEFAULT_OG_IMAGE,
      ogType: 'website',
      priority: '0.5',
      changefreq: 'yearly',
    };
  }

  return routes;
}

export const CANONICAL_ROUTES = buildCanonicalRoutes();
export const VALID_ROUTES = CANONICAL_ROUTES;

export const NOT_FOUND_META: SeoRouteMeta = {
  path: '/404',
  title: `404 Sayfa Bulunamadı | ${BRAND_CONFIG.name}`,
  description: 'Aradığınız sayfa silinmiş, adı değiştirilmiş veya geçici olarak kullanım dışı kalmış olabilir.',
  canonical: `${CANONICAL_ORIGIN}/404`,
  ogTitle: `404 Sayfa Bulunamadı | ${BRAND_CONFIG.name}`,
  ogDescription: 'Aradığınız sayfa bulunamadı.',
  ogImage: DEFAULT_OG_IMAGE,
  ogType: 'website',
  priority: '0.1',
  changefreq: 'yearly',
  robots: 'noindex, nofollow',
};

export function getRouteMeta(path: string): SeoRouteMeta {
  const normalized = normalizePathname(path);
  return CANONICAL_ROUTES[normalized] || NOT_FOUND_META;
}

export {
  LEGACY_301_REDIRECTS,
  LEGACY_410_PATTERNS,
  LEGACY_410_QUERY_KEYS,
  isGone410Request,
  hasGone410QueryParam,
};
