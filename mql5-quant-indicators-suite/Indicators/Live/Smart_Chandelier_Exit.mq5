//+------------------------------------------------------------------+
//|                                        Smart Chandelier Exit.mq5 |
//|                                        Copyright 2026, algoteknik|
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   "1.5"
#property description "Smart Chandelier Exit — an adaptive ATR trailing-stop and trend-direction"
#property description "indicator with a built-in Pearson R trend-quality (regime) filter."
#property description "An on-chart panel shows the current direction, the active stop distance"
#property description "measured in R (ATR units), the R value with its regime label, and rolling"
#property description "statistics that separate genuine trend flips from short-lived fake flips."

#property indicator_chart_window
#property indicator_buffers 20
#property indicator_plots   14

// Plot 1: Long SL outer glow (wide, faint)
#property indicator_label1  ""
#property indicator_type1   DRAW_LINE
#property indicator_color1  C'0,60,35'
#property indicator_style1  STYLE_SOLID
#property indicator_width1  5

// Plot 2: Long SL inner glow (medium)
#property indicator_label2  ""
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'0,140,75'
#property indicator_style2  STYLE_SOLID
#property indicator_width2  3

// Plot 3: Long SL sharp core line
#property indicator_label3  "CE Long SL"
#property indicator_type3   DRAW_COLOR_LINE
#property indicator_color3  C'0,230,118',C'100,220,150',C'240,180,40',C'150,165,180',C'255,120,140',C'255,52,101'
#property indicator_style3  STYLE_SOLID
#property indicator_width3  1

// Plot 4: Short SL outer glow (wide, faint)
#property indicator_label4  ""
#property indicator_type4   DRAW_LINE
#property indicator_color4  C'70,0,25'
#property indicator_style4  STYLE_SOLID
#property indicator_width4  5

// Plot 5: Short SL inner glow (medium)
#property indicator_label5  ""
#property indicator_type5   DRAW_LINE
#property indicator_color5  C'180,0,55'
#property indicator_style5  STYLE_SOLID
#property indicator_width5  3

// Plot 6: Short SL sharp core line
#property indicator_label6  "CE Short SL"
#property indicator_type6   DRAW_COLOR_LINE
#property indicator_color6  C'0,230,118',C'100,220,150',C'240,180,40',C'150,165,180',C'255,120,140',C'255,52,101'
#property indicator_style6  STYLE_SOLID
#property indicator_width6  1

// Plot 7: Fill band between the two stops
#property indicator_label7  ""
#property indicator_type7   DRAW_FILLING
#property indicator_color7  C'0,40,22',C'45,0,18'

// Plot 8: EA Direction Buffer
#property indicator_label8  "CE Direction"
#property indicator_type8   DRAW_NONE
#property indicator_style8  STYLE_SOLID
#property indicator_color8  clrNONE

// Plot 9: EA Pearson R Buffer
#property indicator_label9  "CE Pearson R"
#property indicator_type9   DRAW_NONE
#property indicator_style9  STYLE_SOLID
#property indicator_color9  clrNONE

// 1.5 - every new plot comes AFTER the nine above, and its buffer after buffer 11, so the
// buffers EAs already read (10 Direction, 11 Pearson R) keep their numbers. The calculation
// buffers moved behind the new data buffers: a plot takes the next buffers in order, and a
// plot placed behind a calculation buffer would silently draw that buffer (MQLPASS s3 Block 10).

// Plot 10: Long stop with the buffer (thin dotted)
#property indicator_label10 "CE Long Stop Buffered"
#property indicator_type10  DRAW_LINE
#property indicator_color10 C'0,150,80'
#property indicator_style10 STYLE_DOT
#property indicator_width10 1

// Plot 11: Short stop with the buffer (thin dotted)
#property indicator_label11 "CE Short Stop Buffered"
#property indicator_type11  DRAW_LINE
#property indicator_color11 C'200,40,80'
#property indicator_style11 STYLE_DOT
#property indicator_width11 1

// Plot 12: EA Confirmed Signal Buffer (+1 / -1 on the bar a flip is confirmed, 0 otherwise)
#property indicator_label12 "CE Confirmed Signal"
#property indicator_type12  DRAW_NONE
#property indicator_color12 clrNONE

// Plot 13: EA Higher Timeframe Direction Buffer (+1 / -1, 0 = off or loading)
#property indicator_label13 "CE HTF Direction"
#property indicator_type13  DRAW_NONE
#property indicator_color13 clrNONE

// Plot 14: EA Buffered Stop Buffer (active side)
#property indicator_label14 "CE Buffered Stop"
#property indicator_type14  DRAW_NONE
#property indicator_color14 clrNONE

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
#define CE_WEAK_R_FLOOR 0.3   // Fixed floor for the "Weak" regime tier — not user-configurable, so InpRModerateLevel must stay above it

input group "=== CE Parameters ==="
input int    InpATRPeriod  = 22;    // ATR period (stop distance sizing)
input int    InpLookback   = 22;    // Highest/Lowest lookback (bars)
input double InpMultiplier = 3.0;   // ATR multiplier (larger = wider stop)

input group "=== Pearson R (Trend Quality) ==="
input int    InpRPeriod        = 22;   // Correlation lookback (price vs time)
input double InpRStrongLevel   = 0.7;  // |R| >= this = Strong regime
input double InpRModerateLevel = 0.5;  // |R| >= this = Moderate regime

input group "=== Fake Flip Detection ==="
input int    InpFakeFlipBars = 5;      // A flip held <= this many bars is tagged FAKE

enum ENUM_CE_CORNER
{
   CE_CORNER_TOP_LEFT     = CORNER_LEFT_UPPER,   // Top Left
   CE_CORNER_TOP_RIGHT    = CORNER_RIGHT_UPPER,  // Top Right
   CE_CORNER_BOTTOM_LEFT  = CORNER_LEFT_LOWER,   // Bottom Left
   CE_CORNER_BOTTOM_RIGHT = CORNER_RIGHT_LOWER   // Bottom Right
};

enum ENUM_PANEL_THEME
{
   THEME_DARK_OBSIDIAN = 0, // Dark Obsidian (Gold / Emerald)
   THEME_CYBERPUNK     = 1, // Cyberpunk Neon (Cyan / Purple)
   THEME_MIDNIGHT_BLUE = 2  // Midnight Blue (Azure / Silver)
};

input group "=== Performance & Limits ==="
input int               InpMaxBars        = 5000;                // Max calculation bars (0 = All history)
input int               InpMaxArrows      = 100;                 // Max flip arrows on chart (0 = All)

input group "=== Visual ==="
input bool              InpShowPanel      = true;                // Show info panel
input bool              InpShowFlips      = true;                // Show confirmed flip arrows
input bool              InpPanelDraggable = true;                // Allow dragging the panel with the mouse
input ENUM_CE_CORNER    InpPanelCorner    = CE_CORNER_TOP_LEFT;  // Panel corner position
input ENUM_PANEL_THEME  InpPanelTheme     = THEME_DARK_OBSIDIAN; // Panel color theme
input int               InpCornerX        = 20;                  // Panel offset X from corner (px)
input int               InpCornerY        = 20;                  // Panel offset Y from corner (px)

input group "=== Distance Unit ==="
enum ENUM_UNIT_MODE
{
   UNIT_AUTO  = 0, // Auto
   UNIT_PIP   = 1, // Pip
   UNIT_POINT = 2  // Point
};
input ENUM_UNIT_MODE InpUnitMode = UNIT_AUTO;  // Panel distance: auto / pip / point

input group "=== Raw Flip Alerts ==="
input bool   InpAlertOnFlip = false;   // Pop-up alert on raw flip
input bool   InpPushOnFlip  = false;   // Push notification on raw flip
input bool   InpMailOnFlip  = false;   // Email alert on raw flip

input group "=== Confirmed Arrow Alerts ==="
input bool   InpAlertOnArrow = false;  // Pop-up alert when a confirmed arrow is drawn
input bool   InpPushOnArrow  = false;  // Push notification when a confirmed arrow is drawn
input bool   InpMailOnArrow  = false;  // Email alert when a confirmed arrow is drawn

//--- 1.5 inputs sit after every 1.4 input: an EA that passes the 1.4 list to iCustom by position
//--- still lands each value in the same setting.
input group "=== Stop Buffer ==="
input bool   InpShowStopBuffer = true; // Show the stop with a buffer behind the line
input double InpStopBufferATR  = 1.0;  // Buffer behind the line (ATR)

input group "=== Higher Timeframe ==="
input ENUM_TIMEFRAMES InpHTF           = PERIOD_H4; // Higher timeframe shown on the panel
input bool            InpArrowAlertHTF = false;     // Confirmed arrow alerts only when the higher timeframe agrees

input group "=== Flip Dot ==="
input bool   InpShowFlipDot = true;    // Mark the bar where a confirmed flip began with a dot

