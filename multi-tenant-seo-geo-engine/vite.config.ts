import fs from 'node:fs';
import path from 'node:path';
import type { IncomingMessage, ServerResponse } from 'node:http';
import { defineConfig, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';
import {
  CANONICAL_ROUTES,
  LEGACY_301_REDIRECTS,
  hasGone410QueryParam,
  isGone410Request,
  normalizePathname,
} from './src/engine/routeConfig.ts';

function serve410(res: ServerResponse, distDir: string) {
  res.statusCode = 410;
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.setHeader('X-Robots-Tag', 'noindex, nofollow');
  const goneFile = path.join(distDir, '410.html');
  if (fs.existsSync(goneFile)) {
    res.end(fs.readFileSync(goneFile, 'utf8'));
  } else {
    res.end('<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>410 Gone</title></head><body><h1>410 Gone</h1></body></html>');
  }
}

function createSeoRoutingMiddleware(distDir: string) {
  return (req: IncomingMessage, res: ServerResponse, next: () => void) => {
    if (!req.url) {
      next();
      return;
    }

    const parsedUrl = new URL(req.url, 'http://localhost');
    const { pathname, searchParams, search } = parsedUrl;

    // XML Sitemaps explicit 200 handler
    if (pathname === '/sitemap-images.xml' || pathname === '/sitemap.xml') {
      const xmlFile = path.join(distDir, pathname.replace(/^\/+/, ''));
      if (fs.existsSync(xmlFile)) {
        res.statusCode = 200;
        res.setHeader('Content-Type', 'application/xml; charset=utf-8');
        res.end(fs.readFileSync(xmlFile, 'utf8'));
        return;
      }
    }

    // LLMs.txt explicit 200 handler (GEO Grounding)
    if (pathname === '/llms.txt' || pathname === '/llms-full.txt') {
      const txtFile = path.join(distDir, pathname.replace(/^\/+/, ''));
      if (fs.existsSync(txtFile)) {
        res.statusCode = 200;
        res.setHeader('Content-Type', 'text/plain; charset=utf-8');
        res.setHeader('Cache-Control', 'public, max-age=3600, must-revalidate');
        res.setHeader('X-Robots-Tag', 'noindex');
        res.end(fs.readFileSync(txtFile, 'utf8'));
        return;
      }
    }

    // Dynamic IndexNow Key verification file (any 32-hex .txt)
    if (/^\/[a-f0-9]{32}\.txt$/i.test(pathname)) {
      const fileName = pathname.replace(/^\/+/, '');
      const keyFile = path.join(distDir, fileName);
      const pubFile = path.join(path.resolve(distDir, '..', 'public'), fileName);
      const target = fs.existsSync(keyFile) ? keyFile : pubFile;
      if (fs.existsSync(target)) {
        res.statusCode = 200;
        res.setHeader('Content-Type', 'text/plain; charset=utf-8');
        res.setHeader('X-Robots-Tag', 'noindex');
        res.end(fs.readFileSync(target, 'utf8'));
        return;
      }
    }

    // Static assets pass through
    if (
      pathname.startsWith('/assets/') ||
      pathname.startsWith('/@') ||
      pathname.startsWith('/src/') ||
      pathname.startsWith('/node_modules/') ||
      /\.(js|css|png|jpg|jpeg|webp|avif|svg|ico|woff2?|ttf|json|xml|txt|webmanifest)$/i.test(pathname)
    ) {
      next();
      return;
    }

    // 1. 410 Gone: Legacy query parameters (?p=, ?page_id=, ?cat=)
    if (hasGone410QueryParam(searchParams)) {
      serve410(res, distDir);
      return;
    }

    const normalized = normalizePathname(pathname);

    // 2. 301 Permanent Redirect: Known legacy URLs
    const legacyTarget = LEGACY_301_REDIRECTS[normalized];
    if (legacyTarget) {
      res.statusCode = 301;
      res.setHeader('Location', legacyTarget);
      res.end();
      return;
    }

    // 3. Valid Canonical Route -> Trailing slash 301
    if (CANONICAL_ROUTES[normalized]) {
      if (pathname.length > 1 && pathname.endsWith('/')) {
        res.statusCode = 301;
        res.setHeader('Location', `${normalized}${search}`);
        res.end();
        return;
      }

      const candidateHtml =
        normalized === '/'
          ? path.join(distDir, 'index.html')
          : path.join(distDir, normalized.replace(/^\/+/, ''), 'index.html');
      if (fs.existsSync(candidateHtml)) {
        res.statusCode = 200;
        res.setHeader('Content-Type', 'text/html; charset=utf-8');
        res.end(fs.readFileSync(candidateHtml, 'utf8'));
        return;
      }
      next();
      return;
    }

    // 4. 410 Gone: Legacy archives/system paths
    if (isGone410Request(pathname, searchParams)) {
      serve410(res, distDir);
      return;
    }

    // 5. Unknown / Undefined Route -> 404
    res.statusCode = 404;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('X-Robots-Tag', 'noindex, nofollow');
    const notFoundFile = path.join(distDir, '404.html');
    if (fs.existsSync(notFoundFile)) {
      res.end(fs.readFileSync(notFoundFile, 'utf8'));
    } else {
      next();
    }
  };
}

function tenantSeoRoutingPlugin(): Plugin {
  const distDir = path.resolve(process.cwd(), 'dist');
  return {
    name: 'tenant-seo-routing-middleware',
    configureServer(server) {
      server.middlewares.use(createSeoRoutingMiddleware(distDir));
    },
    configurePreviewServer(server) {
      server.middlewares.use(createSeoRoutingMiddleware(distDir));
    },
  };
}

export default defineConfig({
  plugins: [
    tenantSeoRoutingPlugin(),
    react(),
    tailwindcss(),
  ],
  build: {
    sourcemap: false,
    rolldownOptions: {
      output: {
        codeSplitting: {
          groups: [
            {
              name: 'react-vendor',
              test: /[\\/]node_modules[\\/](react|react-dom|scheduler)[\\/]/,
            },
            {
              name: 'icons-vendor',
              test: /[\\/]node_modules[\\/]lucide-react[\\/]/,
            },
            {
              name: 'tenant-clusters',
              test: /[\\/]src[\\/]tenant[\\/]clusters[\\/]/,
            },
            {
              name: 'tenant-blog',
              test: /[\\/]src[\\/]tenant[\\/]blog\.config\.ts/,
            },
            {
              name: 'engine-schema',
              test: /[\\/]src[\\/]engine[\\/]schema[\\/]/,
            },
            {
              name: 'engine-presets',
              test: /[\\/]src[\\/]engine[\\/]presets[\\/]/,
            },
            {
              name: 'engine-analytics',
              test: /[\\/]src[\\/]engine[\\/]analytics[\\/]/,
            },
          ],
        },
      },
    },
  },
});
