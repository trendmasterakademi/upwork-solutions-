import logging
import platform

logger = logging.getLogger("TradingBot.MT5Bridge")

# MetaTrader5 package is Windows-only.
# For Linux (Hetzner), we must use Wine or a REST/WebSocket bridge.
# We implement a fallback system to allow local testing and container builds.
try:
    if platform.system() == "Windows":
        import MetaTrader5 as mt5
        MT5_AVAILABLE = True
    else:
        logger.warning("Non-Windows OS detected. MetaTrader5 library requires Wine or Gateway on Linux. Running in mock/simulation mode.")
        mt5 = None
        MT5_AVAILABLE = False
except ImportError:
    logger.warning("MetaTrader5 library not installed. Running in mock/simulation mode.")
    mt5 = None
    MT5_AVAILABLE = False

class MT5Bridge:
    def __init__(self, login: int = None, password: str = None, server: str = None, paper_trading: bool = True):
        self.login = login
        self.password = password
        self.server = server
        self.paper_trading = paper_trading
        self.initialized = False
        
        if MT5_AVAILABLE:
            self.initialize_mt5()
        else:
            logger.info("MT5 Simulation initialized. Ready to simulate Forex/Gold orders.")

    def initialize_mt5(self):
        """
        Initializes connection to the MT5 terminal.
        """
        if not MT5_AVAILABLE:
            return False
            
        try:
            # Initialize terminal
            if not mt5.initialize():
                logger.error(f"initialize() failed, error code = {mt5.last_error()}")
                return False
                
            # Log in if credentials are provided
            if self.login and self.password and self.server:
                authorized = mt5.login(self.login, password=self.password, server=self.server)
                if not authorized:
                    logger.error(f"Failed to log in to MT5 account {self.login}: {mt5.last_error()}")
                    mt5.shutdown()
                    return False
                    
            logger.info(f"Successfully connected to MT5 Terminal. Account: {self.login}")
            self.initialized = True
            return True
        except Exception as e:
            logger.error(f"Exception initializing MT5: {e}")
            return False

    def fetch_ohlcv(self, symbol: str, timeframe: int, limit: int = 100):
        """
        Fetches historical bars from MT5.
        Timeframe matches MT5 constants (e.g., mt5.TIMEFRAME_H1)
        """
        if not MT5_AVAILABLE or not self.initialized:
            # Return simulated XAU/USD data for testing
            logger.info(f"[SIMULATOR] Fetching mock MT5 rates for {symbol}")
            import time
            current_time = int(time.time())
            return [
                [current_time - (i * 3600), 2300.0 + i, 2305.0 + i, 2295.0 + i, 2301.0 + i, 1000 + i]
                for i in range(limit)
            ]
            
        try:
            # e.g., mt5.copy_rates_from_pos("XAUUSD", mt5.TIMEFRAME_H1, 0, 100)
            rates = mt5.copy_rates_from_pos(symbol, timeframe, 0, limit)
            if rates is None:
                logger.error(f"Failed to fetch rates for {symbol}: {mt5.last_error()}")
                return []
            return rates.tolist()
        except Exception as e:
            logger.error(f"Error fetching MT5 rates for {symbol}: {e}")
            return []

    def execute_order(self, symbol: str, side: str, volume: float, price: float = None, deviation: int = 20, sl: float = None, tp: float = None):
        """
        Places a market or limit order on MetaTrader 5.
        """
        side = side.upper()
        if side not in ["BUY", "SELL"]:
            raise ValueError(f"Invalid order side: {side}")
            
        logger.info(f"Placing MT5 order. Symbol: {symbol}, Side: {side}, Volume: {volume}")
        
        if self.paper_trading or not MT5_AVAILABLE or not self.initialized:
            # Simulated execution
            logger.info(f"[PAPER TRADING/MOCK] MT5 Order Executed. Symbol: {symbol}, Side: {side}, Volume: {volume}, SL: {sl}, TP: {tp}")
            return {"retcode": 10009, "order": 12345678, "price": price or 2300.0, "comment": "Request executed"}

        try:
            # Map action type
            action_type = mt5.ORDER_TYPE_BUY if side == "BUY" else mt5.ORDER_TYPE_SELL
            
            # Fetch current price if not provided
            if price is None:
                symbol_info = mt5.symbol_info_tick(symbol)
                if symbol_info is None:
                    logger.error(f"Symbol {symbol} not found: {mt5.last_error()}")
                    return None
                price = symbol_info.ask if side == "BUY" else symbol_info.bid

            request = {
                "action": mt5.TRADE_ACTION_DEAL,
                "symbol": symbol,
                "volume": volume,
                "type": action_type,
                "price": price,
                "deviation": deviation,
                "magic": 234567, # Magic number to track bot orders
                "comment": "TradlyHub AI Trade",
                "type_time": mt5.ORDER_TIME_GTC,
                "type_filling": mt5.ORDER_FILLING_FOK,
            }
            
            if sl:
                request["sl"] = sl
            if tp:
                request["tp"] = tp
                
            result = mt5.order_send(request)
            if result.retcode != mt5.TRADE_RETCODE_DONE:
                logger.error(f"MT5 order_send failed: retcode={result.retcode}, comment={result.comment}")
            else:
                logger.info(f"MT5 trade successfully executed. Ticket: {result.order}")
                
            return result._asdict()
        except Exception as e:
            logger.error(f"Exception during MT5 order execution: {e}")
            return None

    def __del__(self):
        if MT5_AVAILABLE and self.initialized:
            mt5.shutdown()
            logger.info("MT5 connection closed.")