//+------------------------------------------------------------------+
//| Buffers                                                          |
//+------------------------------------------------------------------+
// Long SL glow system
double LongGlow1[];
double LongGlow2[];
double LongSLBuffer[];
double LongColorIdx[]; // INDICATOR_COLOR_INDEX for plot 3
// Short SL glow system
double ShortGlow1[];
double ShortGlow2[];
double ShortSLBuffer[];
double ShortColorIdx[];
// Fill band
double FillBandA[];
double FillBandB[];
// 1.5 data buffers
double LongBufStop[];
double ShortBufStop[];
double SignalBuffer[];
double HTFDirBuffer[];
double BufStopBuffer[];
// Calculations
double DirectionBuffer[];
double LongRawBuffer[];
double ShortRawBuffer[];
double RBuffer[];
double ATRBuffer[];

int atrHandle = INVALID_HANDLE;

//--- Panel geometry, one place (drag bounds and corner origin read the same numbers)
#define CE_PANEL_W 284   // body 280 + shadow offset 4
#define CE_PANEL_H 329   // body 325 + shadow offset 4

//--- Higher timeframe: the same chandelier formula on the closed bars of InpHTF. The series starts
//--- at a fixed time and only grows, so a value once written for a closed chart bar never changes.
bool     g_htfActive = false;
bool     g_htfReady = false;
int      g_htfAtrHandle = INVALID_HANDLE;
datetime g_htfStart = 0;
datetime g_htfLastClosed = 0;
datetime g_htfT[];
datetime g_htfE[];   // real close time of each bar (a month is not 30 days)
int      g_htfD[];
int      g_htfN = 0;

//--- A confirmed arrow alert that names the higher timeframe waits until that series includes the bar
//--- that closed together with the chart bar (its ATR can lag a tick behind); after 10 s or one more
//--- chart bar it goes out on what is known.
bool     g_alertHeld   = false;
int      g_alertDir    = 0;
double   g_alertR      = 0;
datetime g_alertBarT   = 0;
ulong    g_alertHeldMs = 0;

string   g_bufTxt = "";   // the buffer setting as the panel prints it

//--- MQLPASS s11.7: what each panel label shows is remembered here; nothing is read back from the chart.
string g_cellName[];
string g_cellText[];
color  g_cellClr[];
int    g_cellCount = 0;

string panelPrefix;
string arrowPrefix;

string distLabel = "pt";
double distSize  = 1.0;

struct FlipRecord
{
   datetime time;
   int      direction;
   double   price;
   int      barsHeld;
   double   mfe, mae;
   bool     wasFake;
   double   rAtFlip;
};
FlipRecord flipHistory[];
int        flipCount = 0;

struct PendingArrow
{
   datetime flipTime;
   double   flipPrice;
   int      direction;
   int      flipBar;
   bool     drawn;
};

//--- s3.13: every GlobalVariable write goes through here and is flushed at once (writes are rare:
//--- a changed corner input or the end of a drag).
void GvWrite(const string key, const double value)
{
   GlobalVariableSet(key, value);
   GlobalVariablesFlush();
}
PendingArrow pendingArrows[];
int          pendingCount = 0;
int          nextPendingToProcess = 0;
ulong        lastPanelUpdateMs = 0;

string       drawnArrowNames[];
int          drawnArrowHead = 0;
int          drawnArrowCount = 0;
int          lastDrawnArrowDir = 0;   // direction of the most recently drawn arrow; keeps arrows alternating

int    curTrendStartBar   = -1;
double curTrendStartPrice = 0;
double curTrendMFE        = 0;
double curTrendMAE        = 0;
int    curDirection       = 0;

datetime lastFlipTime  = 0;
int      lastDirection = 0;

int    cachedTotalFlips = 0;
int    cachedFakeFlips  = 0;
double cachedFakeAvgR   = 0;
double cachedRealAvgR   = 0;
int    lastFlipCountForStats = -1;

bool   panelCreated = false;
bool   g_livePulse  = false;

struct PanelObjectRef
{
   string name;
   int    dx;
   int    dy;
};
PanelObjectRef panelObjRefs[];
int            panelObjCount = 0;
int            g_lastOriginX = -1;
int            g_lastOriginY = -1;

