export const LEGACY_301_REDIRECTS: Record<string, string> = {
  '/eski-hizmetler': '/hizmetlerimiz',
  '/eski-hizmetler/': '/hizmetlerimiz',
  '/hizmetler': '/hizmetlerimiz',
  '/hizmetler/': '/hizmetlerimiz',
  '/hakkimizda/biz-kimiz': '/hakkimizda',
  '/kurumsal': '/hakkimizda',
  '/ekip': '/ekibimiz',
  '/kadromuz': '/ekibimiz',
  '/iletisim-bilgileri': '/iletisim',
  '/bize-ulasin': '/iletisim',
};

export const LEGACY_410_PATTERNS: RegExp[] = [
  /^\/wp-(content|admin|includes|json|login|signup)/i,
  /^\/(xmlrpc\.php|feed|atom|rss|trackback)/i,
  /^\/(category|tag|author|page)\//i,
  /^\/eski-arsiv\//i,
  /^\/temp\//i,
];

export const LEGACY_410_QUERY_KEYS: string[] = [
  'p',
  'page_id',
  'cat',
  'tag',
  'author',
  'attachment_id',
  'preview',
];

export function hasGone410QueryParam(searchParams: URLSearchParams): boolean {
  for (const key of LEGACY_410_QUERY_KEYS) {
    if (searchParams.has(key)) {
      return true;
    }
  }
  return false;
}

export function isGone410Request(pathname: string, searchParams?: URLSearchParams): boolean {
  if (searchParams && hasGone410QueryParam(searchParams)) {
    return true;
  }
  const cleanPath = pathname.replace(/\/+$/, '') || '/';
  for (const pattern of LEGACY_410_PATTERNS) {
    if (pattern.test(cleanPath)) {
      return true;
    }
  }
  return false;
}
