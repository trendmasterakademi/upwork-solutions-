import { BRAND_CONFIG } from './src/tenant/brand.config.ts';
import { CANONICAL_ROUTES } from './src/engine/routeConfig.ts';
import {
  LEGACY_301_REDIRECTS,
  hasGone410QueryParam,
  isGone410Request,
  normalizePathname,
} from './src/tenant/redirects.config.ts';

export const config = {
  runtime: 'edge',
  matcher: [
    '/((?!assets/|favicon|apple-touch-icon|site-media/|team-media/|icons\\.svg|manifest\\.webmanifest|sw\\.js|robots\\.txt|sitemap\\.xml|sitemap-images\\.xml|llms\\.txt|llms-full\\.txt|[a-f0-9]{32}\\.txt|404\\.html|410\\.html).*)',
  ],
};

const CANONICAL_ORIGIN = BRAND_CONFIG.canonicalOrigin;
const CANONICAL_PATHNAMES = new Set(Object.keys(CANONICAL_ROUTES));

export default function middleware(request: Request) {
  const url = new URL(request.url);
  const { pathname, searchParams, search } = url;

  // 1. 410 Gone: Legacy query parameters (?p=, ?page_id=, ?cat=)
  if (hasGone410QueryParam(searchParams)) {
    return new Response(
      `<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>410 Gone</title></head><body><h1>410 Gone</h1><p>Bu eski içerik kalıcı olarak kaldırılmıştır.</p></body></html>`,
      {
        status: 410,
        headers: {
          'Content-Type': 'text/html; charset=utf-8',
          'X-Robots-Tag': 'noindex, nofollow',
        },
      }
    );
  }

  const normalized = normalizePathname(pathname);

  // 2. 301 Permanent Redirect: Known legacy URLs
  const legacyTarget = LEGACY_301_REDIRECTS[normalized];
  if (legacyTarget) {
    return Response.redirect(`${CANONICAL_ORIGIN}${legacyTarget}`, 301);
  }

  // 3. Valid Canonical Route -> Normalize trailing slash
  if (CANONICAL_PATHNAMES.has(normalized)) {
    if (pathname.length > 1 && pathname.endsWith('/')) {
      return Response.redirect(`${CANONICAL_ORIGIN}${normalized}${search}`, 301);
    }
    // Allow request to continue
    return;
  }

  // 4. 410 Gone: Legacy patterns
  if (isGone410Request(pathname, searchParams)) {
    return new Response(
      `<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>410 Gone</title></head><body><h1>410 Gone</h1><p>Bu eski arşiv dizini kalıcı olarak kaldırılmıştır.</p></body></html>`,
      {
        status: 410,
        headers: {
          'Content-Type': 'text/html; charset=utf-8',
          'X-Robots-Tag': 'noindex, nofollow',
        },
      }
    );
  }

  // 5. Unknown route -> 404 rewrite
  return new Response(
    `<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>404 Not Found</title></head><body><h1>404 Not Found</h1></body></html>`,
    {
      status: 404,
      headers: {
        'Content-Type': 'text/html; charset=utf-8',
        'X-Robots-Tag': 'noindex, nofollow',
      },
    }
  );
}