// Custom mouse drag state
bool g_isDragging      = false;
bool g_prevLeftPressed = false;
int  g_dragStartMouseX = 0;
int  g_dragStartMouseY = 0;
int  g_dragStartOx     = 0;
int  g_dragStartOy     = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   //--- assigned before any return: OnDeinit deletes by these prefixes, and an empty prefix matches every object
   ulong instanceID = GetMicrosecondCount();
   panelPrefix = StringFormat("SmartCE_%I64d_%I64u_", ChartID(), instanceID);
   arrowPrefix = StringFormat("SmartCE_Arr_%I64d_%I64u_", ChartID(), instanceID);

   if(InpATRPeriod <= 0 || InpLookback <= 0 || InpRPeriod <= 0 || InpMultiplier <= 0)
   {
      Print("Smart Chandelier Exit: invalid input — ATR period, lookback, R period and multiplier must be > 0.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpFakeFlipBars < 1)
   {
      Print("Smart Chandelier Exit: InpFakeFlipBars must be >= 1.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpRStrongLevel <= 0.0 || InpRStrongLevel > 1.0 ||
      InpRModerateLevel <= 0.0 || InpRModerateLevel >= InpRStrongLevel)
   {
      Print("Smart Chandelier Exit: R levels invalid. Require 0 < InpRModerateLevel < InpRStrongLevel <= 1.0.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpRModerateLevel <= CE_WEAK_R_FLOOR)
   {
      PrintFormat("Smart Chandelier Exit: InpRModerateLevel must be > %.2f (the fixed Weak-regime floor).", CE_WEAK_R_FLOOR);
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpMaxBars < 0)
   {
      Print("Smart Chandelier Exit: InpMaxBars must be >= 0 (0 = all history).");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpMaxArrows < 0)
   {
      Print("Smart Chandelier Exit: InpMaxArrows must be >= 0 (0 = unlimited).");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpStopBufferATR < 0.0 || InpStopBufferATR > 10.0)
   {
      Print("Smart Chandelier Exit: the stop buffer must be between 0 and 10 ATR.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpCornerX < 0 || InpCornerY < 0)
   {
      Print("Smart Chandelier Exit: the panel offsets must be >= 0.");
      return INIT_PARAMETERS_INCORRECT;
   }
   g_bufTxt = DoubleToString(InpStopBufferATR, 3);
   while(StringLen(g_bufTxt) > 1 && StringSubstr(g_bufTxt, StringLen(g_bufTxt) - 1) == "0")
      g_bufTxt = StringSubstr(g_bufTxt, 0, StringLen(g_bufTxt) - 1);
   if(StringSubstr(g_bufTxt, StringLen(g_bufTxt) - 1) == ".")
      g_bufTxt = StringSubstr(g_bufTxt, 0, StringLen(g_bufTxt) - 1);

   // Enable custom mouse move events for dragging
   if(InpPanelDraggable && InpShowPanel)
   {
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   }

   // Reset custom position if input corner or offsets were modified by user
   string gvPosKey    = StringFormat("SmartCE_pos_%s_%d", _Symbol, (int)_Period);
   string gvCornerKey = StringFormat("SmartCE_corner_%s_%d", _Symbol, (int)_Period);
   double currentSig  = (double)InpPanelCorner * 1000000.0 + (double)InpCornerX * 1000.0 + (double)InpCornerY;

   if(GlobalVariableCheck(gvCornerKey))
   {
      double prevSig = GlobalVariableGet(gvCornerKey);
      if(MathAbs(prevSig - currentSig) > 0.1)
      {
         if(GlobalVariableCheck(gvPosKey)) GlobalVariableDel(gvPosKey);
         GvWrite(gvCornerKey, currentSig);
      }
   }
   else
   {
      GvWrite(gvCornerKey, currentSig);
   }

   // Long SL glow system (plots 1-3)
   SetIndexBuffer(0,  LongGlow1,      INDICATOR_DATA);
   SetIndexBuffer(1,  LongGlow2,      INDICATOR_DATA);
   SetIndexBuffer(2,  LongSLBuffer,   INDICATOR_DATA);
   SetIndexBuffer(3,  LongColorIdx,   INDICATOR_COLOR_INDEX);
   // Short SL glow system (plots 4-6)
   SetIndexBuffer(4,  ShortGlow1,     INDICATOR_DATA);
   SetIndexBuffer(5,  ShortGlow2,     INDICATOR_DATA);
   SetIndexBuffer(6,  ShortSLBuffer,  INDICATOR_DATA);
   SetIndexBuffer(7,  ShortColorIdx,  INDICATOR_COLOR_INDEX);
   // Fill band (plot 7)
   SetIndexBuffer(8,  FillBandA,      INDICATOR_DATA);
   SetIndexBuffer(9,  FillBandB,      INDICATOR_DATA);
   // Exposed Data Buffers for EAs (DRAW_NONE) - numbers unchanged since 1.0
   SetIndexBuffer(10, DirectionBuffer,INDICATOR_DATA);
   SetIndexBuffer(11, RBuffer,        INDICATOR_DATA);
   // 1.5: buffered stop lines (plots 10-11) and data for EAs (plots 12-14)
   SetIndexBuffer(12, LongBufStop,    INDICATOR_DATA);
   SetIndexBuffer(13, ShortBufStop,   INDICATOR_DATA);
   SetIndexBuffer(14, SignalBuffer,   INDICATOR_DATA);
   SetIndexBuffer(15, HTFDirBuffer,   INDICATOR_DATA);
   SetIndexBuffer(16, BufStopBuffer,  INDICATOR_DATA);
   // Calculation-only buffers
   SetIndexBuffer(17, LongRawBuffer,  INDICATOR_CALCULATIONS);
   SetIndexBuffer(18, ShortRawBuffer, INDICATOR_CALCULATIONS);
   SetIndexBuffer(19, ATRBuffer,      INDICATOR_CALCULATIONS);

   // Empty values for all data plots
   for(int p=0; p<=13; p++) PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, DBL_MAX);

   int warmup = MathMax(MathMax(InpATRPeriod, InpLookback), InpRPeriod);
   for(int p=0; p<=13; p++) PlotIndexSetInteger(p, PLOT_DRAW_BEGIN, warmup);

   // Glow layers: no legend label, no selection
   for(int p=0; p<=1; p++) { PlotIndexSetInteger(p, PLOT_SHOW_DATA, false); }
   for(int p=3; p<=4; p++) { PlotIndexSetInteger(p, PLOT_SHOW_DATA, false); }
   PlotIndexSetInteger(6, PLOT_SHOW_DATA, false); // fill band
   PlotIndexSetInteger(7, PLOT_SHOW_DATA, false); // EA Direction buffer
   PlotIndexSetInteger(8, PLOT_SHOW_DATA, false); // EA Pearson R buffer
   for(int p=11; p<=13; p++) PlotIndexSetInteger(p, PLOT_SHOW_DATA, false); // 1.5 EA buffers
   //--- hidden dotted line: not drawn, but buffers 12/13 keep their values for EAs
   if(!InpShowStopBuffer)
   {
      PlotIndexSetInteger(9,  PLOT_DRAW_TYPE, DRAW_NONE);
      PlotIndexSetInteger(10, PLOT_DRAW_TYPE, DRAW_NONE);
   }

   atrHandle = iATR(_Symbol, _Period, InpATRPeriod);
   if(atrHandle == INVALID_HANDLE)
   {
      Print("Smart Chandelier Exit: ATR handle failed. Err=", GetLastError());
      return INIT_FAILED;
   }

   DetermineDistUnit();

   //--- No INIT_FAILED on timeframe (MQLPASS s3 Block 8): a chart at or above the higher timeframe
   //--- simply shows "off" on the panel.
   g_htfActive = (PeriodSeconds(InpHTF) > PeriodSeconds(_Period));
   g_htfReady = false;
   g_htfStart = 0;
   g_htfLastClosed = 0;
   g_htfN = 0;
   if(g_htfActive)
   {
      g_htfAtrHandle = iATR(_Symbol, InpHTF, InpATRPeriod);
      if(g_htfAtrHandle == INVALID_HANDLE)
      {
         Print("Smart Chandelier Exit: higher timeframe ATR handle failed (", GetLastError(), ") - the higher timeframe row stays off.");
         g_htfActive = false;
      }
   }

   IndicatorSetString(INDICATOR_SHORTNAME,
      StringFormat("Smart Chandelier Exit [%d/%d/%.1f]",
                   InpATRPeriod, InpLookback, InpMultiplier));

   ArrayResize(flipHistory,   200);
   ArrayResize(pendingArrows, 100);
   if(InpMaxArrows > 0)
      ArrayResize(drawnArrowNames, InpMaxArrows);

   ObjectsDeleteAll(0, "SmartCE_");
   g_alertHeld = false;

   panelObjCount = 0;
   g_lastOriginX = -1;
   g_lastOriginY = -1;
   g_isDragging  = false;
   g_prevLeftPressed = false;

   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
   ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
   IndicatorRelease(atrHandle);
   if(g_htfAtrHandle != INVALID_HANDLE) IndicatorRelease(g_htfAtrHandle);
   g_htfAtrHandle = INVALID_HANDLE;
   if(StringLen(panelPrefix) > 0) ObjectsDeleteAll(0, panelPrefix);
   if(StringLen(arrowPrefix) > 0) ObjectsDeleteAll(0, arrowPrefix);
   ChartRedraw();
}

//+------------------------------------------------------------------+
void DetermineDistUnit()
{
   if(InpUnitMode==UNIT_PIP)
   {
      distLabel="pip";
      distSize=(_Digits==5||_Digits==3)?_Point*10:_Point;
      return;
   }
   if(InpUnitMode==UNIT_POINT) { distLabel="pt"; distSize=_Point; return; }
   
   ENUM_SYMBOL_CALC_MODE cm=(ENUM_SYMBOL_CALC_MODE)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_CALC_MODE);
   bool fx=(cm==SYMBOL_CALC_MODE_FOREX||cm==SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE);
   
   if(fx)
   { 
      distLabel="pip"; 
      distSize=(_Digits==5||_Digits==3)?_Point*10:_Point; 
   }
   else
   {
      distLabel="";
      distSize=1.0;
   }
}

//+------------------------------------------------------------------+
color DimColor(color clr, double factor)
{
   int r = (int)MathMin(255, MathRound(( clr        & 0xFF) * factor));
   int g = (int)MathMin(255, MathRound(((clr >>  8) & 0xFF) * factor));
   int b = (int)MathMin(255, MathRound(((clr >> 16) & 0xFF) * factor));
   return (color)((b << 16) | (g << 8) | r);
}

//+------------------------------------------------------------------+
//| Higher timeframe series                                          |
//+------------------------------------------------------------------+
//--- Open time of the higher-timeframe bar that contains t (server time; weeks open on Sunday)
datetime HtfOpenOf(datetime t)
{
   if(InpHTF == PERIOD_MN1)
   {
      MqlDateTime m;
      TimeToStruct(t, m);
      m.day = 1; m.hour = 0; m.min = 0; m.sec = 0;
      return StructToTime(m);
   }
   long sec = PeriodSeconds(InpHTF);
   if(InpHTF == PERIOD_W1) return (datetime)((long)t - (((long)t - 259200) % sec));   // 1970-01-04 was a Sunday
   return (datetime)((long)t - ((long)t % sec));
}

//--- Close time of the higher-timeframe bar that opened at open: the first day of the next month for MN1
datetime HtfBarEnd(datetime open)
{
   if(InpHTF != PERIOD_MN1) return open + (datetime)PeriodSeconds(InpHTF);
   MqlDateTime m;
   TimeToStruct(open, m);
   m.day = 1; m.hour = 0; m.min = 0; m.sec = 0;
   if(++m.mon > 12) { m.mon = 1; m.year++; }
   return StructToTime(m);
}

//--- true when the series changed (first time ready, or a new higher-timeframe bar closed)
bool HtfRefresh(int rates_total, int calcStart, const datetime &time[])
{
   if(!g_htfActive) return false;
   datetime newestClosed = iTime(_Symbol, InpHTF, 1);
   if(newestClosed == 0) return false;
   if(g_htfReady && newestClosed == g_htfLastClosed) return false;
   int bars = Bars(_Symbol, InpHTF);
   if(bars < InpLookback + 10) return false;
   //--- MQLPASS s3.15: a fresh ATR handle answers with warm-up values; nothing is read before it is ready
   if(BarsCalculated(g_htfAtrHandle) < bars) return false;
   if(g_htfStart == 0)
   {
      //--- enough higher-timeframe history to cover the chart window, plus the line's own warm-up
      datetime from = time[calcStart] - (datetime)((InpLookback + 60) * PeriodSeconds(InpHTF));
      g_htfStart = from;
   }
   MqlRates rr[];
   ArraySetAsSeries(rr, false);
   int n = CopyRates(_Symbol, InpHTF, g_htfStart, newestClosed, rr);
   if(n < InpLookback + 2 || rr[n - 1].time != newestClosed) return false;
   double ab[];
   ArraySetAsSeries(ab, false);
   if(CopyBuffer(g_htfAtrHandle, 0, g_htfStart, newestClosed, ab) != n) return false;

   ArrayResize(g_htfT, n, 1000);
   ArrayResize(g_htfE, n, 1000);
   ArrayResize(g_htfD, n, 1000);
   double pL = 0, pS = 0, pC = 0;
   int pD = 0;
   for(int j = 0; j < n; j++)
   {
      int from = MathMax(0, j - InpLookback + 1);
      double hh = rr[j].high, ll = rr[j].low;
      for(int k = from; k < j; k++)
      {
         if(rr[k].high > hh) hh = rr[k].high;
         if(rr[k].low  < ll) ll = rr[k].low;
      }
      double longRaw  = hh - ab[j] * InpMultiplier;
      double shortRaw = ll + ab[j] * InpMultiplier;
      if(j == 0) { pL = longRaw; pS = shortRaw; pC = rr[j].close; pD = 0; }
      double l = (pC > pL) ? MathMax(longRaw, pL) : longRaw;
      double sv = (pC < pS) ? MathMin(shortRaw, pS) : shortRaw;
      int d = pD;
      if(d == 0)                       d = (rr[j].close > l) ? 1 : -1;
      else if(d == 1 && rr[j].close < l) d = -1;
      else if(d == -1 && rr[j].close > sv) d = 1;
      g_htfT[j] = rr[j].time;
      g_htfE[j] = HtfBarEnd(rr[j].time);
      g_htfD[j] = d;
      pL = l; pS = sv; pC = rr[j].close; pD = d;
   }
   g_htfN = n;
   g_htfLastClosed = newestClosed;
   g_htfReady = true;
   return true;
}

//--- Direction of the last higher-timeframe bar that had closed when the chart bar opened at t closed
int HtfDirAt(datetime t)
{
   if(!g_htfReady || g_htfN == 0) return 0;
   datetime closeT = t + (datetime)PeriodSeconds(_Period);
   int lo = 0, hi = g_htfN - 1, best = -1;
   while(lo <= hi)
   {
      int mid = (lo + hi) / 2;
      if(g_htfE[mid] <= closeT) { best = mid; lo = mid + 1; }
      else hi = mid - 1;
   }
   return (best >= 0) ? g_htfD[best] : 0;
}

//--- true when the series already holds every higher-timeframe bar that had closed when the chart bar at t closed
bool HtfCovers(datetime t)
{
   if(!g_htfReady) return false;
   datetime o = HtfOpenOf(t);
   return (HtfBarEnd(o) > t + (datetime)PeriodSeconds(_Period) || g_htfLastClosed >= o);
}

//--- Sends the held confirmed arrow alert once the higher timeframe is known for its bar (or waited long enough)
void ArrowAlertTry(const datetime &time[], int rates_total)
{
   if(!g_alertHeld) return;
   bool waitedEnough = (GetTickCount64() - g_alertHeldMs > 10000 || time[rates_total - 2] > g_alertBarT);
   if(g_htfActive && !HtfCovers(g_alertBarT) && !waitedEnough) return;
   g_alertHeld = false;

   int htfNow = g_htfActive ? HtfDirAt(g_alertBarT) : 0;
   if(InpArrowAlertHTF && g_htfActive && htfNow != g_alertDir) return;
   string htfTxt = (htfNow == 0) ? "" :
                   StringFormat(", %s %s", PeriodToString(InpHTF), (htfNow == g_alertDir) ? "agrees" : "against");
   string arrowMsg = StringFormat("[%s %s] CE CONFIRMED ARROW: %s (R=%+.2f%s)",
                                  _Symbol, PeriodToString(_Period),
                                  (g_alertDir == 1) ? "BULL" : "BEAR", g_alertR, htfTxt);
   if(InpAlertOnArrow) Alert(arrowMsg);
   if(InpPushOnArrow)  SendNotification(arrowMsg);
   if(InpMailOnArrow)  SendMail(StringFormat("CE CONFIRMED ARROW: %s", _Symbol), arrowMsg);
}

int RegimeColorIndex(double r)
{
   double a = MathAbs(r);
   if(a >= InpRStrongLevel)   return (r > 0) ? 0 : 5;
   if(a >= InpRModerateLevel) return (r > 0) ? 1 : 4;
   if(a >= CE_WEAK_R_FLOOR)   return 2;
   return 3;
}

//+------------------------------------------------------------------+
double ComputePearsonR(int bar, const double &close[])
{
   int from = bar - InpRPeriod + 1;
   if(from < 0) return 0;

   double n = InpRPeriod;
   double mT = (n-1)/2.0;
   double mP = 0;
   for(int k=0; k<InpRPeriod; k++) mP += close[from+k];
   mP /= n;

   double covPT=0, varP=0, varT=0;
   for(int k=0; k<InpRPeriod; k++)
   {
      double dp = close[from+k] - mP;
      double dt = k - mT;
      covPT += dp*dt;
      varP  += dp*dp;
      varT  += dt*dt;
   }
   double d = MathSqrt(varP*varT);
   if(d<=0) return 0;
   double r = covPT/d;
   return MathMax(-1.0, MathMin(1.0, r));
}

//+------------------------------------------------------------------+
void RefreshRollingStats()
{
   if(flipCount == lastFlipCountForStats) return;
   lastFlipCountForStats = flipCount;

   cachedTotalFlips = 0; cachedFakeFlips = 0;
   double sumFR=0, sumRR=0;
   int fc=0, rc=0;

   int limit = MathMin(flipCount, 50);
   for(int i=flipCount-1; i>=flipCount-limit; i--)
   {
      cachedTotalFlips++;
      double ra = MathAbs(flipHistory[i].rAtFlip);
      if(flipHistory[i].wasFake) { cachedFakeFlips++; sumFR+=ra; fc++; }
      else { sumRR+=ra; rc++; }
   }
   cachedFakeAvgR = (fc>0) ? sumFR/fc : 0;
   cachedRealAvgR = (rc>0) ? sumRR/rc : 0;
}

//+------------------------------------------------------------------+
//| Theme & Visual Helper Functions                                  |
//+------------------------------------------------------------------+
void GetThemeColors(ENUM_PANEL_THEME theme,
                    color &bgClr, color &borderClr, color &headerBgClr,
                    color &stripBgClr, color &accentClr, color &lblClr, color &valClr)
{
   switch(theme)
   {
      case THEME_CYBERPUNK:
         bgClr       = C'14,12,26';
         borderClr   = C'0,229,255';
         headerBgClr = C'28,20,52';
         stripBgClr  = C'22,16,42';
         accentClr   = C'0,229,255';
         lblClr      = C'175,160,210';
         valClr      = C'245,240,255';
         break;
         
      case THEME_MIDNIGHT_BLUE:
         bgClr       = C'10,18,32';
         borderClr   = C'40,85,140';
         headerBgClr = C'18,36,64';
         stripBgClr  = C'14,26,48';
         accentClr   = C'0,170,255';
         lblClr      = C'140,170,205';
         valClr      = C'230,242,255';
         break;
         
      case THEME_DARK_OBSIDIAN:
      default:
         bgClr       = C'16,20,26';
         borderClr   = C'60,72,90';
         headerBgClr = C'26,32,44';
         stripBgClr  = C'20,25,35';
         accentClr   = C'240,180,40';
         lblClr      = C'165,178,198';
         valClr      = C'240,245,250';
         break;
   }
}

color  DirClr(int d) { return (d==1)?C'0,230,118':(d==-1)?C'255,52,101':clrGray; }

string RegimeLbl(double r)
{
   double a=MathAbs(r);
   if(a>=InpRStrongLevel)   return (r>0)?"Strong UP":"Strong DOWN";
   if(a>=InpRModerateLevel) return (r>0)?"Moderate UP":"Moderate DOWN";
   if(a>=CE_WEAK_R_FLOOR)   return "Weak";
   return "RANGING";
}

color RegimeClr(double r)
{
   double a=MathAbs(r);
   if(a>=InpRStrongLevel)   return (r>0)?C'0,230,118':C'255,52,101';
   if(a>=InpRModerateLevel) return (r>0)?C'100,220,150':C'255,120,140';
   if(a>=CE_WEAK_R_FLOOR)   return C'240,180,40';
   return C'150,165,180';
}

//+------------------------------------------------------------------+
//| Panel Anchor & Layout Helper Functions (Single Coordinate System) |
//+------------------------------------------------------------------+
void ComputePanelOrigin(int &ox, int &oy)
{
   string gvPosKey = StringFormat("SmartCE_pos_%s_%d", _Symbol, (int)_Period);
   int W = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int H = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int PANEL_W = CE_PANEL_W;
   int PANEL_H = CE_PANEL_H;

   if(InpPanelDraggable && GlobalVariableCheck(gvPosKey))
   {
      double posVal = GlobalVariableGet(gvPosKey);
      int savedX = (int)MathFloor(posVal / 10000.0);
      int savedY = (int)MathFloor(MathMod(posVal, 10000.0));

      ox = MathMax(0, MathMin(MathMax(0, W - PANEL_W), savedX));
      oy = MathMax(0, MathMin(MathMax(0, H - PANEL_H), savedY));
      return;
   }

   switch(InpPanelCorner)
   {
      case CE_CORNER_TOP_RIGHT:
         ox = W - PANEL_W - InpCornerX;
         oy = InpCornerY;
         break;
      case CE_CORNER_BOTTOM_LEFT:
         ox = InpCornerX;
         oy = H - PANEL_H - InpCornerY;
         break;
      case CE_CORNER_BOTTOM_RIGHT:
         ox = W - PANEL_W - InpCornerX;
         oy = H - PANEL_H - InpCornerY;
         break;
      case CE_CORNER_TOP_LEFT:
      default:
         ox = InpCornerX;
         oy = InpCornerY;
         break;
   }

   ox = MathMax(0, MathMin(MathMax(0, W - PANEL_W), ox));
   oy = MathMax(0, MathMin(MathMax(0, H - PANEL_H), oy));
}

void RegisterPanelObject(string name, int absX, int absY, int ox, int oy)
{
   for(int i = 0; i < panelObjCount; i++)
   {
      if(panelObjRefs[i].name == name)
      {
         panelObjRefs[i].dx = absX - ox;
         panelObjRefs[i].dy = absY - oy;
         return;
      }
   }
   if(panelObjCount >= ArraySize(panelObjRefs))
      ArrayResize(panelObjRefs, ArraySize(panelObjRefs) + 32);

   panelObjRefs[panelObjCount].name = name;
   panelObjRefs[panelObjCount].dx   = absX - ox;
   panelObjRefs[panelObjCount].dy   = absY - oy;
   panelObjCount++;
}

void UpdatePanelPosition(bool force = false)
{
   if(!panelCreated) return;
   int ox, oy;
   ComputePanelOrigin(ox, oy);
   if(!force && ox == g_lastOriginX && oy == g_lastOriginY) return;

   g_lastOriginX = ox;
   g_lastOriginY = oy;

   for(int i = 0; i < panelObjCount; i++)
   {
      ObjectSetInteger(0, panelObjRefs[i].name, OBJPROP_XDISTANCE, ox + panelObjRefs[i].dx);
      ObjectSetInteger(0, panelObjRefs[i].name, OBJPROP_YDISTANCE, oy + panelObjRefs[i].dy);
   }
}

//+------------------------------------------------------------------+
//| Panel Construction                                               |
//+------------------------------------------------------------------+
//--- Panel objects are created once per full recalculation, right after ObjectsDeleteAll on the
//--- panel prefix, so no existence check is read from the chart (MQLPASS s11.7).
void MakeRect(string name, int x, int y, int w, int h, color bgClr, color borderClr=clrNONE, ENUM_BORDER_TYPE borderType=BORDER_FLAT)
{
   ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,      CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,   x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,   y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,       w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,       h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,     bgClr);
   ObjectSetInteger(0,name,OBJPROP_COLOR,       borderClr);
   ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE, borderType);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,  false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,      true);
   ObjectSetInteger(0,name,OBJPROP_BACK,        false);

   RegisterPanelObject(name, x, y, g_lastOriginX, g_lastOriginY);
}

void MakeLbl(string name, int x, int y, int fontSize, color clr, string font="Segoe UI")
{
   ObjectCreate(0,name,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE, y);
   ObjectSetString (0,name,OBJPROP_FONT,      font);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,  fontSize);
   ObjectSetInteger(0,name,OBJPROP_COLOR,     clr);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,    true);
   ObjectSetInteger(0,name,OBJPROP_BACK,      false);

   RegisterPanelObject(name, x, y, g_lastOriginX, g_lastOriginY);
}

