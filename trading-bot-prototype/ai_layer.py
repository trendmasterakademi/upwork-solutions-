import os
import json
import logging

logger = logging.getLogger("TradingBot.AILayer")

class AIDecisionLayer:
    def __init__(self, api_key: str = None, provider: str = "openai"):
        self.api_key = api_key or os.getenv("LLM_API_KEY")
        self.provider = provider.lower()
        
        if not self.api_key:
            logger.warning("No LLM_API_KEY detected. Running AI Layer in simulation mode.")

    def calculate_indicators(self, ohlcv):
        """
        Helper to calculate basic indicators (EMA, RSI, MACD representation) 
        from raw OHLCV prices for the LLM context.
        ohlcv format: list of [timestamp, open, high, low, close, volume]
        """
        closes = [candle[4] for candle in ohlcv]
        if not closes:
            return {}
            
        current_price = closes[-1]
        
        # Simple Moving Averages
        sma_20 = sum(closes[-20:]) / min(len(closes), 20) if len(closes) >= 20 else current_price
        sma_50 = sum(closes[-50:]) / min(len(closes), 50) if len(closes) >= 50 else current_price
        
        # Trend Direction
        trend = "BULLISH" if sma_20 > sma_50 else "BEARISH"
        
        return {
            "current_price": current_price,
            "sma_20": sma_20,
            "sma_50": sma_50,
            "trend": trend,
            "high_24h": max([c[2] for c in ohlcv[-24:]]) if len(ohlcv) >= 24 else current_price,
            "low_24h": min([c[3] for c in ohlcv[-24:]]) if len(ohlcv) >= 24 else current_price,
        }

    def generate_trade_decision(self, symbol: str, ohlcv, order_book=None):
        """
        Builds a structured market analysis prompt and queries the AI model.
        Returns a structured dictionary with the trading decision.
        """
        indicators = self.calculate_indicators(ohlcv)
        
        # Construct prompt
        prompt = f"""
        You are an expert quantitative trading agent. Analyze the following market data and decide on the next trade action.
        
        Asset: {symbol}
        Current Price: {indicators.get('current_price')}
        24h High: {indicators.get('high_24h')}
        24h Low: {indicators.get('low_24h')}
        20-period SMA: {indicators.get('sma_20')}
        50-period SMA: {indicators.get('sma_50')}
        Market Trend: {indicators.get('trend')}
        
        Order Book (if available): {json.dumps(order_book) if order_book else 'Not Provided'}
        
        Based on this data, provide your decision. You MUST respond in valid JSON format with the following keys:
        {{
            "action": "BUY" | "SELL" | "HOLD",
            "confidence": float (between 0.0 and 1.0),
            "reasoning": "A brief explanation of your decision",
            "suggested_sl": float or null (suggested stop loss price),
            "suggested_tp": float or null (suggested take profit price)
        }}
        """

        if not self.api_key:
            return self._get_simulated_decision(indicators)

        try:
            if self.provider == "openai":
                return self._query_openai(prompt)
            elif self.provider == "anthropic":
                return self._query_anthropic(prompt)
            else:
                return self._get_simulated_decision(indicators)
        except Exception as e:
            logger.error(f"Error querying LLM API: {e}. Falling back to HOLD.")
            return {"action": "HOLD", "confidence": 1.0, "reasoning": f"Fallback due to API error: {e}", "suggested_sl": None, "suggested_tp": None}

    def _query_openai(self, prompt: str):
        import openai
        client = openai.OpenAI(api_key=self.api_key)
        response = client.chat.completions.create(
            model="gpt-4o-mini",
            response_format={"type": "json_object"},
            messages=[
                {"role": "system", "content": "You are a quant trading bot decision engine that outputs structured JSON."},
                {"role": "user", "content": prompt}
            ],
            temperature=0.2
        )
        content = response.choices[0].message.content
        return json.loads(content)

    def _query_anthropic(self, prompt: str):
        # Fallback simulation if anthropic is not installed, otherwise import it
        try:
            import anthropic
            client = anthropic.Anthropic(api_key=self.api_key)
            response = client.messages.create(
                model="claude-3-5-sonnet-20241022",
                max_tokens=1000,
                temperature=0.2,
                messages=[
                    {"role": "user", "content": prompt}
                ]
            )
            content = response.content[0].text
            # Extract JSON block
            import re
            json_match = re.search(r'\{.*\}', content, re.DOTALL)
            if json_match:
                return json.loads(json_match.group(0))
            return json.loads(content)
        except ImportError:
            logger.warning("Anthropic package not installed. Simulating query.")
            return self._get_simulated_decision({"current_price": 1000.0})

    def _get_simulated_decision(self, indicators):
        """
        Generates a deterministic rule-based trade signal when LLM is unavailable.
        """
        current_price = indicators.get("current_price", 1000.0)
        trend = indicators.get("trend", "BULLISH")
        
        # Simple simulated rule-based logic
        if trend == "BULLISH":
            action = "BUY"
            sl = current_price * 0.985
            tp = current_price * 1.03
            reasoning = "Simulated bullish trend based on SMA crossovers."
        else:
            action = "SELL"
            sl = current_price * 1.015
            tp = current_price * 0.97
            reasoning = "Simulated bearish trend based on SMA crossovers."
            
        return {
            "action": action,
            "confidence": 0.85,
            "reasoning": reasoning,
            "suggested_sl": sl,
            "suggested_tp": tp
        }
