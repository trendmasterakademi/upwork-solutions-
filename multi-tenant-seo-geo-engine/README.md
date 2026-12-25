# Multi-Tenant Technical SEO & Generative Engine Optimization (GEO) Factory

Production-engineered **React 19 + TypeScript + Vite SSG + Vercel Edge Middleware** multi-tenant starter architecture built to hit **< 60 KB gzipped client bundles**, deterministic **JSON-LD `@graph` entity schemas**, automated **`llms.txt` AI-crawler manifests**, and automated **Google Search Console (GSC) keyword-cannibalization & YMYL regulatory compliance gates**.

```mermaid
flowchart LR
    Tenant["src/tenant/ (Isolated Config & Copy)"] --> Engine["src/engine/ (SSG + Schema + GEO Core)"]
    Engine -->|"Build Gate"| Audit["Master Go-Live Audit (<60KB gzip, 301/410, YMYL)"]
    Audit --> HTML["Pre-Rendered Static HTML + @graph JSON-LD"]
    Audit --> GEO["llms.txt + XML Sitemaps + IndexNow Push"]
    Edge["middleware.ts (Vercel Edge)"] --> HTML
```

## Key Engineering Capabilities

1. **Generative Engine Optimization (GEO) & AI Crawler Readiness:** Automated `llms.txt` synthesis, structured entity `@graph` JSON-LD (`Organization`, `MedicalBusiness`, `LegalService`, `LocalBusiness`, `FAQPage`, `TechArticle`), and clean semantic HTML pre-rendering for GPTBot, ClaudeBot, PerplexityBot, and Google-Extended.
2. **4 Built-In Regulatory & Sector Compliance Packs:**
   - `health-ymyl` — Healthcare advertising & zero-PII static content linter.
   - `legal` — Bar association regulatory phrase auditing & `LegalService` schema.
   - `b2b-corporate` — Multi-lingual `hreflang` & `BusinessAudience` entity graph.
   - `local-premium` — Geo-coordinates & micro-location structured data.
3. **Automated Quality & SEO CI Commands:**
   - `npm run lint` — Zero-warning `oxlint` static analysis.
   - `npm run engine:verify-clean` — Zero tenant-data leakage verifier.
   - `npm run seo:cannibalization:test` — GSC query/page cannibalization unit suite.
   - `npm run seo:redirect-audit` — Cycle-free 301/410 redirect matrix validator.
   - `npm run seo:audit` — End-to-end HTML, JSON-LD, bundle-budget (`< 60 KB`), sitemap, and `llms.txt` gate.

## Quick Start

```bash
npm install
npm run tenant:init
npm run build
npm run seo:audit
```

## License

MIT License.
