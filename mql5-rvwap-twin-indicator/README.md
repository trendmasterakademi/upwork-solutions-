# Rolling VWAP (RVWAP) — Twin MQL5 & MQL4 Institutional Indicator

Non-repainting **Rolling Volume-Weighted Average Price (RVWAP)** with symmetric multi-sigma standard deviation envelopes, engineered natively for both **MetaTrader 5 (`RVWAP.mq5`)** and **MetaTrader 4 (`RVWAP.mq4`)**.

## Mathematical Formulation

Unlike session-anchored VWAP which resets abruptly at midnight and loses statistical variance early in the session, Rolling VWAP maintains a continuous $N$-bar sliding window of price-volume moments:

$$\text{RVWAP}_t = \frac{\sum_{i=0}^{N-1} P_{t-i} \cdot V_{t-i}}{\sum_{i=0}^{N-1} V_{t-i}}, \quad \sigma_t = \sqrt{\frac{\sum_{i=0}^{N-1} V_{t-i} \cdot (P_{t-i} - \text{RVWAP}_t)^2}{\sum_{i=0}^{N-1} V_{t-i}}}$$

## Engineering Guarantees

- **Zero Repainting / Zero Look-Ahead:** Computed strictly on closed/causal bar history with safe zero-volume denominator guards.
- **Cross-Terminal Parity:** Identical mathematical output across MT5 (`OnCalculate` vector series) and MT4.
- **Clean Compilation:** `0 errors, 0 warnings` under strict MetaEditor compiler flags.

## License

MIT License.
