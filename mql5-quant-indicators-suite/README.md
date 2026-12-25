# MQL5 Institutional Quantitative Indicators Suite (13 Open-Source Engines)

Curated collection of **13 non-repainting MetaTrader 5 (`.mq5`) quantitative market-structure, volatility, volume-flow, and hardware-accelerated `CCanvas` indicators** engineered under strict `0 errors / 0 warnings` MetaEditor compilation standards.

## Included Indicators

| File | Track | SLOC | Quantitative Function |
|---|---|---:|---|
| `Donchian_Trend_Engine.mq5` | Live | 4,252 | Breakout regime channel with dynamic midline momentum state |
| `Elder_Force_Zones.mq5` | Live | 2,102 | Volume-weighted impulse & exhaustion zone oscillator |
| `Quant_Key_Levels.mq5` | Live | 5,633 | Automated multi-horizon institutional pivot, session & Camarilla key levels |
| `Quant_Trend_Cloud.mq5` | Live | 1,303 | Multi-EMA volatility-normalized trend regime cloud |
| `Refine_OBV.mq5` | Live | 586 | Smoothed institutional On-Balance Volume divergence & regime filter |
| `Smart_Chandelier_Exit.mq5` | Live | 1,682 | ATR Chandelier trailing volatility stop indicator |
| `Trend_Regime_Line.mq5` | Live | 2,007 | Adaptive slope & volatility-filtered structural trend baseline |
| `Trix_Trend.mq5` | Live | 330 | Triple-exponentially smoothed momentum rate-of-change oscillator |
| `Candle_Range_Theory.mq5` | Research | 2,181 | Automated CRT range manipulation & liquidity sweep structure detector |
| `NRTR_Channel.mq5` | Research | 3,594 | Nick Rypock Trailing Reverse multi-mode adaptive volatility channel |
| `TKpro_Wilder_Kijun.mq5` | Research | 1,698 | Wilder volatility arc & Equilibrium Kijun compression detector |
| `DXYpro_Dollar_Index_Overlay.mq5` | Research | 924 | Synthetic US Dollar Index (DXY) macro correlation chart overlay |
| `Tick_Chart_Canvas_Overlay.mq5` | Research | 791 | Hardware-accelerated CCanvas sub-minute tick chart & real-time spread ribbon |

## Engineering Standards

- **Strict Causal Evaluation:** Buffer calculations operate deterministically without forward-bar repainting or synthetic look-ahead bias.
- **Zero-Divide & Exotic Symbol Guards:** Safe denominator checks across FX, Gold (`XAUUSD`), US Indices (`US100`), and Crypto CFD specifications.
- **Clean Handle Lifecycle:** Proper `OnInit()` indicator handle validation and `OnDeinit()` object/canvas cleanup.

## Installation

Copy any `.mq5` file from `Indicators/Live/` or `Indicators/Research/` into your terminal's `MQL5/Indicators/` directory and compile with MetaEditor (`F7`).

## License

MIT License.
