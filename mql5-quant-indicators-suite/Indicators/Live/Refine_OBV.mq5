//+------------------------------------------------------------------+
//|                                                   Refine OBV.mq5 |
//|                                       Copyright 2026, algoteknik |
//|                        https://www.mql5.com/en/users/bugraky123  |
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   "1.0"
#property description "Refine OBV reads cumulative volume flow against its own adaptive signal line."
#property description "The color-coded spread separates accumulation from distribution, and confirmed"
#property description "pivots are compared against price to expose divergence the tape has not yet shown."

#property indicator_separate_window
#property indicator_buffers 5
#property indicator_plots   3

//--- PLOT 1: flow spread - the accumulation / distribution cloud
#property indicator_label1  "Flow Spread"
#property indicator_type1   DRAW_COLOR_HISTOGRAM2
#property indicator_color1  clrLime, clrSeaGreen, clrRed, clrFireBrick
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

//--- PLOT 2: cumulative flow line (upper edge of the cloud)
#property indicator_label2  "OBV"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrDodgerBlue
#property indicator_style2  STYLE_SOLID
#property indicator_width2  2

//--- PLOT 3: adaptive signal line (lower edge of the cloud)
#property indicator_label3  "Signal"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrGold
#property indicator_style3  STYLE_DASH
#property indicator_width3  1

//--- color index map for the flow spread
#define FLOW_ACCUM_BUILDING  0   // bid side pressing, spread widening
#define FLOW_ACCUM_FADING    1   // still bid, but conviction draining
#define FLOW_DISTR_BUILDING  2   // offer side pressing, spread widening
#define FLOW_DISTR_FADING    3   // still offer, but selling pressure draining

//--- inputs
input group "=== FLOW SETTINGS ==="
input ENUM_APPLIED_VOLUME InpVolumeType = VOLUME_TICK; // Volume Source
input int                 InpSignalEMA  = 21;          // Signal Line Period (EMA)

input group "=== DIVERGENCE ==="
input bool  InpShowDivergence = true;         // Mark Flow Divergence
input int   InpPivotLeft      = 5;            // Pivot Lookback (bars to the left)
input int   InpPivotRight     = 3;            // Pivot Confirmation (bars to the right)
input int   InpMinPivotGap    = 5;            // Minimum Bars Between Compared Pivots
input int   InpMaxPivotGap    = 60;           // Maximum Bars Between Compared Pivots
input int   InpDivergenceBars = 500;          // History Depth Scanned for Divergence
input color InpBearDivColor   = clrOrangeRed; // Bearish Divergence Color
input color InpBullDivColor   = clrAqua;      // Bullish Divergence Color

input group "=== ALERTS ==="
input bool InpAlertPopup      = false; // Popup Alert
input bool InpAlertPush       = false; // Push Notification
input bool InpAlertEmail      = false; // Email
input bool InpAlertReversal   = true;  // Alert on Flow Reversal
input bool InpAlertDivergence = true;  // Alert on Divergence
input int  InpConfirmBars     = 2;     // Bars to Confirm Reversal (1 = fire on the cross)

//--- indicator buffers
double HistTopBuffer[];   // upper edge of the spread cloud
double HistBaseBuffer[];  // lower edge of the spread cloud
double HistColorBuffer[]; // spread color index
double OBVBuffer[];       // cumulative volume flow
double SignalBuffer[];    // adaptive signal line

//--- runtime state
int      g_first_valid   = 0;     // first bar carrying a printable signal value
bool     g_tick_fallback = false; // real volume unavailable, tick volume substituted
bool     g_probe_done    = false; // volume source resolved for this symbol
datetime g_alert_bar     = 0;     // last closed bar handled by the reversal alert

//--- divergence state: last confirmed pivot on each side
int      g_scan_from  = 0;      // next pivot candidate awaiting evaluation
int      g_hi_bar     = -1;     // bar index of the last confirmed swing high
double   g_hi_price   = 0.0;    // its price
double   g_hi_flow    = 0.0;    // the flow reading at that bar
datetime g_hi_time    = 0;
int      g_lo_bar     = -1;     // ... and the same for the last swing low
double   g_lo_price   = 0.0;
double   g_lo_flow    = 0.0;
datetime g_lo_time    = 0;

//--- chart object naming
string g_base_prefix = "";   // chart-scoped, shared by every past instance
string g_inst_prefix = "";   // this instance only

//--- suppresses alerts while past history is being redrawn on attach
bool g_silent_scan = false;

