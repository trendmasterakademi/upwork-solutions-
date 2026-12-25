//+------------------------------------------------------------------+
//|                                                   Trix Trend.mq5 |
//|                                       Copyright 2026, algoteknik |
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   "1.1"
#property description "Trix Trend — a triple-smoothed TRIX momentum oscillator with a slope-colored"
#property description "trend line, a weighted signal line, and adjustable overbought/oversold levels."
#property description "A crossover-preserving visual gap widens the line/signal spacing for clarity"
#property description "without moving the actual cross points, so signal reading stays accurate."

#include <MovingAverages.mqh>

#property indicator_separate_window
#property indicator_buffers 11
#property indicator_plots   3

//--- Plot 1: TRIX
#property indicator_type1   DRAW_COLOR_LINE
#property indicator_color1  clrLimeGreen, clrRed, clrDimGray
#property indicator_width1  2
#property indicator_style1  STYLE_SOLID
#property indicator_label1  "Trix Trend"

//--- Plot 2: Signal (visually exaggerated for readability)
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrGold
#property indicator_width2  1
#property indicator_style2  STYLE_DOT
#property indicator_label2  "Signal (visual)"

//--- Plot 3: Pure (non-exaggerated) signal — EA/iCustom-readable, not drawn
#property indicator_label3  "Trix Pure Signal"
#property indicator_type3   DRAW_NONE
#property indicator_color3  clrNONE

#property indicator_applied_price PRICE_CLOSE

//─────────────────────────────────────────────────────────────────
//  Kullanıcı Girdileri
//─────────────────────────────────────────────────────────────────
input group "--- TRIX Math ---"
input int    InpPeriodEMA             = 14;    // Period of each EMA in the triple-smoothing chain
input int    InpPeriodSignalFast      = 3;     // Fast EMA period for the signal blend (min 2)
input int    InpPeriodSignalSlow      = 9;     // Slow EMA period for the signal blend (min 2)
input double InpFastWeight            = 0.7;   // Weight of the fast component (must be >= 0)
input double InpSlowWeight            = 0.3;   // Weight of the slow component (must be >= 0)
input bool   InpAutoNormalizeWeights  = true;  // Auto-scale the two weights to sum to 1
input int    InpAmpPeriod             = 20;    // Averaging period for the adaptive color threshold

input group "--- Visual ---"
input double InpVisualGapMultiplier   = 2.5;   // Line/Signal visual gap (0 - 5; cross points preserved)
input double InpUpperLevel            =  5.0;  // Upper reference level (overbought)
input double InpLowerLevel            = -5.0;  // Lower reference level (oversold)

input group "--- Alerts ---"
input bool   InpAlertOnCross          = false; // Pop-up alert when TRIX crosses its signal line
input bool   InpPushOnCross           = false; // Push notification on cross
input bool   InpMailOnCross           = false; // Email alert on cross

//─────────────────────────────────────────────────────────────────
//  Buffer Tanımlamaları
//─────────────────────────────────────────────────────────────────
double TRIX_Buffer[];
double TRIX_Color[];
double Signal_Buffer[];
double PureSignal_Buffer[];
double AdaptiveAmp_Buffer[];
double EMA[];
double SecondEMA[];
double ThirdEMA[];
double SignalFast_Calc[];
double SignalSlow_Calc[];
double AbsTRIX_Buffer[];

double g_FastW = 0.7;
double g_SlowW = 0.3;

// Cross-alert state (persists across OnCalculate calls; reset on full recalc)
int      g_lastCrossDir  = 0;
datetime g_lastCrossTime = 0;

string PeriodToString(ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";  case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15"; case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";  case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";  case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN1";
      default: return EnumToString(tf);
   }
}

// Begin-aware (Previous Indicator's Data) formulas — single source of truth for both OnInit and OnCalculate.
int TrixBegin(const int begin)
{
   return begin + 3 * InpPeriodEMA - 2;
}

int SignalBegin(const int trixBegin)
{
   return trixBegin + MathMax(InpPeriodSignalSlow, InpPeriodSignalFast);
}

