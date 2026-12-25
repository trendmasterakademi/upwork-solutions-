import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const distDir = path.join(rootDir, 'dist');
const distSsrDir = path.join(rootDir, 'dist-ssr');
const publicDir = path.join(rootDir, 'public');

function escapeHtmlAttr(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function escapeHtmlText(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function injectRouteHtml(templateHtml, renderedBody, meta, schemaGraph) {
  let out = templateHtml;

  // 1. <title>
  out = out.replace(
    /<title>[\s\S]*?<\/title>/i,
    `<title>${escapeHtmlText(meta.title)}</title>`
  );

  // 2. <meta name="description">
  if (/<meta\s+name="description"\s+content="[^"]*"\s*\/?>/i.test(out)) {
    out = out.replace(
      /<meta\s+name="description"\s+content="[^"]*"\s*\/?>/i,
      `<meta name="description" content="${escapeHtmlAttr(meta.description)}" />`
    );
  } else {
    out = out.replace(
      /<\/title>/i,
      `</title>\n    <meta name="description" content="${escapeHtmlAttr(meta.description)}" />`
    );
  }

  // 3. <link rel="canonical">
  const canonicalTag = `<link rel="canonical" href="${escapeHtmlAttr(meta.canonical)}" />`;
  if (/<link\s+rel="canonical"\s+href="[^"]*"\s*\/?>/i.test(out)) {
    out = out.replace(/<link\s+rel="canonical"\s+href="[^"]*"\s*\/?>/i, canonicalTag);
  } else {
    out = out.replace(/<\/title>/i, `</title>\n    ${canonicalTag}`);
  }

  // 4. hreflang tags
  const hreflangTr = `<link rel="alternate" hreflang="tr-TR" href="${escapeHtmlAttr(meta.canonical)}" />`;
  const hreflangDefault = `<link rel="alternate" hreflang="x-default" href="${escapeHtmlAttr(meta.canonical)}" />`;
  out = out.replace(/<link\s+rel="canonical"[^>]*\/?>/i, `$&    ${hreflangTr}\n    ${hreflangDefault}\n`);

  // 5. Robots meta tag
  const robotsContent = meta.robots || 'index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1';
  const robotsTag = `<meta name="robots" content="${escapeHtmlAttr(robotsContent)}" />`;
  if (/<meta\s+name="robots"\s+content="[^"]*"\s*\/?>/i.test(out)) {
    out = out.replace(/<meta\s+name="robots"\s+content="[^"]*"\s*\/?>/i, robotsTag);
  } else {
    out = out.replace(/<\/title>/i, `</title>\n    ${robotsTag}`);
  }

  // 6. OpenGraph tags
  const ogTags = `
    <meta property="og:type" content="${escapeHtmlAttr(meta.ogType)}" />
    <meta property="og:url" content="${escapeHtmlAttr(meta.canonical)}" />
    <meta property="og:title" content="${escapeHtmlAttr(meta.ogTitle)}" />
    <meta property="og:description" content="${escapeHtmlAttr(meta.ogDescription)}" />
    <meta property="og:image" content="${escapeHtmlAttr(meta.ogImage)}" />
    <meta name="twitter:card" content="summary_large_image" />
    <meta name="twitter:title" content="${escapeHtmlAttr(meta.ogTitle)}" />
    <meta name="twitter:description" content="${escapeHtmlAttr(meta.ogDescription)}" />
    <meta name="twitter:image" content="${escapeHtmlAttr(meta.ogImage)}" />`;

  out = out.replace(/<\/head>/i, `${ogTags}\n  </head>`);

  // 7. Schema.org JSON-LD Graph injection
  if (schemaGraph) {
    const jsonLdBlock = `<script type="application/ld+json" id="schema-graph">\n${JSON.stringify(schemaGraph, null, 2)}\n    </script>`;
    out = out.replace(/<\/head>/i, `    ${jsonLdBlock}\n  </head>`);
  }

  // 8. Body injection into #root
  out = out.replace(
    /<div id="root"><\/div>/i,
    `<div id="root">${renderedBody}</div>`
  );

  return out;
}