//+------------------------------------------------------------------+
//| Publish the short name, reflecting the volume source in use       |
//+------------------------------------------------------------------+
void PublishShortName()
{
   string source = (InpVolumeType == VOLUME_TICK || g_tick_fallback) ? "Tick" : "Real";
   IndicatorSetString(INDICATOR_SHORTNAME,
                      "Refine OBV (" + source + ", " + IntegerToString(InpSignalEMA) + ")");
}

//+------------------------------------------------------------------+
//| Initialization                                                    |
//+------------------------------------------------------------------+
int OnInit()
{
   // Reject degenerate signal periods before a single bar is drawn.
   // Below 2 the smoothing constant collapses the signal onto the flow line
   // (flat spread, no readable signal); non-positive values divide by zero.
   if(InpSignalEMA < 2 || InpSignalEMA > 1000)
   {
      PrintFormat("Refine OBV: Signal Line Period must be between 2 and 1000 (received %d).",
                  InpSignalEMA);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpConfirmBars < 1 || InpConfirmBars > 10)
   {
      PrintFormat("Refine OBV: Bars to Confirm Reversal must be between 1 and 10 (received %d).",
                  InpConfirmBars);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpPivotLeft < 1 || InpPivotLeft > 50)
   {
      PrintFormat("Refine OBV: Pivot Lookback must be between 1 and 50 (received %d).",
                  InpPivotLeft);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpPivotRight < 1 || InpPivotRight > 50)
   {
      PrintFormat("Refine OBV: Pivot Confirmation must be between 1 and 50 (received %d).",
                  InpPivotRight);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpMinPivotGap < 1 || InpMinPivotGap >= InpMaxPivotGap)
   {
      PrintFormat("Refine OBV: pivot gap window is invalid - minimum %d must be at least 1 and below maximum %d.",
                  InpMinPivotGap, InpMaxPivotGap);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpMaxPivotGap > 5000)
   {
      PrintFormat("Refine OBV: Maximum Bars Between Compared Pivots must not exceed 5000 (received %d).",
                  InpMaxPivotGap);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpDivergenceBars < 100 || InpDivergenceBars > 20000)
   {
      PrintFormat("Refine OBV: History Depth Scanned for Divergence must be between 100 and 20000 (received %d).",
                  InpDivergenceBars);
      return(INIT_PARAMETERS_INCORRECT);
   }

   g_first_valid   = InpSignalEMA - 1;
   g_tick_fallback = false;
   g_probe_done    = false;
   g_alert_bar     = 0;
   ResetPivotState();

   SetIndexBuffer(0, HistTopBuffer,   INDICATOR_DATA);
   SetIndexBuffer(1, HistBaseBuffer,  INDICATOR_DATA);
   SetIndexBuffer(2, HistColorBuffer, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(3, OBVBuffer,       INDICATOR_DATA);
   SetIndexBuffer(4, SignalBuffer,    INDICATOR_DATA);

   // Flow is accumulated oldest to newest, so the buffers stay non-series.
   ArraySetAsSeries(HistTopBuffer,   false);
   ArraySetAsSeries(HistBaseBuffer,  false);
   ArraySetAsSeries(HistColorBuffer, false);
   ArraySetAsSeries(OBVBuffer,       false);
   ArraySetAsSeries(SignalBuffer,    false);

   // Hide the warm-up leg: the signal line has no seed before g_first_valid.
   for(int plot = 0; plot < 3; plot++)
   {
      PlotIndexSetInteger(plot, PLOT_DRAW_BEGIN, g_first_valid);
      PlotIndexSetDouble(plot, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   }

   // Cumulative volume carries no fractional part.
   IndicatorSetInteger(INDICATOR_DIGITS, 0);

   // Object hygiene. The base prefix is chart-scoped and shared by every
   // instance this chart has ever hosted; sweeping it here clears anything
   // orphaned by a crash, a forced close or a recompile race, where OnDeinit
   // never ran and those objects would otherwise sit on the chart forever.
   g_base_prefix = "RefOBV_" + IntegerToString(ChartID()) + "_";
   ObjectsDeleteAll(0, g_base_prefix);
   g_inst_prefix = g_base_prefix + IntegerToString(GetMicrosecondCount()) + "_";

   PublishShortName();
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Shutdown - drop this instance's drawings                          |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, g_inst_prefix);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Forget every confirmed pivot - history was rebuilt beneath us     |
//+------------------------------------------------------------------+
void ResetPivotState()
{
   g_scan_from = 0;
   g_hi_bar    = -1;
   g_lo_bar    = -1;
   g_hi_time   = 0;
   g_lo_time   = 0;
   g_hi_price  = 0.0;
   g_lo_price  = 0.0;
   g_hi_flow   = 0.0;
   g_lo_flow   = 0.0;
}

//+------------------------------------------------------------------+
//| Resolve the volume source once per symbol                         |
//| Most FX and CFD venues publish no real volume; silently drawing a  |
//| flat line there reads as a broken product, so substitute and say so.|
//+------------------------------------------------------------------+
void ResolveVolumeSource(const int rates_total, const long &volume[])
{
   if(g_probe_done || InpVolumeType != VOLUME_REAL)
      return;

   long   traded = 0;
   int    probe  = (int)MathMin(rates_total, 200);
   for(int i = rates_total - probe; i < rates_total; i++)
      traded += volume[i];

   g_probe_done    = true;
   g_tick_fallback = (traded <= 0);

   if(g_tick_fallback)
   {
      PrintFormat("Refine OBV: %s publishes no real volume - tick volume substituted.", _Symbol);
      PublishShortName();
   }
}

//+------------------------------------------------------------------+
//| Mark a bar as warm-up: nothing printable yet                      |
//+------------------------------------------------------------------+
void BlankBar(const int i)
{
   SignalBuffer[i]    = EMPTY_VALUE;
   HistTopBuffer[i]   = EMPTY_VALUE;
   HistBaseBuffer[i]  = EMPTY_VALUE;
   HistColorBuffer[i] = FLOW_ACCUM_BUILDING;
}

//+------------------------------------------------------------------+
//| Route one message to whichever alert channels are switched on     |
//+------------------------------------------------------------------+
void RaiseAlert(const string msg)
{
   if(g_silent_scan)   // redrawing history on attach, not a live event
      return;
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION))
      return;
   if(InpAlertPopup) Alert(msg);
   if(InpAlertPush)  SendNotification(msg);
   if(InpAlertEmail) SendMail("Refine OBV", msg);
}

//+------------------------------------------------------------------+
//| Draw one divergence: a line across the two pivots on the flow,    |
//| tagged at the confirming end.                                     |
//+------------------------------------------------------------------+
void DrawDivergence(const bool bearish,
                    const datetime t1, const double f1,
                    const datetime t2, const double f2)
{
   int sub = ChartWindowFind();
   if(sub < 0)
      return;

   color  tone = bearish ? InpBearDivColor : InpBullDivColor;
   string tag  = (bearish ? "bear_" : "bull_") + IntegerToString((long)t2);
   string line = g_inst_prefix + tag;
   string text = g_inst_prefix + tag + "_t";

   if(ObjectCreate(0, line, OBJ_TREND, sub, t1, f1, t2, f2))
   {
      ObjectSetInteger(0, line, OBJPROP_COLOR, tone);
      ObjectSetInteger(0, line, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, line, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, line, OBJPROP_BACK, true);
      ObjectSetInteger(0, line, OBJPROP_SELECTABLE, false);
   }

   if(ObjectCreate(0, text, OBJ_TEXT, sub, t2, f2))
   {
      ObjectSetString(0, text, OBJPROP_TEXT, bearish ? "Bear Div" : "Bull Div");
      ObjectSetInteger(0, text, OBJPROP_COLOR, tone);
      ObjectSetInteger(0, text, OBJPROP_FONTSIZE, 8);
      ObjectSetInteger(0, text, OBJPROP_ANCHOR, bearish ? ANCHOR_LOWER : ANCHOR_UPPER);
      ObjectSetInteger(0, text, OBJPROP_SELECTABLE, false);
   }
}

//+------------------------------------------------------------------+
//| Evaluate one candidate bar as a swing pivot                       |
//| The candidate is only judged once InpPivotRight bars have closed   |
//| to its right, so a printed divergence is never withdrawn.          |
//+------------------------------------------------------------------+
void EvaluatePivot(const int c,
                   const datetime &time[],
                   const double &high[],
                   const double &low[])
{
   if(SignalBuffer[c] == EMPTY_VALUE)
      return;

   //--- swing high: strictly above the left wing, at or above the right wing
   bool is_high = true;
   for(int j = c - InpPivotLeft; j < c && is_high; j++)
      if(high[j] >= high[c]) is_high = false;
   for(int j = c + 1; j <= c + InpPivotRight && is_high; j++)
      if(high[j] > high[c]) is_high = false;

   if(is_high)
   {
      if(g_hi_bar >= 0)
      {
         int gap = c - g_hi_bar;
         if(gap >= InpMinPivotGap && gap <= InpMaxPivotGap)
         {
            // Price printed a higher high while the flow could not follow:
            // the advance is being sold into.
            if(high[c] > g_hi_price && OBVBuffer[c] < g_hi_flow)
            {
               DrawDivergence(true, g_hi_time, g_hi_flow, time[c], OBVBuffer[c]);
               if(InpAlertDivergence)
                  RaiseAlert(StringFormat("Refine OBV | %s %s | BEARISH divergence: price higher, flow lower",
                                          _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period)));
            }
         }
      }
      g_hi_bar   = c;
      g_hi_price = high[c];
      g_hi_flow  = OBVBuffer[c];
      g_hi_time  = time[c];
   }

   //--- swing low: strictly below the left wing, at or below the right wing
   bool is_low = true;
   for(int j = c - InpPivotLeft; j < c && is_low; j++)
      if(low[j] <= low[c]) is_low = false;
   for(int j = c + 1; j <= c + InpPivotRight && is_low; j++)
      if(low[j] < low[c]) is_low = false;

   if(is_low)
   {
      if(g_lo_bar >= 0)
      {
         int gap = c - g_lo_bar;
         if(gap >= InpMinPivotGap && gap <= InpMaxPivotGap)
         {
            // Price printed a lower low while the flow held up: the decline is
            // being absorbed.
            if(low[c] < g_lo_price && OBVBuffer[c] > g_lo_flow)
            {
               DrawDivergence(false, g_lo_time, g_lo_flow, time[c], OBVBuffer[c]);
               if(InpAlertDivergence)
                  RaiseAlert(StringFormat("Refine OBV | %s %s | BULLISH divergence: price lower, flow higher",
                                          _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period)));
            }
         }
      }
      g_lo_bar   = c;
      g_lo_price = low[c];
      g_lo_flow  = OBVBuffer[c];
      g_lo_time  = time[c];
   }
}

