import os
import sys
import time
import logging
from bridges.ccxt_bridge import CCXTBridge
from bridges.mt5_bridge import MT5Bridge
from ai_layer import AIDecisionLayer

# Configure Logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(name)s: %(message)s',
    handlers=[
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger("TradingBot.Main")

def run_trading_cycle(crypto_symbol: str, forex_symbol: str, ccxt_bridge: CCXTBridge, mt5_bridge: MT5Bridge, ai_layer: AIDecisionLayer):
    logger.info("--- Starting Trading Cycle ---")
    
    # === 1. PROCESS CRYPTO (BTC/USDT via CCXT) ===
    logger.info(f"Processing Crypto Asset: {crypto_symbol}")
    try:
        # Fetch OHLCV data
        ohlcv = ccxt_bridge.fetch_ohlcv(crypto_symbol, timeframe='1h', limit=50)
        
        # Get AI decision
        decision = ai_layer.generate_trade_decision(crypto_symbol, ohlcv)
        logger.info(f"AI decision for {crypto_symbol}: {decision['action'].upper()} (Confidence: {decision['confidence']})")
        logger.info(f"Reasoning: {decision['reasoning']}")
        
        # Route execution
        if decision['action'] in ['BUY', 'SELL']:
            # Calculate a conservative mock amount (e.g. 0.01 BTC)
            amount = 0.01
            order_result = ccxt_bridge.execute_order(crypto_symbol, decision['action'], 'market', amount)
            logger.info(f"Crypto Order Result ID: {order_result.get('id')}")
        else:
            logger.info(f"Holding crypto position for {crypto_symbol}.")
            
    except Exception as e:
        logger.error(f"Error processing crypto cycle: {e}")

    # === 2. PROCESS FOREX/GOLD (XAU/USD via MT5) ===
    logger.info(f"Processing Forex/Gold Asset: {forex_symbol}")
    try:
        # Fetch OHLCV data (timeframe 16385 matches MT5 TIMEFRAME_H1)
        ohlcv = mt5_bridge.fetch_ohlcv(forex_symbol, timeframe=16385, limit=50)
        
        # Get AI decision
        decision = ai_layer.generate_trade_decision(forex_symbol, ohlcv)
        logger.info(f"AI decision for {forex_symbol}: {decision['action'].upper()} (Confidence: {decision['confidence']})")
        logger.info(f"Reasoning: {decision['reasoning']}")
        
        # Route execution
        if decision['action'] in ['BUY', 'SELL']:
            volume = 0.1 # 0.1 lots
            order_result = mt5_bridge.execute_order(
                symbol=forex_symbol,
                side=decision['action'],
                volume=volume,
                sl=decision.get('suggested_sl'),
                tp=decision.get('suggested_tp')
            )
            logger.info(f"MT5 Order Result Ticket: {order_result.get('order') if order_result else 'Failed'}")
        else:
            logger.info(f"Holding forex position for {forex_symbol}.")
            
    except Exception as e:
        logger.error(f"Error processing forex cycle: {e}")

    logger.info("--- Trading Cycle Complete ---")

def main():
    logger.info("Initializing TradlyHub AI Multi-Asset Trading Engine...")
    
    # Retrieve environment settings
    crypto_symbol = os.getenv("CRYPTO_SYMBOL", "BTC/USDT")
    forex_symbol = os.getenv("FOREX_SYMBOL", "XAUUSD")
    paper_trading = os.getenv("PAPER_TRADING", "true").lower() == "true"
    
    # Initialize Bridges
    try:
        ccxt_bridge = CCXTBridge(exchange_id="binance", paper_trading=paper_trading)
        mt5_bridge = MT5Bridge(paper_trading=paper_trading)
        ai_layer = AIDecisionLayer(provider="openai")
        
        logger.info("All connection bridges initialized successfully.")
    except Exception as e:
        logger.critical(f"Failed to initialize trading bridges: {e}")
        sys.exit(1)

    # Check if single run (dry-run) or continuous loop
    dry_run = os.getenv("DRY_RUN", "true").lower() == "true"
    
    if dry_run:
        logger.info("Running single iteration dry-run cycle...")
        run_trading_cycle(crypto_symbol, forex_symbol, ccxt_bridge, mt5_bridge, ai_layer)
    else:
        logger.info("Entering continuous execution loop (Interval: 60s)...")
        while True:
            run_trading_cycle(crypto_symbol, forex_symbol, ccxt_bridge, mt5_bridge, ai_layer)
            time.sleep(60)

if __name__ == "__main__":
    main()
