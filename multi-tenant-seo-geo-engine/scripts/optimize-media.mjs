import fs from 'node:fs';
import path from 'node:path';
import sharp from 'sharp';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const rawMediaDir = path.join(rootDir, 'raw-media');
const publicDir = path.join(rootDir, 'public');
const siteMediaDir = path.join(publicDir, 'site-media');
const teamMediaDir = path.join(publicDir, 'team-media');

fs.mkdirSync(siteMediaDir, { recursive: true });
fs.mkdirSync(teamMediaDir, { recursive: true });

console.log('[media:optimize] Görsel optimizasyon hattı başlatılıyor...');

async function ensureDefaultPlaceholders() {
  const ogFile = path.join(siteMediaDir, 'og-cover.jpg');
  if (fs.existsSync(ogFile)) {
    console.log('[media:optimize] Mevcut site görselleri doğrulandı.');
    return;
  }

  console.log('[media:optimize] raw-media boş; başlangıç vektör görselleri üretiliyor...');
  const ogSvg = Buffer.from(`
<svg width="1200" height="630" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="g" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#0f172a" />
      <stop offset="100%" stop-color="#1e293b" />
    </linearGradient>
  </defs>
  <rect width="1200" height="630" fill="url(#g)" />
  <circle cx="600" cy="240" r="70" fill="none" stroke="#38bdf8" stroke-width="8" />
  <text x="600" y="380" font-size="44" font-weight="bold" fill="#f8fafc" text-anchor="middle" font-family="system-ui, sans-serif">SEO &amp; GEO Starter Engine</text>
  <text x="600" y="440" font-size="22" fill="#94a3b8" text-anchor="middle" font-family="system-ui, sans-serif">Enterprise Multi-Tenant SSG Architecture</text>
</svg>
  `);

  const avatarSvg = Buffer.from(`
<svg width="800" height="800" xmlns="http://www.w3.org/2000/svg">
  <rect width="800" height="800" fill="#1e293b" />
  <circle cx="400" cy="320" r="160" fill="#334155" />
  <circle cx="400" cy="720" r="280" fill="#334155" />
</svg>
  `);

  await sharp(ogSvg).jpeg({ quality: 85 }).toFile(path.join(siteMediaDir, 'og-cover.jpg'));
  await sharp(ogSvg).webp({ quality: 85 }).toFile(path.join(siteMediaDir, 'hero.webp'));
  await sharp(ogSvg).resize(1200, 630).avif({ quality: 75 }).toFile(path.join(siteMediaDir, 'hero-1200w.avif'));
  await sharp(ogSvg).resize(800, 420).avif({ quality: 75 }).toFile(path.join(siteMediaDir, 'hero-800w.avif'));
  await sharp(ogSvg).resize(480, 252).avif({ quality: 75 }).toFile(path.join(siteMediaDir, 'hero-480w.avif'));

  await sharp(avatarSvg).webp({ quality: 85 }).toFile(path.join(teamMediaDir, 'ornek-uzman.webp'));
  await sharp(avatarSvg).resize(800, 800).avif({ quality: 75 }).toFile(path.join(teamMediaDir, 'ornek-uzman-800w.avif'));
  await sharp(avatarSvg).resize(480, 480).avif({ quality: 75 }).toFile(path.join(teamMediaDir, 'ornek-uzman-480w.avif'));
}

async function processRawMedia() {
  if (!fs.existsSync(rawMediaDir)) {
    await ensureDefaultPlaceholders();
    return;
  }

  const files = fs.readdirSync(rawMediaDir).filter((f) =>
    /\.(jpe?g|png|webp|avif|tiff)$/i.test(f)
  );

  if (files.length === 0) {
    await ensureDefaultPlaceholders();
    return;
  }

  console.log(`[media:optimize] raw-media içinde ${files.length} ham görsel işleniyor...`);
  for (const file of files) {
    const rawPath = path.join(rawMediaDir, file);
    const parsed = path.parse(file);
    const baseName = parsed.name;

    // 1200w, 800w, 480w
    for (const width of [1200, 800, 480]) {
      await sharp(rawPath)
        .resize({ width, withoutEnlargement: true })
        .avif({ quality: 80 })
        .toFile(path.join(siteMediaDir, `${baseName}-${width}w.avif`));

      await sharp(rawPath)
        .resize({ width, withoutEnlargement: true })
        .webp({ quality: 80 })
        .toFile(path.join(siteMediaDir, `${baseName}-${width}w.webp`));
    }

    // Default WebP
    await sharp(rawPath)
      .webp({ quality: 85 })
      .toFile(path.join(siteMediaDir, `${baseName}.webp`));

    console.log(`  ✓ Optimize edildi: ${baseName} (AVIF + WebP multi-width)`);
  }
}

processRawMedia()
  .then(() => {
    console.log('[media:optimize] ✓ Görsel optimizasyonu tamamlandı.');
    process.exit(0);
  })
  .catch((err) => {
    console.error('[media:optimize] Hata:', err);
    process.exit(1);
  });