//--- Build a 10-segment Unicode block bar  (0.0–1.0 fill ratio)
string BuildBar(double ratio, int segments=10)
{
   int filled = (int)MathRound(MathMin(1.0, MathMax(0.0, ratio)) * segments);
   string bar = "[";
   for(int s=0; s<segments; s++) bar += (s < filled) ? "\x2588" : "\x2591";
   bar += "]";
   return bar;
}

//--- Pearson R strength bar  (|r| maps to fill)
string RStrengthBar(double r)
{
   return BuildBar(MathAbs(r));
}

//--- Risk thermometer bar with label
string RiskBar(double fakePct)
{
   double ratio = fakePct / 100.0;
   string bar = BuildBar(ratio);
   string lbl = (fakePct >= 40.0) ? " HIGH" : (fakePct >= 20.0) ? " MED" : " LOW";
   return bar + lbl;
}

//--- Direction icon + label
string DirLblEx(int d)
{
   if(d == 1)  return "\x25B2 BULLISH";
   if(d == -1) return "\x25BC BEARISH";
   return "---- NEUTRAL";
}

void CreatePanelObjects()
{
   if(panelCreated) return;
   panelObjCount = 0;

   int ox, oy;
   ComputePanelOrigin(ox, oy);
   g_lastOriginX = ox;
   g_lastOriginY = oy;

   int x = ox;
   int y = oy;
   g_cellCount = 0;

   color bgClr, borderClr, headerBgClr, stripBgClr, accentClr, lblClr, valClr;
   GetThemeColors(InpPanelTheme, bgClr, borderClr, headerBgClr, stripBgClr, accentClr, lblClr, valClr);
   
   // ── Shadow (drawn first so it sits behind everything) ──────────────
   int br = (int)bgClr & 0xFF, bg = ((int)bgClr >> 8) & 0xFF, bb = ((int)bgClr >> 16) & 0xFF;
   color shadowClr = (color)((MathMax(0, bb-14) << 16) | (MathMax(0, bg-14) << 8) | MathMax(0, br-14));
   MakeRect(panelPrefix+"Shadow", x+4, y+4, 280, 325, shadowClr, clrNONE);

   // ── Main Panel Container ───────────────────────────────────────────
   MakeRect(panelPrefix+"BG", x, y, 280, 325, bgClr, borderClr);
   
   // ── Header Banner ─────────────────────────────────────────────────
   MakeRect(panelPrefix+"Header_BG", x+2, y+2, 276, 34, headerBgClr, clrNONE);
   MakeLbl(panelPrefix+"Title", x+11, y+9, 9, accentClr, "Segoe UI Semibold");
   ObjectSetString(0, panelPrefix+"Title", OBJPROP_TEXT, "★ SMART CHANDELIER EXIT");
   MakeLbl(panelPrefix+"Status", x+220, y+11, 7, C'0,230,118', "Segoe UI Semibold");

   // ── SETUP SECTION ─────────────────────────────────────────────────
   MakeRect(panelPrefix+"H1_BG",     x+6,  y+40, 268, 20, stripBgClr, clrNONE);
   MakeRect(panelPrefix+"H1_Accent", x+6,  y+40,   3, 20, accentClr,  clrNONE);
   MakeLbl(panelPrefix+"H1", x+13, y+42, 8, accentClr, "Segoe UI Semibold");
   ObjectSetString(0, panelPrefix+"H1", OBJPROP_TEXT, "SETUP");

   // Row 1: Pearson R
   MakeLbl(panelPrefix+"P_R_L", x+14, y+64,  7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"P_R_L", OBJPROP_TEXT, "Pearson R");
   MakeLbl(panelPrefix+"P_R_V", x+160, y+62, 9, valClr, "Consolas");

   // Row 2: Strength bar
   MakeLbl(panelPrefix+"R_Bar", x+14, y+77, 7, valClr, "Consolas");

   // Row 3: Regime
   MakeLbl(panelPrefix+"Reg_L", x+14, y+92,  7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Reg_L", OBJPROP_TEXT, "Regime");
   MakeLbl(panelPrefix+"Reg_V", x+160, y+90, 9, valClr, "Consolas");

   // Row 4: ATR
   MakeLbl(panelPrefix+"ATR_L", x+14,  y+107, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"ATR_L", OBJPROP_TEXT, "ATR Base");
   MakeLbl(panelPrefix+"ATR_V", x+160, y+105, 9, valClr, "Consolas");

   // ── EXECUTION SECTION ─────────────────────────────────────────────
   MakeRect(panelPrefix+"H2_BG",     x+6,  y+122, 268, 20, stripBgClr, clrNONE);
   MakeRect(panelPrefix+"H2_Accent", x+6,  y+122,   3, 20, accentClr,  clrNONE);
   MakeLbl(panelPrefix+"H2", x+13, y+124, 8, accentClr, "Segoe UI Semibold");
   ObjectSetString(0, panelPrefix+"H2", OBJPROP_TEXT, "EXECUTION");

   // Row 5: Direction (large)
   MakeLbl(panelPrefix+"Dir_L", x+14, y+146, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Dir_L", OBJPROP_TEXT, "Direction");
   MakeLbl(panelPrefix+"Dir_V", x+155, y+144, 10, valClr, "Consolas");

   // Row 6: Stop Level
   MakeLbl(panelPrefix+"Stop_L", x+14, y+162, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Stop_L", OBJPROP_TEXT, "Stop Level");
   MakeLbl(panelPrefix+"Stop_V", x+160, y+160, 9, valClr, "Consolas");

   // Row 7: Distance
   MakeLbl(panelPrefix+"Dist_L", x+14, y+177, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Dist_L", OBJPROP_TEXT, "Distance");
   MakeLbl(panelPrefix+"Dist_V", x+160, y+175, 9, valClr, "Consolas");

   // Row 7b (1.5): Stop with the buffer behind the line
   MakeLbl(panelPrefix+"BufS_L", x+14, y+192, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"BufS_L", OBJPROP_TEXT, "Stop+Buffer");
   MakeLbl(panelPrefix+"BufS_V", x+160, y+190, 9, valClr, "Consolas");

   // Row 7c (1.5): Higher timeframe direction
   MakeLbl(panelPrefix+"HTF_L", x+14, y+207, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"HTF_L", OBJPROP_TEXT, PeriodToString(InpHTF) + " Trend");
   MakeLbl(panelPrefix+"HTF_V", x+160, y+205, 9, valClr, "Consolas");

   // ── INSIGHTS SECTION ──────────────────────────────────────────────
   MakeRect(panelPrefix+"H3_BG",     x+6,  y+224, 268, 20, stripBgClr, clrNONE);
   MakeRect(panelPrefix+"H3_Accent", x+6,  y+224,   3, 20, accentClr,  clrNONE);
   MakeLbl(panelPrefix+"H3", x+13, y+226, 8, accentClr, "Segoe UI Semibold");
   ObjectSetString(0, panelPrefix+"H3", OBJPROP_TEXT, "INSIGHTS");

   // Row 8: Fake Flips %
   MakeLbl(panelPrefix+"Fake_L", x+14, y+248, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Fake_L", OBJPROP_TEXT, "Fake Flips");
   MakeLbl(panelPrefix+"Fake_V", x+160, y+246, 9, valClr, "Consolas");

   // Row 9: Risk thermometer bar
   MakeLbl(panelPrefix+"Risk_Bar", x+14, y+261, 7, valClr, "Consolas");

   // Row 10: Bars since flip
   MakeLbl(panelPrefix+"Last_L", x+14, y+278, 7, lblClr, "Consolas");
   ObjectSetString(0, panelPrefix+"Last_L", OBJPROP_TEXT, "Bars Since");
   MakeLbl(panelPrefix+"Last_V", x+160, y+276, 9, valClr, "Consolas");

   // ── Footer ────────────────────────────────────────────────────────
   MakeLbl(panelPrefix+"Footer", x+14, y+300, 7, C'90,105,120', "Segoe UI");
   ObjectSetString(0, panelPrefix+"Footer", OBJPROP_TEXT, "v1.5 \x2022 algoteknik");

   panelCreated = true;
}

//--- MQLPASS s11.7: compare with what was last SENT, kept in memory - never read back from the chart
//--- (ObjectGet* waits for the chart thread; 1.4 made 22 such calls on every panel pass).
void SetLblTxt(string name, string txt, color clr=clrNONE)
{
   string objName = panelPrefix + name;
   int i = 0;
   for(; i < g_cellCount; i++)
      if(g_cellName[i] == objName) break;
   if(i == g_cellCount)
   {
      if(g_cellCount >= ArraySize(g_cellName))
      {
         ArrayResize(g_cellName, g_cellCount + 16, 1000);
         ArrayResize(g_cellText, g_cellCount + 16, 1000);
         ArrayResize(g_cellClr,  g_cellCount + 16, 1000);
      }
      g_cellName[i] = objName;
      g_cellText[i] = "\x0001";   // nothing sent yet
      g_cellClr[i]  = clrNONE;
      g_cellCount++;
   }
   if(g_cellText[i] != txt)
   {
      ObjectSetString(0, objName, OBJPROP_TEXT, txt);
      g_cellText[i] = txt;
   }
   if(clr != clrNONE && g_cellClr[i] != clr)
   {
      ObjectSetInteger(0, objName, OBJPROP_COLOR, clr);
      g_cellClr[i] = clr;
   }
}

void UpdatePanel(int idx, const double &close[], const double &atr[])
{
   if(!InpShowPanel) return;
   
   ulong now = GetTickCount64();
   if(panelCreated && now - lastPanelUpdateMs < 150) return;   // a panel deleted by a full recalculation is rebuilt at once
   lastPanelUpdateMs = now;

   CreatePanelObjects();

   color bgClr, borderClr, headerBgClr, stripBgClr, accentClr, lblClr, valClr;
   GetThemeColors(InpPanelTheme, bgClr, borderClr, headerBgClr, stripBgClr, accentClr, lblClr, valClr);

   int    curDir = (int)DirectionBuffer[idx];
   double rNow   = RBuffer[idx];

   double activeSL = (curDir==1)?LongRawBuffer[idx]:ShortRawBuffer[idx];
   
   double livePrice = close[idx];
   if(curDir == -1) livePrice += SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) * _Point;

   double slDist   = MathAbs(livePrice - activeSL);
   double slU      = (distSize>0) ? slDist/distSize : 0;
   double slR      = (atr[idx]>0) ? slDist/atr[idx] : 0;

   RefreshRollingStats();

   // ── Pulse toggle (● ↔ ○) ──────────────────────────────────────────
   g_livePulse = !g_livePulse;
   string pulseStr = g_livePulse ? "\x25CF LIVE" : "\x25CB LIVE";
   SetLblTxt("Status", pulseStr, C'0,230,118');

   // ── SETUP ─────────────────────────────────────────────────────────
   SetLblTxt("P_R_V", DoubleToString(rNow, 2), RegimeClr(rNow));
   SetLblTxt("R_Bar", RStrengthBar(rNow),       RegimeClr(rNow));
   SetLblTxt("Reg_V", RegimeLbl(rNow),          RegimeClr(rNow));
   SetLblTxt("ATR_V", StringFormat("%d / %.1fx", InpATRPeriod, InpMultiplier), valClr);

   // ── EXECUTION ─────────────────────────────────────────────────────
   SetLblTxt("Dir_V", DirLblEx(curDir), DirClr(curDir));
   SetLblTxt("Stop_V", DoubleToString(activeSL, _Digits), valClr);
   
   if(distLabel == "")
      SetLblTxt("Dist_V", StringFormat("%.1f (%.1fR)", slU, slR), valClr);
   else
      SetLblTxt("Dist_V", StringFormat("%.1f %s (%.1fR)", slU, distLabel, slR), valClr);

   // ── INSIGHTS ──────────────────────────────────────────────────────
   double fakePct = (cachedTotalFlips>0) ? (cachedFakeFlips*100.0/cachedTotalFlips) : 0;
   color  fakeClr = (fakePct>=40.0) ? C'255,52,101' : (fakePct>=20.0) ? C'240,180,40' : C'0,230,118';
   SetLblTxt("Fake_V",   StringFormat("%.1f%%", fakePct), fakeClr);
   SetLblTxt("Risk_Bar", RiskBar(fakePct),                 fakeClr);

   int barsSince = (curTrendStartBar>0) ? (idx - curTrendStartBar) : 0;
   SetLblTxt("Last_V", StringFormat("%d bars", barsSince), valClr);

   // ── 1.5: stop with the buffer, higher timeframe ───────────────────
   double bufStop = BufStopBuffer[idx];
   SetLblTxt("BufS_V", (bufStop > 0 && bufStop < DBL_MAX) ?
             StringFormat("%s (%s ATR)", DoubleToString(bufStop, _Digits), g_bufTxt) : "-", valClr);
   if(!g_htfActive)
      SetLblTxt("HTF_V", "off", lblClr);
   else if(!g_htfReady)
      SetLblTxt("HTF_V", "loading", lblClr);
   else
   {
      int hd = (int)HTFDirBuffer[idx];
      string word = (hd == 1) ? "\x25B2 BULL" : (hd == -1) ? "\x25BC BEAR" : "----";
      string rel  = (hd != 0 && hd == curDir) ? " agrees" : (hd != 0) ? " against" : "";
      SetLblTxt("HTF_V", word + rel, DirClr(hd));
   }
}

//+------------------------------------------------------------------+
//| OnCalculate                                                      |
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
   int warmup = MathMax(MathMax(InpATRPeriod,InpLookback),InpRPeriod);
   if(rates_total < warmup+2) return 0;

   int calculated = BarsCalculated(atrHandle);
   if(calculated < rates_total) return 0;

   int to_copy = (prev_calculated == 0) ? rates_total : (rates_total - prev_calculated + 1);
   double temp_atr[];
   int copied = CopyBuffer(atrHandle, 0, 0, to_copy, temp_atr);
   if(copied <= 0 || copied < to_copy) return 0;
   
   int atr_offset = rates_total - to_copy;
   for(int i = 0; i < to_copy; i++)
   {
      ATRBuffer[atr_offset + i] = temp_atr[i];
   }

   bool fullRecalc = (prev_calculated==0);
   int  start;

   int calcStart = warmup;
   if(InpMaxBars > 0 && rates_total > InpMaxBars)
      calcStart = MathMax(warmup, rates_total - InpMaxBars - warmup);

   if(fullRecalc)
   {
       for(int i=0;i<calcStart;i++)
      {
         LongGlow1[i]=LongGlow2[i]=LongSLBuffer[i]=DBL_MAX;
         ShortGlow1[i]=ShortGlow2[i]=ShortSLBuffer[i]=DBL_MAX;
         FillBandA[i]=FillBandB[i]=DBL_MAX;
         LongBufStop[i]=ShortBufStop[i]=BufStopBuffer[i]=DBL_MAX;
         SignalBuffer[i]=HTFDirBuffer[i]=0;
         DirectionBuffer[i]=LongRawBuffer[i]=ShortRawBuffer[i]=RBuffer[i]=0;
         LongColorIdx[i]=ShortColorIdx[i]=0;
      }
      start = calcStart;
      flipCount=0; pendingCount=0; nextPendingToProcess=0;
      drawnArrowHead=0; drawnArrowCount=0; lastDrawnArrowDir=0;
      curTrendStartBar=-1; curDirection=0;
      lastFlipCountForStats=-1;
      panelCreated=false;
      if(g_isDragging) ChartSetInteger(0, CHART_MOUSE_SCROLL, true);   // a drag cut short must not leave scrolling off
      panelObjCount=0; g_lastOriginX=-1; g_lastOriginY=-1; g_isDragging=false; g_prevLeftPressed=false;
      g_alertHeld=false;
      lastDirection=0; lastFlipTime=0;
      ObjectsDeleteAll(0, panelPrefix);
      ObjectsDeleteAll(0, arrowPrefix);
   }
   else { start = prev_calculated-1; }

   if(start < calcStart) start = calcStart;

   //--- Higher timeframe: when its series changes (ready for the first time, or a higher-timeframe
   //--- bar closed), the whole window is mapped again; otherwise only the bars in this pass are.
   if(fullRecalc) { g_htfReady = false; g_htfStart = 0; g_htfLastClosed = 0; g_htfN = 0; }
   if(HtfRefresh(rates_total, calcStart, time))
      for(int b = calcStart; b < start; b++) HTFDirBuffer[b] = HtfDirAt(time[b]);

   for(int i=start; i<rates_total; i++)
   {
      int from = MathMax(0, i-InpLookback+1);
      int count = i - from + 1;
      int highest_idx = ArrayMaximum(high, from, count);
      int lowest_idx  = ArrayMinimum(low, from, count);
      double hh = (highest_idx >= 0) ? high[highest_idx] : high[i];
      double ll = (lowest_idx >= 0) ? low[lowest_idx] : low[i];

      double longRaw  = hh - ATRBuffer[i]*InpMultiplier;
      double shortRaw = ll + ATRBuffer[i]*InpMultiplier;

      double pL=(i>0)?LongRawBuffer[i-1]:longRaw;
      double pS=(i>0)?ShortRawBuffer[i-1]:shortRaw;
      int    pD=(i>0)?(int)DirectionBuffer[i-1]:0;
      double pC=(i>0)?close[i-1]:close[i];

      double longSL  = (pC>pL) ? MathMax(longRaw,pL)  : longRaw;
      double shortSL = (pC<pS) ? MathMin(shortRaw,pS) : shortRaw;

      int dir=pD;
      if(dir==0)                        dir=(close[i]>longSL)?1:-1;
      else if(dir==1&&close[i]<longSL)  dir=-1;
      else if(dir==-1&&close[i]>shortSL)dir=1;

      DirectionBuffer[i]=dir;
      LongRawBuffer[i]=longSL; ShortRawBuffer[i]=shortSL;
      RBuffer[i] = ComputePearsonR(i, close);

      // 1.5: the stop a trader would actually place - InpStopBufferATR behind the line. Like the line it
      // only moves toward price while the direction holds (a rising ATR must not push it back); it
      // starts fresh on the flip bar and reads only bar i-1, so closed bars never change.
      double bufL = longSL  - ATRBuffer[i] * InpStopBufferATR;
      double bufS = shortSL + ATRBuffer[i] * InpStopBufferATR;
      if(i > 0 && dir == pD && BufStopBuffer[i-1] < DBL_MAX)
      {
         if(dir == 1)  bufL = MathMax(bufL, BufStopBuffer[i-1]);
         if(dir == -1) bufS = MathMin(bufS, BufStopBuffer[i-1]);
      }
      BufStopBuffer[i] = (dir == 1) ? bufL : bufS;
      LongBufStop[i]  = (dir == 1)  ? bufL : DBL_MAX;
      ShortBufStop[i] = (dir == -1) ? bufS : DBL_MAX;
      SignalBuffer[i] = 0;
      HTFDirBuffer[i] = HtfDirAt(time[i]);

      bool glowOn = (dir == pD);
      if(dir == 1)
      {
         LongGlow1[i]  = glowOn ? longSL : DBL_MAX;
         LongGlow2[i]  = glowOn ? longSL : DBL_MAX;
         LongSLBuffer[i] = longSL;
         ShortGlow1[i]  = DBL_MAX; ShortGlow2[i]  = DBL_MAX;
         ShortSLBuffer[i] = DBL_MAX;
      }
      else
      {
         LongGlow1[i]  = DBL_MAX; LongGlow2[i]  = DBL_MAX;
         LongSLBuffer[i] = DBL_MAX;
         ShortGlow1[i]  = glowOn ? shortSL : DBL_MAX;
         ShortGlow2[i]  = glowOn ? shortSL : DBL_MAX;
         ShortSLBuffer[i] = shortSL;
      }

      int cIdx = RegimeColorIndex(RBuffer[i]);
      LongColorIdx[i]  = (double)cIdx;
      ShortColorIdx[i] = (double)cIdx;

      double atrVal = (ATRBuffer[i] > 0) ? ATRBuffer[i] : 0;
      if(!glowOn)
      {
         FillBandA[i] = DBL_MAX;
         FillBandB[i] = DBL_MAX;
      }
      else if(dir == 1)
      {
         FillBandA[i] = longSL;
         FillBandB[i] = longSL - atrVal * 0.4;
      }
      else
      {
         FillBandA[i] = shortSL;
         FillBandB[i] = shortSL + atrVal * 0.4;
      }

      if(i == rates_total - 1)
      {
         color cCore  = RegimeClr(RBuffer[i]);
         color cMid   = DimColor(cCore, 0.55);
         color cOuter = DimColor(cCore, 0.20);
         if(dir == 1)
         {
            PlotIndexSetInteger(0, PLOT_LINE_COLOR, (int)cOuter);
            PlotIndexSetInteger(1, PLOT_LINE_COLOR, (int)cMid);
            PlotIndexSetInteger(2, PLOT_LINE_STYLE, STYLE_SOLID);
            PlotIndexSetInteger(5, PLOT_LINE_STYLE, STYLE_DOT);
         }
         else
         {
            PlotIndexSetInteger(3, PLOT_LINE_COLOR, (int)DimColor(cCore, 0.20));
            PlotIndexSetInteger(4, PLOT_LINE_COLOR, (int)DimColor(cCore, 0.55));
            PlotIndexSetInteger(2, PLOT_LINE_STYLE, STYLE_DOT);
            PlotIndexSetInteger(5, PLOT_LINE_STYLE, STYLE_SOLID);
         }
      }

      if(i < rates_total - 1)
      {
         UpdateTrendStats(i, dir, pD, high[i], low[i], close[i], time[i],
                          rates_total, fullRecalc, RBuffer[i]);

         //--- confirmation runs whether or not arrows are shown: buffer 14 depends on it
         if(i>0 && dir!=pD && pD!=0)
         {
            if(pendingCount >= ArraySize(pendingArrows))
               ArrayResize(pendingArrows, ArraySize(pendingArrows) + 100, 1000); 
            pendingArrows[pendingCount].flipTime  = time[i];
            pendingArrows[pendingCount].flipPrice = (dir==1)?low[i]:high[i];
            pendingArrows[pendingCount].direction = dir;
            pendingArrows[pendingCount].flipBar   = i;
            pendingArrows[pendingCount].drawn     = false;
            pendingCount++;
         }

         {
            while(nextPendingToProcess < pendingCount)
            {
               int fBar = pendingArrows[nextPendingToProcess].flipBar;
               if(i - fBar < InpFakeFlipBars) break;
               
               if(!pendingArrows[nextPendingToProcess].drawn)
               {
                  bool survived = true;
                  int reqDir = pendingArrows[nextPendingToProcess].direction;
                  for(int k = fBar; k <= i; k++)
                  {
                     if((int)DirectionBuffer[k] != reqDir)
                     {
                        survived = false;
                        break;
                     }
                  }
                  if(survived)
                  {
                     //--- 1.5: the arrow stands on bar i, where the flip is confirmed - the first
                     //--- bar a trader could act on. A dot marks the flip bar where the trend began.
                     //--- (Measured on GOLD, EURUSD and US100 H1: price had already moved a median
                     //--- 0.24-0.49 ATR between the two, so an arrow on the flip bar showed entries
                     //--- nobody could have taken.)
                     SignalBuffer[i] = reqDir;
                     if(InpShowFlips)
                     {
                        DrawFlipArrow(pendingArrows[nextPendingToProcess].flipTime,
                                      pendingArrows[nextPendingToProcess].flipPrice,
                                      time[i], (reqDir == 1) ? low[i] : high[i],
                                      pendingArrows[nextPendingToProcess].direction,
                                      RBuffer[pendingArrows[nextPendingToProcess].flipBar]);
                     }
                     lastDrawnArrowDir = reqDir;

                     // ── CONFIRMED ARROW ALERT DISPATCH (LIVE EDGE ONLY) ──────
                     // Protection Guard: MUST NOT fire on initial load / full recalculation (prev_calculated == 0).
                     // Fires strictly when confirmation occurs on the live edge of the chart (prev_calculated > 0 && i >= rates_total - 2).
                     bool isLiveEdge = (!fullRecalc && prev_calculated > 0 && i >= rates_total - 2);
                     if(isLiveEdge && (InpAlertOnArrow || InpPushOnArrow || InpMailOnArrow))
                     {
                        g_alertHeld   = true;
                        g_alertDir    = reqDir;
                        g_alertR      = RBuffer[pendingArrows[nextPendingToProcess].flipBar];
                        g_alertBarT   = time[i];
                        g_alertHeldMs = GetTickCount64();
                     }
                  }
                  pendingArrows[nextPendingToProcess].drawn = true;
               }
               nextPendingToProcess++;
            }
         }
      }
      else
      {
         if(curTrendStartBar >= 0 && curTrendStartPrice > 0)
         {
            if(curDirection == 1)
            {
               curTrendMFE=MathMax(curTrendMFE, high[i]-curTrendStartPrice);
               curTrendMAE=MathMax(curTrendMAE, curTrendStartPrice-low[i]);
            }
            else if(curDirection == -1)
            {
               curTrendMFE=MathMax(curTrendMFE, curTrendStartPrice-low[i]);
               curTrendMAE=MathMax(curTrendMAE, high[i]-curTrendStartPrice);
            }
         }
      }
   }

   ArrowAlertTry(time, rates_total);

   if((InpAlertOnFlip || InpPushOnFlip || InpMailOnFlip) && rates_total>=2)
   {
      int cd=(int)DirectionBuffer[rates_total-2];
      if(lastDirection!=0 && cd!=lastDirection && time[rates_total-2]!=lastFlipTime)
      {
         string msg=StringFormat("[%s %s] CE FLIP: %s (R=%+.2f)",
                                 _Symbol,PeriodToString(_Period),
                                 (cd==1)?"BULL":"BEAR",RBuffer[rates_total-2]);
         if(InpAlertOnFlip) Alert(msg);
         if(InpPushOnFlip)  SendNotification(msg);
         if(InpMailOnFlip)  SendMail(StringFormat("CE FLIP: %s", _Symbol), msg);
         lastFlipTime=time[rates_total-2];
      }
      lastDirection=(int)DirectionBuffer[rates_total-2];
   }

   if(InpShowPanel)
      UpdatePanel(rates_total-1, close, ATRBuffer);

   return rates_total;
}

//+------------------------------------------------------------------+
//| Chart Event Handler                                              |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      if(panelCreated) UpdatePanelPosition(false);
   }
   else if(id == CHARTEVENT_MOUSE_MOVE)
   {
      int mouseX = (int)lparam;
      int mouseY = (int)dparam;
      uint mouseState = (uint)StringToInteger(sparam);
      bool leftPressed = ((mouseState & 1) != 0);

      if(!InpPanelDraggable || !InpShowPanel || !panelCreated)
      {
         g_prevLeftPressed = leftPressed;
         return;
      }

      int PANEL_W = CE_PANEL_W;
      int PANEL_H = CE_PANEL_H;

      bool justPressed = (leftPressed && !g_prevLeftPressed);

      // State 1: Pressing LMB down on panel body (rising edge) -> Start dragging
      if(justPressed && !g_isDragging)
      {
         int ox = g_lastOriginX;
         int oy = g_lastOriginY;

         if(mouseX >= ox && mouseX <= ox + PANEL_W &&
            mouseY >= oy && mouseY <= oy + PANEL_H)
         {
            g_isDragging = true;
            g_dragStartMouseX = mouseX;
            g_dragStartMouseY = mouseY;
            g_dragStartOx     = ox;
            g_dragStartOy     = oy;
            ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
         }
      }
      // State 2: Mouse moved while holding LMB -> Dragging panel
      else if(leftPressed && g_isDragging)
      {
         int W = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
         int H = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);

         int dx = mouseX - g_dragStartMouseX;
         int dy = mouseY - g_dragStartMouseY;

         int newOx = g_dragStartOx + dx;
         int newOy = g_dragStartOy + dy;

         int clampedX = MathMax(0, MathMin(MathMax(0, W - PANEL_W), newOx));
         int clampedY = MathMax(0, MathMin(MathMax(0, H - PANEL_H), newOy));

         g_lastOriginX = clampedX;
         g_lastOriginY = clampedY;

         for(int i = 0; i < panelObjCount; i++)
         {
            ObjectSetInteger(0, panelObjRefs[i].name, OBJPROP_XDISTANCE, clampedX + panelObjRefs[i].dx);
            ObjectSetInteger(0, panelObjRefs[i].name, OBJPROP_YDISTANCE, clampedY + panelObjRefs[i].dy);
         }
         ChartRedraw();
      }
      // State 3: Released LMB -> Stop dragging & persist position
      else if(!leftPressed && g_isDragging)
      {
         g_isDragging = false;
         ChartSetInteger(0, CHART_MOUSE_SCROLL, true);

         string gvPosKey   = StringFormat("SmartCE_pos_%s_%d", _Symbol, (int)_Period);
         double encodedPos = (double)g_lastOriginX * 10000.0 + (double)g_lastOriginY;
         GvWrite(gvPosKey, encodedPos);
      }

      g_prevLeftPressed = leftPressed;
   }
}

