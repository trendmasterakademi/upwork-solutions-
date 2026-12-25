# Chande Kroll Stop — MQL5 & MQL4 Volatility Stop System

Standalone, zero-repainting implementation of **Tushar Chande and Stanley Kroll's** two-stage Average True Range (ATR) directional stop system (*The New Technical Trader*, 1994) for **MetaTrader 5 (`ChandeKrollStop.mq5`)** and **MetaTrader 4 (`ChandeKrollStop.mq4`)**.

## Two-Stage Volatility Formulation

Given ATR period $P$, ATR multiplier $x$, and smoothing window $Q$:

1. **Preliminary High/Low Volatility Stops:**
   $$S^{+}_t = \max_{0 \le i < P}(H_{t-i}) - x \cdot \text{ATR}_P(t), \quad S^{-}_t = \min_{0 \le i < P}(L_{t-i}) + x \cdot \text{ATR}_P(t)$$
2. **Secondary Directional Envelope ($Q$-bar extremum):**
   $$\text{Stop}_{\text{short}}(t) = \max_{0 \le j < Q}(S^{+}_{t-j}), \quad \text{Stop}_{\text{long}}(t) = \min_{0 \le j < Q}(S^{-}_{t-j})$$

This two-stage smoothing prevents premature stop-outs during choppy consolidation while ratcheting tightly once directional expansion occurs.

## Files

- `ChandeKrollStop.mq5` — MetaTrader 5 native indicator (`0 errors, 0 warnings`).
- `ChandeKrollStop.mq4` — MetaTrader 4 twin implementation (`0 errors, 0 warnings`).

## License

MIT License.
