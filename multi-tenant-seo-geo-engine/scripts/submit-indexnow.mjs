import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');

const INDEXNOW_ENDPOINT = 'https://api.indexnow.org/indexnow';

async function main() {
  const brandModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'brand.config.ts')).href
  );
  const routeConfigModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'routeConfig.ts')).href
  );
  const redirectsModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'redirects.config.ts')).href
  );

  const { BRAND_CONFIG } = brandModule;
  const { CANONICAL_ROUTES } = routeConfigModule;
  const { LEGACY_301_REDIRECTS } = redirectsModule;

  const origin = BRAND_CONFIG.canonicalOrigin;
  const host = new URL(origin).hostname;
  const key = BRAND_CONFIG.indexNowKey;
  const keyLocation = `${origin}/${key}.txt`;

  const isDryRun = process.argv.includes('--dry-run');
  const isPush = process.argv.includes('--push');
  const isPurgeLegacy = process.argv.includes('--purge-legacy');

  console.log('='.repeat(80));
  console.log('INDEXNOW ANLIK ARAMA MOTORU BİLDİRİM VE GÖÇ HATTI');
  console.log('='.repeat(80));
  console.log(`Host: ${host}`);
  console.log(`Key: ${key}`);
  console.log(`Key Location: ${keyLocation}`);

  let urlList = [];

  if (isPurgeLegacy) {
    urlList = Object.keys(LEGACY_301_REDIRECTS).map((p) => `${origin}${p}`);
    console.log(`[purge-legacy] ${urlList.length} adet eski yönlendirme adresi bildiriliyor...`);
  } else {
    urlList = Object.keys(CANONICAL_ROUTES).map((p) => `${origin}${p === '/' ? '/' : p}`);
    console.log(`[canonical] ${urlList.length} adet güncel kanonik adres bildiriliyor...`);
  }

  const payload = {
    host,
    key,
    keyLocation,
    urlList,
  };

  if (isDryRun || (!isPush && !isPurgeLegacy)) {
    console.log('\n[DRY RUN] Gönderilecek JSON Yükü:');
    console.log(JSON.stringify(payload, null, 2));
    console.log('\n[DRY RUN] Gerçek gönderim için "npm run seo:indexnow:push" çalıştırın.');
    process.exit(0);
  }

  console.log(`\n[API] IndexNow API'ye gönderiliyor: ${INDEXNOW_ENDPOINT}`);
  try {
    const res = await fetch(INDEXNOW_ENDPOINT, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: JSON.stringify(payload),
    });

    console.log(`HTTP Yanıt Kodu: ${res.status} ${res.statusText}`);
    if (res.status === 200 || res.status === 202) {
      console.log('✓ BİLDİRİM BAŞARILI: Arama motorlarına anlık indeks sinyali iletildi.');
    } else {
      const text = await res.text();
      console.warn(`! API Yanıtı: ${text}`);
    }
  } catch (err) {
    console.error('API Bağlantı Hatası:', err.message);
  }
}

main().catch((err) => {
  console.error('[submit-indexnow] Hata:', err);
  process.exit(1);
});