//+------------------------------------------------------------------+
void UpdateTrendStats(int i, int dir, int prevDir,
                      double h, double l, double c, datetime t,
                      int rates_total, bool fullRecalc, double rVal)
{
   if(curDirection==0 && dir!=0)
   {
      curDirection=dir; curTrendStartBar=i;
      curTrendStartPrice=c; curTrendMFE=0; curTrendMAE=0;
      return;
   }
   if(prevDir!=0 && dir!=prevDir)
   {
      if(flipCount >= ArraySize(flipHistory))
         ArrayResize(flipHistory, ArraySize(flipHistory) + 200, 1000);
      {
         flipHistory[flipCount].time      = t;
         flipHistory[flipCount].direction = dir;
         flipHistory[flipCount].price     = c;
         flipHistory[flipCount].barsHeld  = i - curTrendStartBar;
         flipHistory[flipCount].mfe       = curTrendMFE;
         flipHistory[flipCount].mae       = curTrendMAE;
         flipHistory[flipCount].wasFake   = (flipHistory[flipCount].barsHeld <= InpFakeFlipBars);
         flipHistory[flipCount].rAtFlip   = rVal;
         flipCount++;
      }
      curDirection=dir; curTrendStartBar=i;
      curTrendStartPrice=c; curTrendMFE=0; curTrendMAE=0;
   }
   else
   {
      if(curDirection==1)
      {
         curTrendMFE=MathMax(curTrendMFE, h-curTrendStartPrice);
         curTrendMAE=MathMax(curTrendMAE, curTrendStartPrice-l);
      }
      else if(curDirection==-1)
      {
         curTrendMFE=MathMax(curTrendMFE, curTrendStartPrice-l);
         curTrendMAE=MathMax(curTrendMAE, h-curTrendStartPrice);
      }
   }
}

