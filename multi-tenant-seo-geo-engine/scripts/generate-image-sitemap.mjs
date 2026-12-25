import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const publicDir = path.join(rootDir, 'public');
const distDir = path.join(rootDir, 'dist');

async function main() {
  console.log('[sitemap-images] Görsel site haritası üretimi başlatılıyor...');

  const routeConfigModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'routeConfig.ts')).href
  );
  const { CANONICAL_ROUTES, CANONICAL_ORIGIN } = routeConfigModule;

  const entries = Object.keys(CANONICAL_ROUTES).map((routePath) => {
    const meta = CANONICAL_ROUTES[routePath];
    const imgUrl = meta.ogImage.startsWith('http') ? meta.ogImage : `${CANONICAL_ORIGIN}${meta.ogImage}`;
    const imgTitle = meta.ogTitle || meta.title;

    return `  <url>
    <loc>${meta.canonical}</loc>
    <image:image>
      <image:loc>${imgUrl}</image:loc>
      <image:title>${imgTitle.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')}</image:title>
    </image:image>
  </url>`;
  });

  const xmlContent = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"
        xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">
${entries.join('\n')}
</urlset>`;

  fs.writeFileSync(path.join(publicDir, 'sitemap-images.xml'), xmlContent, 'utf8');
  console.log(`  ✓ [sitemap-images] public/sitemap-images.xml (${entries.length} görsel rotası)`);

  if (fs.existsSync(distDir)) {
    fs.writeFileSync(path.join(distDir, 'sitemap-images.xml'), xmlContent, 'utf8');
    console.log(`  ✓ [sitemap-images] dist/sitemap-images.xml senkronize edildi.`);
  }

  console.log('[sitemap-images] ✓ Görsel site haritası başarıyla oluşturuldu.');
}

main().catch((err) => {
  console.error('[sitemap-images] Hata:', err);
  process.exit(1);
});
