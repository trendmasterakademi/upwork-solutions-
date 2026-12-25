import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const rootDir = path.resolve(__dirname, '..');
const exportDir = path.join(rootDir, '_seo_export');

export const CANNIBALIZATION_TAGS = Object.freeze({
  HEALTHY: '[SAĞLIKLI - TEK SAYFA BASKIN]',
  SERP_DOMINATION: '[SERP HAKİMİYETİ - DOKUNMA]',
  INTENT_MISMATCH: '[KRİTİK NİYET İHLALİ]',
  HUB_SPOKE_CONFLICT: '[HUB-SPOKE ÇAKIŞMASI / AKTİF YAMYAMLIK]',
});

export function parseCsvRows(csvText) {
  const lines = csvText.split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
  if (lines.length < 2) return [];

  const firstLine = lines[0];
  const delim = firstLine.includes(';') ? ';' : ',';

  function parseLine(line) {
    const values = [];
    let cur = '';
    let inQuotes = false;
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (c === '"') {
        inQuotes = !inQuotes;
      } else if (c === delim && !inQuotes) {
        values.push(cur.trim().replace(/^"|"$/g, ''));
        cur = '';
      } else {
        cur += c;
      }
    }
    values.push(cur.trim().replace(/^"|"$/g, ''));
    return values;
  }

  const header = parseLine(lines[0]).map((h) => h.toLowerCase());

  const queryIdx = header.findIndex((h) =>
    ['sorgu', 'query', 'top queries', 'arama sorgusu'].includes(h)
  );
  const pageIdx = header.findIndex((h) =>
    ['sayfa', 'page', 'pages', 'url', 'açılış sayfası'].includes(h)
  );
  const clicksIdx = header.findIndex((h) =>
    ['tıklamalar', 'clicks', 'tıklama'].includes(h)
  );
  const impIdx = header.findIndex((h) =>
    ['gösterimler', 'impressions', 'gösterim'].includes(h)
  );
  const posIdx = header.findIndex((h) =>
    ['konum', 'position', 'ortalama konum'].includes(h)
  );

  const rows = [];
  for (let i = 1; i < lines.length; i++) {
    const vals = parseLine(lines[i]);
    const query = queryIdx >= 0 ? vals[queryIdx] : '';
    const page = pageIdx >= 0 ? vals[pageIdx] : '';
    if (!query || !page) continue;

    const clicks = clicksIdx >= 0 ? parseFloat(vals[clicksIdx].replace(',', '.')) || 0 : 0;
    const impressions = impIdx >= 0 ? parseFloat(vals[impIdx].replace(',', '.')) || 0 : 0;
    const position = posIdx >= 0 ? parseFloat(vals[posIdx].replace(',', '.')) || 0 : 0;

    rows.push({ query, page, clicks, impressions, position });
  }

  return rows;
}

