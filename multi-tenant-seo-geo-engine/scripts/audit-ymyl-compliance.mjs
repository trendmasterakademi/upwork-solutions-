import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');

async function main() {
  console.log('='.repeat(80));
  console.log('SEKTÖREL MEVZUAT VE YASAKLI KELİME DENETÇİSİ (COMPLIANCE AUDIT)');
  console.log('='.repeat(80));

  const brandModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'brand.config.ts')).href
  );
  const clusterModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'clusters.config.ts')).href
  );
  const blogModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'tenant', 'blog.config.ts')).href
  );
  const complianceModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'compliance', 'complianceEngine.ts')).href
  );
  const presetModule = await import(
    pathToFileURL(path.join(rootDir, 'src', 'engine', 'presets', 'index.ts')).href
  );

  const { BRAND_CONFIG } = brandModule;
  const { ALL_SERVICE_HUBS, ALL_SERVICE_SPOKES } = clusterModule;
  const { BLOG_ARTICLES } = blogModule;
  const { scanTextForCompliance } = complianceModule;
  const { getSectorPreset } = presetModule;

  const preset = getSectorPreset(BRAND_CONFIG.preset);
  console.log(`Aktif Sektör Paketi: ${preset.label}`);
  console.log(`Uygulanan Standart: ${preset.regulatory.standardName}`);
  console.log(`Yasaklı Terim Sayısı: ${preset.regulatory.restrictedKeywords.length}`);
  console.log('-'.repeat(80));

  const allViolations = [];

  // 1. Scan Brand
  const brandViolations = scanTextForCompliance(
    `${BRAND_CONFIG.name} ${BRAND_CONFIG.description}`,
    'brand.config.ts (Marka Açıklaması)'
  );
  allViolations.push(...brandViolations);

  // 2. Scan Hubs
  for (const hub of ALL_SERVICE_HUBS) {
    const hubText = `${hub.title} ${hub.metaDescription} ${hub.heroSummary} ${hub.answerFirst}`;
    const hubViolations = scanTextForCompliance(hubText, `Hub: ${hub.title} (${hub.path})`);
    allViolations.push(...hubViolations);
  }

  // 3. Scan Spokes
  for (const spoke of ALL_SERVICE_SPOKES) {
    const spokeText = `${spoke.title} ${spoke.metaDescription} ${spoke.answerFirst} ${spoke.highlights.join(' ')}`;
    const spokeViolations = scanTextForCompliance(spokeText, `Spoke: ${spoke.title} (${spoke.path})`);
    allViolations.push(...spokeViolations);
  }

  // 4. Scan Blog Articles
  for (const article of BLOG_ARTICLES) {
    const articleText = `${article.title} ${article.metaDescription} ${article.heroSummary} ${article.geoSummary}`;
    const artViolations = scanTextForCompliance(articleText, `Blog: ${article.title} (${article.path})`);
    allViolations.push(...artViolations);
  }

  if (allViolations.length === 0) {
    console.log(`✓ MEVZUAT DENETİMİ BAŞARILI: 0 ihlal tespit edildi. İçerik %100 uyumludur.`);
    console.log('='.repeat(80));
    process.exit(0);
  }

  console.error(`✗ [UYARI] ${allViolations.length} adet mevzuat riski taşıyan ifade bulundu:`);
  for (const v of allViolations) {
    console.error(`  - [${v.location}] Yasaklı Terim: "${v.keyword}"`);
    if (v.suggestedReplacement) {
      console.log(`    Önerilen İfade: "${v.suggestedReplacement}"`);
    }
  }
  console.log('='.repeat(80));
  process.exit(1);
}

main().catch((err) => {
  console.error('[audit:ymyl] Hata:', err);
  process.exit(1);
});
