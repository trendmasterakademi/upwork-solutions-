# TradlyHub AI-Powered Multi-Asset Trading Bot (Hetzner Dockerized Engine)

This directory hosts a production-grade prototype for a containerized, modular trading bot designed to run 24/7 on a **Hetzner Linux VPS**. It automates operations across **Crypto (via CCXT)** and **XAU/USD Gold (via MetaTrader 5)** utilizing an **AI Decision Layer**.

## Architecture & Integration Strategy

```text
               ┌──────────────────────────┐
               │    Core Trading Loop     │ (bot.py)
               └─────┬──────────────┬─────┘
                     │              │
        ┌────────────▼───┐      ┌───▼────────────┐
        │  Crypto Broker │      │  Forex Broker  │
        │ (ccxt_bridge)  │      │  (mt5_bridge)  │
        └────────────┬───┘      └───┬────────────┘
                     │              │
                     ▼              ▼
               [Binance/Bybit]   [MT5 Terminal] (via Wine/Gateway)
```

### 1. Crypto Execution (CCXT)
The Kripto bridge uses the industry-standard **CCXT** library. It loads spot/swap markets, handles rate limits dynamically, and executes orders across major exchanges (Binance, Bybit, OKX). It supports native Sandbox environments for risk-free paper-trading simulations.

### 2. Forex & Gold Execution (MT5 on Linux/Hetzner)
The native `MetaTrader5` Python library is Windows-only. To run this bot on a **Linux (Hetzner)** server, we employ a cross-platform architectural model:
- **Wine Virtualization:** Running the MT5 terminal inside a headless Wine container on the Linux server, allowing the Python bot to communicate with it locally.
- **REST Gateway (Alternative):** Connecting to an external Windows MT5 Gateway instance via HTTP/WebSockets, which routes requests to the broker.
Our bridge includes automatic runtime detection; if run on non-Windows environments without MT5 libraries, it defaults to a clean simulation mode to prevent system crashes.

### 3. AI Reasoning Layer
Market indicators (such as EMA, RSI, MACD trends) and order book metrics are calculated and fed into structured JSON prompts. The AI decision engine queries Claude (Anthropic) or GPT-4 (OpenAI) to extract structured trade signals:
```json
{
  "action": "BUY" | "SELL" | "HOLD",
  "confidence": 0.92,
  "reasoning": "Strong bullish crossover identified on 1H SMA, confirmed by buy-wall in order book.",
  "suggested_sl": 2310.50,
  "suggested_tp": 2365.00
}
```

---

## Directory Layout

```text
├── bridges/
│   ├── ccxt_bridge.py      # CCXT connection bridge (Crypto)
│   └── mt5_bridge.py       # MT5 connection bridge (Gold / Forex)
├── ai_layer.py             # LLM Prompt Construction and JSON Response Parser
├── bot.py                  # Main orchestration driver (State loop)
├── Dockerfile              # Container definition for Linux VPS deployment
├── docker-compose.yml      # Orchestration file mapping environment keys
├── requirements.txt        # Python dependency manifest
└── README.md               # Technical overview
```

---

## Local Setup & Dry Run

### 1. Local Run
Install the dependencies and execute a single iteration dry-run cycle:
```bash
pip install -r requirements.txt
python bot.py
```

### 2. Docker Run (Hetzner Simulation)
Verify the build inside Docker:
```bash
docker-compose up --build
```
This runs the bot in dry-run mode, simulating order routing and verifying that no module import errors occur under Linux.