export function analyzeCannibalization(rows) {
  const queryMap = new Map();

  for (const r of rows) {
    const q = r.query.toLowerCase().trim();
    if (!queryMap.has(q)) {
      queryMap.set(q, []);
    }
    queryMap.get(q).push(r);
  }

  const results = [];

  for (const [query, entries] of queryMap.entries()) {
    entries.sort((a, b) => b.impressions - a.impressions);

    const totalImpressions = entries.reduce((acc, cur) => acc + cur.impressions, 0);
    const p1 = entries[0];
    const p2 = entries[1] || null;

    if (!p2 || totalImpressions === 0) {
      results.push({
        query,
        status: 'HEALTHY',
        tag: CANNIBALIZATION_TAGS.HEALTHY,
        s2: 0,
        primaryPage: p1.page,
        secondaryPage: null,
        impressions1: p1.impressions,
        impressions2: 0,
        position1: p1.position,
        position2: 0,
        recommendation: 'Tek sayfa baskın, rekabet yok.',
      });
      continue;
    }

    const s2 = p2.impressions / totalImpressions;

    if (p1.position <= 5 && p2.position <= 5) {
      results.push({
        query,
        status: 'SERP_DOMINATION',
        tag: CANNIBALIZATION_TAGS.SERP_DOMINATION,
        s2,
        primaryPage: p1.page,
        secondaryPage: p2.page,
        impressions1: p1.impressions,
        impressions2: p2.impressions,
        position1: p1.position,
        position2: p2.position,
        recommendation: 'İki sayfa da ilk 5 içinde, müdahale etmeyin (SERP hakimiyeti).',
      });
      continue;
    }

    const isHubSpoke =
      (p1.page.includes('/hizmetlerimiz/') && p2.page.includes('/hizmetlerimiz/')) ||
      (p1.page.includes('/blog/') && p2.page.includes('/hizmetlerimiz/'));

    const isIntentConflict =
      (query.includes('strateji') && p1.page.includes('/risk-yonetimi')) ||
      (query.includes('risk') && p1.page.includes('/surec-optimizasyonu'));

    if (isIntentConflict) {
      results.push({
        query,
        status: 'INTENT_MISMATCH',
        tag: CANNIBALIZATION_TAGS.INTENT_MISMATCH,
        s2,
        primaryPage: p1.page,
        secondaryPage: p2.page,
        impressions1: p1.impressions,
        impressions2: p2.impressions,
        position1: p1.position,
        position2: p2.position,
        recommendation: 'Kritik niyet ihlali: Başlık ve iç linkleri niyet doğrultusunda güncelleyin.',
      });
      continue;
    }

    if (s2 >= 0.20 && isHubSpoke) {
      results.push({
        query,
        status: 'HUB_SPOKE_CONFLICT',
        tag: CANNIBALIZATION_TAGS.HUB_SPOKE_CONFLICT,
        s2,
        primaryPage: p1.page,
        secondaryPage: p2.page,
        impressions1: p1.impressions,
        impressions2: p2.impressions,
        position1: p1.position,
        position2: p2.position,
        recommendation: 'Hub ve Spoke arasında yamyamlık var. Spoke sayfadan Hub sayfaya kanonik veya iç link güçlendirmesi yapın.',
      });
      continue;
    }

    if (s2 < 0.20) {
      results.push({
        query,
        status: 'HEALTHY',
        tag: CANNIBALIZATION_TAGS.HEALTHY,
        s2,
        primaryPage: p1.page,
        secondaryPage: p2.page,
        impressions1: p1.impressions,
        impressions2: p2.impressions,
        position1: p1.position,
        position2: p2.position,
        recommendation: 'İkincil sayfa payı <%20, sağlıklı dağılım.',
      });
    } else {
      results.push({
        query,
        status: 'HUB_SPOKE_CONFLICT',
        tag: CANNIBALIZATION_TAGS.HUB_SPOKE_CONFLICT,
        s2,
        primaryPage: p1.page,
        secondaryPage: p2.page,
        impressions1: p1.impressions,
        impressions2: p2.impressions,
        position1: p1.position,
        position2: p2.position,
        recommendation: 'Yamyamlık riski yüksek. İç link mimarisini revize edin.',
      });
    }
  }

  return results;
}