//+------------------------------------------------------------------+
//| Walk every pivot candidate that has fully closed since last call  |
//+------------------------------------------------------------------+
void ScanDivergence(const int rates_total,
                    const bool full_rebuild,
                    const datetime &time[],
                    const double &high[],
                    const double &low[])
{
   if(!InpShowDivergence)
      return;

   // The newest bar a pivot can be confirmed on: it needs InpPivotRight closed
   // bars to its right, and the live bar (rates_total-1) never counts.
   int last_candidate = rates_total - 2 - InpPivotRight;
   if(last_candidate < 1)
      return;

   if(full_rebuild)
   {
      int floor_bar = rates_total - InpDivergenceBars;
      g_scan_from = MathMax(g_first_valid + InpPivotLeft, floor_bar);
      if(g_scan_from < InpPivotLeft)
         g_scan_from = InpPivotLeft;
   }

   // Past divergences are drawn on attach but must not fire alerts - only a
   // pivot confirmed while the indicator is live counts as an event.
   g_silent_scan = full_rebuild;
   for(int c = g_scan_from; c <= last_candidate && !IsStopped(); c++)
      EvaluatePivot(c, time, high, low);
   g_silent_scan = false;

   g_scan_from = last_candidate + 1;
}

//+------------------------------------------------------------------+
//| Alert layer - fires when the flow crosses its signal line          |
//| Reads the last CLOSED bar only: an intrabar cross can unwind before |
//| the bar prints, and alerting on it would spam a false reversal.     |
//+------------------------------------------------------------------+
void CheckFlowReversal(const int rates_total, const datetime &time[])
{
   if(!InpAlertReversal)
      return;
   if(!InpAlertPopup && !InpAlertPush && !InpAlertEmail)
      return;

   int i = rates_total - 2;                  // last closed bar
   if(i < g_first_valid + InpConfirmBars)
      return;
   if(time[i] == g_alert_bar)                // one shot per bar
      return;
   g_alert_bar = time[i];

   if(SignalBuffer[i] == EMPTY_VALUE)
      return;
   bool bid_side_now = (OBVBuffer[i] - SignalBuffer[i]) > 0.0;

   // The raw cross whipsaws: measured on GOLD and US100 H1, roughly half of the
   // crossings unwind within two bars. Require the new side to hold for
   // InpConfirmBars closed bars before speaking.
   for(int j = i - InpConfirmBars + 1; j <= i; j++)
   {
      if(SignalBuffer[j] == EMPTY_VALUE)
         return;
      if(((OBVBuffer[j] - SignalBuffer[j]) > 0.0) != bid_side_now)
         return;                              // not held yet
   }

   // ...and the bar before that window must have been on the opposite side,
   // otherwise this is an ongoing trend rather than a fresh reversal.
   int back = i - InpConfirmBars;
   if(SignalBuffer[back] == EMPTY_VALUE)
      return;
   if(((OBVBuffer[back] - SignalBuffer[back]) > 0.0) == bid_side_now)
      return;

   string side = bid_side_now ? "ACCUMULATION" : "DISTRIBUTION";
   RaiseAlert(StringFormat("Refine OBV | %s %s | flow crossed into %s",
                           _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period), side));
}