async function runPrerender() {
  console.log('[prerender] Dinamik SSG Ön-Render süreci başlatılıyor...');

  // 1. Load SSR bundle
  const ssrEntryPath = path.join(distSsrDir, 'entry-server.js');
  if (!fs.existsSync(ssrEntryPath)) {
    throw new Error(`dist-ssr/entry-server.js bulunamadı. Lütfen önce SSR derlemesini çalıştırın.`);
  }

  const ssrModule = await import(pathToFileURL(ssrEntryPath).href);
  const { renderRoute, VALID_ROUTES, NOT_FOUND_META, LASTMOD_DATE, CANONICAL_ORIGIN } = ssrModule;

  const templateHtml = fs.readFileSync(path.join(distDir, 'index.html'), 'utf8');

  // 2. Pre-render all valid canonical routes
  const routeKeys = Object.keys(VALID_ROUTES);
  console.log(`[prerender] Toplam ${routeKeys.length} adet kanonik rota tespit edildi.`);

  for (const routePath of routeKeys) {
    const { html: renderedBody, meta, schemaGraph } = renderRoute(routePath);
    const fullHtml = injectRouteHtml(templateHtml, renderedBody, meta, schemaGraph);

    if (routePath === '/') {
      fs.writeFileSync(path.join(distDir, 'index.html'), fullHtml, 'utf8');
      console.log(`  ✓ [SSG] dist/index.html (/)`);
    } else {
      const rel = routePath.replace(/^\/+/, '');
      const routeDir = path.join(distDir, rel);
      fs.mkdirSync(routeDir, { recursive: true });
      fs.writeFileSync(path.join(routeDir, 'index.html'), fullHtml, 'utf8');

      // Flat HTML for CDN / direct rewrites
      const flatHtml = path.join(distDir, `${rel}.html`);
      fs.mkdirSync(path.dirname(flatHtml), { recursive: true });
      fs.writeFileSync(flatHtml, fullHtml, 'utf8');
      console.log(`  ✓ [SSG] dist/${rel}/index.html`);
    }
  }

  // 3. Pre-render custom 404.html
  const { html: notFoundBody } = renderRoute('/404');
  const notFoundHtml = injectRouteHtml(templateHtml, notFoundBody, NOT_FOUND_META, null);
  fs.writeFileSync(path.join(distDir, '404.html'), notFoundHtml, 'utf8');
  console.log(`  ✓ [SSG] dist/404.html`);

  // 4. Pre-render custom 410.html
  const gone410Html = `<!doctype html>
<html lang="tr">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <meta name="robots" content="noindex, nofollow" />
  <title>410 Gone — İçerik Kalıcı Olarak Kaldırıldı</title>
</head>
<body style="font-family:system-ui,-apple-system,sans-serif;background:#0F172A;color:#F8FAFC;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;padding:24px;text-align:center;">
  <main style="max-width:560px;background:#1E293B;border:1px solid #334155;border-radius:24px;padding:40px 32px;">
    <p style="font-family:monospace;font-size:12px;color:#38BDF8;letter-spacing:0.08em;text-transform:uppercase;margin:0 0 12px;">HTTP 410 GONE</p>
    <h1 style="font-size:26px;margin:0 0 12px;">Bu Eski İçerik veya Sistem Dizini Kalıcı Olarak Kaldırılmıştır</h1>
    <p style="font-size:15px;line-height:1.6;color:#94A3B8;margin:0 0 24px;">Talep ettiğiniz adres artık kullanılmamaktadır. Güncel sayfalarımıza ana sayfamız üzerinden ulaşabilirsiniz.</p>
    <a href="${CANONICAL_ORIGIN}/" style="display:inline-block;background:#0284C7;color:#fff;text-decoration:none;padding:12px 24px;border-radius:999px;font-size:14px;font-weight:600;">Ana Sayfaya Dön</a>
  </main>
</body>
</html>`;
  fs.writeFileSync(path.join(distDir, '410.html'), gone410Html, 'utf8');
  console.log(`  ✓ [SSG] dist/410.html`);

  // 5. Auto-generate sitemap.xml for 200 OK canonical routes
  const sitemapEntries = routeKeys
    .map((routePath) => {
      const meta = VALID_ROUTES[routePath];
      return `  <url>
    <loc>${meta.canonical}</loc>
    <lastmod>${LASTMOD_DATE}</lastmod>
    <changefreq>${meta.changefreq}</changefreq>
    <priority>${meta.priority}</priority>
  </url>`;
    })
    .join('\n');

  const sitemapXml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${sitemapEntries}
</urlset>`;

  fs.writeFileSync(path.join(distDir, 'sitemap.xml'), sitemapXml, 'utf8');
  fs.writeFileSync(path.join(publicDir, 'sitemap.xml'), sitemapXml, 'utf8');
  console.log(`  ✓ [Sitemap] dist/sitemap.xml & public/sitemap.xml (${routeKeys.length} kanonik rota)`);

  // 6. Copy IndexNow key from public/ to dist/
  if (fs.existsSync(publicDir)) {
    const pubFiles = fs.readdirSync(publicDir);
    for (const pf of pubFiles) {
      if (/^[a-f0-9]{32}\.txt$/i.test(pf)) {
        fs.copyFileSync(path.join(publicDir, pf), path.join(distDir, pf));
        console.log(`  ✓ [IndexNow] ${pf} -> dist/${pf} kopyalandı.`);
      }
    }
  }

  console.log('[prerender] ✓ Tüm sayfaların SSG ön-render işlemi başarıyla tamamlandı.');
}

runPrerender().catch((err) => {
  console.error('[prerender] Kritik Hata:', err);
  process.exit(1);
});
