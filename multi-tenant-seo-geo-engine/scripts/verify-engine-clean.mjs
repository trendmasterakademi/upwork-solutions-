import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');

const FORBIDDEN_PATTERNS = [
  { label: 'Eski Marka Adı (Aven)', regex: /\baven\b/i },
  { label: 'Eski Kurucu Adı (Tutku)', regex: /\btutku\b/i },
  { label: 'Eski Kurucu Soyadı (Bozkuş)', regex: /bozku[sş]/i },
  { label: 'Eski Uzman Adı (Rugayye)', regex: /rugayye/i },
  { label: 'Eski Uzman Soyadı (Aksu)', regex: /\baksu\b/i },
  { label: 'Eski Lokasyon (Beştepe)', regex: /be[sş]tepe/i },
  { label: 'Eski Plaza (Çakıroğlu)', regex: /[cç]ak[iı]ro[gğ]lu/i },
  { label: 'Eski Telefon Numarası (312 999 86 65)', regex: /312\s*999\s*86\s*65/ },
  { label: 'Eski IndexNow Anahtarı (b4f8a1e2...)', regex: /b4f8a1e2c7d94e3a8f5b2c1d0e9a7f3e/i },
];

const SCAN_DIRS = [
  path.join(rootDir, 'src', 'engine'),
  path.join(rootDir, 'src', 'components'),
  path.join(rootDir, 'scripts'),
];

const SCAN_FILES = [
  path.join(rootDir, 'middleware.ts'),
  path.join(rootDir, 'vite.config.ts'),
  path.join(rootDir, 'index.html'),
];

function getAllFiles(dir) {
  let results = [];
  if (!fs.existsSync(dir)) return results;
  const list = fs.readdirSync(dir);
  for (const file of list) {
    const filePath = path.join(dir, file);
    const stat = fs.statSync(filePath);
    if (stat && stat.isDirectory()) {
      results = results.concat(getAllFiles(filePath));
    } else {
      results.push(filePath);
    }
  }
  return results;
}

console.log('='.repeat(80));
console.log('SIFIR MARKA SIZINTISI GÜVENLİK VE HİJYEN DENETÇİSİ (ZERO-LEAKAGE SCANNER)');
console.log('='.repeat(80));

let filesToScan = [...SCAN_FILES];
for (const dir of SCAN_DIRS) {
  filesToScan = filesToScan.concat(getAllFiles(dir));
}

// Exclude this script itself from scanning its own regex definitions
filesToScan = filesToScan.filter((f) => f !== __filename);

let totalViolations = 0;
let scannedFilesCount = 0;

for (const filePath of filesToScan) {
  if (!fs.existsSync(filePath)) continue;
  scannedFilesCount++;
  const relPath = path.relative(rootDir, filePath).replace(/\\/g, '/');
  const content = fs.readFileSync(filePath, 'utf8');

  for (const { label, regex } of FORBIDDEN_PATTERNS) {
    if (regex.test(content)) {
      console.error(`  ✗ [GÜVENLİK İHLALİ] ${relPath} -> ${label} tespit edildi!`);
      totalViolations++;
    }
  }
}

console.log('-'.repeat(80));
console.log(`Taranan Dosya Sayısı: ${scannedFilesCount}`);

if (totalViolations > 0) {
  console.error(`SONUÇ: ${totalViolations} ADET MARKA / MÜŞTERİ VERİSİ SIZINTISI TESPİT EDİLDİ!`);
  console.error(`Çekirdek motor (src/engine/, src/components/, scripts/, middleware.ts) içinde müşteri verisi bulunamaz.`);
  process.exit(1);
}

console.log(`✓ SIFIR SIZINTI DOĞRULANDI: Çekirdek motor ve betiklerde 0 eski müşteri verisi mevcut.`);
console.log('='.repeat(80));
process.exit(0);