//+------------------------------------------------------------------+
//| Main calculation                                                  |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   if(rates_total < 2)
      return(0);

   ResolveVolumeSource(rates_total, volume);
   bool use_tick    = (InpVolumeType == VOLUME_TICK || g_tick_fallback);
   bool full_rebuild = (prev_calculated == 0);

   int limit;
   if(full_rebuild)
   {
      // Seed the cumulative series at the oldest bar.
      OBVBuffer[0] = use_tick ? (double)tick_volume[0] : (double)volume[0];
      BlankBar(0);
      limit = 1;

      // History was rebuilt: bar indices shifted, so every stored pivot and
      // every drawing made from one is stale.
      ResetPivotState();
      ObjectsDeleteAll(0, g_inst_prefix);
   }
   else
      limit = prev_calculated - 1;

   // A partial history refresh can hand back prev_calculated == 1, which would
   // walk the loop onto close[-1]. The stock OBV example clamps here too.
   if(limit < 1)
      limit = 1;

   double k = 2.0 / (InpSignalEMA + 1.0);

   for(int i = limit; i < rates_total && !IsStopped(); i++)
   {
      double vol = use_tick ? (double)tick_volume[i] : (double)volume[i];

      // Cumulative flow: volume is credited to the side that closed the bar.
      if(close[i] > close[i-1])
         OBVBuffer[i] = OBVBuffer[i-1] + vol;
      else if(close[i] < close[i-1])
         OBVBuffer[i] = OBVBuffer[i-1] - vol;
      else
         OBVBuffer[i] = OBVBuffer[i-1];

      // Warm-up leg - no seed for the signal line yet.
      if(i < g_first_valid)
      {
         BlankBar(i);
         continue;
      }

      // Seed the signal line with an SMA of the flow, then roll it forward as
      // an EMA. Seeding on a single bar would leave the line drifting for
      // roughly the first hundred bars.
      if(i == g_first_valid)
      {
         double sum = 0.0;
         for(int j = 0; j < InpSignalEMA; j++)
            sum += OBVBuffer[j];
         SignalBuffer[i] = sum / InpSignalEMA;

         HistTopBuffer[i]   = OBVBuffer[i];
         HistBaseBuffer[i]  = SignalBuffer[i];
         HistColorBuffer[i] = (OBVBuffer[i] > SignalBuffer[i]) ? FLOW_ACCUM_BUILDING
                                                               : FLOW_DISTR_BUILDING;
         continue;
      }

      SignalBuffer[i] = OBVBuffer[i] * k + SignalBuffer[i-1] * (1.0 - k);

      HistTopBuffer[i]  = OBVBuffer[i];
      HistBaseBuffer[i] = SignalBuffer[i];

      // Spread against its own prior reading: which side holds the flow, and
      // is that side still pressing or already backing off.
      double spread_now  = OBVBuffer[i]   - SignalBuffer[i];
      double spread_prev = OBVBuffer[i-1] - SignalBuffer[i-1];

      if(spread_now > 0.0)
         HistColorBuffer[i] = (spread_now > spread_prev) ? FLOW_ACCUM_BUILDING
                                                         : FLOW_ACCUM_FADING;
      else
         HistColorBuffer[i] = (spread_now < spread_prev) ? FLOW_DISTR_BUILDING
                                                         : FLOW_DISTR_FADING;
   }

   ScanDivergence(rates_total, full_rebuild, time, high, low);

   // On the first full pass the whole history is new, so arm the alert layer on
   // the last closed bar instead of replaying every past reversal on attach.
   if(full_rebuild)
      g_alert_bar = time[rates_total-2];
   else
      CheckFlowReversal(rates_total, time);

   return(rates_total);
}
//+------------------------------------------------------------------+