//+------------------------------------------------------------------+
void DrawFlipArrow(datetime flipT, double flipPrice, datetime confT, double confPrice, int direction, double rAtFlip)
{
   //--- keyed by the confirmation time; each confirmation reaches here once per calculation pass, and a
   //--- full recalculation deletes every arrow first, so no existence check is read from the chart (s11.7)
   string key     = IntegerToString((long)confT);
   string name    = arrowPrefix + key;
   string lblName = arrowPrefix + "L_" + key;
   string dotName = arrowPrefix + "D_" + key;

   if(InpMaxArrows > 0 && drawnArrowCount >= InpMaxArrows)
   {
      string oldKey = drawnArrowNames[drawnArrowHead];
      ObjectDelete(0, arrowPrefix + oldKey);
      ObjectDelete(0, arrowPrefix + "L_" + oldKey);
      ObjectDelete(0, arrowPrefix + "D_" + oldKey);
      drawnArrowHead = (drawnArrowHead + 1) % InpMaxArrows;
      drawnArrowCount--;
   }

   double rAbs    = MathAbs(rAtFlip);
   int    arrowWid = (rAbs >= InpRStrongLevel) ? 3 : (rAbs >= InpRModerateLevel) ? 2 : 1;
   color  arrowClr = (direction == 1) ? C'0,230,118' : C'255,52,101';

   if(ObjectCreate(0, name, OBJ_ARROW, 0, confT, confPrice))
   {
      ObjectSetInteger(0,name,OBJPROP_ARROWCODE,(direction==1)?233:234);
      ObjectSetInteger(0,name,OBJPROP_COLOR,     arrowClr);
      ObjectSetInteger(0,name,OBJPROP_WIDTH,      arrowWid);
      ObjectSetInteger(0,name,OBJPROP_ANCHOR,(direction==1)?ANCHOR_TOP:ANCHOR_BOTTOM);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,     true);

      if(InpMaxArrows > 0)
      {
         int writeIndex = (drawnArrowHead + drawnArrowCount) % InpMaxArrows;
         drawnArrowNames[writeIndex] = key;
         drawnArrowCount++;
      }
   }

   string rTxt = StringFormat("R%.2f", rAtFlip);
   if(ObjectCreate(0, lblName, OBJ_TEXT, 0, confT, confPrice))
   {
      ObjectSetString (0,lblName,OBJPROP_TEXT,      rTxt);
      ObjectSetString (0,lblName,OBJPROP_FONT,      "Consolas");
      ObjectSetInteger(0,lblName,OBJPROP_FONTSIZE,  7);
      ObjectSetInteger(0,lblName,OBJPROP_COLOR,     DimColor(arrowClr, 0.75));
      ObjectSetInteger(0,lblName,OBJPROP_ANCHOR,(direction==1)?ANCHOR_LEFT_LOWER:ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0,lblName,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,lblName,OBJPROP_HIDDEN,    true);
      ObjectSetInteger(0,lblName,OBJPROP_BACK,      false);
   }

   //--- the flip bar, where the new direction began: a small dimmed dot
   if(InpShowFlipDot && ObjectCreate(0, dotName, OBJ_ARROW, 0, flipT, flipPrice))
   {
      ObjectSetInteger(0,dotName,OBJPROP_ARROWCODE, 159);
      ObjectSetInteger(0,dotName,OBJPROP_COLOR,     DimColor(arrowClr, 0.6));
      ObjectSetInteger(0,dotName,OBJPROP_WIDTH,     1);
      ObjectSetInteger(0,dotName,OBJPROP_ANCHOR,(direction==1)?ANCHOR_TOP:ANCHOR_BOTTOM);
      ObjectSetInteger(0,dotName,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,dotName,OBJPROP_HIDDEN,    true);
   }
}

//+------------------------------------------------------------------+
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
//+------------------------------------------------------------------+
