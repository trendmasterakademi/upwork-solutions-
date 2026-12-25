import { execFileSync } from "node:child_process";
import fs from "node:fs";

const mode = process.argv[2] ?? "pre";

function respond(payload) {
  process.stdout.write(JSON.stringify(payload));
  process.exit(0);
}

try {
  const rawInput = fs.readFileSync(0, "utf8");
  const event = rawInput ? JSON.parse(rawInput) : {};
  const toolName = event?.toolCall?.name ?? "";
  const args = event?.toolCall?.args ?? {};

  if (mode === "pre") {
    const serializedArgs = JSON.stringify(args);

    // 1. Gizli anahtar ve .env dosyalarini dogrudan okuma/yazma engeli
    if (/\.(env|pem|key)(\.|$)/i.test(serializedArgs) && !serializedArgs.includes(".env.example")) {
      respond({
        decision: "deny",
        reason: "Guvenlik Politikasi: .env ve ozel anahtar dosyalari ajan tarafindan okunamaz veya duzenlenemez. Yalnizca .env.example guncellenebilir."
      });
    }

    // 2. Tehlikeli terminal ve RLS bozucu ORM komutlari engeli
    if (toolName === "run_command") {
      const cmd = String(args.CommandLine ?? "");
      const bannedPatterns = [
        { regex: /drizzle-kit\s+push/i, msg: "drizzle-kit push PostgreSQL RLS politikalarini devre disi birakabilir. 'pnpm db:generate' ve 'migrate' kullanin." },
        { regex: /rm\s+-rf\s+(\/|~|\.\.)/i, msg: "Kok veya ust dizin silme komutu engellendi." },
        { regex: /DROP\s+(SCHEMA|DATABASE|TABLE)/i, msg: "Yikici SQL DDL komutu dogrudan terminalden calistirilamaz." },
        { regex: /git\s+push\s+.*--force/i, msg: "Force push kurumsal depoda yasaktir." }
      ];
      for (const rule of bannedPatterns) {
        if (rule.regex.test(cmd)) {
          respond({ decision: "deny", reason: rule.msg });
        }
      }
    }

    // 3. Anti-Slop Tasarim Kapisi: Keyfi Tailwind hex degerlerini yazma aninda reddet
    if (toolName === "write_file" || toolName === "edit_file") {
      const content = String(args.Content ?? args.Replacement ?? serializedArgs);
      if (/(bg|text|border|fill|stroke)-\[#[0-9a-fA-F]{3,8}\]/.test(content)) {
        respond({
          decision: "deny",
          reason: "Tasarim Sistemi Ihlali: Keyfi Tailwind hex sinifi (or. bg-[#...]) yasaktir. Degeri tokens.json ve Tailwind v4 @theme katmaninda anlamsal token olarak tanimlayin."
        });
      }
    }

    respond({ decision: "allow" });
  }

  if (mode === "post") {
    try {
      execFileSync("npx", ["@biomejs/biome", "check", "--write", "--no-errors-on-unmatched", "."], {
        stdio: "pipe",
        timeout: 20000
      });
    } catch (_) {
      // Lint uyarilari kaydi kirmaz, ajan bir sonraki adimda tanilar
    }
    respond({});
  }
} catch (err) {
  if (mode === "pre") {
    respond({
      decision: "deny",
      reason: `Guvenlik kancasi ic hatasi nedeniyle islem durduruldu (fail-closed): ${err instanceof Error ? err.message : "Bilinmeyen hata"}`
    });
  }
  respond({});
}
