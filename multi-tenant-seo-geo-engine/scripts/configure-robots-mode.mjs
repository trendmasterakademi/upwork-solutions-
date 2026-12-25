import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const robotsFile = path.join(rootDir, 'public', 'robots.txt');

async function main() {
  const brandModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'brand.config.ts')).href
  );
  const { BRAND_CONFIG } = brandModule;
  const origin = BRAND_CONFIG.canonicalOrigin;

  const isMigration = process.argv.includes('--migration');
  const isLock = process.argv.includes('--lock');

  if (!isMigration && !isLock) {
    console.log('Kullanım: node configure-robots-mode.mjs [--migration | --lock]');
    process.exit(1);
  }

  let content = '';

  if (isMigration) {
    console.log('[robots] Göç modu (Migration Mode) aktifleştiriliyor...');
    content = `# ROBOTS.TXT - MIGRATION MODE (Hızlı 301/410 Taraması İçin Açık)
User-agent: *
Allow: /

# Canonical Sitemaps
Sitemap: ${origin}/sitemap.xml
Sitemap: ${origin}/sitemap-images.xml
`;
  } else {
    console.log('[robots] Kilit modu (Lock Mode / Production) aktifleştiriliyor...');
    content = `# ROBOTS.TXT - PRODUCTION LOCK MODE (Sıkı Güvenlik ve Temiz İndeks)
User-agent: *
Allow: /
Disallow: /admin
Disallow: /private/
Disallow: /api/
Disallow: /wp-admin
Disallow: /wp-includes

# Canonical Sitemaps
Sitemap: ${origin}/sitemap.xml
Sitemap: ${origin}/sitemap-images.xml
`;
  }

  fs.writeFileSync(robotsFile, content, 'utf8');
  console.log(`✓ public/robots.txt başarıyla güncellendi (${isMigration ? 'MIGRATION' : 'LOCK'} MODU).`);
}

main().catch((err) => {
  console.error('[configure-robots] Hata:', err);
  process.exit(1);
});
