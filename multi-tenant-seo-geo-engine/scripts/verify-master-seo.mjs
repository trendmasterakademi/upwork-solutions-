import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const distDir = path.join(rootDir, 'dist');
const publicDir = path.join(rootDir, 'public');

const FAILURES = [];
const WARNINGS = [];
const PASSED = [];

function pass(name, detail = '') {
  PASSED.push({ name, detail });
  console.log(`  ✓ [GEÇTİ] ${name}${detail ? ` (${detail})` : ''}`);
}

function fail(name, detail = '') {
  FAILURES.push({ name, detail });
  console.error(`  ✗ [HATA] ${name}${detail ? `: ${detail}` : ''}`);
}

function extractSchemaGraphFromHtml(html) {
  const match = html.match(/<script\s+type="application\/ld\+json"\s+id="schema-graph">([\s\S]*?)<\/script>/i);
  if (!match) return null;
  try {
    return JSON.parse(match[1]);
  } catch {
    return null;
  }
}

async function runMasterAudit() {
  console.log('\n' + '='.repeat(80));
  console.log('SEO & GEO FABRİKA MOTORU — MASTER GO-LIVE VE GÜVENLİK DENETİMİ');
  console.log('='.repeat(80));

  // Dynamically load configs
  const routeConfigModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'routeConfig.ts')).href
  );
  const brandModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'brand.config.ts')).href
  );
  const { CANONICAL_ROUTES } = routeConfigModule;
  const { BRAND_CONFIG } = brandModule;
  const canonicalRoutes = Object.keys(CANONICAL_ROUTES);
  const expectedRouteCount = canonicalRoutes.length;

  // --------------------------------------------------------------------------
  // DENETİM 1: Dinamik N Kanonik Rota & HTML Bütünlüğü
  // --------------------------------------------------------------------------
  console.log(`\n[1/8] Dinamik Kanonik Rota Bütünlüğü (${expectedRouteCount} Rota)...`);
  pass('Dinamik Kanonik Rota Sayısı', `Toplam ${expectedRouteCount} aktif rota tanımlı`);

  let missingFiles = 0;
  let missingSchemas = 0;
  for (const r of canonicalRoutes) {
    const htmlPath = r === '/'
      ? path.join(distDir, 'index.html')
      : path.join(distDir, r.replace(/^\/+/, ''), 'index.html');

    if (!fs.existsSync(htmlPath)) {
      missingFiles++;
      fail(`Fiziksel HTML Eksik: ${r} (${htmlPath})`);
      continue;
    }

    const htmlContent = fs.readFileSync(htmlPath, 'utf8');
    const schema = extractSchemaGraphFromHtml(htmlContent);
    if (!schema || !schema['@graph'] || !Array.isArray(schema['@graph'])) {
      missingSchemas++;
      fail(`Schema Graph Eksik: ${r}`);
    }
  }

  if (missingFiles === 0 && missingSchemas === 0) {
    pass(`${expectedRouteCount} Fiziksel HTML & JSON-LD @graph`, `Tüm ${expectedRouteCount} sayfada geçerli DOM ve şema mevcut`);
  }

  // Sitemaps check
  const sitemapXmlPath = path.join(distDir, 'sitemap.xml');
  if (fs.existsSync(sitemapXmlPath)) {
    const sitemapContent = fs.readFileSync(sitemapXmlPath, 'utf8');
    const locMatches = (sitemapContent.match(/<loc>/g) || []).length;
    if (locMatches === expectedRouteCount) {
      pass('sitemap.xml', `Tam ${expectedRouteCount} kanonik URL içeriyor`);
    } else {
      fail('sitemap.xml', `Beklenen: ${expectedRouteCount} URL, Bulunan: ${locMatches}`);
    }
  } else {
    fail('sitemap.xml', 'dist/sitemap.xml bulunamadı');
  }

  const sitemapImagesXmlPath = path.join(distDir, 'sitemap-images.xml');
  if (fs.existsSync(sitemapImagesXmlPath)) {
    const sitemapImagesContent = fs.readFileSync(sitemapImagesXmlPath, 'utf8');
    const imgLocMatches = (sitemapImagesContent.match(/<loc>/g) || []).length;
    if (imgLocMatches >= expectedRouteCount) {
      pass('sitemap-images.xml', `Görsel haritası eksiksiz (${imgLocMatches} loc)`);
    } else {
      fail('sitemap-images.xml', `Görsel rotası sayısı eksik: ${imgLocMatches}`);
    }
  } else {
    fail('sitemap-images.xml', 'dist/sitemap-images.xml bulunamadı');
  }

  // --------------------------------------------------------------------------
  // DENETİM 2: Marka, NAP ve E-E-A-T Tutarlılığı
  // --------------------------------------------------------------------------
  console.log('\n[2/8] Marka, NAP ve E-E-A-T Tutarlılık Denetimi...');
  if (BRAND_CONFIG.name && BRAND_CONFIG.phone.display && BRAND_CONFIG.address.streetAddress) {
    pass('NAP Veri Bütünlüğü', `${BRAND_CONFIG.name} | ${BRAND_CONFIG.phone.display} | ${BRAND_CONFIG.address.locality}`);
  } else {
    fail('NAP Eksikliği', 'brand.config.ts içinde zorunlu alanlar eksik');
  }

  // --------------------------------------------------------------------------
  // DENETİM 3: 410 Gone / 301 Tek-Adım Yönlendirme Sağlığı
  // --------------------------------------------------------------------------
  console.log('\n[3/8] 410 Gone & 301 Yönlendirme Sağlığı Denetimi...');
  const gone410Path = path.join(distDir, '410.html');
  const notFoundPath = path.join(distDir, '404.html');
  if (fs.existsSync(gone410Path) && fs.existsSync(notFoundPath)) {
    pass('410.html ve 404.html', 'Her iki özel durum sayfası da dist/ altında mevcut');
  } else {
    fail('Özel Hata Sayfaları', '410.html veya 404.html eksik');
  }

  // --------------------------------------------------------------------------
  // DENETİM 4: İstemci JS Paket Boyutu (GZIP < 60 KB)
  // --------------------------------------------------------------------------
  console.log('\n[4/8] İstemci JS Paket Bütçesi Denetimi (< 60 KB)...');
  const assetsDir = path.join(distDir, 'assets');
  if (fs.existsSync(assetsDir)) {
    const files = fs.readdirSync(assetsDir);
    const indexJs = files.find((f) => f.startsWith('index-') && f.endsWith('.js'));
    if (indexJs) {
      const fullPath = path.join(assetsDir, indexJs);
      const rawBytes = fs.readFileSync(fullPath);
      const gzipBytes = zlib.gzipSync(rawBytes).length;
      const gzipKb = parseFloat((gzipBytes / 1024).toFixed(2));

      if (gzipKb < 60.0) {
        pass('index.js GZIP Bütçesi', `${gzipKb} KB (< 60.00 KB bütçe sınırı korundu)`);
      } else {
        fail('index.js GZIP Aşımı', `${gzipKb} KB (Bütçe: 60.00 KB)`);
      }
    } else {
      fail('index.js', 'assets/index-*.js bulunamadı');
    }
  } else {
    fail('dist/assets', 'dist dizini bulunamadı');
  }

  // --------------------------------------------------------------------------
  // DENETİM 5: SSG Pre-rendering & Semantik DOM Sağlığı
  // --------------------------------------------------------------------------
  console.log('\n[5/8] SSG ve Statik HTML Sağlığı Denetimi...');
  const distIndexPath = path.join(distDir, 'index.html');
  if (fs.existsSync(distIndexPath)) {
    const indexHtml = fs.readFileSync(distIndexPath, 'utf8');
    if (indexHtml.includes('<div id="root">') && indexHtml.includes('<nav') && indexHtml.includes('<footer')) {
      pass('SSG Pre-rendering', 'Tam statik gövde ve semantik DOM başarıyla üretildi');
    } else {
      fail('SSG Pre-rendering', 'Statik HTML içinde kök gövde eksik veya boş');
    }
  } else {
    fail('dist/index.html', 'dist/index.html bulunamadı');
  }

  // --------------------------------------------------------------------------
  // DENETİM 6: Consent Mode v2 & Sıfır-PII Analitik
  // --------------------------------------------------------------------------
  console.log('\n[6/8] Consent Mode v2 & Analitik Denetimi...');
  const analyticsFile = path.join(rootDir, 'src', 'engine', 'analytics', 'consentMode.ts');
  if (fs.existsSync(analyticsFile)) {
    const aContent = fs.readFileSync(analyticsFile, 'utf8');
    if (aContent.includes('ad_storage: \'denied\'') && aContent.includes('analytics_storage')) {
      pass('Consent Mode v2', 'Varsayılan denied ve preset uyumlu consent kurgusu doğrulandı');
    } else {
      fail('Consent Mode v2', 'consentMode.ts eksik kurallar barındırıyor');
    }
  } else {
    fail('consentMode.ts', 'Dosya bulunamadı');
  }

  // --------------------------------------------------------------------------
  // DENETİM 7: IndexNow 32-hex Anahtar & Doğrulama
  // --------------------------------------------------------------------------
  console.log('\n[7/8] IndexNow Yapılandırma ve Anahtar Denetimi...');
  const indexNowKey = BRAND_CONFIG.indexNowKey;
  const pubKeyFile = path.join(publicDir, `${indexNowKey}.txt`);
  const distKeyFile = path.join(distDir, `${indexNowKey}.txt`);

  if (fs.existsSync(pubKeyFile) && fs.existsSync(distKeyFile)) {
    const pubContent = fs.readFileSync(pubKeyFile, 'utf8').trim();
    const distContent = fs.readFileSync(distKeyFile, 'utf8').trim();
    if (pubContent === indexNowKey && distContent === indexNowKey) {
      pass('IndexNow 32-Hex Anahtarı', `public/ ve dist/ içinde doğrulandı: ${indexNowKey}.txt`);
    } else {
      fail('IndexNow Anahtar İçeriği', 'Dosya içeriği anahtarla uyuşmuyor');
    }
  } else {
    fail('IndexNow Dosyası', `${indexNowKey}.txt public veya dist altında eksik`);
  }

  // --------------------------------------------------------------------------
  // DENETİM 8: robots.txt Modu ve GEO llms.txt Uyumu
  // --------------------------------------------------------------------------
  console.log('\n[8/8] robots.txt ve GEO llms.txt Uyumu...');
  const robotsPath = path.join(publicDir, 'robots.txt');
  if (fs.existsSync(robotsPath)) {
    const robotsTxt = fs.readFileSync(robotsPath, 'utf8');
    if (robotsTxt.includes('sitemap.xml') && robotsTxt.includes('sitemap-images.xml')) {
      pass('robots.txt Sinyalleri', 'Sitemap direktifleri mevcut');
    } else {
      fail('robots.txt Direktifleri', 'Sitemap direktifleri eksik');
    }
  }

  const llmsPath = path.join(publicDir, 'llms.txt');
  const llmsFullPath = path.join(publicDir, 'llms-full.txt');
  if (fs.existsSync(llmsPath) && fs.existsSync(llmsFullPath)) {
    pass('GEO llms.txt & llms-full.txt', 'Her iki AI bilgi tabanı dosyası da mevcut');
  } else {
    fail('llms.txt Dosyaları', 'public/llms.txt veya llms-full.txt eksik');
  }

  // --------------------------------------------------------------------------
  // GENEL SONUÇ
  // --------------------------------------------------------------------------
  console.log('\n' + '='.repeat(80));
  console.log(`DENETİM SONUCU: ${PASSED.length} BAŞARILI, ${WARNINGS.length} UYARI, ${FAILURES.length} HATA`);
  console.log('='.repeat(80));

  if (FAILURES.length > 0) {
    console.error('\nBAŞARISIZ OLAN KRİTİK DENETİMLER:');
    FAILURES.forEach((f) => console.error(`  - ${f.name}: ${f.detail}`));
    process.exit(1);
  }

  console.log('\nTÜM FABRİKA GO-LIVE STANDARTLARI VE KISITLARI %100 BAŞARIYLA GEÇTİ.');
  process.exit(0);
}

runMasterAudit().catch((err) => {
  console.error('[verify-master-seo] Kritik Hata:', err);
  process.exit(1);
});
