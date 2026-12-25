# X Hide Media — Manifest V3 Feed Filter Extension

Zero-telemetry **Manifest V3** Chromium browser extension (Chrome, Brave, Edge) that strips inline images, video players, and promotional cards from X/Twitter timelines in real time for high-signal text reading and market-news monitoring.

## Technical Highlights

- **Manifest V3 Compliant:** Minimal permissions (`storage` + scoped host match on `x.com` / `twitter.com`), zero background network calls.
- **Low-Overhead `MutationObserver` + CSS Injection:** Combines instant CSS layout suppression (`content.css`) with incremental DOM virtual-scroll observation (`content.js`) and one-click toggle persistence (`popup.js`).

## Installation (Developer Mode)

1. Open `chrome://extensions` or `brave://extensions`.
2. Enable **Developer mode** and click **Load unpacked**.
3. Select this repository folder.

## License

MIT License.
