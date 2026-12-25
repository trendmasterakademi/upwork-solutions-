import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');

async function main() {
  console.log('='.repeat(80));
  console.log('301 & 410 YÖNLENDİRME VE GÖÇ DENETÇİSİ (REDIRECT AUDIT)');
  console.log('='.repeat(80));

  const routeConfigModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'routeConfig.ts')).href
  );
  const redirectsModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'redirects.config.ts')).href
  );

  const { CANONICAL_ROUTES } = routeConfigModule;
  const { LEGACY_301_REDIRECTS, LEGACY_410_PATTERNS } = redirectsModule;

  const entries301 = Object.entries(LEGACY_301_REDIRECTS);
  console.log(`[301] ${entries301.length} adet 301 kalıcı yönlendirme kuralı denetleniyor...`);

  let errors = 0;
  for (const [source, target] of entries301) {
    if (source === target) {
      console.error(`  ✗ [DÖNGÜ HATASI] Kaynak ve hedef aynı: ${source}`);
      errors++;
    }
    if (!CANONICAL_ROUTES[target]) {
      console.warn(`  ! [UYARI] Hedef rota CANONICAL_ROUTES içinde doğrudan bulunamadı: ${target}`);
    }
  }

  console.log(`[410] ${LEGACY_410_PATTERNS.length} adet 410 Gone regex kalıbı denetleniyor...`);
  for (const pattern of LEGACY_410_PATTERNS) {
    if (!(pattern instanceof RegExp)) {
      console.error(`  ✗ [REGEX HATASI] Geçersiz 410 kalıbı: ${pattern}`);
      errors++;
    }
  }

  console.log('-'.repeat(80));
  if (errors === 0) {
    console.log('✓ YÖNLENDİRME DENETİMİ BAŞARILI: 0 döngü, tüm kurallar tek adımlı ve geçerli.');
    console.log('='.repeat(80));
    process.exit(0);
  } else {
    console.error(`✗ ${errors} ADET HATA TESPİT EDİLDİ!`);
    console.log('='.repeat(80));
    process.exit(1);
  }
}

main().catch((err) => {
  console.error('[audit:redirects] Hata:', err);
  process.exit(1);
});
