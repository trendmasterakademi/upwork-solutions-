import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const publicDir = path.join(rootDir, 'public');
const distDir = path.join(rootDir, 'dist');

async function main() {
  console.log('[llms-txt] Dinamik GEO llms.txt üretim süreci başlatılıyor...');

  // Load configs dynamically
  const brandModule = await import(pathToFileURL(path.join(rootDir, 'src', 'tenant', 'brand.config.ts')).href);
  const teamModule = await import(pathToFileURL(path.join(rootDir, 'src', 'tenant', 'team.config.ts')).href);
  const clusterModule = await import(pathToFileURL(path.join(rootDir, 'src', 'tenant', 'clusters.config.ts')).href);
  const blogModule = await import(pathToFileURL(path.join(rootDir, 'src', 'tenant', 'blog.config.ts')).href);
  const presetModule = await import(pathToFileURL(path.join(rootDir, 'src', 'engine', 'presets', 'index.ts')).href);

  const { BRAND_CONFIG } = brandModule;
  const { TEAM_MEMBERS } = teamModule;
  const { ALL_SERVICE_HUBS } = clusterModule;
  const { BLOG_ARTICLES, BLOG_HUB_META } = blogModule;
  const { getSectorPreset } = presetModule;

  const preset = getSectorPreset(BRAND_CONFIG.preset);
  const origin = BRAND_CONFIG.canonicalOrigin;

  // Build standard llms.txt
  let llmsTxt = `# ${BRAND_CONFIG.name}

> ${BRAND_CONFIG.description}

## Kurumsal Kimlik & İletişim Bilgileri (NAP)
- Resmi Ad: ${BRAND_CONFIG.legalName}
- Merkez: ${BRAND_CONFIG.address.streetAddress} ${BRAND_CONFIG.address.unit}, ${BRAND_CONFIG.address.postalCode} ${BRAND_CONFIG.address.locality}/${BRAND_CONFIG.address.region}
- Telefon: ${BRAND_CONFIG.phone.display} (${BRAND_CONFIG.phone.raw})
- E-Posta: ${BRAND_CONFIG.email}
- Web Sitesi: ${origin}/
- Sektörel Standart: ${preset.label}
- Düzenleyici Standart: ${preset.regulatory.standardName}
- Hizmet Formatları: Yüz yüze merkez ofis görüşmeleri veya uçtan uca şifreli online danışmanlık oturumları.

## Ekip & Yönetim Kadrosu
`;

  for (const m of TEAM_MEMBERS) {
    llmsTxt += `- [${m.name}](${origin}/ekibimiz/${m.slug}): ${m.jobTitle}. ${m.bio}\n`;
  }

  llmsTxt += `\n## Stratejik Danışmanlık ve Çözüm Hub'ları\n`;
  for (const hub of ALL_SERVICE_HUBS) {
    llmsTxt += `- [${hub.title}](${origin}${hub.path}): ${hub.answerFirst}\n`;
    for (const spoke of hub.spokes) {
      llmsTxt += `  * [${spoke.title}](${origin}${spoke.path}): ${spoke.answerFirst}\n`;
    }
  }

  llmsTxt += `\n## Bilgi Merkezi ve Araştırma Rehberleri\n`;
  llmsTxt += `- [${BLOG_HUB_META.title}](${origin}/blog): ${BLOG_HUB_META.heroSummary}\n`;
  for (const art of BLOG_ARTICLES) {
    llmsTxt += `- [${art.title}](${origin}${art.path}): ${art.geoSummary}\n`;
  }

  llmsTxt += `\n## Kurumsal Sayfalar & Politikalar
- [Ana Sayfa](${origin}/): ${BRAND_CONFIG.name} resmi ana sayfası.
- [Hakkımızda](${origin}/hakkimizda): Kurumsal vizyon, çalışma kültürü ve yetkinlikler.
- [Ekibimiz](${origin}/ekibimiz): Profesyonel yönetim ve uzman kadromuz.
- [Hizmetlerimiz](${origin}/hizmetlerimiz): Tüm çözüm ve danışmanlık alanları dizini.
- [İletişim](${origin}/iletisim): Ofis adresi, Google Maps konumu ve randevu kanalları.
- [Müşteri Rehberi](${origin}/musteri-rehberi): Hizmet akışı ve danışmanlık protokolü.
- [Editoryal İlkeler](${origin}/editoryal-ve-etik-ilkeler): Bilimsel kaynakça ve hakemli inceleme standartları.
- [KVKK Aydınlatma Bildirimi](${origin}/kisisel-verilerin-korunmasi-kanunu): 6698 sayılı kanun taahhüdü.
- [Gizlilik Politikası](${origin}/gizlilik-bildirimi): Çerez yönetimi ve veri güvenliği.
`;

  // Build extended llms-full.txt with deep details
  let llmsFullTxt = `${llmsTxt}\n## Kapsamlı Hizmet ve Metodoloji Detayları\n`;
  for (const hub of ALL_SERVICE_HUBS) {
    llmsFullTxt += `\n### ${hub.title}\n${hub.heroSummary}\n`;
    for (const spoke of hub.spokes) {
      llmsFullTxt += `\n#### ${spoke.title}\n`;
      llmsFullTxt += `Yol Haritası: ${origin}${spoke.path}\n`;
      llmsFullTxt += `Özet: ${spoke.answerFirst}\n`;
      if (spoke.highlights && spoke.highlights.length > 0) {
        llmsFullTxt += `Temel Çıktılar:\n${spoke.highlights.map((h) => `- ${h}`).join('\n')}\n`;
      }
    }
  }

  // Write files
  fs.writeFileSync(path.join(publicDir, 'llms.txt'), llmsTxt, 'utf8');
  fs.writeFileSync(path.join(publicDir, 'llms-full.txt'), llmsFullTxt, 'utf8');
  console.log('  ✓ [GEO] public/llms.txt ve public/llms-full.txt üretildi.');

  if (fs.existsSync(distDir)) {
    fs.writeFileSync(path.join(distDir, 'llms.txt'), llmsTxt, 'utf8');
    fs.writeFileSync(path.join(distDir, 'llms-full.txt'), llmsFullTxt, 'utf8');
    console.log('  ✓ [GEO] dist/llms.txt ve dist/llms-full.txt senkronize edildi.');
  }

  console.log('[llms-txt] ✓ GEO llms.txt üretimi başarıyla tamamlandı.');
}

main().catch((err) => {
  console.error('[llms-txt] Hata:', err);
  process.exit(1);
});
