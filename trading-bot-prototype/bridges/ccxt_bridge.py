import logging
import ccxt

logger = logging.getLogger("TradingBot.CCXTBridge")

class CCXTBridge:
    def __init__(self, exchange_id: str, api_key: str = None, secret: str = None, paper_trading: bool = True):
        self.exchange_id = exchange_id.lower()
        self.paper_trading = paper_trading
        
        # Verify exchange exists in ccxt
        if not hasattr(ccxt, self.exchange_id):
            raise ValueError(f"Exchange {exchange_id} is not supported by CCXT")
            
        exchange_class = getattr(ccxt, self.exchange_id)
        
        # Initialize exchange instance
        self.exchange = exchange_class({
            'apiKey': api_key,
            'secret': secret,
            'enableRateLimit': True,
            'options': {
                'defaultType': 'spot', # spot, swap, future
            }
        })
        
        if self.paper_trading:
            # Enable sandbox mode if supported by the exchange
            if self.exchange.has.get('sandbox', False):
                self.exchange.set_sandbox_mode(True)
                logger.info(f"Initialized {self.exchange_id} in Sandbox/Demo mode.")
            else:
                logger.warning(f"{self.exchange_id} does not support Sandbox mode natively. Simulation mode enabled.")

    def fetch_balance(self):
        """
        Fetches current account balances.
        """
        try:
            if self.paper_trading and not self.exchange.has.get('sandbox', False):
                # Simulated balance for paper trading
                return {"free": {"USDT": 10000.0, "BTC": 0.5}, "total": {"USDT": 10000.0, "BTC": 0.5}}
            return self.exchange.fetch_balance()
        except Exception as e:
            logger.error(f"Error fetching balance from {self.exchange_id}: {e}")
            raise

    def fetch_ohlcv(self, symbol: str, timeframe: str = '1h', limit: int = 100):
        """
        Retrieves historical OHLCV data.
        """
        try:
            # Verify market exists
            self.exchange.load_markets()
            if symbol not in self.exchange.markets:
                logger.warning(f"Symbol {symbol} not found in {self.exchange_id} markets. Attempting to fetch anyway.")
            
            return self.exchange.fetch_ohlcv(symbol, timeframe, limit=limit)
        except Exception as e:
            logger.error(f"Error fetching OHLCV for {symbol} on {self.exchange_id}: {e}")
            raise

    def execute_order(self, symbol: str, side: str, order_type: str, amount: float, price: float = None):
        """
        Executes a buy or sell order.
        """
        side = side.lower()
        order_type = order_type.lower()
        
        if side not in ['buy', 'sell']:
            raise ValueError(f"Invalid order side: {side}")
        if order_type not in ['market', 'limit']:
            raise ValueError(f"Invalid order type: {order_type}")
            
        logger.info(f"Executing {order_type.upper()} {side.upper()} order for {amount} {symbol} on {self.exchange_id}")
        
        if self.paper_trading and not self.exchange.has.get('sandbox', False):
            # Simulated execution logging
            simulated_price = price if price else 99999.0 # Placeholder
            logger.info(f"[PAPER TRADING] Order executed successfully. Side: {side}, Amount: {amount}, Price: {simulated_price}")
            return {
                "id": "simulated-order-id",
                "symbol": symbol,
                "type": order_type,
                "side": side,
                "price": simulated_price,
                "amount": amount,
                "status": "closed"
            }

        try:
            if order_type == 'market':
                if side == 'buy':
                    return self.exchange.create_market_buy_order(symbol, amount)
                else:
                    return self.exchange.create_market_sell_order(symbol, amount)
            elif order_type == 'limit':
                if price is None:
                    raise ValueError("Price is required for limit orders")
                if side == 'buy':
                    return self.exchange.create_limit_buy_order(symbol, amount, price)
                else:
                    return self.exchange.create_limit_sell_order(symbol, amount, price)
        except Exception as e:
            logger.error(f"Failed to execute {side} order on {self.exchange_id}: {e}")
            raise