//+------------------------------------------------------------------+
int OnInit()
{
   if(InpPeriodEMA < 2 || InpPeriodSignalFast < 2 || InpPeriodSignalSlow < 2 || InpAmpPeriod < 2)
   {
      Alert("Trix Trend: invalid parameters. Please check the minimum values.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpVisualGapMultiplier <= 0.0 || InpVisualGapMultiplier > 5.0)
   {
      Alert("Trix Trend: InpVisualGapMultiplier must be between 0 and 5.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpFastWeight < 0.0 || InpSlowWeight < 0.0)
   {
      Alert("Trix Trend: InpFastWeight and InpSlowWeight must not be negative.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   double wSum = InpFastWeight + InpSlowWeight;
   if(InpAutoNormalizeWeights)
   {
      if(wSum < DBL_EPSILON)
      {
         Alert("Trix Trend: InpFastWeight and InpSlowWeight cannot both be zero.");
         return(INIT_PARAMETERS_INCORRECT);
      }
      g_FastW = InpFastWeight / wSum;
      g_SlowW = InpSlowWeight / wSum;
   }
   else
   {
      if(MathAbs(wSum - 1.0) > 0.001)
      {
         Alert("Trix Trend: InpFastWeight + InpSlowWeight must equal 1.0 when auto-normalize is off.");
         return(INIT_PARAMETERS_INCORRECT);
      }
      g_FastW = InpFastWeight;
      g_SlowW = InpSlowWeight;
   }

   SetIndexBuffer(0,  TRIX_Buffer,         INDICATOR_DATA);
   SetIndexBuffer(1,  TRIX_Color,          INDICATOR_COLOR_INDEX);
   SetIndexBuffer(2,  Signal_Buffer,       INDICATOR_DATA);
   SetIndexBuffer(3,  PureSignal_Buffer,   INDICATOR_DATA);

   SetIndexBuffer(4,  AdaptiveAmp_Buffer,  INDICATOR_CALCULATIONS);
   SetIndexBuffer(5,  EMA,                 INDICATOR_CALCULATIONS);
   SetIndexBuffer(6,  SecondEMA,           INDICATOR_CALCULATIONS);
   SetIndexBuffer(7,  ThirdEMA,            INDICATOR_CALCULATIONS);
   SetIndexBuffer(8,  SignalFast_Calc,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(9,  SignalSlow_Calc,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(10, AbsTRIX_Buffer,      INDICATOR_CALCULATIONS);

   int trixBegin   = TrixBegin(0);
   int signalBegin = SignalBegin(trixBegin);

   PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, trixBegin);
   PlotIndexSetInteger(1, PLOT_DRAW_BEGIN, signalBegin);
   PlotIndexSetInteger(2, PLOT_DRAW_BEGIN, signalBegin);
   PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, EMPTY_VALUE);

   IndicatorSetString(INDICATOR_SHORTNAME,
      StringFormat("Trix Trend(%d,%d,%d)", InpPeriodEMA, InpPeriodSignalFast, InpPeriodSignalSlow));

   IndicatorSetInteger(INDICATOR_DIGITS, 2);
   IndicatorSetInteger(INDICATOR_LEVELS, 3);
   IndicatorSetDouble(INDICATOR_LEVELVALUE,  0, 0.0);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 0, clrDimGray);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 0, STYLE_SOLID);
   IndicatorSetDouble(INDICATOR_LEVELVALUE,  1, InpUpperLevel);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 1, clrDodgerBlue);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 1, STYLE_DOT);
   IndicatorSetDouble(INDICATOR_LEVELVALUE,  2, InpLowerLevel);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 2, clrDarkOrange);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 2, STYLE_DOT);

   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const int begin,
                const double &price[])
{
   int trixBegin   = TrixBegin(begin);
   int signalBegin = SignalBegin(trixBegin);

   if(rates_total <= signalBegin + InpAmpPeriod) return(0);

   int start;
   if(prev_calculated == 0)
   {
      start = 1;
      for(int i = 0; i < rates_total; i++)
      {
         TRIX_Buffer[i]        = EMPTY_VALUE;
         TRIX_Color[i]         = 2;
         Signal_Buffer[i]      = EMPTY_VALUE;
         PureSignal_Buffer[i]  = EMPTY_VALUE;
         AdaptiveAmp_Buffer[i] = 0.0;
         AbsTRIX_Buffer[i]     = 0.0;
         EMA[i]                = 0.0;
         SecondEMA[i]          = 0.0;
         ThirdEMA[i]           = 0.0;
         SignalFast_Calc[i]    = 0.0;
         SignalSlow_Calc[i]    = 0.0;
      }

      PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, trixBegin);
      PlotIndexSetInteger(1, PLOT_DRAW_BEGIN, signalBegin);
      PlotIndexSetInteger(2, PLOT_DRAW_BEGIN, signalBegin);

      // Reset alert state: prevents a false cross alert on TF/symbol/parameter change
      g_lastCrossDir  = 0;
      g_lastCrossTime = 0;
   }
   else
   {
      start = MathMax(prev_calculated - 1, MathMax(begin, 1));
   }

   // ─── EMA zinciri (begin, kaynak "Previous Indicator's Data" olduğunda gerçek başlangıcı taşır)
   ExponentialMAOnBuffer(rates_total, prev_calculated, begin, InpPeriodEMA, price, EMA);
   ExponentialMAOnBuffer(rates_total, prev_calculated, begin, InpPeriodEMA, EMA, SecondEMA);
   ExponentialMAOnBuffer(rates_total, prev_calculated, begin, InpPeriodEMA, SecondEMA, ThirdEMA);

   // ─── TRIX ve mutlak TRIX hesabı
   for(int i = start; i < rates_total && !IsStopped(); i++)
   {
      if(i < trixBegin)
      {
         TRIX_Buffer[i]    = EMPTY_VALUE;
         TRIX_Color[i]     = 2;
         AbsTRIX_Buffer[i] = 0.0;
         continue;
      }

      if(MathAbs(ThirdEMA[i-1]) > DBL_EPSILON)
         TRIX_Buffer[i] = 10000.0 * (ThirdEMA[i] - ThirdEMA[i-1]) / ThirdEMA[i-1];
      else
         TRIX_Buffer[i] = (i > trixBegin) ? TRIX_Buffer[i-1] : 0.0;

      AbsTRIX_Buffer[i] = MathAbs(TRIX_Buffer[i]);
   }

   // ─── Signal EMA'ları ve AdaptiveAmp SMA
   ExponentialMAOnBuffer(rates_total, prev_calculated, trixBegin, InpPeriodSignalFast, TRIX_Buffer, SignalFast_Calc);
   ExponentialMAOnBuffer(rates_total, prev_calculated, trixBegin, InpPeriodSignalSlow, TRIX_Buffer, SignalSlow_Calc);
   SimpleMAOnBuffer(rates_total, prev_calculated, trixBegin, InpAmpPeriod, AbsTRIX_Buffer, AdaptiveAmp_Buffer);

   // ─── Renk ve Sinyal Döngüsü
   for(int i = start; i < rates_total && !IsStopped(); i++)
   {
      if(i < trixBegin || TRIX_Buffer[i] == EMPTY_VALUE)
      {
         TRIX_Color[i]        = 2;
         Signal_Buffer[i]     = EMPTY_VALUE;
         PureSignal_Buffer[i] = EMPTY_VALUE;
         continue;
      }

      // RENK MANTIĞI
      if(i > trixBegin && TRIX_Buffer[i-1] != EMPTY_VALUE)
      {
         double trixDelta = TRIX_Buffer[i] - TRIX_Buffer[i-1];
         double ampRef    = (AdaptiveAmp_Buffer[i] > DBL_EPSILON) ? AdaptiveAmp_Buffer[i] : MathAbs(TRIX_Buffer[i]) * 0.1;
         double threshold = MathMax(ampRef * 0.05, DBL_EPSILON * 100);

         if(trixDelta > threshold)       TRIX_Color[i] = 0; // Yeşil
         else if(trixDelta < -threshold) TRIX_Color[i] = 1; // Kırmızı
         else                            TRIX_Color[i] = 2; // Gri
      }

      // SİNYAL MANTIĞI VE GÖRSEL MAKYAJ
      if(i >= signalBegin)
      {
         // 1. Orijinal saf sinyal — EA/iCustom bu değeri PureSignal_Buffer (buffer index 3, CopyBuffer(handle,3,...)) üzerinden okur
         double pure_signal = (SignalFast_Calc[i] * g_FastW) + (SignalSlow_Calc[i] * g_SlowW);
         PureSignal_Buffer[i] = pure_signal;

         // 2. Çapalı Büyüteç (Anchored Magnifier) Formülü
         // Kesişimi bozmadan, aradaki farkı 'InpVisualGapMultiplier' kadar açar. Sadece görsel; kesişim noktası değişmez.
         Signal_Buffer[i] = TRIX_Buffer[i] - ((TRIX_Buffer[i] - pure_signal) * InpVisualGapMultiplier);
      }
      else
      {
         Signal_Buffer[i]     = EMPTY_VALUE;
         PureSignal_Buffer[i] = EMPTY_VALUE;
      }
   }

   // ─── TRIX/Signal cross alert (closed bars only, non-repainting) ───
   if((InpAlertOnCross || InpPushOnCross || InpMailOnCross) && rates_total >= 2)
   {
      int idx = rates_total - 2; // last closed bar
      if(idx >= signalBegin && TRIX_Buffer[idx] != EMPTY_VALUE && PureSignal_Buffer[idx] != EMPTY_VALUE)
      {
         int dir = (TRIX_Buffer[idx] > PureSignal_Buffer[idx]) ? 1 : -1;
         datetime bar_time = iTime(_Symbol, PERIOD_CURRENT, 1);
         if(g_lastCrossDir != 0 && dir != g_lastCrossDir && bar_time != g_lastCrossTime)
         {
            string msg = StringFormat("[%s %s] Trix Trend cross: %s (TRIX=%.2f, Signal=%.2f)",
                                       _Symbol, PeriodToString((ENUM_TIMEFRAMES)_Period),
                                       (dir == 1) ? "BULLISH" : "BEARISH",
                                       TRIX_Buffer[idx], PureSignal_Buffer[idx]);
            if(InpAlertOnCross) Alert(msg);
            if(InpPushOnCross)  SendNotification(msg);
            if(InpMailOnCross)  SendMail(StringFormat("Trix Trend cross: %s", _Symbol), msg);
            g_lastCrossTime = bar_time;
         }
         g_lastCrossDir = dir;
      }
   }

   return(IsStopped() ? prev_calculated : rates_total);
}
//+------------------------------------------------------------------+
