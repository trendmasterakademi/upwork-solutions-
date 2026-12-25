import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const intakeFile = path.join(rootDir, 'intake', 'client-intake.json');
const templateFile = path.join(rootDir, 'intake', 'client-intake.template.json');
const publicDir = path.join(rootDir, 'public');
const brandConfigFile = path.join(rootDir, 'src', 'tenant', 'brand.config.ts');
const robotsFile = path.join(rootDir, 'public', 'robots.txt');

console.log('='.repeat(80));
console.log('SEO & GEO FABRİKA MOTORU — MÜŞTERİ BAŞLATMA (TENANT INIT) SİHİRBAZI');
console.log('='.repeat(80));

if (!fs.existsSync(intakeFile)) {
  if (fs.existsSync(templateFile)) {
    fs.copyFileSync(templateFile, intakeFile);
    console.log(`[init] intake/client-intake.json bulunamadı. Şablon kopyalandı.`);
    console.log(`[init] Lütfen intake/client-intake.json dosyasını müşteri bilgileriyle doldurup tekrar çalıştırın.`);
  } else {
    console.error(`[init] Hata: intake/client-intake.json ve şablon bulunamadı.`);
  }
  process.exit(1);
}

const intakeData = JSON.parse(fs.readFileSync(intakeFile, 'utf8'));

// 1. Yeni rastgele 32-hex IndexNow anahtarı üret
const newIndexNowKey = crypto.randomBytes(16).toString('hex');
console.log(`[init] Yeni IndexNow 32-Hex Anahtarı Üretildi: ${newIndexNowKey}`);

// 2. public/ altındaki eski 32-hex txt anahtarlarını temizle
if (fs.existsSync(publicDir)) {
  const files = fs.readdirSync(publicDir);
  for (const f of files) {
    if (/^[a-f0-9]{32}\.txt$/i.test(f)) {
      fs.unlinkSync(path.join(publicDir, f));
      console.log(`[init] Eski IndexNow anahtar dosyası silindi: public/${f}`);
    }
  }
}

// 3. Yeni public/<NEW_KEY>.txt oluştur
const newKeyFile = path.join(publicDir, `${newIndexNowKey}.txt`);
fs.writeFileSync(newKeyFile, `${newIndexNowKey}\n`, 'utf8');
console.log(`[init] Yeni anahtar dosyası yazıldı: public/${newIndexNowKey}.txt`);

// 4. src/tenant/brand.config.ts dosyasını güncelle
const todayIso = new Date().toISOString().split('T')[0];

const brandConfigContent = `export type SectorPreset = 'health-ymyl' | 'legal' | 'b2b-corporate' | 'local-premium';

export interface AreaServedItem {
  '@type': 'City' | 'AdministrativeArea' | 'Country';
  name: string;
  sameAs?: string;
}

export interface AmenityFeatureItem {
  name: string;
  value: boolean;
}

export interface OpeningHourItem {
  dayOfWeek: string[];
  opens: string;
  closes: string;
}

export interface BrandConfig {
  preset: SectorPreset;
  name: string;
  legalName: string;
  canonicalOrigin: string;
  description: string;
  address: {
    streetAddress: string;
    unit: string;
    locality: string;
    region: string;
    postalCode: string;
    country: string;
  };
  geo: {
    latitude: number;
    longitude: number;
  };
  phone: {
    display: string;
    raw: string;
    mobileDisplay: string;
    mobileRaw: string;
  };
  email: string;
  openingHours: OpeningHourItem[];
  maps: {
    googleMapsUrl: string;
    embedUrl: string;
  };
  areaServed: AreaServedItem[];
  amenityFeature: AmenityFeatureItem[];
  sameAs: string[];
  indexNowKey: string;
  priceRange: string;
  lastmodDate: string;
}

export const BRAND_CONFIG: BrandConfig = {
  preset: ${JSON.stringify(intakeData.preset || 'b2b-corporate')},
  name: ${JSON.stringify(intakeData.name || 'Örnek Marka')},
  legalName: ${JSON.stringify(intakeData.legalName || intakeData.name || 'Örnek Marka Ltd. Şti.')},
  canonicalOrigin: ${JSON.stringify((intakeData.canonicalOrigin || 'https://ornekdomain.com').replace(/\/+$/, ''))},
  description: ${JSON.stringify(intakeData.description || '')},
  address: ${JSON.stringify(intakeData.address || {}, null, 4).replace(/\n/g, '\n  ')},
  geo: ${JSON.stringify(intakeData.geo || { latitude: 41.0, longitude: 29.0 }, null, 4).replace(/\n/g, '\n  ')},
  phone: ${JSON.stringify(intakeData.phone || { display: '', raw: '', mobileDisplay: '', mobileRaw: '' }, null, 4).replace(/\n/g, '\n  ')},
  email: ${JSON.stringify(intakeData.email || 'info@domain.com')},
  openingHours: ${JSON.stringify(intakeData.openingHours || [], null, 4).replace(/\n/g, '\n  ')},
  maps: ${JSON.stringify(intakeData.maps || { googleMapsUrl: '', embedUrl: '' }, null, 4).replace(/\n/g, '\n  ')},
  areaServed: ${JSON.stringify(intakeData.areaServed || [], null, 4).replace(/\n/g, '\n  ')},
  amenityFeature: ${JSON.stringify(intakeData.amenityFeature || [], null, 4).replace(/\n/g, '\n  ')},
  sameAs: ${JSON.stringify(intakeData.sameAs || [], null, 4).replace(/\n/g, '\n  ')},
  indexNowKey: ${JSON.stringify(newIndexNowKey)},
  priceRange: ${JSON.stringify(intakeData.priceRange || '₺₺')},
  lastmodDate: ${JSON.stringify(todayIso)},
};
`;

fs.writeFileSync(brandConfigFile, brandConfigContent, 'utf8');
console.log(`[init] brand.config.ts başarıyla güncellendi.`);

// 5. public/robots.txt dosyasını güncelle
const origin = (intakeData.canonicalOrigin || 'https://ornekdomain.com').replace(/\/+$/, '');
const robotsTxt = `# Default robots.txt for SEO & GEO Factory Engine
User-agent: *
Allow: /
Disallow: /admin
Disallow: /private/
Disallow: /api/

# Canonical Sitemaps
Sitemap: ${origin}/sitemap.xml
Sitemap: ${origin}/sitemap-images.xml
`;
fs.writeFileSync(robotsFile, robotsTxt, 'utf8');
console.log(`[init] public/robots.txt sitemap URL'leri güncellendi.`);

console.log('='.repeat(80));
console.log(`✓ MÜŞTERİ BAŞLATMA TAMAMLANDI!`);
console.log(`  Preset: ${intakeData.preset}`);
console.log(`  Marka: ${intakeData.name}`);
console.log(`  Domain: ${origin}`);
console.log(`  IndexNow Key: ${newIndexNowKey}`);
console.log('='.repeat(80));