export function runSelfTest() {
  console.log('='.repeat(80));
  console.log('YAMYAMLIK ANALİZ MOTORU BİRİM TESTİ (SELF-TEST)');
  console.log('='.repeat(80));

  const sampleCsv = `Sorgu,Sayfa,Tıklamalar,Gösterimler,TO,Konum
kurumsal danismanlik,https://ornekdomain.com/,150,1200,12.5%,1.8
kurumsal danismanlik,https://ornekdomain.com/ekibimiz,4,40,10%,15.2
ornek marka levent,https://ornekdomain.com/,80,500,16%,2.1
ornek marka levent,https://ornekdomain.com/iletisim,40,300,13.3%,3.4
risk yonetimi danismanligi,https://ornekdomain.com/hizmetlerimiz/kurumsal-danismanlik/surec-optimizasyonu,20,400,5%,8.5
risk yonetimi danismanligi,https://ornekdomain.com/hizmetlerimiz/stratejik-yonetim/risk-yonetimi,18,380,4.7%,9.2
dijital donusum stratejisi,https://ornekdomain.com/hizmetlerimiz/kurumsal-danismanlik,50,600,8.3%,4.2
dijital donusum stratejisi,https://ornekdomain.com/hizmetlerimiz/kurumsal-danismanlik/yonetim-danismanligi,45,550,8.1%,5.8
`;

  const rows = parseCsvRows(sampleCsv);
  const results = analyzeCannibalization(rows);

  let passedCount = 0;

  // Test 1: Healthy
  const t1 = results.find((r) => r.query === 'kurumsal danismanlik');
  if (t1 && t1.status === 'HEALTHY' && t1.s2 < 0.20) {
    console.log('✓ TEST 1 PASSED: Sağlıklı (S2 < 0.20) tespiti doğru.');
    passedCount++;
  } else {
    console.error('✗ TEST 1 FAILED:', t1);
  }

  // Test 2: SERP Domination
  const t2 = results.find((r) => r.query === 'ornek marka levent');
  if (t2 && t2.status === 'SERP_DOMINATION' && t2.position1 <= 5 && t2.position2 <= 5) {
    console.log('✓ TEST 2 PASSED: SERP Hakimiyeti (İkisi de ilk 5\'te, Dokunma) tespiti doğru.');
    passedCount++;
  } else {
    console.error('✗ TEST 2 FAILED:', t2);
  }

  // Test 3: Intent Mismatch
  const t3 = results.find((r) => r.query === 'risk yonetimi danismanligi');
  if (t3 && t3.status === 'INTENT_MISMATCH') {
    console.log('✓ TEST 3 PASSED: Kritik Niyet İhlali tespiti doğru.');
    passedCount++;
  } else {
    console.error('✗ TEST 3 FAILED:', t3);
  }

  // Test 4: Hub-Spoke Conflict
  const t4 = results.find((r) => r.query === 'dijital donusum stratejisi');
  if (t4 && t4.status === 'HUB_SPOKE_CONFLICT') {
    console.log('✓ TEST 4 PASSED: Hub-Spoke Çakışması / Aktif Yamyamlık tespiti doğru.');
    passedCount++;
  } else {
    console.error('✗ TEST 4 FAILED:', t4);
  }

  console.log('-'.repeat(80));
  if (passedCount === 4) {
    console.log(`SONUÇ: 4/4 BİRİM TESTİ BAŞARIYLA TAMAMLANDI (0 HATA).`);
    return true;
  }
  console.error(`SONUÇ: ${passedCount}/4 TEST GEÇTİ. HATA VAR!`);
  return false;
}

async function main() {
  const isSelfTest = process.argv.includes('--self-test');

  if (isSelfTest) {
    const success = runSelfTest();
    process.exit(success ? 0 : 1);
  }

  let csvPath = process.argv.find((a) => a.endsWith('.csv'));
  if (!csvPath) {
    csvPath = path.join(exportDir, 'gsc_query_page.csv');
  }

  if (!fs.existsSync(csvPath)) {
    fs.mkdirSync(exportDir, { recursive: true });
    const sampleCsv = `Sorgu,Sayfa,Tıklamalar,Gösterimler,TO,Konum
ornek kurumsal danismanlik,https://ornekdomain.com/,120,1000,12%,2.1
ornek kurumsal danismanlik,https://ornekdomain.com/ekibimiz,5,50,10%,14.5
`;
    fs.writeFileSync(csvPath, sampleCsv, 'utf8');
    console.log(`[Cannibalization] CSV bulunamadı; örnek şablon oluşturuldu: ${csvPath}`);
    console.log(`[Cannibalization] GSC dışa aktarımınızı bu dosyaya yapıştırıp tekrar çalıştırabilirsiniz.`);
  }

  const csvText = fs.readFileSync(csvPath, 'utf8');
  const rows = parseCsvRows(csvText);
  console.log(`[Cannibalization] ${rows.length} adet GSC sorgu-sayfa satırı okundu.`);

  const analysis = analyzeCannibalization(rows);

  console.log('\n' + '='.repeat(80));
  console.log('GSC ANAHTAR KELİME YAMYAMLIK ANALİZ RAPORU');
  console.log('='.repeat(80));

  for (const item of analysis) {
    console.log(`\nSorgu: "${item.query}"`);
    console.log(`  Durum: ${item.tag} (S2 Payı: %${(item.s2 * 100).toFixed(1)})`);
    console.log(`  1. Sayfa: ${item.primaryPage} (Göst: ${item.impressions1}, Poz: ${item.position1})`);
    if (item.secondaryPage) {
      console.log(`  2. Sayfa: ${item.secondaryPage} (Göst: ${item.impressions2}, Poz: ${item.position2})`);
    }
    console.log(`  Öneri: ${item.recommendation}`);
  }

  const reportPath = path.join(exportDir, 'cannibalization_report.json');
  fs.writeFileSync(reportPath, JSON.stringify(analysis, null, 2), 'utf8');
  console.log(`\n[Cannibalization] Detaylı rapor kaydedildi: ${reportPath}`);
}

main().catch((err) => {
  console.error('[Cannibalization] Hata:', err);
  process.exit(1);
});
