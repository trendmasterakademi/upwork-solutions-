//+------------------------------------------------------------------+
//|                                                 NRTR Channel.mq5 |
//|                                                       algoteknik |
//|                         https://www.mql5.com/en/users/bugraky123 |
//+------------------------------------------------------------------+
//| NRTR Channel (Nick Rypock Trailing Reverse Channel)              |
//|                                                                  |
//| Built on Konstantin Kopyrkin's (2001) dynamic price channel      |
//| breakthrough principle and extended with five selectable channel |
//| engines (default: Consensus Hybrid combining Rosh v2 Lookback    |
//| execution with a parallel Rypock Step confirmation gate),        |
//| non-repainting closed-bar state logic, background-blended        |
//| channel cloud with full price redraw, higher-timeframe           |
//| confluence, Pearson R trend-quality regime scoring, scale-free   |
//| quiet-market cost ranking, and a self-healing Bloomberg-style    |
//| on-chart dashboard.                                              |
//|                                                                  |
//| Every value is published on a dedicated plot buffer for iCustom. |
//+------------------------------------------------------------------+
#define NRTR_VERSION "1.0"

#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     NRTR_VERSION
#property description "NRTR Channel (Nick Rypock Trailing Reverse) plots a dynamic support, resistance, ceiling and floor channel that steps with trend impulses and holds flat during pullbacks."
#property description "Includes 5 calculation modes (Consensus Hybrid default, Step-Ratchet ATR, Continuous ATR, Kopyrkin K%, Rolling Lookback), HTF alignment, Pearson R quality, quiet-market gate and iCustom buffers."
#property indicator_chart_window
#property indicator_buffers 49
#property indicator_plots   29

//--- Plot 1: Channel Cloud (single DRAW_FILLING so two fills never XOR-overlap, MQLPASS s4 Ek)
#property indicator_label1  "Channel Cloud"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  clrNONE, clrNONE

//--- Plots 2-7: Channel Boundaries & Split Midlines (drawn UNDER price redraw so candles stay 100% unobstructed)
#property indicator_label2  "Long Ceiling"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'72,190,212'
#property indicator_style2  STYLE_SOLID
#property indicator_width2  1

#property indicator_label3  "Long Support"
#property indicator_type3   DRAW_LINE
#property indicator_color3  C'38,185,154'
#property indicator_style3  STYLE_SOLID
#property indicator_width3  2

#property indicator_label4  "Short Resistance"
#property indicator_type4   DRAW_LINE
#property indicator_color4  C'228,92,102'
#property indicator_style4  STYLE_SOLID
#property indicator_width4  2

#property indicator_label5  "Short Floor"
#property indicator_type5   DRAW_LINE
#property indicator_color5  C'226,158,86'
#property indicator_style5  STYLE_SOLID
#property indicator_width5  1

#property indicator_label6  "Long Midline"
#property indicator_type6   DRAW_LINE
#property indicator_color6  C'38,185,154'
#property indicator_style6  STYLE_DOT
#property indicator_width6  1

#property indicator_label7  "Short Midline"
#property indicator_type7   DRAW_LINE
#property indicator_color7  C'228,92,102'
#property indicator_style7  STYLE_DOT
#property indicator_width7  1

//--- Plots 8-12: Price redrawn OVER both cloud and all channel lines in the chart's own mode & colours (MQLPASS s4 Ek.3)
#property indicator_label8  "Rising Candles"
#property indicator_type8   DRAW_CANDLES
#property indicator_color8  clrNONE, clrNONE, clrNONE

#property indicator_label9  "Falling Candles"
#property indicator_type9   DRAW_CANDLES
#property indicator_color9  clrNONE, clrNONE, clrNONE

#property indicator_label10 "Doji Candles"
#property indicator_type10  DRAW_CANDLES
#property indicator_color10 clrNONE, clrNONE, clrNONE

#property indicator_label11 "Chart Bars"
#property indicator_type11  DRAW_COLOR_BARS
#property indicator_color11 clrNONE, clrNONE, clrNONE

#property indicator_label12 "Chart Line"
#property indicator_type12  DRAW_LINE
#property indicator_color12 clrNONE

//--- Plots 13-16: Structural Event Markers (PLOT_SHOW_DATA=false on sparse arrow plots, MQLPASS s7.5)
#property indicator_label13 "Bullish Flip"
#property indicator_type13  DRAW_ARROW
#property indicator_color13 C'38,185,154'
#property indicator_width13 2

#property indicator_label14 "Bearish Flip"
#property indicator_type14  DRAW_ARROW
#property indicator_color14 C'228,92,102'
#property indicator_width14 2

#property indicator_label15 "Bullish Step"
#property indicator_type15  DRAW_ARROW
#property indicator_color15 C'72,190,212'
#property indicator_width15 1

#property indicator_label16 "Bearish Step"
#property indicator_type16  DRAW_ARROW
#property indicator_color16 C'226,158,86'
#property indicator_width16 1

//--- Plots 17-29: Published EA Buffers (every published buffer sits on a plot, MQLPASS s7.8)
#property indicator_label17 "NRTR Trend"
#property indicator_type17  DRAW_NONE
#property indicator_color17 clrNONE

#property indicator_label18 "NRTR Active Stop"
#property indicator_type18  DRAW_NONE
#property indicator_color18 clrNONE

#property indicator_label19 "NRTR Active Target"
#property indicator_type19  DRAW_NONE
#property indicator_color19 clrNONE

#property indicator_label20 "NRTR Signal"
#property indicator_type20  DRAW_NONE
#property indicator_color20 clrNONE

#property indicator_label21 "NRTR Step Count"
#property indicator_type21  DRAW_NONE
#property indicator_color21 clrNONE

#property indicator_label22 "NRTR Flat Bars"
#property indicator_type22  DRAW_NONE
#property indicator_color22 clrNONE

#property indicator_label23 "NRTR Width ATR"
#property indicator_type23  DRAW_NONE
#property indicator_color23 clrNONE

#property indicator_label24 "NRTR Pearson R"
#property indicator_type24  DRAW_NONE
#property indicator_color24 clrNONE

#property indicator_label25 "NRTR HTF Trend"
#property indicator_type25  DRAW_NONE
#property indicator_color25 clrNONE

#property indicator_label26 "NRTR Quiet Pays"
#property indicator_type26  DRAW_NONE
#property indicator_color26 clrNONE

#property indicator_label27 "NRTR Cost Ratio"
#property indicator_type27  DRAW_NONE
#property indicator_color27 clrNONE

#property indicator_label28 "NRTR Cost Rank"
#property indicator_type28  DRAW_NONE
#property indicator_color28 clrNONE

#property indicator_label29 "NRTR Consensus"
#property indicator_type29  DRAW_NONE
#property indicator_color29 clrNONE

//+------------------------------------------------------------------+
//| Constants & Enumerations                                         |
//+------------------------------------------------------------------+
#define NRTR_PREFIX       "NRTR_"
#define NRTR_MAX_PERIOD   500
#define NRTR_SPREAD_BARS  72
#define NRTR_QUIET_BARS   1000
#define NRTR_ROWS         7
#define NRTR_MAXLINES     3

//--- Bloomberg Terminal Dashboard Palette (MQLPASS s11.2 & s11.5)
#define NRTR_C_PLATE      C'15,15,15'
#define NRTR_C_EDGE       C'200,120,0'
#define NRTR_C_KEY        clrSilver
#define NRTR_C_VALUE      clrWhite
#define NRTR_C_FOOT       C'120,120,120'
#define NRTR_C_GOOD       C'0,210,150'
#define NRTR_C_WARN       C'235,115,55'
#define NRTR_C_BAD        C'245,80,80'
#define NRTR_F_HEAD       "Trebuchet MS"
#define NRTR_F_DATA       "Consolas"

enum ENUM_NRTR_MODE
  {
   NRTR_MODE_STEP_ATR         = 0, // Step-Ratchet ATR Channel (Rypock Step)
   NRTR_MODE_CONT_ATR         = 1, // Continuous Monotonic ATR Ratchet (NRTR WATR)
   NRTR_MODE_KOPYRKIN_PCT     = 2, // Classic Kopyrkin Percentage (TF-Scaled K%)
   NRTR_MODE_LOOKBACK_ATR     = 3, // Rolling Lookback Window ATR (Rosh v2)
   NRTR_MODE_CONSENSUS_HYBRID = 4  // Consensus Hybrid (Rosh v2 + Rypock Gate)
  };

enum ENUM_NRTR_SOURCE
  {
   NRTR_SRC_CLOSE   = 0, // Close Price Extremes
   NRTR_SRC_HIGHLOW = 1  // High / Low Wick Extremes (NRTR_extr)
  };

enum ENUM_NRTR_CLOUD_STYLE
  {
   NRTR_CLOUD_STOP_BAND    = 0, // Trailing Stop Cushion Band (30% Width)
   NRTR_CLOUD_MID_TO_STOP  = 1, // Equilibrium Midline to Stop (50% Width)
   NRTR_CLOUD_FULL_CHANNEL = 2, // Full Target-to-Stop Channel (100% Width)
   NRTR_CLOUD_OFF          = 3  // Cloud Off (Lines Only)
  };

enum ENUM_NRTR_UNIT
  {
   NRTR_UNIT_PRICE  = 0, // Price
   NRTR_UNIT_POINTS = 1, // Points
   NRTR_UNIT_ATR    = 2, // ATR Multiples
   NRTR_UNIT_ALL    = 3  // Price, Points and ATR
  };

enum ENUM_NRTR_ENTRY_RET
  {
   NRTR_ENTRY_MID_50  = 0, // 50.0% Midline (Default Balanced)
   NRTR_ENTRY_FIB_618 = 1, // 61.8% Golden Ratio (Deep Pullback / Max R:R)
   NRTR_ENTRY_FIB_382 = 2  // 38.2% Shallow Fibonacci (High Win Rate)
  };

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
input group "1. NRTR CHANNEL ENGINE"
input ENUM_NRTR_MODE   InpMode            = NRTR_MODE_CONSENSUS_HYBRID; // Channel calculation mode
input int              InpAtrPeriod       = 14;                         // ATR period (2 to 500)
input double           InpMultiplier      = 2.0;                        // ATR multiplier (k)
input double           InpPercentK        = 2.0;                        // Kopyrkin base percentage (D1 reference K%)
input bool             InpScalePctByTF    = true;                       // Auto-scale K% to active chart timeframe (sqrt T)
input int              InpLookback        = 20;                         // Rolling lookback window (bars, Hybrid & Lookback modes)
input ENUM_NRTR_SOURCE InpExtremeSource   = NRTR_SRC_CLOSE;             // Extreme anchor price source
input bool             InpStrictRatchet   = true;                       // Lock trailing stop monotonically against ATR expansion
input bool             InpCloseConfirm    = true;                       // Confirm flips and steps on closed bars only

input group "2. HIGHER TIMEFRAME & QUALITY"
input ENUM_TIMEFRAMES  InpHtfPeriod       = PERIOD_CURRENT;     // Higher timeframe NRTR filter (CURRENT = off)
input int              InpPearsonPeriod   = 20;                 // Pearson R trend-quality period (2 to 500)
input double           InpPearsonStrong   = 0.70;               // Strong trend |R| threshold (0.10 to 0.99)
input double           InpPearsonModerate = 0.45;               // Moderate trend |R| threshold (0.05 to 0.95)
input int              InpFakeFlipBars    = 5;                  // Tag flips lasting <= N bars as Fake (1 to 100)

input group "3. QUIET MARKET GATE"
input int              InpQuietPct        = 20;                 // Quiet: range/cost in lowest N% of 1,000 bars (0 = off)
input double           InpQuietFloor      = 0.0;                // Minimum ATR/cost multiple (0 = off)
input double           InpCommissionLot   = 0.0;                // Round-trip commission per lot in account currency

input group "4. VISUALS & CLOUD"
input ENUM_NRTR_CLOUD_STYLE InpCloudStyle = NRTR_CLOUD_STOP_BAND; // Channel cloud geometry style
input int              InpCloudPct        = 10;                 // Channel cloud opacity (0 to 100, 0 = off)
input bool             InpShowTargets     = true;               // Draw Ceiling and Floor target lines
input bool             InpShowStops       = true;               // Draw Support and Resistance stop lines
input bool             InpShowMidline     = true;               // Draw 50% equilibrium midline
input bool             InpShowFlipArrows  = true;               // Draw trend reversal flip arrows
input bool             InpShowStepDots    = true;               // Draw impulse step-breakout dots
input bool             InpShowPriceTags   = true;               // Show right-edge price badges (when Trade Plan is off)
input bool             InpShowTradePlan   = true;               // Show Midline Entry / SL / TP1 / TP2 trade plan
input ENUM_NRTR_ENTRY_RET InpEntryRetrace = NRTR_ENTRY_MID_50;  // Trade plan entry retracement (38.2% / 50% / 61.8%)
input int              InpPlanFont        = 8;                  // Trade plan right-edge label font size (7 to 14)
input color            InpLongCeilingCol  = C'72,190,212';      // Long Ceiling (Target) colour
input color            InpLongSupportCol  = C'38,185,154';      // Long Support (Stop) colour
input color            InpShortResistCol  = C'228,92,102';      // Short Resistance (Stop) colour
input color            InpShortFloorCol   = C'226,158,86';      // Short Floor (Target) colour

input group "5. DASHBOARD PANEL"
input bool             InpShowPanel       = true;               // Show on-chart Bloomberg dashboard
input ENUM_BASE_CORNER InpPanelCorner     = CORNER_LEFT_UPPER;  // Panel anchor corner
input int              InpCornerX         = 14;                 // Horizontal offset from corner (px)
input int              InpCornerY         = 24;                 // Vertical offset from corner (px)
input int              InpPanelFont       = 9;                  // Panel font size (7 to 16)
input ENUM_NRTR_UNIT   InpDistUnit        = NRTR_UNIT_ALL;      // Distance and width display unit
input bool             InpPanelDrag       = true;               // Allow dragging the panel with the mouse

input group "6. ALERTS"
input bool             InpAlertFlip       = false;              // Alert on closed-bar trend reversal flip
input bool             InpAlertStep       = false;              // Alert on closed-bar channel impulse step
input bool             InpAlertPopup      = false;              // Terminal popup alert
input bool             InpAlertPush       = false;              // Mobile push notification
input bool             InpAlertEmail      = false;              // Email notification

//+------------------------------------------------------------------+
//| Indicator Buffers                                                |
//+------------------------------------------------------------------+
//--- Plot 1: Cloud (buffers 0..1)
double B_CloudA[], B_CloudB[];
//--- Plots 2-7: Channel lines drawn under price redraw (buffers 2..7)
double B_LongCeiling[];
double B_LongSupport[];
double B_ShortResist[];
double B_ShortFloor[];
double B_LongMid[];
double B_ShortMid[];
//--- Plots 8-12: Price redraw over cloud & channel lines (buffers 8..25)
double K_UpO[], K_UpH[], K_UpL[], K_UpC[];
double K_DnO[], K_DnH[], K_DnL[], K_DnC[];
double K_DjO[], K_DjH[], K_DjL[], K_DjC[];
double B_BarO[], B_BarH[], B_BarL[], B_BarC[], B_BarCol[];
double B_LineC[];
//--- Plots 13-16: Markers
double B_FlipUp[], B_FlipDn[];
double B_StepUp[], B_StepDn[];
//--- Plots 17-29: Published EA buffers (indices 30..42)
double B_Trend[];
double B_ActiveStop[];
double B_ActiveTarget[];
double B_Signal[];
double B_StepCount[];
double B_FlatBars[];
double B_WidthAtr[];
double B_PearsonR[];
double B_HtfTrend[];
double B_QuietPays[];
double B_CostRatio[];
double B_CostRank[];
double B_Consensus[];
//--- Buffers 43-48: Working calculation buffers strictly at the end (MQLPASS s7.2)
double W_Atr[];
double W_GateTrend[];
double W_GateTarget[];
double W_GateStop[];
double W_GateSteps[];
double W_GateFlat[];

//+------------------------------------------------------------------+
//| Runtime State                                                    |
//+------------------------------------------------------------------+
int      g_atrHandle     = INVALID_HANDLE;
int      g_htfAtrHandle  = INVALID_HANDLE;
int      g_digits        = 5;
double   g_point         = 0.00001;
bool     g_spreadKnown   = true;
bool     g_stylesApplied = false;
long     g_bg            = 0;
long     g_chartMode     = CHART_CANDLES;
long     g_chartScale    = 2;
long     g_cUp           = 0;
long     g_cDown         = 0;
long     g_cBull         = 0;
long     g_cBear         = 0;
long     g_cLine         = 0;
datetime g_lastAlertBar  = 0;
int      g_lastCalcTotal = 0;
datetime g_lastBarTime   = 0;
int      g_lastEvalIdx   = -1;
datetime g_lastEvalTime  = 0;
double   g_lastEvalClose = 0.0;

//--- Instance & "Am I on a chart?" detection (MQLPASS s3 Block 2 & s11.12)
string   g_instPrefix    = "";
string   g_panelPrefix   = "";
string   g_shortName     = "";
string   g_probeName     = "";
int      g_probeLeft     = 40;
bool     g_onChart       = false;
int      g_timerTicks    = 0;

//--- Dashboard geometry & memory cache (MQLPASS s11.1, s11.5, s11.7, s11.9)
int      g_ox = 0, g_oy = 0;
int      g_panelW = 0, g_panelH = 0;
int      g_rowH = 17, g_keyW = 72, g_valMax = 320, g_headH = 28, g_footH = 16;
int      g_chartW = 1280, g_chartH = 800;
bool     g_fontOk = false;
bool     g_panelBuilt = false;
bool     g_layoutDirty = true;
bool     g_panelChanged = false;
bool     g_dragging = false;
bool     g_dragMoved = false;
int      g_dragDX = 0, g_dragDY = 0;
bool     g_prevLeft = false;
bool     g_gvDirty = false;
string   g_gvName = "";

string   g_objName[NRTR_ROWS * (NRTR_MAXLINES + 1) + 5];
int      g_objDX[NRTR_ROWS * (NRTR_MAXLINES + 1) + 5];
int      g_objDY[NRTR_ROWS * (NRTR_MAXLINES + 1) + 5];
int      g_objCount = 0;

string   g_cacheText[NRTR_ROWS];
color    g_cacheCol[NRTR_ROWS];
string   g_lineText[NRTR_ROWS][NRTR_MAXLINES];
int      g_rowLines[NRTR_ROWS];
int      g_lineW[NRTR_ROWS][NRTR_MAXLINES];

#define NRTR_IX_ROW(r) (4 + (r) * (NRTR_MAXLINES + 1))
#define NRTR_IX_FOOT   (4 + NRTR_ROWS * (NRTR_MAXLINES + 1))

//--- Trade Plan, Price Tag, HTF Cache & Telemetry State
#define NRTR_HTF_MAX 2048
int             g_planCount        = 0;
double          g_planPrices[4];
string          g_planTexts[4];
color           g_planCols[4];
ENUM_LINE_STYLE g_planStyles[4];
datetime        g_planAnchorTime   = 0;
datetime        g_planFromTime     = 0;
datetime        g_planToTime       = 0;
datetime        g_lastPlanBar      = 0;
bool            g_planDirty        = true;
bool            g_forceFullRecalc  = false;
datetime        g_htfTimes[NRTR_HTF_MAX];
double          g_htfTrends[NRTR_HTF_MAX];
int             g_htfCount         = 0;
datetime        g_htfCurOpen       = 0;
bool            g_htfPending       = false;
double          g_commCost         = 0.0;
ulong           g_gvLastFlush      = 0;
datetime        g_lastTagTime      = 0;
int             g_lastTagIdx       = -1;
datetime        g_lastPanelBar     = 0;
double          g_lastTagTopPx     = EMPTY_VALUE;
double          g_lastTagBotPx     = EMPTY_VALUE;
long            g_lastTagScale     = -1;
datetime        g_statBarTime      = 0;
int             g_cachedTotalFlips = 0;
int             g_cachedFakeFlips  = 0;

//+------------------------------------------------------------------+
//| Forward Declarations                                             |
//+------------------------------------------------------------------+
void   NRTR_ApplyPlotStyles();
void   NRTR_RefreshPriceCloudAllBars();
bool   NRTR_IsLightBg();
void   NRTR_Probe();
void   NRTR_Repair();
void   NRTR_ReadChart();
void   NRTR_PanelOrigin();
void   NRTR_PanelBuild();
void   NRTR_PanelLayout();
void   NRTR_PanelMove();
void   NRTR_PanelUpdateAt(const int last, const datetime evalTime, const double evalClose);
void   NRTR_UpdatePriceTags(const datetime barTime, const int idx);
void   NRTR_DrawPlanLine(const int slot, const datetime t1, const datetime t2, const double price, const color clr, const ENUM_LINE_STYLE style);
void   NRTR_UpdateTradePlanCore(const int totalBars, const int baseOffset, const int count, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[]);
void   NRTR_RefreshTradePlanFromHistory();
void   NRTR_RefreshChartUI();
void   NRTR_LayoutPlanLabels();
void   NRTR_ShowObj(const string name, const bool on);
void   NRTR_CheckAlerts(const int rates_total, const int prev_calculated, const datetime &time[], const double &close[]);
bool   NRTR_FontResolves();
int    NRTR_TextW(const string s, const string face, const int size);

//+------------------------------------------------------------------+
//| Blend a colour toward the chart background (MQLPASS s11.11)      |
//| Masks are assigned to signed ints first so subtraction never     |
//| wraps in unsigned arithmetic.                                    |
//+------------------------------------------------------------------+
color NRTR_Tint(const color c, const int pct)
  {
   if(c == clrNONE)
      return clrNONE;
   int p  = (int)MathMax(0, MathMin(100, pct));
   int ci = (int)c;
   int bi = (g_bg < 0) ? 0 : (int)g_bg;
   int cr = ci & 0xFF;
   int cg = (ci >> 8) & 0xFF;
   int cb = (ci >> 16) & 0xFF;
   int br = bi & 0xFF;
   int bg = (bi >> 8) & 0xFF;
   int bb = (bi >> 16) & 0xFF;
   int r  = (cr * p + br * (100 - p)) / 100;
   int g  = (cg * p + bg * (100 - p)) / 100;
   int b  = (cb * p + bb * (100 - p)) / 100;
   return (color)(r | (g << 8) | (b << 16));
  }

bool NRTR_HasUnderlay()
  {
   bool showCloud = (InpCloudPct > 0 && InpCloudStyle != NRTR_CLOUD_OFF);
   return (showCloud || InpShowTargets || InpShowStops || InpShowMidline);
  }

//+------------------------------------------------------------------+
//| Apply all plot styles in one place (MQLPASS s7.1)                |
//| Called in OnInit, on the first OnCalculate, and on chart change. |
//+------------------------------------------------------------------+
void NRTR_ApplyPlotStyles()
  {
   g_bg        = ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   g_chartMode = ChartGetInteger(0, CHART_MODE);
   ChartGetInteger(0, CHART_SCALE, 0, g_chartScale);

   bool  lightBg      = NRTR_IsLightBg();
   bool  showCloud    = (InpCloudPct > 0 && InpCloudStyle != NRTR_CLOUD_OFF);
   bool  drawPriceTop = NRTR_HasUnderlay();
   int   effCloudPct  = lightBg ? (int)MathMin(100, InpCloudPct + 3) : InpCloudPct;

   color tintLong   = NRTR_Tint(InpLongSupportCol, effCloudPct);
   color tintShort  = NRTR_Tint(InpShortResistCol, effCloudPct);
   color colStopL   = NRTR_Tint(InpLongSupportCol, lightBg ? 96 : 90);
   color colStopS   = NRTR_Tint(InpShortResistCol, lightBg ? 96 : 90);
   color colTargL   = NRTR_Tint(InpLongCeilingCol, lightBg ? 86 : 74);
   color colTargS   = NRTR_Tint(InpShortFloorCol,  lightBg ? 86 : 74);
   color colMidL    = NRTR_Tint(InpLongSupportCol, lightBg ? 48 : 38);
   color colMidS    = NRTR_Tint(InpShortResistCol, lightBg ? 48 : 38);
   color colFlipL   = NRTR_Tint(InpLongSupportCol, lightBg ? 96 : 92);
   color colFlipS   = NRTR_Tint(InpShortResistCol, lightBg ? 96 : 92);
   color colStepL   = NRTR_Tint(InpLongCeilingCol, lightBg ? 88 : 82);
   color colStepS   = NRTR_Tint(InpShortFloorCol,  lightBg ? 88 : 82);

   //--- Plot 0: Channel Cloud (deepest sheer frosted-glass layer)
   PlotIndexSetString (0, PLOT_LABEL, "Channel Cloud");
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, DRAW_FILLING);
   PlotIndexSetInteger(0, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(0, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, showCloud ? tintLong  : clrNONE);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, showCloud ? tintShort : clrNONE);
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, false);

   //--- Plots 1-6: Channel Boundaries & Split Midlines (underlay beneath candles; Stop w=2, Target w=1, Midline soft dot)
   PlotIndexSetString (1, PLOT_LABEL, "Long Ceiling");
   PlotIndexSetInteger(1, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(1, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(1, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, InpShowTargets ? colTargL : clrNONE);
   PlotIndexSetInteger(1, PLOT_SHOW_DATA, InpShowTargets);

   PlotIndexSetString (2, PLOT_LABEL, "Long Support");
   PlotIndexSetInteger(2, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(2, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(2, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, InpShowStops ? colStopL : clrNONE);
   PlotIndexSetInteger(2, PLOT_SHOW_DATA, InpShowStops);

   PlotIndexSetString (3, PLOT_LABEL, "Short Resistance");
   PlotIndexSetInteger(3, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(3, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(3, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(3, PLOT_LINE_COLOR, InpShowStops ? colStopS : clrNONE);
   PlotIndexSetInteger(3, PLOT_SHOW_DATA, InpShowStops);

   PlotIndexSetString (4, PLOT_LABEL, "Short Floor");
   PlotIndexSetInteger(4, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(4, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(4, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(4, PLOT_LINE_COLOR, InpShowTargets ? colTargS : clrNONE);
   PlotIndexSetInteger(4, PLOT_SHOW_DATA, InpShowTargets);

   PlotIndexSetString (5, PLOT_LABEL, "Long Midline");
   PlotIndexSetInteger(5, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(5, PLOT_LINE_STYLE, STYLE_DOT);
   PlotIndexSetInteger(5, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(5, PLOT_LINE_COLOR, InpShowMidline ? colMidL : clrNONE);
   PlotIndexSetInteger(5, PLOT_SHOW_DATA, InpShowMidline);

   PlotIndexSetString (6, PLOT_LABEL, "Short Midline");
   PlotIndexSetInteger(6, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(6, PLOT_LINE_STYLE, STYLE_DOT);
   PlotIndexSetInteger(6, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(6, PLOT_LINE_COLOR, InpShowMidline ? colMidS : clrNONE);
   PlotIndexSetInteger(6, PLOT_SHOW_DATA, InpShowMidline);

   //--- Plots 7-11: Hero Price Redraw ON TOP OF cloud & channel lines (MQLPASS s4 Ek.3)
   g_cUp   = ChartGetInteger(0, CHART_COLOR_CHART_UP);
   g_cDown = ChartGetInteger(0, CHART_COLOR_CHART_DOWN);
   g_cBull = ChartGetInteger(0, CHART_COLOR_CANDLE_BULL);
   g_cBear = ChartGetInteger(0, CHART_COLOR_CANDLE_BEAR);
   g_cLine = ChartGetInteger(0, CHART_COLOR_CHART_LINE);

   color cUp   = (color)g_cUp;
   color cDown = (color)g_cDown;
   color cBull = (color)g_cBull;
   color cBear = (color)g_cBear;
   color cLine = (color)g_cLine;

   PlotIndexSetString (7, PLOT_LABEL, "Rising Candles");
   PlotIndexSetInteger(7, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(7, PLOT_LINE_COLOR, 0, drawPriceTop ? cUp   : clrNONE);
   PlotIndexSetInteger(7, PLOT_LINE_COLOR, 1, drawPriceTop ? cBull : clrNONE);
   PlotIndexSetInteger(7, PLOT_LINE_COLOR, 2, drawPriceTop ? cBear : clrNONE);
   PlotIndexSetInteger(7, PLOT_SHOW_DATA, false);

   PlotIndexSetString (8, PLOT_LABEL, "Falling Candles");
   PlotIndexSetInteger(8, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(8, PLOT_LINE_COLOR, 0, drawPriceTop ? cDown : clrNONE);
   PlotIndexSetInteger(8, PLOT_LINE_COLOR, 1, drawPriceTop ? cBull : clrNONE);
   PlotIndexSetInteger(8, PLOT_LINE_COLOR, 2, drawPriceTop ? cBear : clrNONE);
   PlotIndexSetInteger(8, PLOT_SHOW_DATA, false);

   PlotIndexSetString (9, PLOT_LABEL, "Doji Candles");
   PlotIndexSetInteger(9, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(9, PLOT_LINE_COLOR, 0, drawPriceTop ? cLine : clrNONE);
   PlotIndexSetInteger(9, PLOT_LINE_COLOR, 1, drawPriceTop ? cLine : clrNONE);
   PlotIndexSetInteger(9, PLOT_LINE_COLOR, 2, drawPriceTop ? cLine : clrNONE);
   PlotIndexSetInteger(9, PLOT_SHOW_DATA, false);

   PlotIndexSetString (10, PLOT_LABEL, "Chart Bars");
   PlotIndexSetInteger(10, PLOT_DRAW_TYPE, DRAW_COLOR_BARS);
   PlotIndexSetInteger(10, PLOT_LINE_COLOR, 0, drawPriceTop ? cUp   : clrNONE);
   PlotIndexSetInteger(10, PLOT_LINE_COLOR, 1, drawPriceTop ? cDown : clrNONE);
   PlotIndexSetInteger(10, PLOT_LINE_COLOR, 2, drawPriceTop ? cLine : clrNONE);
   PlotIndexSetInteger(10, PLOT_SHOW_DATA, false);

   PlotIndexSetString (11, PLOT_LABEL, "Chart Line");
   PlotIndexSetInteger(11, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(11, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(11, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(11, PLOT_LINE_COLOR, drawPriceTop ? cLine : clrNONE);
   PlotIndexSetInteger(11, PLOT_SHOW_DATA, false);

   //--- Plots 12-15: Event Markers with pixel offsets (zero price-buffer distortion, zero line/wick collision)
   PlotIndexSetString (12, PLOT_LABEL, "Bullish Flip");
   PlotIndexSetInteger(12, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(12, PLOT_ARROW, 233);
   PlotIndexSetInteger(12, PLOT_ARROW_SHIFT, 12);
   PlotIndexSetInteger(12, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(12, PLOT_LINE_COLOR, InpShowFlipArrows ? colFlipL : clrNONE);
   PlotIndexSetInteger(12, PLOT_SHOW_DATA, false);

   PlotIndexSetString (13, PLOT_LABEL, "Bearish Flip");
   PlotIndexSetInteger(13, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(13, PLOT_ARROW, 234);
   PlotIndexSetInteger(13, PLOT_ARROW_SHIFT, -12);
   PlotIndexSetInteger(13, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(13, PLOT_LINE_COLOR, InpShowFlipArrows ? colFlipS : clrNONE);
   PlotIndexSetInteger(13, PLOT_SHOW_DATA, false);

   PlotIndexSetString (14, PLOT_LABEL, "Bullish Step");
   PlotIndexSetInteger(14, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(14, PLOT_ARROW, 159);
   PlotIndexSetInteger(14, PLOT_ARROW_SHIFT, -7);
   PlotIndexSetInteger(14, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(14, PLOT_LINE_COLOR, InpShowStepDots ? colStepL : clrNONE);
   PlotIndexSetInteger(14, PLOT_SHOW_DATA, false);

   PlotIndexSetString (15, PLOT_LABEL, "Bearish Step");
   PlotIndexSetInteger(15, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(15, PLOT_ARROW, 159);
   PlotIndexSetInteger(15, PLOT_ARROW_SHIFT, 7);
   PlotIndexSetInteger(15, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(15, PLOT_LINE_COLOR, InpShowStepDots ? colStepS : clrNONE);
   PlotIndexSetInteger(15, PLOT_SHOW_DATA, false);

   //--- Plots 16-28: Published EA Buffers (indices 30..42)
   string eaLabels[13] =
     {
      "NRTR Trend", "NRTR Active Stop", "NRTR Active Target", "NRTR Signal",
      "NRTR Step Count", "NRTR Flat Bars", "NRTR Width ATR", "NRTR Pearson R",
      "NRTR HTF Trend", "NRTR Quiet Pays", "NRTR Cost Ratio", "NRTR Cost Rank",
      "NRTR Consensus"
     };
   for(int k = 0; k < 13; k++)
     {
      int p = 16 + k;
      PlotIndexSetString (p, PLOT_LABEL, eaLabels[k]);
      PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_NONE);
      PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);
     }

   for(int p = 0; p < 29; p++)
     {
      PlotIndexSetInteger(p, PLOT_SHIFT, 0);
      PlotIndexSetDouble (p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
     }
  }

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- Parameter Validation (MQLPASS s3 Block 11)
   if(InpAtrPeriod < 2 || InpAtrPeriod > NRTR_MAX_PERIOD)
     {
      PrintFormat("NRTR Channel: InpAtrPeriod (%d) must be between 2 and %d.", InpAtrPeriod, NRTR_MAX_PERIOD);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(!MathIsValidNumber(InpMultiplier) || InpMultiplier < 0.01 || InpMultiplier > 50.0)
     {
      PrintFormat("NRTR Channel: InpMultiplier (%.4f) must be between 0.01 and 50.0.", InpMultiplier);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(!MathIsValidNumber(InpPercentK) || InpPercentK < 0.01 || InpPercentK > 50.0)
     {
      PrintFormat("NRTR Channel: InpPercentK (%.4f) must be between 0.01 and 50.0.", InpPercentK);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpLookback < 2 || InpLookback > NRTR_MAX_PERIOD)
     {
      PrintFormat("NRTR Channel: InpLookback (%d) must be between 2 and %d.", InpLookback, NRTR_MAX_PERIOD);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpPearsonPeriod < 2 || InpPearsonPeriod > NRTR_MAX_PERIOD)
     {
      PrintFormat("NRTR Channel: InpPearsonPeriod (%d) must be between 2 and %d.", InpPearsonPeriod, NRTR_MAX_PERIOD);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(!MathIsValidNumber(InpPearsonStrong) || !MathIsValidNumber(InpPearsonModerate) ||
      InpPearsonStrong < 0.10 || InpPearsonStrong > 0.99 ||
      InpPearsonModerate < 0.05 || InpPearsonModerate > 0.95 || InpPearsonModerate >= InpPearsonStrong)
     {
      Print("NRTR Channel: Pearson thresholds must satisfy 0.05 <= InpPearsonModerate < InpPearsonStrong <= 0.99 (Strong >= 0.10).");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpFakeFlipBars < 1 || InpFakeFlipBars > 100)
     {
      Print("NRTR Channel: InpFakeFlipBars must be between 1 and 100.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpQuietPct < 0 || InpQuietPct > 90 || !MathIsValidNumber(InpQuietFloor) || InpQuietFloor < 0.0 ||
      !MathIsValidNumber(InpCommissionLot) || InpCommissionLot < 0.0)
     {
      Print("NRTR Channel: InpQuietPct must be 0..90, and InpQuietFloor / InpCommissionLot cannot be negative.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpCloudPct < 0 || InpCloudPct > 100)
     {
      Print("NRTR Channel: InpCloudPct must be between 0 and 100.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpCornerX < 0 || InpCornerY < 0)
     {
      Print("NRTR Channel: Panel corner offsets InpCornerX and InpCornerY cannot be negative.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpPanelFont < 7 || InpPanelFont > 16)
     {
      Print("NRTR Channel: InpPanelFont must be between 7 and 16.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpPlanFont < 7 || InpPlanFont > 14)
     {
      Print("NRTR Channel: InpPlanFont must be between 7 and 14.");
      return INIT_PARAMETERS_INCORRECT;
     }

   //--- Bare product prefix sweep in OnInit, then collision-free instance prefix (MQLPASS s3 Block 2)
   ObjectsDeleteAll(0, NRTR_PREFIX);
   ulong microSeed = GetMicrosecondCount() ^ ((ulong)ChartID() * (ulong)2654435761);
   MathSrand((uint)microSeed);
   ulong tickToken = ((microSeed ^ ((ulong)MathRand() << 16) ^ (ulong)MathRand()) % (ulong)900000000) + (ulong)100000000;
   g_instPrefix    = NRTR_PREFIX + IntegerToString((long)tickToken) + "_";
   g_panelPrefix   = g_instPrefix + "P_";

   g_spreadKnown       = true;
   g_lastAlertBar      = 0;
   g_lastCalcTotal     = 0;
   g_lastBarTime       = 0;
   g_lastEvalIdx       = -1;
   g_lastEvalTime      = 0;
   g_lastEvalClose     = 0.0;
   g_panelBuilt        = false;
   g_panelChanged      = false;
   g_gvDirty           = false;
   g_objCount          = 0;
   g_dragging          = false;
   g_dragMoved         = false;
   g_prevLeft          = false;
   g_planCount         = 0;
   g_planAnchorTime    = 0;
   g_planFromTime      = 0;
   g_planToTime        = 0;
   g_lastPlanBar       = 0;
   g_planDirty         = true;
   g_forceFullRecalc   = false;
   g_htfCount          = 0;
   g_htfCurOpen        = 0;
   g_htfPending        = false;
   g_commCost          = 0.0;
   g_gvLastFlush       = 0;
   g_lastTagTime       = 0;
   g_lastTagIdx        = -1;
   g_lastPanelBar      = 0;
   g_lastTagTopPx      = EMPTY_VALUE;
   g_lastTagBotPx      = EMPTY_VALUE;
   g_lastTagScale      = -1;
   g_statBarTime       = 0;
   g_cachedTotalFlips  = 0;
   g_cachedFakeFlips   = 0;
   for(int r = 0; r < NRTR_ROWS; r++)
     {
      g_cacheText[r] = "";
      g_cacheCol[r]  = clrNONE;
     }

   g_digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   g_point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(g_point <= DBL_EPSILON)
      g_point = 1.0;

   //--- Buffer binding: ALL INDICATOR_DATA / COLOR_INDEX first, INDICATOR_CALCULATIONS strictly last (MQLPASS s7.2)
   int b = 0;
   SetIndexBuffer(b++, B_CloudA,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_CloudB,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_LongCeiling,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_LongSupport,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_ShortResist,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_ShortFloor,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_LongMid,      INDICATOR_DATA);
   SetIndexBuffer(b++, B_ShortMid,     INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpO,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpH,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpL,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpC,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnO,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnH,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnL,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnC,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjO,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjH,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjL,          INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjC,          INDICATOR_DATA);
   SetIndexBuffer(b++, B_BarO,         INDICATOR_DATA);
   SetIndexBuffer(b++, B_BarH,         INDICATOR_DATA);
   SetIndexBuffer(b++, B_BarL,         INDICATOR_DATA);
   SetIndexBuffer(b++, B_BarC,         INDICATOR_DATA);
   SetIndexBuffer(b++, B_BarCol,       INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, B_LineC,        INDICATOR_DATA);
   SetIndexBuffer(b++, B_FlipUp,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_FlipDn,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_StepUp,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_StepDn,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_Trend,        INDICATOR_DATA);
   SetIndexBuffer(b++, B_ActiveStop,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_ActiveTarget, INDICATOR_DATA);
   SetIndexBuffer(b++, B_Signal,       INDICATOR_DATA);
   SetIndexBuffer(b++, B_StepCount,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_FlatBars,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_WidthAtr,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_PearsonR,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_HtfTrend,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_QuietPays,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_CostRatio,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_CostRank,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_Consensus,    INDICATOR_DATA);
   //--- Working calculation buffers strictly contiguous at the very end (buffers 43..48)
   SetIndexBuffer(b++, W_Atr,          INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_GateTrend,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_GateTarget,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_GateStop,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_GateSteps,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_GateFlat,     INDICATOR_CALCULATIONS);

   //--- Indicator handles
   g_atrHandle = iATR(_Symbol, _Period, InpAtrPeriod);
   if(g_atrHandle == INVALID_HANDLE)
     {
      Print("NRTR Channel: Failed to create iATR handle.");
      return INIT_FAILED;
     }

   g_htfAtrHandle = INVALID_HANDLE;
   if(InpHtfPeriod != PERIOD_CURRENT && InpHtfPeriod > _Period)
      g_htfAtrHandle = iATR(_Symbol, InpHtfPeriod, InpAtrPeriod);

   g_stylesApplied = false;
   NRTR_ApplyPlotStyles();

   //--- Font resolution & dynamic panel metrics (MQLPASS s11.5)
   g_fontOk = NRTR_FontResolves();
   double pxPerPt = MathMax(96, (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI)) / 72.0;
   g_rowH   = (int)MathMax(11, MathRound(InpPanelFont * pxPerPt * 1.55));
   g_headH  = (int)MathRound(InpPanelFont * pxPerPt * 1.9);
   g_footH  = (int)MathRound(MathMax(7, InpPanelFont - 2) * pxPerPt * 1.4);
   g_keyW   = NRTR_TextW("LAST BAR  ", NRTR_F_DATA, InpPanelFont);
   for(int r = 0; r < NRTR_ROWS; r++)
     {
      g_rowLines[r] = 1;
      for(int k = 0; k < NRTR_MAXLINES; k++)
        {
         g_lineText[r][k] = "";
         g_lineW[r][k]    = 0;
        }
     }
   g_panelW = 0;
   g_panelH = 0;
   g_layoutDirty = true;

   //--- Compact FNV-1a GlobalVariable key (always <= 18 chars, safe under MT5's 63-char GV limit)
   string gvRaw = IntegerToString((long)ChartID()) + "|" + _Symbol + "|"
                  + IntegerToString((int)_Period) + "|"
                  + IntegerToString((int)InpPanelCorner) + "|" + IntegerToString(InpCornerX) + "|"
                  + IntegerToString(InpCornerY);
   uint gvHash = 2166136261U;
   for(int ci = 0; ci < StringLen(gvRaw); ci++)
      gvHash = (gvHash ^ (uint)StringGetCharacter(gvRaw, ci)) * 16777619U;
   g_gvName = NRTR_PREFIX + "P_" + StringFormat("%08X", gvHash) + "_";

   //--- Unique probe shortname to detect whether this instance is attached to a chart (MQLPASS s11.12)
   string modeTag = (InpMode == NRTR_MODE_CONSENSUS_HYBRID) ? "Hybrid"   :
                    (InpMode == NRTR_MODE_STEP_ATR)         ? "Step ATR" :
                    (InpMode == NRTR_MODE_CONT_ATR)         ? "Cont ATR" :
                    (InpMode == NRTR_MODE_KOPYRKIN_PCT)     ? "K%"       : "Lookback";
   g_shortName = StringFormat("NRTR Channel %s (%s, %d, %.2f)", NRTR_VERSION, modeTag, InpAtrPeriod,
                              (InpMode == NRTR_MODE_KOPYRKIN_PCT) ? InpPercentK : InpMultiplier);
   g_probeName = g_shortName + " #" + IntegerToString((long)tickToken);
   g_probeLeft = 40;
   g_onChart   = false;
   g_timerTicks = 0;

   IndicatorSetString(INDICATOR_SHORTNAME, g_probeName);
   IndicatorSetInteger(INDICATOR_DIGITS, g_digits);
   EventSetMillisecondTimer(250);

   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(g_dragging)
     {
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      g_dragging = false;
     }
   if(!MQLInfoInteger(MQL_TESTER))
      GlobalVariablesFlush();
   g_gvDirty = false;
   if(g_atrHandle != INVALID_HANDLE)
     {
      IndicatorRelease(g_atrHandle);
      g_atrHandle = INVALID_HANDLE;
     }
   if(g_htfAtrHandle != INVALID_HANDLE)
     {
      IndicatorRelease(g_htfAtrHandle);
      g_htfAtrHandle = INVALID_HANDLE;
     }
   //--- MQLPASS s3 Block 2: delete ONLY this instance's prefix in OnDeinit
   if(g_instPrefix != "")
      ObjectsDeleteAll(0, g_instPrefix);
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Single GV write funnel with 2-second flush throttle (MQLPASS §3.13)|
//+------------------------------------------------------------------+
void NRTR_SavePanelPos(const bool forceFlush = false)
  {
   if(MQLInfoInteger(MQL_TESTER))
      return;
   GlobalVariableSet(g_gvName + "X", g_ox);
   GlobalVariableSet(g_gvName + "Y", g_oy);
   g_gvDirty = true;
   ulong nowMs = GetTickCount64();
   if(forceFlush || (nowMs - g_gvLastFlush) >= 2000ULL)
     {
      GlobalVariablesFlush();
      g_gvLastFlush = nowMs;
      g_gvDirty     = false;
     }
  }

//+------------------------------------------------------------------+
//| Probe whether this instance is attached to a chart (MQLPASS 11.12)|
//+------------------------------------------------------------------+
void NRTR_Probe()
  {
   if(g_probeLeft <= 0)
      return;
   g_probeLeft--;
   bool held = false;
   int  wins = (int)ChartGetInteger(0, CHART_WINDOWS_TOTAL);
   for(int w = 0; w < wins && !held; w++)
      for(int k = ChartIndicatorsTotal(0, w) - 1; k >= 0 && !held; k--)
         held = (ChartIndicatorName(0, w, k) == g_probeName);

   if(!held && g_probeLeft > 0)
      return;

   g_probeLeft = 0;
   IndicatorSetString(INDICATOR_SHORTNAME, g_shortName);
   bool becameOnChart = (!g_onChart && held);
   g_onChart = held;

   if(!g_onChart || (!InpShowPanel && !InpShowPriceTags && !InpShowTradePlan))
     {
      EventKillTimer();
      return;
     }

   NRTR_ReadChart();
   NRTR_PanelOrigin();
   if(InpPanelDrag)
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);

   //--- Closed-market startup fix: render UI immediately if OnCalculate already populated buffers
   if(becameOnChart && g_lastCalcTotal > 10 && g_lastEvalIdx >= 4)
      NRTR_RefreshChartUI();
  }

//+------------------------------------------------------------------+
//| Self-healing repair when another instance sweeps bare prefix     |
//| (MQLPASS s3 Block 2)                                             |
//+------------------------------------------------------------------+
void NRTR_Repair()
  {
   if(!g_onChart)
      return;

   bool repaired = false;

   //--- 1. Restore Trade Plan BEFORE Panel so panel stays cleanly on top if overlapping
   if(InpShowTradePlan && g_planCount > 0 &&
      (ObjectFind(0, g_instPrefix + "PLAN_T_0") < 0 || ObjectFind(0, g_instPrefix + "PLAN_BG_0") < 0))
     {
      NRTR_RefreshTradePlanFromHistory();
      repaired = true;
     }

   //--- 2. Restore Dashboard Panel (purge stale children & reset g_panelW/H so RULE & PLATE resize)
   if(InpShowPanel && g_panelBuilt && ObjectFind(0, g_panelPrefix + "PLATE") < 0)
     {
      string savedText[NRTR_ROWS];
      color  savedCol[NRTR_ROWS];
      for(int r = 0; r < NRTR_ROWS; r++)
        {
         savedText[r]   = g_cacheText[r];
         savedCol[r]    = g_cacheCol[r];
         g_cacheText[r] = "";
         g_cacheCol[r]  = clrNONE;
        }
      ObjectsDeleteAll(0, g_panelPrefix);
      g_panelW     = 0;
      g_panelH     = 0;
      g_panelBuilt = false;
      g_objCount   = 0;
      NRTR_PanelBuild();
      for(int r = 0; r < NRTR_ROWS; r++)
        {
         if(savedText[r] != "")
           {
            g_cacheText[r] = savedText[r];
            g_cacheCol[r]  = savedCol[r];
            for(int k = 0; k < NRTR_MAXLINES; k++)
              {
               string nm = g_panelPrefix + "V" + IntegerToString(r) + IntegerToString(k);
               bool   on = (k < g_rowLines[r] && g_lineText[r][k] != "");
               ObjectSetString (0, nm, OBJPROP_TEXT, on ? g_lineText[r][k] : "");
               ObjectSetInteger(0, nm, OBJPROP_COLOR, savedCol[r]);
               ObjectSetInteger(0, nm, OBJPROP_TIMEFRAMES, on ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
              }
           }
        }
      NRTR_PanelLayout();
      repaired = true;
     }

   //--- 3. Restore Price Tags (only when active boundary lines are shown & Trade Plan is off)
   if(InpShowPriceTags && !InpShowTradePlan && (InpShowTargets || InpShowStops) &&
      g_lastTagIdx >= 0 && g_lastTagIdx < ArraySize(B_Trend) && B_Trend[g_lastTagIdx] != EMPTY_VALUE)
     {
      bool isUp    = (B_Trend[g_lastTagIdx] > 0.0);
      bool showTop = isUp ? InpShowTargets : InpShowStops;
      bool showBot = isUp ? InpShowStops   : InpShowTargets;
      bool missTop = showTop && (ObjectFind(0, g_instPrefix + "TAG_TOP") < 0);
      bool missBot = showBot && (ObjectFind(0, g_instPrefix + "TAG_BOT") < 0);
      if(missTop || missBot)
        {
         NRTR_UpdatePriceTags(g_lastTagTime, g_lastTagIdx);
         repaired = true;
        }
     }

   if(repaired)
      ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Timer event handler                                              |
//+------------------------------------------------------------------+
void OnTimer()
  {
   NRTR_Probe();
   if(!g_onChart)
      return;
   if(g_gvDirty && !MQLInfoInteger(MQL_TESTER) && (GetTickCount64() - g_gvLastFlush) >= 2000ULL)
     {
      GlobalVariablesFlush();
      g_gvLastFlush = GetTickCount64();
      g_gvDirty     = false;
     }
   g_timerTicks++;
   if(g_timerTicks % 4 == 0)
      NRTR_Repair();
  }

//+------------------------------------------------------------------+
//| Manual True Range average fallback when ATR buffer is warming up |
//+------------------------------------------------------------------+
double NRTR_FallbackAtr(const int i, const int period, const double &high[], const double &low[], const double &close[])
  {
   int start = MathMax(0, i - period + 1);
   double sum = 0.0;
   int count = 0;
   for(int k = start; k <= i; k++)
     {
      double tr = high[k] - low[k];
      if(k > 0)
        {
         double hc = MathAbs(high[k] - close[k - 1]);
         double lc = MathAbs(low[k] - close[k - 1]);
         tr = MathMax(tr, MathMax(hc, lc));
        }
      sum += tr;
      count++;
     }
   return (count > 0) ? (sum / count) : (high[i] - low[i]);
  }

//+------------------------------------------------------------------+
//| Shifted Pearson R linear correlation (zero cancellation at 100k+)|
//+------------------------------------------------------------------+
double NRTR_CalcPearsonR(const int i, const int n, const double &close[])
  {
   if(i < n - 1 || n < 2)
      return 0.0;
   double y0   = close[i - n + 1];
   double sumY = 0.0, sumXY = 0.0, sumY2 = 0.0;
   for(int k = 0; k < n; k++)
     {
      double dy = close[i - n + 1 + k] - y0;
      sumY  += dy;
      sumXY += k * dy;
      sumY2 += dy * dy;
     }
   double meanX = (n - 1) * 0.5;
   double meanY = sumY / n;
   double covXY = sumXY - n * meanX * meanY;
   double varX  = n * (n * n - 1.0) / 12.0;
   double varY  = sumY2 - n * meanY * meanY;
   double denom = MathSqrt(MathMax(0.0, varX * varY));
   if(denom <= DBL_EPSILON)
      return 0.0;
   return MathMax(-1.0, MathMin(1.0, covXY / denom));
  }

//+------------------------------------------------------------------+
//| Kaufman Efficiency Ratio (ER) for anti-whipsaw chop scaling      |
//+------------------------------------------------------------------+
double NRTR_CalcEfficiencyRatio(const int i, const int period, const double &close[])
  {
   if(i < period || period < 2)
      return 0.5;
   double net  = MathAbs(close[i] - close[i - period]);
   double path = 0.0;
   for(int k = i - period + 1; k <= i; k++)
      path += MathAbs(close[k] - close[k - 1]);
   if(path <= DBL_EPSILON)
      return 0.0;
   return MathMin(1.0, net / path);
  }

//+------------------------------------------------------------------+
//| Round-trip cost on bar i in price units (MQLPASS s6.8)           |
//| Skips zero-spread history gaps so avgSp is never diluted.        |
//+------------------------------------------------------------------+
double NRTR_RoundTripCost(const int i, const int &spread[])
  {
   double cost = 0.0;
   if(g_spreadKnown)
     {
      int n = 0;
      double sum = 0.0;
      for(int k = 0; k < NRTR_SPREAD_BARS && i - k >= 0; k++)
        {
         int sp = spread[i - k];
         if(sp > 0)
           {
            sum += (double)sp;
            n++;
           }
        }
      if(n > 0)
        {
         double avgSp = (sum / n) * g_point;
         double curSp = (spread[i] > 0) ? ((double)spread[i] * g_point) : avgSp;
         cost = MathMax(avgSp, curSp);
        }
      else
        {
         long liveSp = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
         if(liveSp > 0)
            cost = (double)liveSp * g_point;
        }
     }
   cost += g_commCost;
   if(cost <= DBL_EPSILON)
      cost = g_point;
   return cost;
  }

//+------------------------------------------------------------------+
//| Timeframe-adaptive Kopyrkin percentage (Brownian sqrt-T scaling) |
//| Clamped <= 49.5% so channel stops can never turn negative.       |
//+------------------------------------------------------------------+
double NRTR_EffectivePctK(const ENUM_TIMEFRAMES tf)
  {
   if(!InpScalePctByTF)
      return MathMin(49.5, InpPercentK);
   int sec = PeriodSeconds(tf);
   if(sec <= 0)
      sec = PeriodSeconds(_Period);
   if(sec <= 0)
      sec = 300;
   double ratio = (double)sec / 86400.0;
   ratio = MathMax(1.0 / 1440.0, MathMin(7.0, ratio));
   return MathMin(49.5, InpPercentK * MathSqrt(ratio));
  }

//+------------------------------------------------------------------+
//| Assign Cloud buffers according to InpCloudStyle                  |
//| Colour 0 (Long tint) requires B_CloudA > B_CloudB;               |
//| Colour 1 (Short tint) requires B_CloudA < B_CloudB.              |
//+------------------------------------------------------------------+
void NRTR_AssignCloud(const int i, const int trend, const double target, const double stop)
  {
   if(InpCloudPct <= 0 || InpCloudStyle == NRTR_CLOUD_OFF)
     {
      B_CloudA[i] = EMPTY_VALUE;
      B_CloudB[i] = EMPTY_VALUE;
      return;
     }

   double width = MathAbs(target - stop);
   if(trend > 0)
     {
      double topEdge = target;
      if(InpCloudStyle == NRTR_CLOUD_STOP_BAND)
         topEdge = stop + 0.30 * width;
      else if(InpCloudStyle == NRTR_CLOUD_MID_TO_STOP)
         topEdge = stop + 0.50 * width;
      B_CloudA[i] = topEdge;
      B_CloudB[i] = stop;
     }
   else
     {
      double botEdge = target;
      if(InpCloudStyle == NRTR_CLOUD_STOP_BAND)
         botEdge = stop - 0.30 * width;
      else if(InpCloudStyle == NRTR_CLOUD_MID_TO_STOP)
         botEdge = stop - 0.50 * width;
      B_CloudA[i] = botEdge;
      B_CloudB[i] = stop;
     }
  }

//+------------------------------------------------------------------+
//| Populate price redraw buffers over the cloud (MQLPASS s4 Ek.3)   |
//+------------------------------------------------------------------+
void NRTR_DrawPriceOverCloud(const int i, const double &open[], const double &high[],
                             const double &low[], const double &close[])
  {
   K_UpO[i]  = EMPTY_VALUE; K_UpH[i]  = EMPTY_VALUE; K_UpL[i]  = EMPTY_VALUE; K_UpC[i]  = EMPTY_VALUE;
   K_DnO[i]  = EMPTY_VALUE; K_DnH[i]  = EMPTY_VALUE; K_DnL[i]  = EMPTY_VALUE; K_DnC[i]  = EMPTY_VALUE;
   K_DjO[i]  = EMPTY_VALUE; K_DjH[i]  = EMPTY_VALUE; K_DjL[i]  = EMPTY_VALUE; K_DjC[i]  = EMPTY_VALUE;
   B_BarO[i] = EMPTY_VALUE; B_BarH[i] = EMPTY_VALUE; B_BarL[i] = EMPTY_VALUE; B_BarC[i] = EMPTY_VALUE;
   B_BarCol[i] = 0.0;
   B_LineC[i]  = EMPTY_VALUE;

   if(!NRTR_HasUnderlay())
      return;

   if(g_chartMode == CHART_CANDLES)
     {
      if(close[i] > open[i])
        {
         K_UpO[i] = open[i]; K_UpH[i] = high[i]; K_UpL[i] = low[i]; K_UpC[i] = close[i];
        }
      else if(close[i] < open[i])
        {
         K_DnO[i] = open[i]; K_DnH[i] = high[i]; K_DnL[i] = low[i]; K_DnC[i] = close[i];
        }
      else
        {
         K_DjO[i] = open[i]; K_DjH[i] = high[i]; K_DjL[i] = low[i]; K_DjC[i] = close[i];
        }
     }
   else if(g_chartMode == CHART_BARS)
     {
      B_BarO[i]   = open[i];
      B_BarH[i]   = high[i];
      B_BarL[i]   = low[i];
      B_BarC[i]   = close[i];
      B_BarCol[i] = (close[i] > open[i]) ? 0.0 : ((close[i] < open[i]) ? 1.0 : 2.0);
     }
   else
     {
      B_LineC[i] = close[i];
     }
  }

//+------------------------------------------------------------------+
//| Refresh price-over-cloud buffers immediately on chart mode switch|
//| Timestamp-aligned to g_lastBarTime so partial CopyRates never    |
//| shifts redrawn bars relative to indicator buffers.               |
//+------------------------------------------------------------------+
void NRTR_RefreshPriceCloudAllBars()
  {
   int total = (g_lastCalcTotal > 0) ? MathMin(g_lastCalcTotal, ArraySize(B_Trend)) : ArraySize(B_Trend);
   if(total <= 0)
      return;

   ArrayInitialize(K_UpO,  EMPTY_VALUE); ArrayInitialize(K_UpH,  EMPTY_VALUE);
   ArrayInitialize(K_UpL,  EMPTY_VALUE); ArrayInitialize(K_UpC,  EMPTY_VALUE);
   ArrayInitialize(K_DnO,  EMPTY_VALUE); ArrayInitialize(K_DnH,  EMPTY_VALUE);
   ArrayInitialize(K_DnL,  EMPTY_VALUE); ArrayInitialize(K_DnC,  EMPTY_VALUE);
   ArrayInitialize(K_DjO,  EMPTY_VALUE); ArrayInitialize(K_DjH,  EMPTY_VALUE);
   ArrayInitialize(K_DjL,  EMPTY_VALUE); ArrayInitialize(K_DjC,  EMPTY_VALUE);
   ArrayInitialize(B_BarO, EMPTY_VALUE); ArrayInitialize(B_BarH, EMPTY_VALUE);
   ArrayInitialize(B_BarL, EMPTY_VALUE); ArrayInitialize(B_BarC, EMPTY_VALUE);
   ArrayInitialize(B_BarCol, 0.0);
   ArrayInitialize(B_LineC, EMPTY_VALUE);

   if(!NRTR_HasUnderlay())
      return;

   MqlRates rates[];
   ArraySetAsSeries(rates, false);
   int copied = (g_lastBarTime > 0)
                ? CopyRates(_Symbol, _Period, g_lastBarTime, total, rates)
                : CopyRates(_Symbol, _Period, 0, total, rates);
   if(copied <= 0)
      return;

   int warmup = MathMax(InpAtrPeriod, MathMax(InpLookback, InpPearsonPeriod)) + 2;
   int from   = MathMax(0, warmup - 1);
   int shift  = total - copied;

   for(int j = 0; j < copied; j++)
     {
      int idx = j + shift;
      if(idx < from || idx >= total || B_Trend[idx] == EMPTY_VALUE)
         continue;

      double o = rates[j].open, h = rates[j].high, l = rates[j].low, c = rates[j].close;
      if(g_chartMode == CHART_CANDLES)
        {
         if(c > o)      { K_UpO[idx] = o; K_UpH[idx] = h; K_UpL[idx] = l; K_UpC[idx] = c; }
         else if(c < o) { K_DnO[idx] = o; K_DnH[idx] = h; K_DnL[idx] = l; K_DnC[idx] = c; }
         else           { K_DjO[idx] = o; K_DjH[idx] = h; K_DjL[idx] = l; K_DjC[idx] = c; }
        }
      else if(g_chartMode == CHART_BARS)
        {
         B_BarO[idx] = o; B_BarH[idx] = h; B_BarL[idx] = l; B_BarC[idx] = c;
         B_BarCol[idx] = (c > o) ? 0.0 : ((c < o) ? 1.0 : 2.0);
        }
      else
        {
         B_LineC[idx] = c;
        }
     }
  }

//+------------------------------------------------------------------+
//| Unified Single-Bar NRTR Transition Engine (MQLPASS s10.1 Twin)   |
//| Shared identically by OnCalculate and NRTR_CalcHtfTrendAt.       |
//+------------------------------------------------------------------+
void NRTR_StepState(const int i,
                    const int seedBase,
                    const ENUM_NRTR_MODE mode,
                    const ENUM_NRTR_SOURCE srcMode,
                    const int atrPeriod,
                    const double mult,
                    const double effPctK,
                    const int lookback,
                    const bool strictRatchet,
                    const int fakeFlipBars,
                    const double atr,
                    const double &open[],
                    const double &high[],
                    const double &low[],
                    const double &close[],
                    const double &trendBuf[],
                    const int prevTrend,
                    const double prevTarget,
                    const double prevStop,
                    const int prevSteps,
                    const int prevFlat,
                    int &curTrend,
                    double &curTarget,
                    double &curStop,
                    int &curSteps,
                    int &curFlat,
                    double &curSignal)
  {
   curTrend  = prevTrend;
   curTarget = prevTarget;
   curStop   = prevStop;
   curSteps  = prevSteps;
   curFlat   = prevFlat + 1;
   curSignal = 0.0;

   double upCandidate = (srcMode == NRTR_SRC_HIGHLOW) ? high[i] : close[i];
   double dnCandidate = (srcMode == NRTR_SRC_HIGHLOW) ? low[i]  : close[i];
   double prevUpCand  = (srcMode == NRTR_SRC_HIGHLOW) ? high[i - 1] : close[i - 1];
   double prevDnCand  = (srcMode == NRTR_SRC_HIGHLOW) ? low[i - 1]  : close[i - 1];
   double ratchUp     = 0.65 * upCandidate + 0.35 * MathMin(upCandidate, prevUpCand);
   double ratchDn     = 0.65 * dnCandidate + 0.35 * MathMax(dnCandidate, prevDnCand);

   //--- 5-Layer Institutional Anti-Whipsaw Engine (regStart also bounds Lookback strictly inside active regime)
   int regAge   = 0;
   int maxCheck = MathMin(i - seedBase, MathMax(fakeFlipBars + 3, lookback));
   for(int k = 1; k <= maxCheck; k++)
     {
      int tk = (trendBuf[i - k] >= 0.0) ? 1 : -1;
      if(tk == prevTrend)
         regAge++;
      else
         break;
     }
   int regStart = MathMax(seedBase, i - regAge);

   double rollHigh = upCandidate;
   double rollLow  = dnCandidate;
   if(mode == NRTR_MODE_LOOKBACK_ATR)
     {
      int lbFrom = MathMax(regStart, MathMax(0, i - lookback + 1));
      for(int k = lbFrom; k <= i; k++)
        {
         double hk = (srcMode == NRTR_SRC_HIGHLOW) ? high[k] : close[k];
         double lk = (srcMode == NRTR_SRC_HIGHLOW) ? low[k]  : close[k];
         if(hk > rollHigh) rollHigh = hk;
         if(lk < rollLow)  rollLow  = lk;
        }
     }

   double er          = NRTR_CalcEfficiencyRatio(i, atrPeriod, close);
   double chopScale   = 1.0 + 0.35 * MathMax(0.0, (0.40 - er) / 0.40);
   bool   youngRegime = (regAge <= fakeFlipBars);
   double barRng      = MathMax(g_point, high[i] - low[i]);
   double clv         = (close[i] - low[i]) / barRng;
   const double spikeRelaxCap = 1.35; // Only relax extreme >35% post-spike bloat; normal boxes stay horizontal

   if(prevTrend > 0)
     {
      double pen         = prevStop - close[i];
      bool   twoBar      = (close[i] < prevStop - 0.12 * atr && close[i - 1] < prevStop && close[i] < open[i]);
      bool   bearImpulse = (pen > 0.45 * atr * chopScale && close[i] < open[i] && clv <= 0.35);
      bool   flipOk      = youngRegime
                           ? ((pen > 1.50 * atr) || (pen > 0.90 * atr && close[i] < open[i] && clv <= 0.35) || (twoBar && pen > 0.45 * atr && close[i] < close[i - 1]))
                           : (twoBar || bearImpulse || (pen > 0.80 * atr));

      if(flipOk)
        {
         curTrend  = -1;
         curTarget = MathMin(dnCandidate, prevDnCand);
         double revOff = (mode == NRTR_MODE_KOPYRKIN_PCT)
                         ? (curTarget * effPctK * 0.01)
                         : (mult * atr * chopScale);
         double origin = MathMax(curTarget, MathMin(prevStop, open[i]));
         curStop   = origin + revOff;
         curSteps  = 0;
         curFlat   = 0;
         curSignal = -1.0;
        }
      else
        {
         bool   advanced   = false;
         bool   stopJump   = false;
         bool   targBreak  = false;
         double stepOff    = (mode == NRTR_MODE_KOPYRKIN_PCT)
                             ? (upCandidate * effPctK * 0.01)
                             : (mult * atr * chopScale);
         double ratchetThr = (youngRegime || er < 0.30) ? (0.45 * atr) : (0.25 * atr);

         if(mode == NRTR_MODE_STEP_ATR)
           {
            double candStop = ratchUp - stepOff;
            if(srcMode == NRTR_SRC_HIGHLOW)
               candStop = MathMin(candStop, close[i] - g_point);
            candStop = MathMax(g_point, candStop);
            bool breakout = ((low[i] > prevTarget) || (srcMode == NRTR_SRC_HIGHLOW && close[i] > prevTarget)) && (regAge >= fakeFlipBars);
            bool ratchet  = (candStop > prevStop + ratchetThr) && (regAge >= fakeFlipBars);
            if(breakout || ratchet)
              {
               curStop   = strictRatchet ? MathMax(prevStop, candStop) : candStop;
               curTarget = MathMax(prevTarget, MathMax(upCandidate, curStop + stepOff));
               advanced  = true;
               targBreak = breakout;
               stopJump  = (curStop > prevStop + ratchetThr);
              }
            else if(curTarget > curStop + spikeRelaxCap * stepOff && close[i] > prevStop)
              {
               curTarget = MathMax(upCandidate, curStop + spikeRelaxCap * stepOff);
              }
           }
         else if(mode == NRTR_MODE_CONT_ATR || mode == NRTR_MODE_KOPYRKIN_PCT)
           {
            double candStop = ratchUp - stepOff;
            if(srcMode == NRTR_SRC_HIGHLOW)
               candStop = MathMin(candStop, close[i] - g_point);
            candStop = MathMax(g_point, candStop);
            double nextStop = strictRatchet ? MathMax(prevStop, candStop) : candStop;
            if(!strictRatchet || regAge >= fakeFlipBars)
              {
               stopJump  = (nextStop > prevStop + ratchetThr);
               targBreak = (upCandidate > prevTarget + g_point * 0.1);
               if(stopJump || targBreak)
                  advanced = true;
               curStop = nextStop;
               if(advanced || !strictRatchet)
                  curTarget = strictRatchet ? MathMax(prevTarget, MathMax(upCandidate, curStop + stepOff))
                                            : MathMax(upCandidate, curStop + stepOff);
               else if(curTarget > curStop + spikeRelaxCap * stepOff && close[i] > prevStop)
                  curTarget = MathMax(upCandidate, curStop + spikeRelaxCap * stepOff);
              }
           }
         else // NRTR_MODE_LOOKBACK_ATR (also used as Rosh v2 execution leg in Consensus Hybrid)
           {
            double candStop = MathMin(rollHigh - stepOff, close[i] - g_point);
            candStop = MathMax(g_point, candStop);
            double nextStop = strictRatchet ? MathMax(prevStop, candStop) : candStop;
            if(!strictRatchet || regAge >= fakeFlipBars)
              {
               stopJump  = (nextStop > prevStop + ratchetThr);
               targBreak = (upCandidate > prevTarget + g_point * 0.1);
               if(stopJump || targBreak)
                  advanced = true;
               curStop = nextStop;
               if(advanced || !strictRatchet)
                  curTarget = strictRatchet ? MathMax(prevTarget, MathMax(rollHigh, curStop + stepOff))
                                            : MathMax(rollHigh, curStop + stepOff);
               else if(curTarget > curStop + spikeRelaxCap * stepOff && close[i] > prevStop)
                  curTarget = MathMax(rollHigh, curStop + spikeRelaxCap * stepOff);
              }
           }

         if(advanced)
           {
            curFlat = 0;
            bool dirAligned   = (targBreak || close[i] > open[i]);
            bool discreteStep = dirAligned &&
                                ((prevFlat >= 1 && (targBreak || stopJump)) ||
                                 (prevFlat == 0 && (curStop > prevStop + MathMax(ratchetThr, 0.50 * atr))));
            if(discreteStep)
              {
               curSteps  = prevSteps + 1;
               curSignal = 2.0;
              }
           }
        }
     }
   else // prevTrend < 0 (Downtrend)
     {
      double pen         = close[i] - prevStop;
      bool   twoBar      = (close[i] > prevStop + 0.12 * atr && close[i - 1] > prevStop && close[i] > open[i]);
      bool   bullImpulse = (pen > 0.45 * atr * chopScale && close[i] > open[i] && clv >= 0.65);
      bool   flipOk      = youngRegime
                           ? ((pen > 1.50 * atr) || (pen > 0.90 * atr && close[i] > open[i] && clv >= 0.65) || (twoBar && pen > 0.45 * atr && close[i] > close[i - 1]))
                           : (twoBar || bullImpulse || (pen > 0.80 * atr));

      if(flipOk)
        {
         curTrend  = 1;
         curTarget = MathMax(upCandidate, prevUpCand);
         double revOff = (mode == NRTR_MODE_KOPYRKIN_PCT)
                         ? (curTarget * effPctK * 0.01)
                         : (mult * atr * chopScale);
         double origin = MathMin(curTarget, MathMax(prevStop, open[i]));
         curStop   = MathMax(g_point, origin - revOff);
         curSteps  = 0;
         curFlat   = 0;
         curSignal = 1.0;
        }
      else
        {
         bool   advanced   = false;
         bool   stopJump   = false;
         bool   targBreak  = false;
         double stepOff    = (mode == NRTR_MODE_KOPYRKIN_PCT)
                             ? (dnCandidate * effPctK * 0.01)
                             : (mult * atr * chopScale);
         double ratchetThr = (youngRegime || er < 0.30) ? (0.45 * atr) : (0.25 * atr);

         if(mode == NRTR_MODE_STEP_ATR)
           {
            double candStop = ratchDn + stepOff;
            if(srcMode == NRTR_SRC_HIGHLOW)
               candStop = MathMax(candStop, close[i] + g_point);
            bool breakout = ((high[i] < prevTarget) || (srcMode == NRTR_SRC_HIGHLOW && close[i] < prevTarget)) && (regAge >= fakeFlipBars);
            bool ratchet  = (candStop < prevStop - ratchetThr) && (regAge >= fakeFlipBars);
            if(breakout || ratchet)
              {
               curStop   = strictRatchet ? MathMin(prevStop, candStop) : candStop;
               curTarget = MathMin(prevTarget, MathMin(dnCandidate, curStop - stepOff));
               advanced  = true;
               targBreak = breakout;
               stopJump  = (curStop < prevStop - ratchetThr);
              }
            else if(curTarget < curStop - spikeRelaxCap * stepOff && close[i] < prevStop)
              {
               curTarget = MathMin(dnCandidate, curStop - spikeRelaxCap * stepOff);
              }
           }
         else if(mode == NRTR_MODE_CONT_ATR || mode == NRTR_MODE_KOPYRKIN_PCT)
           {
            double candStop = ratchDn + stepOff;
            if(srcMode == NRTR_SRC_HIGHLOW)
               candStop = MathMax(candStop, close[i] + g_point);
            double nextStop = strictRatchet ? MathMin(prevStop, candStop) : candStop;
            if(!strictRatchet || regAge >= fakeFlipBars)
              {
               stopJump  = (nextStop < prevStop - ratchetThr);
               targBreak = (dnCandidate < prevTarget - g_point * 0.1);
               if(stopJump || targBreak)
                  advanced = true;
               curStop = nextStop;
               if(advanced || !strictRatchet)
                  curTarget = strictRatchet ? MathMin(prevTarget, MathMin(dnCandidate, curStop - stepOff))
                                            : MathMin(dnCandidate, curStop - stepOff);
               else if(curTarget < curStop - spikeRelaxCap * stepOff && close[i] < prevStop)
                  curTarget = MathMin(dnCandidate, curStop - spikeRelaxCap * stepOff);
              }
           }
         else // NRTR_MODE_LOOKBACK_ATR
           {
            double candStop = MathMax(rollLow + stepOff, close[i] + g_point);
            double nextStop = strictRatchet ? MathMin(prevStop, candStop) : candStop;
            if(!strictRatchet || regAge >= fakeFlipBars)
              {
               stopJump  = (nextStop < prevStop - ratchetThr);
               targBreak = (dnCandidate < prevTarget - g_point * 0.1);
               if(stopJump || targBreak)
                  advanced = true;
               curStop = nextStop;
               if(advanced || !strictRatchet)
                  curTarget = strictRatchet ? MathMin(prevTarget, MathMin(rollLow, curStop - stepOff))
                                            : MathMin(rollLow, curStop - stepOff);
               else if(curTarget < curStop - spikeRelaxCap * stepOff && close[i] < prevStop)
                  curTarget = MathMin(rollLow, curStop - spikeRelaxCap * stepOff);
              }
           }

         if(advanced)
           {
            curFlat = 0;
            bool dirAligned   = (targBreak || close[i] < open[i]);
            bool discreteStep = dirAligned &&
                                ((prevFlat >= 1 && (targBreak || stopJump)) ||
                                 (prevFlat == 0 && (curStop < prevStop - MathMax(ratchetThr, 0.50 * atr))));
            if(discreteStep)
              {
               curSteps  = prevSteps + 1;
               curSignal = -2.0;
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Sync Persistent Higher Timeframe NRTR Series (Single Pass, O(1)) |
//| Uses timestamp-aligned CopyBuffer + BarsCalculated readiness     |
//| (MQLPASS s3.15) and auto Hybrid-A MTF role split (Rypock HTF).   |
//+------------------------------------------------------------------+
bool NRTR_SyncHtfSeries()
  {
   if(InpHtfPeriod == PERIOD_CURRENT || InpHtfPeriod <= _Period || g_htfAtrHandle == INVALID_HANDLE)
     {
      g_htfCount   = 0;
      g_htfCurOpen = 0;
      g_htfPending = false;
      return false;
     }

   int htfWarmup = MathMax(InpAtrPeriod, InpLookback) + 2;
   int htfBars   = Bars(_Symbol, InpHtfPeriod);
   int req       = (htfBars > 1) ? MathMin(NRTR_HTF_MAX, htfBars - 1) : 600;
   if(req < htfWarmup + 4)
      req = MathMin(NRTR_HTF_MAX, htfWarmup + 64);

   //--- MQLPASS s3.15: request closed HTF bars (shift=1) before checking readiness
   MqlRates rates[];
   ArraySetAsSeries(rates, false);
   int copied = CopyRates(_Symbol, InpHtfPeriod, 1, req, rates);
   if(copied < htfWarmup + 4)
     {
      g_htfPending = true;
      return false;
     }

   datetime curOpenArr[1];
   datetime curOpen = (CopyTime(_Symbol, InpHtfPeriod, 0, 1, curOpenArr) == 1)
                      ? curOpenArr[0]
                      : (rates[copied - 1].time + (datetime)MathMax(60, PeriodSeconds(InpHtfPeriod)));

   //--- Fast O(1) cache hit when no new closed HTF bar has completed
   if(!g_htfPending && g_htfCount == copied && g_htfCount > 0 &&
      g_htfTimes[g_htfCount - 1] == rates[copied - 1].time && g_htfCurOpen == curOpen)
      return false;

   //--- Timestamp-aligned ATR copy prevents 1-bar shift race at new HTF bar open
   double htfAtr[];
   ArraySetAsSeries(htfAtr, false);
   int copiedAtr = CopyBuffer(g_htfAtrHandle, 0, rates[0].time, rates[copied - 1].time, htfAtr);
   int atrCalc   = BarsCalculated(g_htfAtrHandle);
   if(copiedAtr != copied || (htfBars > 0 && atrCalc < htfBars))
     {
      g_htfPending = true;
      return false;
     }

   int      prevCount = g_htfCount;
   datetime prevFirst = (g_htfCount > 0) ? g_htfTimes[0] : 0;

   double htfO[NRTR_HTF_MAX], htfH[NRTR_HTF_MAX], htfL[NRTR_HTF_MAX], htfC[NRTR_HTF_MAX];
   for(int k = 0; k < copied; k++)
     {
      htfO[k]       = rates[k].open;
      htfH[k]       = rates[k].high;
      htfL[k]       = rates[k].low;
      htfC[k]       = rates[k].close;
      g_htfTimes[k] = rates[k].time;
      g_htfTrends[k] = 0.0;
     }

   //--- Auto MTF Role Split (Hybrid-A): Consensus Hybrid runs Rypock Step on HTF
   ENUM_NRTR_MODE htfMode = (InpMode == NRTR_MODE_CONSENSUS_HYBRID) ? NRTR_MODE_STEP_ATR : InpMode;
   double htfPctK = NRTR_EffectivePctK(InpHtfPeriod);

   int    seedIdx = htfWarmup - 1;
   bool   seedUp  = (htfC[seedIdx] >= htfO[seedIdx]);
   double seedExt = (InpExtremeSource == NRTR_SRC_HIGHLOW) ? (seedUp ? htfH[seedIdx] : htfL[seedIdx]) : htfC[seedIdx];
   double atr0    = (htfAtr[seedIdx] > DBL_EPSILON && htfAtr[seedIdx] != EMPTY_VALUE)
                    ? htfAtr[seedIdx]
                    : NRTR_FallbackAtr(seedIdx, InpAtrPeriod, htfH, htfL, htfC);
   if(atr0 <= DBL_EPSILON)
      atr0 = g_point;
   double dist0   = (htfMode == NRTR_MODE_KOPYRKIN_PCT) ? (seedExt * htfPctK * 0.01) : (InpMultiplier * atr0);

   int    trend   = seedUp ? 1 : -1;
   double target  = seedExt;
   double stop    = seedUp ? MathMax(g_point, seedExt - dist0) : (seedExt + dist0);
   int    steps   = 0;
   int    flat    = 0;
   double sig     = 0.0;
   g_htfTrends[seedIdx] = (double)trend;

   for(int k = htfWarmup; k < copied; k++)
     {
      double atr = (htfAtr[k] > DBL_EPSILON && htfAtr[k] != EMPTY_VALUE)
                   ? htfAtr[k]
                   : NRTR_FallbackAtr(k, InpAtrPeriod, htfH, htfL, htfC);
      if(atr <= DBL_EPSILON)
         atr = g_point;

      int    nextTrend  = trend;
      double nextTarget = target;
      double nextStop   = stop;
      int    nextSteps  = steps;
      int    nextFlat   = flat;
      NRTR_StepState(k, seedIdx, htfMode, InpExtremeSource, InpAtrPeriod, InpMultiplier, htfPctK,
                     InpLookback, InpStrictRatchet, InpFakeFlipBars, atr,
                     htfO, htfH, htfL, htfC, g_htfTrends,
                     trend, target, stop, steps, flat,
                     nextTrend, nextTarget, nextStop, nextSteps, nextFlat, sig);

      trend          = nextTrend;
      target         = nextTarget;
      stop           = nextStop;
      steps          = nextSteps;
      flat           = nextFlat;
      g_htfTrends[k] = (double)trend;
     }

   bool wasPending  = g_htfPending;
   bool expandedOld = (prevCount == 0) || (prevFirst > 0 && g_htfTimes[0] < prevFirst);
   g_htfCount       = copied;
   g_htfCurOpen     = curOpen;
   g_htfPending     = false;
   return (wasPending || expandedOld);
  }

//+------------------------------------------------------------------+
//| O(log N) causal lookup of latest CLOSED HTF trend at barTime     |
//+------------------------------------------------------------------+
double NRTR_LookupHtfTrend(const datetime barTime)
  {
   if(g_htfCount <= 0 || barTime < g_htfTimes[0])
      return 0.0;

   //--- Binary search largest idx with g_htfTimes[idx] <= barTime
   int lo = 0, hi = g_htfCount - 1, idx = 0;
   while(lo <= hi)
     {
      int mid = (lo + hi) >> 1;
      if(g_htfTimes[mid] <= barTime)
        {
         idx = mid;
         lo  = mid + 1;
        }
      else
        {
         hi = mid - 1;
        }
     }

   //--- If barTime >= forming HTF bar open, the latest closed HTF bar (g_htfCount - 1) is already closed
   if(idx == g_htfCount - 1 && barTime >= g_htfCurOpen)
      return g_htfTrends[idx];

   //--- Otherwise barTime falls inside HTF bar idx, so causal closed HTF bar is idx - 1
   return (idx > 0) ? g_htfTrends[idx - 1] : 0.0;
  }

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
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
   //--- MQLPASS s7.1: re-apply plot styles on first OnCalculate after chart stored layout
   if(!g_stylesApplied)
     {
      NRTR_ApplyPlotStyles();
      g_stylesApplied = true;
      NRTR_Probe();
     }

   int warmup = MathMax(InpAtrPeriod, MathMax(InpLookback, InpPearsonPeriod)) + 2;
   if(rates_total < warmup + 4)
      return 0;

   bool fullCalc = (prev_calculated <= 0 || prev_calculated > rates_total || g_forceFullRecalc);

   //--- Copy ATR buffer (MQLPASS s3.15: request data before checking BarsCalculated readiness)
   if(fullCalc)
     {
      int copiedAtr = CopyBuffer(g_atrHandle, 0, 0, rates_total, W_Atr);
      if(copiedAtr < rates_total || BarsCalculated(g_atrHandle) < rates_total)
         return 0;
     }
   else
     {
      int startCheck = MathMax(prev_calculated - 1, warmup);
      int needCount  = rates_total - startCheck + 1;
      if(needCount > rates_total)
         needCount = rates_total;
      double tmpAtr[];
      ArraySetAsSeries(tmpAtr, false);
      int copiedAtr = CopyBuffer(g_atrHandle, 0, 0, needCount, tmpAtr);
      if(copiedAtr < needCount || BarsCalculated(g_atrHandle) < rates_total)
         return prev_calculated;
      int base = rates_total - needCount;
      for(int j = 0; j < needCount; j++)
         W_Atr[base + j] = tmpAtr[j];
     }

   //--- Hoist round-trip commission cost once per OnCalculate
   g_commCost = 0.0;
   if(InpCommissionLot > 0.0)
     {
      double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      if(ts > DBL_EPSILON && tv > DBL_EPSILON)
         g_commCost = InpCommissionLot * ts / tv;
     }

   //--- Sync persistent HTF series once (triggers backfill if HTF just finished loading)
   bool htfJustSynced = NRTR_SyncHtfSeries();
   if(htfJustSynced && !fullCalc && g_htfCount > 0)
     {
      for(int k = warmup; k < rates_total; k++)
         B_HtfTrend[k] = NRTR_LookupHtfTrend(time[k]);
      g_planDirty = true;
     }

   double         effPctK  = NRTR_EffectivePctK(_Period);
   ENUM_NRTR_MODE execMode = (InpMode == NRTR_MODE_CONSENSUS_HYBRID) ? NRTR_MODE_LOOKBACK_ATR : InpMode;
   bool           isHybrid = (InpMode == NRTR_MODE_CONSENSUS_HYBRID);

   int start;
   if(fullCalc)
     {
      g_forceFullRecalc = false;
      g_planDirty       = true;
      g_statBarTime     = 0;
      ArrayInitialize(B_CloudA,       EMPTY_VALUE);
      ArrayInitialize(B_CloudB,       EMPTY_VALUE);
      ArrayInitialize(K_UpO,          EMPTY_VALUE);
      ArrayInitialize(K_UpH,          EMPTY_VALUE);
      ArrayInitialize(K_UpL,          EMPTY_VALUE);
      ArrayInitialize(K_UpC,          EMPTY_VALUE);
      ArrayInitialize(K_DnO,          EMPTY_VALUE);
      ArrayInitialize(K_DnH,          EMPTY_VALUE);
      ArrayInitialize(K_DnL,          EMPTY_VALUE);
      ArrayInitialize(K_DnC,          EMPTY_VALUE);
      ArrayInitialize(K_DjO,          EMPTY_VALUE);
      ArrayInitialize(K_DjH,          EMPTY_VALUE);
      ArrayInitialize(K_DjL,          EMPTY_VALUE);
      ArrayInitialize(K_DjC,          EMPTY_VALUE);
      ArrayInitialize(B_BarO,         EMPTY_VALUE);
      ArrayInitialize(B_BarH,         EMPTY_VALUE);
      ArrayInitialize(B_BarL,         EMPTY_VALUE);
      ArrayInitialize(B_BarC,         EMPTY_VALUE);
      ArrayInitialize(B_BarCol,       0.0);
      ArrayInitialize(B_LineC,        EMPTY_VALUE);
      ArrayInitialize(B_LongCeiling,  EMPTY_VALUE);
      ArrayInitialize(B_LongSupport,  EMPTY_VALUE);
      ArrayInitialize(B_ShortResist,  EMPTY_VALUE);
      ArrayInitialize(B_ShortFloor,   EMPTY_VALUE);
      ArrayInitialize(B_LongMid,      EMPTY_VALUE);
      ArrayInitialize(B_ShortMid,     EMPTY_VALUE);
      ArrayInitialize(B_FlipUp,       EMPTY_VALUE);
      ArrayInitialize(B_FlipDn,       EMPTY_VALUE);
      ArrayInitialize(B_StepUp,       EMPTY_VALUE);
      ArrayInitialize(B_StepDn,       EMPTY_VALUE);
      ArrayInitialize(B_Trend,        EMPTY_VALUE);
      ArrayInitialize(B_ActiveStop,   EMPTY_VALUE);
      ArrayInitialize(B_ActiveTarget, EMPTY_VALUE);
      ArrayInitialize(B_Signal,       0.0);
      ArrayInitialize(B_StepCount,    0.0);
      ArrayInitialize(B_FlatBars,     0.0);
      ArrayInitialize(B_WidthAtr,     0.0);
      ArrayInitialize(B_PearsonR,     0.0);
      ArrayInitialize(B_HtfTrend,     0.0);
      ArrayInitialize(B_QuietPays,    EMPTY_VALUE);
      ArrayInitialize(B_CostRatio,    EMPTY_VALUE);
      ArrayInitialize(B_CostRank,     EMPTY_VALUE);
      ArrayInitialize(B_Consensus,    0.0);
      ArrayInitialize(W_GateTrend,    EMPTY_VALUE);
      ArrayInitialize(W_GateTarget,   EMPTY_VALUE);
      ArrayInitialize(W_GateStop,     EMPTY_VALUE);
      ArrayInitialize(W_GateSteps,    0.0);
      ArrayInitialize(W_GateFlat,     0.0);

      start = warmup;

      //--- Check whether broker records spread over recent 1,000-bar window (MQLPASS s6.8)
      int spFrom = MathMax(start, rates_total - NRTR_QUIET_BARS);
      int zeros = 0, counted = 0;
      for(int k = spFrom; k < rates_total; k++)
        {
         counted++;
         if(spread[k] <= 0)
            zeros++;
        }
      g_spreadKnown = (counted == 0) || (zeros * 2 < counted);

      //--- Seed bar (start - 1) AFTER CopyBuffer has populated W_Atr
      int    seedIdx = start - 1;
      double seedAtr = (W_Atr[seedIdx] > DBL_EPSILON && W_Atr[seedIdx] != EMPTY_VALUE)
                       ? W_Atr[seedIdx]
                       : NRTR_FallbackAtr(seedIdx, InpAtrPeriod, high, low, close);
      if(seedAtr <= DBL_EPSILON)
         seedAtr = g_point * 10.0;

      bool   seedUp  = (close[seedIdx] >= open[seedIdx]);
      double seedExt = (InpExtremeSource == NRTR_SRC_HIGHLOW)
                       ? (seedUp ? high[seedIdx] : low[seedIdx])
                       : close[seedIdx];
      double seedOff = (execMode == NRTR_MODE_KOPYRKIN_PCT)
                       ? (seedExt * effPctK * 0.01)
                       : (InpMultiplier * seedAtr);

      if(seedUp)
        {
         B_Trend[seedIdx]        = 1.0;
         B_ActiveTarget[seedIdx] = seedExt;
         B_ActiveStop[seedIdx]   = MathMax(g_point, seedExt - seedOff);
         B_Consensus[seedIdx]    = 1.0;
         if(InpShowTargets) B_LongCeiling[seedIdx] = B_ActiveTarget[seedIdx];
         if(InpShowStops)   B_LongSupport[seedIdx] = B_ActiveStop[seedIdx];
         if(InpShowMidline) B_LongMid[seedIdx]     = (B_ActiveTarget[seedIdx] + B_ActiveStop[seedIdx]) * 0.5;
         NRTR_AssignCloud(seedIdx, 1, B_ActiveTarget[seedIdx], B_ActiveStop[seedIdx]);
        }
      else
        {
         B_Trend[seedIdx]        = -1.0;
         B_ActiveTarget[seedIdx] = seedExt;
         B_ActiveStop[seedIdx]   = seedExt + seedOff;
         B_Consensus[seedIdx]    = -1.0;
         if(InpShowTargets) B_ShortFloor[seedIdx]  = B_ActiveTarget[seedIdx];
         if(InpShowStops)   B_ShortResist[seedIdx] = B_ActiveStop[seedIdx];
         if(InpShowMidline) B_ShortMid[seedIdx]    = (B_ActiveStop[seedIdx] + B_ActiveTarget[seedIdx]) * 0.5;
         NRTR_AssignCloud(seedIdx, -1, B_ActiveTarget[seedIdx], B_ActiveStop[seedIdx]);
        }

      //--- Parallel Rypock Step confirmation gate starts from the exact same seed state
      W_GateTrend[seedIdx]  = B_Trend[seedIdx];
      W_GateTarget[seedIdx] = B_ActiveTarget[seedIdx];
      W_GateStop[seedIdx]   = B_ActiveStop[seedIdx];
      W_GateSteps[seedIdx]  = 0.0;
      W_GateFlat[seedIdx]   = 0.0;

      NRTR_DrawPriceOverCloud(seedIdx, open, high, low, close);
     }
   else
     {
      start = MathMax(prev_calculated - 1, warmup);
     }

   //--- Main bar loop: every bar i derives strictly from immutable bar i-1 (MQLPASS s3 Block 10)
   for(int i = start; i < rates_total && !IsStopped(); i++)
     {
      bool isFormingBar     = (i == rates_total - 1);
      bool allowStateChange = (!InpCloseConfirm || !isFormingBar);

      double atr = (W_Atr[i] > DBL_EPSILON && W_Atr[i] != EMPTY_VALUE)
                   ? W_Atr[i]
                   : NRTR_FallbackAtr(i, InpAtrPeriod, high, low, close);
      if(atr <= DBL_EPSILON)
         atr = g_point;

      int    prevTrend  = (B_Trend[i - 1] >= 0.0) ? 1 : -1;
      double prevTarget = B_ActiveTarget[i - 1];
      double prevStop   = B_ActiveStop[i - 1];
      int    prevSteps  = (int)MathRound(B_StepCount[i - 1]);
      int    prevFlat   = (int)MathRound(B_FlatBars[i - 1]);

      int    curTrend   = prevTrend;
      double curTarget  = prevTarget;
      double curStop    = prevStop;
      int    curSteps   = prevSteps;
      int    curFlat    = prevFlat + 1;
      double curSignal  = 0.0;

      if(allowStateChange)
        {
         NRTR_StepState(i, warmup - 1, execMode, InpExtremeSource, InpAtrPeriod, InpMultiplier,
                        effPctK, InpLookback, InpStrictRatchet, InpFakeFlipBars, atr,
                        open, high, low, close, B_Trend,
                        prevTrend, prevTarget, prevStop, prevSteps, prevFlat,
                        curTrend, curTarget, curStop, curSteps, curFlat, curSignal);
        }

      //--- Mode 4 (Consensus Hybrid): parallel Rypock Step confirmation gate strictly from i-1
      int    gateTrend  = curTrend;
      double gateTarget = curTarget;
      double gateStop   = curStop;
      int    gateSteps  = curSteps;
      int    gateFlat   = curFlat;
      double gateSignal = 0.0;

      if(isHybrid)
        {
         int    pGateTrend  = (W_GateTrend[i - 1] >= 0.0) ? 1 : -1;
         double pGateTarget = W_GateTarget[i - 1];
         double pGateStop   = W_GateStop[i - 1];
         int    pGateSteps  = (int)MathRound(W_GateSteps[i - 1]);
         int    pGateFlat   = (int)MathRound(W_GateFlat[i - 1]);

         gateTrend  = pGateTrend;
         gateTarget = pGateTarget;
         gateStop   = pGateStop;
         gateSteps  = pGateSteps;
         gateFlat   = pGateFlat + 1;

         if(allowStateChange)
           {
            NRTR_StepState(i, warmup - 1, NRTR_MODE_STEP_ATR, InpExtremeSource, InpAtrPeriod, InpMultiplier,
                           effPctK, InpLookback, InpStrictRatchet, InpFakeFlipBars, atr,
                           open, high, low, close, W_GateTrend,
                           pGateTrend, pGateTarget, pGateStop, pGateSteps, pGateFlat,
                           gateTrend, gateTarget, gateStop, gateSteps, gateFlat, gateSignal);
           }
        }

      W_GateTrend[i]  = (double)gateTrend;
      W_GateTarget[i] = gateTarget;
      W_GateStop[i]   = gateStop;
      W_GateSteps[i]  = (double)gateSteps;
      W_GateFlat[i]   = (double)gateFlat;

      //--- Store state & published EA buffers
      B_Trend[i]        = (double)curTrend;
      B_ActiveTarget[i] = curTarget;
      B_ActiveStop[i]   = curStop;
      B_Signal[i]       = curSignal;
      B_StepCount[i]    = (double)curSteps;
      B_FlatBars[i]     = (double)curFlat;
      B_Consensus[i]    = isHybrid ? ((curTrend == gateTrend) ? (double)curTrend : 0.0) : (double)curTrend;

      double upper = (curTrend > 0) ? curTarget : curStop;
      double lower = (curTrend > 0) ? curStop   : curTarget;
      double width = MathMax(0.0, upper - lower);
      B_WidthAtr[i] = (atr > DBL_EPSILON) ? (width / atr) : 0.0;
      B_PearsonR[i] = NRTR_CalcPearsonR(i, InpPearsonPeriod, close);

      //--- Quiet Market Gate (MQLPASS s6.2 & s6.8: exact deterministic 1,000-bar rank, stepK = 1)
      double cost  = NRTR_RoundTripCost(i, spread);
      double ratio = (cost > DBL_EPSILON) ? (atr / cost) : 0.0;
      B_CostRatio[i] = ratio;

      double rank = 1.0;
      if(i > warmup)
        {
         int from = MathMax(warmup, i - NRTR_QUIET_BARS);
         int seen = 0, below = 0;
         for(int k = from; k < i; k++)
           {
            double rk = B_CostRatio[k];
            if(rk == EMPTY_VALUE)
               continue;
            seen++;
            if(rk < ratio)
               below++;
           }
         rank = (seen > 0) ? ((double)below / seen) : 1.0;
        }
      B_CostRank[i] = rank;

      bool costed      = (g_spreadKnown || g_commCost > DBL_EPSILON);
      bool floorActive = (InpQuietFloor > 0.0 && costed);
      bool gateActive  = (InpQuietPct > 0 || floorActive);
      bool pays        = true;
      if(InpQuietPct > 0)
         pays = (rank >= InpQuietPct * 0.01);
      if(floorActive)
         pays = pays && (ratio >= InpQuietFloor);
      B_QuietPays[i] = gateActive ? (pays ? 1.0 : 0.0) : -1.0;

      //--- Higher Timeframe Trend buffer (O(log N) causal closed-HTF lookup across full chart)
      B_HtfTrend[i] = (g_htfCount > 0) ? NRTR_LookupHtfTrend(time[i]) : 0.0;

      //--- Assign Visual Channel Plots (write EMPTY_VALUE when hidden so Y-scale never distorts, MQLPASS s3 Block 10)
      B_FlipUp[i] = EMPTY_VALUE;
      B_FlipDn[i] = EMPTY_VALUE;
      B_StepUp[i] = EMPTY_VALUE;
      B_StepDn[i] = EMPTY_VALUE;

      if(curTrend > 0)
        {
         B_LongCeiling[i] = InpShowTargets ? curTarget : EMPTY_VALUE;
         B_LongSupport[i] = InpShowStops   ? curStop   : EMPTY_VALUE;
         B_ShortResist[i] = EMPTY_VALUE;
         B_ShortFloor[i]  = EMPTY_VALUE;
         B_LongMid[i]     = InpShowMidline ? ((curTarget + curStop) * 0.5) : EMPTY_VALUE;
         B_ShortMid[i]    = EMPTY_VALUE;
         NRTR_AssignCloud(i, 1, curTarget, curStop);

         if(InpShowFlipArrows && curSignal == 1.0)
            B_FlipUp[i] = curStop;
         else if(InpShowStepDots && curSignal == 2.0)
            B_StepUp[i] = curTarget;
        }
      else
        {
         B_LongCeiling[i] = EMPTY_VALUE;
         B_LongSupport[i] = EMPTY_VALUE;
         B_ShortResist[i] = InpShowStops   ? curStop   : EMPTY_VALUE;
         B_ShortFloor[i]  = InpShowTargets ? curTarget : EMPTY_VALUE;
         B_LongMid[i]     = EMPTY_VALUE;
         B_ShortMid[i]    = InpShowMidline ? ((curStop + curTarget) * 0.5) : EMPTY_VALUE;
         NRTR_AssignCloud(i, -1, curTarget, curStop);

         if(InpShowFlipArrows && curSignal == -1.0)
            B_FlipDn[i] = curStop;
         else if(InpShowStepDots && curSignal == -2.0)
            B_StepDn[i] = curTarget;
        }

      NRTR_DrawPriceOverCloud(i, open, high, low, close);
     }

   //--- Never commit partial buffers or update UI if stopped mid-loop
   if(IsStopped())
      return 0;

   //--- Snapshot latest calculated coordinates for closed-market Probe / OnChartEvent / Repair
   int evalIdx     = (rates_total >= 2) ? (rates_total - 2) : (rates_total - 1);
   g_lastCalcTotal = rates_total;
   g_lastBarTime   = time[rates_total - 1];
   g_lastEvalIdx   = evalIdx;
   g_lastEvalTime  = time[evalIdx];
   g_lastEvalClose = close[evalIdx];

   //--- Closed-bar alerts (chart-attached live/visual instances only)
   NRTR_CheckAlerts(rates_total, prev_calculated, time, close);

   if(g_onChart)
     {
      //--- 1. Dashboard Panel FIRST so panel bounds (g_panelW/H/ox/oy) are known for Trade Plan de-collision
      if(InpShowPanel && (fullCalc || htfJustSynced || !g_panelBuilt || time[evalIdx] != g_lastPanelBar))
        {
         NRTR_PanelUpdateAt(evalIdx, time[evalIdx], close[evalIdx]);
         g_lastPanelBar = time[evalIdx];
        }

      //--- 2. Price Tags (automatically suppressed when Trade Plan is active)
      int tagIdx = InpCloseConfirm ? evalIdx : (rates_total - 1);
      if(InpShowPriceTags && !InpShowTradePlan)
        {
         bool   tUp    = (B_Trend[tagIdx] > 0.0);
         double curTop = tUp ? B_ActiveTarget[tagIdx] : B_ActiveStop[tagIdx];
         double curBot = tUp ? B_ActiveStop[tagIdx]   : B_ActiveTarget[tagIdx];
         bool tagChanged = (time[rates_total - 1] != g_lastTagTime || tagIdx != g_lastTagIdx ||
                            curTop != g_lastTagTopPx || curBot != g_lastTagBotPx || g_chartScale != g_lastTagScale);
         g_lastTagTime = time[rates_total - 1];
         g_lastTagIdx  = tagIdx;
         if(tagChanged)
           {
            NRTR_UpdatePriceTags(time[rates_total - 1], tagIdx);
            g_lastTagTopPx = curTop;
            g_lastTagBotPx = curBot;
            g_lastTagScale = g_chartScale;
           }
        }
      else
        {
         if(ObjectFind(0, g_instPrefix + "TAG_TOP") >= 0) ObjectDelete(0, g_instPrefix + "TAG_TOP");
         if(ObjectFind(0, g_instPrefix + "TAG_BOT") >= 0) ObjectDelete(0, g_instPrefix + "TAG_BOT");
        }

      //--- 3. Trade Plan Overlay (causal simulation + pixel de-collision against Panel)
      if(InpShowTradePlan)
        {
         if(g_planDirty || time[rates_total - 1] != g_lastPlanBar)
           {
            NRTR_UpdateTradePlanCore(rates_total, 0, rates_total, time, open, high, low, close);
            g_lastPlanBar = time[rates_total - 1];
            g_planDirty   = false;
           }
        }
     }

   return rates_total;
  }

//+------------------------------------------------------------------+
//| Closed-bar Alert Dispatcher (never fires on history attach)      |
//+------------------------------------------------------------------+
void NRTR_SendAlert(const string detail)
  {
   if(!InpAlertPopup && !InpAlertPush && !InpAlertEmail)
      return;
   string tfStr = StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7);
   string msg   = StringFormat("NRTR Channel %s %s: %s", _Symbol, tfStr, detail);
   if(InpAlertPopup) Alert(msg);
   if(InpAlertPush)  SendNotification(msg);
   if(InpAlertEmail) SendMail("NRTR Channel " + _Symbol + " " + tfStr, msg);
  }

void NRTR_CheckAlerts(const int rates_total, const int prev_calculated,
                      const datetime &time[], const double &close[])
  {
   if(MQLInfoInteger(MQL_OPTIMIZATION))
      return;
   int last = rates_total - 2; // Last closed bar
   if(last < 4 || B_Trend[last] == EMPTY_VALUE)
      return;
   if(prev_calculated <= 0 || prev_calculated > rates_total || g_lastAlertBar == 0)
     {
      g_lastAlertBar = time[last];
      return;
     }
   if(!g_onChart)
      return;
   if(time[last] <= g_lastAlertBar)
      return;
   g_lastAlertBar = time[last];

   double sig = B_Signal[last];
   if(InpAlertFlip && (sig == 1.0 || sig == -1.0))
     {
      NRTR_SendAlert(StringFormat("Trend flipped %s at %s (Stop %s, Target %s)",
                                  (sig > 0.0) ? "LONG" : "SHORT",
                                  DoubleToString(close[last], g_digits),
                                  DoubleToString(B_ActiveStop[last], g_digits),
                                  DoubleToString(B_ActiveTarget[last], g_digits)));
     }
   else if(InpAlertStep && (sig == 2.0 || sig == -2.0))
     {
      NRTR_SendAlert(StringFormat("Channel stepped %s (#%d) to Target %s, Stop %s",
                                  (sig > 0.0) ? "UP" : "DOWN",
                                  (int)MathRound(B_StepCount[last]),
                                  DoubleToString(B_ActiveTarget[last], g_digits),
                                  DoubleToString(B_ActiveStop[last], g_digits)));
     }
  }

//+------------------------------------------------------------------+
//| Right-edge price badges (instance-prefixed, MQLPASS s3 Block 2)  |
//+------------------------------------------------------------------+
void NRTR_SetPriceTag(const string name, const datetime t, const double price, const color clr)
  {
   if(price == EMPTY_VALUE || price <= 0.0)
     {
      if(ObjectFind(0, name) >= 0)
         ObjectDelete(0, name);
      return;
     }
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_ARROW_RIGHT_PRICE, 0, t, price);
      ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 0);
     }
   else
     {
      ObjectMove(0, name, 0, t, price);
     }
   int width = (g_chartScale > 1) ? 2 : 1;
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
  }

void NRTR_UpdatePriceTags(const datetime barTime, const int idx)
  {
   if(idx < 0 || idx >= ArraySize(B_Trend) || B_Trend[idx] == EMPTY_VALUE)
      return;
   bool  isUp   = (B_Trend[idx] > 0.0);
   color topCol = isUp ? InpLongCeilingCol : InpShortResistCol;
   color botCol = isUp ? InpLongSupportCol : InpShortFloorCol;
   double topLv = isUp ? B_ActiveTarget[idx] : B_ActiveStop[idx];
   double botLv = isUp ? B_ActiveStop[idx]   : B_ActiveTarget[idx];

   if(InpShowTradePlan)
     {
      NRTR_SetPriceTag(g_instPrefix + "TAG_TOP", barTime, EMPTY_VALUE, topCol);
      NRTR_SetPriceTag(g_instPrefix + "TAG_BOT", barTime, EMPTY_VALUE, botCol);
      return;
     }

   bool showTop = isUp ? InpShowTargets : InpShowStops;
   bool showBot = isUp ? InpShowStops   : InpShowTargets;
   NRTR_SetPriceTag(g_instPrefix + "TAG_TOP", barTime, showTop ? topLv : EMPTY_VALUE, topCol);
   NRTR_SetPriceTag(g_instPrefix + "TAG_BOT", barTime, showBot ? botLv : EMPTY_VALUE, botCol);
  }

//+------------------------------------------------------------------+
//| Institutional 4-Stage Trade Plan Overlay & De-Collision Engine   |
//+------------------------------------------------------------------+
bool NRTR_IsLightBg()
  {
   int bi   = (int)g_bg;
   int r    = bi & 0xFF;
   int g    = (bi >> 8) & 0xFF;
   int b    = (bi >> 16) & 0xFF;
   int luma = (299 * r + 587 * g + 114 * b) / 1000;
   return (luma > 140);
  }
double NRTR_RetraceFrac()
  {
   if(InpEntryRetrace == NRTR_ENTRY_FIB_618) return 0.618;
   if(InpEntryRetrace == NRTR_ENTRY_FIB_382) return 0.382;
   return 0.500;
  }
string NRTR_RetraceTag()
  {
   if(InpEntryRetrace == NRTR_ENTRY_FIB_618) return "61.8%";
   if(InpEntryRetrace == NRTR_ENTRY_FIB_382) return "38.2%";
   return "MID";
  }
void NRTR_DrawPlanDot(const string id, const datetime t, const double price,
                      const int code, const color clr, const string tooltipText)
  {
   string nm = g_instPrefix + "PLAN_D_" + id;
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_ARROW, 0, t, price);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
     }
   else
     {
      ObjectMove(0, nm, 0, t, price);
     }
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE, code);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 2);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP, tooltipText);
  }

void NRTR_DrawPlanLine(const int slot, const datetime t1, const datetime t2,
                       const double price, const color clr, const ENUM_LINE_STYLE style)
  {
   string ln = g_instPrefix + "PLAN_L_" + IntegerToString(slot);
   if(price == EMPTY_VALUE || price <= 0.0)
     {
      ObjectDelete(0, ln);
      return;
     }
   if(ObjectFind(0, ln) < 0)
     {
      ObjectCreate(0, ln, OBJ_TREND, 0, t1, price, t2, price);
      ObjectSetInteger(0, ln, OBJPROP_RAY_LEFT, false);
      ObjectSetInteger(0, ln, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, ln, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, ln, OBJPROP_HIDDEN, true);
     }
   else
     {
      ObjectMove(0, ln, 0, t1, price);
      ObjectMove(0, ln, 1, t2, price);
     }
   color rayCol = NRTR_Tint(clr, NRTR_IsLightBg() ? 66 : 52);
   ObjectSetInteger(0, ln, OBJPROP_RAY_RIGHT, true);
   ObjectSetInteger(0, ln, OBJPROP_BACK, true);
   ObjectSetInteger(0, ln, OBJPROP_COLOR, rayCol);
   ObjectSetInteger(0, ln, OBJPROP_STYLE, style);
   ObjectSetInteger(0, ln, OBJPROP_WIDTH, 1);
  }

void NRTR_LayoutPlanLabels()
  {
   if(!g_onChart || !InpShowTradePlan || g_planCount <= 0)
      return;

   if(g_chartW <= 100 || g_chartH <= 100)
      NRTR_ReadChart();

   double pMin    = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   double pMax    = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   int    fSize   = (int)MathMax(7, MathMin(14, InpPlanFont));
   double pxPerPt = MathMax(96, (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI)) / 72.0;
   int    badgeH  = (int)MathMax(16, MathRound(fSize * pxPerPt * 1.55));
   int    minGap  = badgeH + 3;
   int    halfH   = badgeH / 2;

   int yTarget[4];
   int ord[4];
   for(int m = 0; m < g_planCount; m++)
     {
      ord[m] = m;
      int xPx = 0, yPx = 0;
      if(g_planAnchorTime > 0 && ChartTimePriceToXY(0, 0, g_planAnchorTime, g_planPrices[m], xPx, yPx))
        {
         yTarget[m] = yPx - halfH;
        }
      else if(pMax > pMin)
        {
         double frac = (pMax - g_planPrices[m]) / (pMax - pMin);
         yTarget[m] = (int)MathRound(frac * g_chartH) - halfH;
        }
      else
        {
         yTarget[m] = 60 + m * minGap;
        }
      yTarget[m] = MathMax(14, MathMin(MathMax(24, g_chartH - badgeH - 8), yTarget[m]));
     }

   // Sort indices top-to-bottom (ascending Y pixel coordinate)
   for(int a = 0; a < g_planCount - 1; a++)
     {
      for(int b = a + 1; b < g_planCount; b++)
        {
         if(yTarget[ord[b]] < yTarget[ord[a]])
           {
            int tmp = ord[a];
            ord[a]  = ord[b];
            ord[b]  = tmp;
           }
        }
     }

   // 2-Pass Vertical Pixel De-Collision Solver (preserves vertical spacing even on short charts)
   for(int a = 1; a < g_planCount; a++)
     {
      int prevIdx = ord[a - 1];
      int curIdx  = ord[a];
      if(yTarget[curIdx] < yTarget[prevIdx] + minGap)
         yTarget[curIdx] = yTarget[prevIdx] + minGap;
     }

   int maxBottomY = MathMax(10 + (g_planCount - 1) * minGap, g_chartH - badgeH - 8);
   if(yTarget[ord[g_planCount - 1]] > maxBottomY)
      yTarget[ord[g_planCount - 1]] = maxBottomY;

   for(int a = g_planCount - 2; a >= 0; a--)
     {
      int nextIdx = ord[a + 1];
      int curIdx  = ord[a];
      if(yTarget[curIdx] > yTarget[nextIdx] - minGap)
         yTarget[curIdx] = MathMax(10 + a * minGap, yTarget[nextIdx] - minGap);
     }

   // Compute pill widths/X coordinates and resolve Dashboard Panel collision BEFORE render
   int  pillWArr[4], pillXArr[4];
   bool needVertReSolve = false;
   bool pushedAbove     = false;
   for(int a = 0; a < g_planCount; a++)
     {
      int m = ord[a];
      int tw = NRTR_TextW(g_planTexts[m], NRTR_F_DATA, fSize);
      pillWArr[m] = tw + 12;
      pillXArr[m] = MathMax(8, g_chartW - pillWArr[m] - 4);
      if(InpShowPanel && g_panelBuilt && g_panelW > 0)
        {
         bool xOverlap = (pillXArr[m] < g_ox + g_panelW + 6) && (pillXArr[m] + pillWArr[m] > g_ox - 6);
         bool yOverlap = (yTarget[m] + badgeH > g_oy - 4) && (yTarget[m] < g_oy + g_panelH + 4);
         if(xOverlap && yOverlap)
           {
            if(g_ox - pillWArr[m] - 8 >= 8)
               pillXArr[m] = g_ox - pillWArr[m] - 8;
            else
              {
               int belowY = g_oy + g_panelH + 6 + a * minGap;
               int aboveY = g_oy - 6 - (g_planCount - a) * minGap;
               if(belowY + badgeH <= g_chartH - 4)
                  yTarget[m] = belowY;
               else if(aboveY >= 8)
                 {
                  yTarget[m]  = aboveY;
                  pushedAbove = true;
                 }
               needVertReSolve = true;
              }
           }
        }
     }
   if(needVertReSolve)
     {
      int topCap = pushedAbove ? MathMin(maxBottomY, g_oy - badgeH - 6) : maxBottomY;
      for(int a = 1; a < g_planCount; a++)
        {
         int prevIdx = ord[a - 1], curIdx = ord[a];
         if(yTarget[curIdx] < yTarget[prevIdx] + minGap)
            yTarget[curIdx] = yTarget[prevIdx] + minGap;
        }
      if(yTarget[ord[g_planCount - 1]] > topCap)
         yTarget[ord[g_planCount - 1]] = topCap;
      for(int a = g_planCount - 2; a >= 0; a--)
        {
         int nextIdx = ord[a + 1], curIdx = ord[a];
         if(yTarget[curIdx] > yTarget[nextIdx] - minGap)
            yTarget[curIdx] = MathMax(10 + a * minGap, yTarget[nextIdx] - minGap);
        }
     }

   // Render backing pills FIRST (MQLPASS s3 Block 7 draw order) + hide unused slots via OBJ_NO_PERIODS
   for(int m = 0; m < 4; m++)
     {
      string bg = g_instPrefix + "PLAN_BG_" + IntegerToString(m);
      string tx = g_instPrefix + "PLAN_T_"  + IntegerToString(m);
      if(m >= g_planCount)
        {
         if(ObjectFind(0, bg) >= 0) NRTR_ShowObj(bg, false);
         if(ObjectFind(0, tx) >= 0) NRTR_ShowObj(tx, false);
         continue;
        }
      if(ObjectFind(0, tx) >= 0 && ObjectGetInteger(0, tx, OBJPROP_TYPE) != OBJ_LABEL)
         ObjectDelete(0, tx);

      // Ensure BG is created before TX so text is never occluded by its own pill
      if(ObjectFind(0, bg) < 0)
        {
         if(ObjectFind(0, tx) >= 0)
            ObjectDelete(0, tx);
         ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bg, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
         ObjectSetInteger(0, bg, OBJPROP_BACK, false);
         ObjectSetInteger(0, bg, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, bg, OBJPROP_SELECTED, false);
         ObjectSetInteger(0, bg, OBJPROP_HIDDEN, true);
        }
      if(ObjectFind(0, tx) < 0)
        {
         ObjectCreate(0, tx, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, tx, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, tx, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
         ObjectSetString (0, tx, OBJPROP_FONT, NRTR_F_DATA);
         ObjectSetInteger(0, tx, OBJPROP_BACK, false);
         ObjectSetInteger(0, tx, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, tx, OBJPROP_SELECTED, false);
         ObjectSetInteger(0, tx, OBJPROP_HIDDEN, true);
        }

      int pillW = pillWArr[m];
      int pillX = pillXArr[m];
      int pillY = yTarget[m];

      bool  lightPill = NRTR_IsLightBg();
      color pillBg    = NRTR_Tint(g_planCols[m], lightPill ? 10 : 18);
      color pillEdge  = NRTR_Tint(g_planCols[m], lightPill ? 50 : 62);

      NRTR_ShowObj(bg, true);
      NRTR_ShowObj(tx, true);

      ObjectSetInteger(0, bg, OBJPROP_XDISTANCE, pillX);
      ObjectSetInteger(0, bg, OBJPROP_YDISTANCE, pillY);
      ObjectSetInteger(0, bg, OBJPROP_XSIZE, pillW);
      ObjectSetInteger(0, bg, OBJPROP_YSIZE, badgeH);
      ObjectSetInteger(0, bg, OBJPROP_BGCOLOR, pillBg);
      ObjectSetInteger(0, bg, OBJPROP_COLOR, pillEdge);

      ObjectSetInteger(0, tx, OBJPROP_FONTSIZE, fSize);
      ObjectSetInteger(0, tx, OBJPROP_XDISTANCE, pillX + 6);
      ObjectSetInteger(0, tx, OBJPROP_YDISTANCE, pillY + 2);
      ObjectSetString (0, tx, OBJPROP_TEXT, g_planTexts[m]);
      ObjectSetInteger(0, tx, OBJPROP_COLOR, g_planCols[m]);
     }
  }

void NRTR_UpdateTradePlanCore(const int totalBars, const int baseOffset, const int count,
                              const datetime &time[], const double &open[], const double &high[],
                              const double &low[], const double &close[])
  {
   int evalIdx = (totalBars >= 2) ? (totalBars - 2) : (totalBars - 1);
   if(evalIdx < 10 || evalIdx >= ArraySize(B_Trend) || B_Trend[evalIdx] == EMPTY_VALUE)
      return;
   if(evalIdx - baseOffset < 1 || (totalBars - 1 - baseOffset) >= count)
      return;

   // Suppress TAG_TOP / TAG_BOT boxes and sweep historical plan markers so zero orphan dots accumulate
   if(ObjectFind(0, g_instPrefix + "TAG_TOP") >= 0) ObjectDelete(0, g_instPrefix + "TAG_TOP");
   if(ObjectFind(0, g_instPrefix + "TAG_BOT") >= 0) ObjectDelete(0, g_instPrefix + "TAG_BOT");
   ObjectsDeleteAll(0, g_instPrefix + "PLAN_B_");
   ObjectsDeleteAll(0, g_instPrefix + "PLAN_D_");

   // High-contrast dark/light palettes (all light badges >= 5.0:1 WCAG AA contrast)
   bool  lightBg  = NRTR_IsLightBg();
   color colCyan  = lightBg ? C'3,105,161'  : C'56,189,248';
   color colAmber = lightBg ? C'146,64,14'  : C'251,191,36';
   color colGreen = lightBg ? C'6,95,70'    : C'52,211,153';
   color colPurp  = lightBg ? C'109,40,217' : C'192,132,252';
   color colRed   = lightBg ? C'190,18,60'  : C'244,63,94';

   int warmup   = MathMax(InpAtrPeriod, MathMax(InpLookback, InpPearsonPeriod)) + 2;
   int minScan  = MathMax(MathMax(4, warmup - 1), baseOffset + 1);
   int scanFrom = MathMax(minScan, evalIdx - 260);
   while(scanFrom > minScan && B_Trend[scanFrom] == B_Trend[scanFrom - 1])
      scanFrom--;

   double retFrac     = NRTR_RetraceFrac();
   string retTag      = NRTR_RetraceTag();
   string retTipLabel = (InpEntryRetrace == NRTR_ENTRY_MID_50) ? "50% Midline" : (retTag + " Fib");

   bool   inTrade     = false;
   bool   tradeDone   = false;
   bool   tp1Hit      = false;
   double entryPx     = 0.0;
   double initStopPx  = 0.0;
   double riskDist    = 0.0;
   double tp1RVal     = 0.0;
   double closedRegR  = 0.0;
   int    regId       = 0;

   for(int k = scanFrom; k <= evalIdx; k++)
     {
      if(B_Trend[k] == EMPTY_VALUE)
         continue;
      int ki = k - baseOffset;

      //--- Initialize the first regime boundary on scanFrom
      if(k == scanFrom || B_Trend[k - 1] == EMPTY_VALUE)
        {
         regId = (int)(time[ki] / 60);
         continue;
        }

      //--- STEP A: Strictly causal intra-bar k execution using ONLY bar k-1 state (zero close-of-bar lookahead)
      bool   prevUp = (B_Trend[k - 1] > 0.0);
      double stop   = B_ActiveStop[k - 1];
      double targ   = B_ActiveTarget[k - 1];
      double chanW  = MathAbs(targ - stop);
      double entLv  = prevUp ? (targ - retFrac * chanW) : (targ + retFrac * chanW);
      double nomRsk = MathAbs(entLv - stop);

      if(inTrade)
        {
         // Causal server-side stop known at the open of bar k (Conservative Hard-SL BEFORE TP1 check)
         double curEffStop = tp1Hit
                             ? (prevUp ? MathMax(entryPx, stop) : MathMin(entryPx, stop))
                             : initStopPx;
         bool hardStopHit = prevUp ? (low[ki] <= curEffStop) : (high[ki] >= curEffStop);
         if(hardStopHit)
           {
            double fillStop = prevUp ? MathMin(open[ki], curEffStop) : MathMax(open[ki], curEffStop);
            double legR     = (riskDist > DBL_EPSILON)
                              ? ((prevUp ? (fillStop - entryPx) : (entryPx - fillStop)) / riskDist)
                              : -1.0;
            closedRegR      = tp1Hit ? (0.5 * tp1RVal + 0.5 * legR) : legR;
            inTrade         = false;
            tradeDone       = true;
            string idStop   = IntegerToString(regId) + "_EX";
            color  stCol    = (closedRegR >= 0.0) ? colPurp : colRed;
            NRTR_DrawPlanDot(idStop, time[ki], fillStop, 251, stCol,
                             StringFormat("%s Hit @ %s | Net: %+.1fR",
                                          tp1Hit ? "Locked BE/Ratchet Stop" : "Hard Stop-Loss",
                                          DoubleToString(fillStop, g_digits), closedRegR));
           }
         else if(!tp1Hit)
           {
            // Stage 3: Honest Causal TP1 (price must actually reach resting target[k-1] inside [low, high])
            bool tp1Reached = prevUp ? (high[ki] >= targ) : (low[ki] <= targ);
            if(tp1Reached)
              {
               tp1Hit       = true;
               double tp1Px = prevUp ? MathMax(open[ki], targ) : MathMin(open[ki], targ);
               tp1RVal      = (riskDist > DBL_EPSILON)
                              ? ((prevUp ? (tp1Px - entryPx) : (entryPx - tp1Px)) / riskDist)
                              : 0.0;
               string idTp1 = IntegerToString(regId) + "_TP1";
               NRTR_DrawPlanDot(idTp1, time[ki], tp1Px, 159, colGreen,
                                StringFormat("Stage 3 TP1 Banked (%+.1fR) @ %s | Stop -> Breakeven",
                                             tp1RVal, DoubleToString(tp1Px, g_digits)));
              }
           }
        }
      else if(!tradeDone)
        {
         //--- Mode 4 Consensus Gate + Optional HTF Gate (causal k - 1 confirmation)
         bool gateOk = true;
         if(InpMode == NRTR_MODE_CONSENSUS_HYBRID)
            gateOk = (B_Consensus[k - 1] == B_Trend[k - 1]);
         if(gateOk && InpHtfPeriod != PERIOD_CURRENT && InpHtfPeriod > _Period && B_HtfTrend[k - 1] != 0.0)
            gateOk = (B_HtfTrend[k - 1] == B_Trend[k - 1]);

         //--- Stage 2: Resting Limit Order at selected retracement (reject extreme gaps near stop)
         bool validOpen  = prevUp ? (open[ki] >= stop + 0.15 * nomRsk) : (open[ki] <= stop - 0.15 * nomRsk);
         bool touchedEnt = gateOk && validOpen && (nomRsk > g_point) &&
                           (prevUp ? (low[ki] <= entLv) : (high[ki] >= entLv));
         if(touchedEnt)
           {
            inTrade    = true;
            tp1Hit     = false;
            entryPx    = prevUp ? MathMin(open[ki], entLv) : MathMax(open[ki], entLv);
            initStopPx = stop;
            riskDist   = MathMax(g_point, MathAbs(entryPx - initStopPx));
            string idEnt = IntegerToString(regId) + "_EN";
            color  enCol = prevUp ? colCyan : colAmber;
            NRTR_DrawPlanDot(idEnt, time[ki], entryPx, 108, enCol,
                             StringFormat("Stage 2 %s Entry @ %s (%s) | Hard Stop: %s",
                                          prevUp ? "BUY" : "SELL",
                                          retTipLabel,
                                          DoubleToString(entryPx, g_digits),
                                          DoubleToString(initStopPx, g_digits)));

            // Conservative same-bar Hard Stop-Loss check if bar swept straight through both Entry and Stop
            bool sameBarSl = prevUp ? (low[ki] <= initStopPx) : (high[ki] >= initStopPx);
            if(sameBarSl)
              {
               closedRegR = -1.0;
               inTrade    = false;
               tradeDone  = true;
               string idSl = IntegerToString(regId) + "_EX";
               NRTR_DrawPlanDot(idSl, time[ki], initStopPx, 251, colRed,
                                StringFormat("Same-Bar Hard Stop-Loss Hit (-1.0R) @ %s",
                                             DoubleToString(initStopPx, g_digits)));
              }
           }
        }

      //--- STEP B: End-of-bar k flip evaluation (realized at close[k])
      if(B_Trend[k] != B_Trend[k - 1])
        {
         if(inTrade)
           {
            double fillPx = close[ki];
            if(tp1Hit)
              {
               double beStop = prevUp ? MathMax(entryPx, stop) : MathMin(entryPx, stop);
               fillPx = prevUp ? MathMax(fillPx, beStop) : MathMin(fillPx, beStop);
              }
            double leg2R  = (riskDist > DBL_EPSILON)
                            ? ((prevUp ? (fillPx - entryPx) : (entryPx - fillPx)) / riskDist)
                            : 0.0;
            double totalR = tp1Hit ? (0.5 * tp1RVal + 0.5 * leg2R) : leg2R;
            string idExit = IntegerToString(regId) + "_EX";
            color  exCol  = (totalR >= 0.0) ? colPurp : colRed;
            NRTR_DrawPlanDot(idExit, time[ki], fillPx, 251, exCol,
                             StringFormat("Stage 4 Flip Exit @ %s | Net: %+.1fR",
                                          DoubleToString(fillPx, g_digits), totalR));
           }
         inTrade    = false;
         tradeDone  = false;
         tp1Hit     = false;
         entryPx    = 0.0;
         initStopPx = 0.0;
         riskDist   = 0.0;
         tp1RVal    = 0.0;
         closedRegR = 0.0;
         regId      = (int)(time[ki] / 60);
        }
     }

   //--- Clean up any legacy named ray objects if present
   string legacyIds[4] = {"ENT", "SL", "TP1", "TP2"};
   for(int i = 0; i < 4; i++)
     {
      if(ObjectFind(0, g_instPrefix + "PLAN_L_" + legacyIds[i]) >= 0)
         ObjectDelete(0, g_instPrefix + "PLAN_L_" + legacyIds[i]);
      if(ObjectFind(0, g_instPrefix + "PLAN_T_" + legacyIds[i]) >= 0)
         ObjectDelete(0, g_instPrefix + "PLAN_T_" + legacyIds[i]);
     }

   //--- Build Active Regime Right-Edge Live Plan Horizontal Rays & Compact Badges
   bool   curUp    = (B_Trend[evalIdx] > 0.0);
   double curStop  = B_ActiveStop[evalIdx];
   double curTarg  = B_ActiveTarget[evalIdx];
   double curWidth = MathMax(g_point, MathAbs(curTarg - curStop));
   double curEntLv = curUp ? (curTarg - retFrac * curWidth) : (curTarg + retFrac * curWidth);

   double refEntry = inTrade ? entryPx : curEntLv;
   double refRisk  = inTrade ? riskDist : MathMax(g_point, MathAbs(curEntLv - curStop));
   double effStop  = inTrade
                     ? (tp1Hit ? (curUp ? MathMax(entryPx, curStop) : MathMin(entryPx, curStop)) : initStopPx)
                     : curStop;

   double rTp1  = (curUp ? (curTarg - refEntry) : (refEntry - curTarg)) / refRisk;
   double tp2Px = curUp ? (curTarg + 0.85 * curWidth) : (curTarg - 0.85 * curWidth);
   double rTp2  = (curUp ? (tp2Px - refEntry) : (refEntry - tp2Px)) / refRisk;

   bool liveGateWait = (InpMode == NRTR_MODE_CONSENSUS_HYBRID && B_Consensus[evalIdx] != B_Trend[evalIdx]);
   bool liveHtfWait  = (InpHtfPeriod != PERIOD_CURRENT && InpHtfPeriod > _Period &&
                        B_HtfTrend[evalIdx] != 0.0 && B_HtfTrend[evalIdx] != B_Trend[evalIdx]);

   int      sec      = MathMax(60, PeriodSeconds(_Period));
   datetime anchorTm = time[totalBars - 1 - baseOffset];
   datetime tFrom    = anchorTm;
   datetime tTo      = anchorTm + (datetime)(sec * 2);
   g_planAnchorTime  = anchorTm;
   g_planFromTime    = tFrom;
   g_planToTime      = tTo;

   g_planCount = 0;

   //--- Wait / Closed Single-Badge States (never paint stale SL/TP rays when flat and waiting)
   if(!inTrade && (tradeDone || liveGateWait || liveHtfWait))
     {
      g_planPrices[0] = curEntLv;
      if(tradeDone)
        {
         g_planTexts[0] = StringFormat("CLOSED %+.1fR \xB7 WAIT", closedRegR);
         g_planCols[0]  = (closedRegR >= 0.0) ? colPurp : colAmber;
        }
      else if(liveGateWait)
        {
         g_planTexts[0] = "WAIT RYPOCK GATE";
         g_planCols[0]  = colAmber;
        }
      else
        {
         g_planTexts[0] = "WAIT HTF GATE";
         g_planCols[0]  = colAmber;
        }
      g_planStyles[0] = STYLE_DOT;
      NRTR_DrawPlanLine(0, tFrom, tTo, curEntLv, g_planCols[0], STYLE_DOT);
      g_planCount = 1;
      for(int s = 1; s < 4; s++)
         NRTR_DrawPlanLine(s, tFrom, tTo, EMPTY_VALUE, clrNONE, STYLE_SOLID);
      NRTR_LayoutPlanLabels();
      return;
     }

   bool mergeBeAndEntry = (inTrade && tp1Hit && MathAbs(effStop - refEntry) < 0.20 * curWidth);

   if(mergeBeAndEntry)
     {
      double lockedR = (curUp ? (effStop - entryPx) : (entryPx - effStop)) / refRisk;
      g_planPrices[g_planCount] = effStop;
      g_planTexts[g_planCount]  = StringFormat("BE/ENT %s %+.1fR",
                                               DoubleToString(effStop, g_digits), lockedR);
      g_planCols[g_planCount]   = colGreen;
      g_planStyles[g_planCount] = STYLE_SOLID;
      NRTR_DrawPlanLine(g_planCount, tFrom, tTo, effStop, colGreen, STYLE_SOLID);
      g_planCount++;
     }
   else
     {
      // Slot 0: Active Entry or Resting Retracement Limit
      g_planPrices[g_planCount] = refEntry;
      if(inTrade)
        {
         g_planTexts[g_planCount] = StringFormat("ENT %s (%s)", DoubleToString(entryPx, g_digits), retTag);
         g_planCols[g_planCount]  = colCyan;
        }
      else
        {
         g_planTexts[g_planCount] = (InpEntryRetrace == NRTR_ENTRY_MID_50)
                                    ? StringFormat("%s LIM %s", curUp ? "BUY" : "SELL", DoubleToString(curEntLv, g_digits))
                                    : StringFormat("%s %s %s", curUp ? "BUY" : "SELL", retTag, DoubleToString(curEntLv, g_digits));
         g_planCols[g_planCount]  = colCyan;
        }
      g_planStyles[g_planCount] = STYLE_DOT;
      NRTR_DrawPlanLine(g_planCount, tFrom, tTo, refEntry, g_planCols[g_planCount], STYLE_DOT);
      g_planCount++;

      // Slot 1: Active Hard SL / Locked BE-Ratchet Stop
      g_planPrices[g_planCount] = effStop;
      if(inTrade && tp1Hit)
        {
         double lockedR = (curUp ? (effStop - entryPx) : (entryPx - effStop)) / refRisk;
         g_planTexts[g_planCount] = StringFormat("STOP %s %+.1fR", DoubleToString(effStop, g_digits), lockedR);
         g_planCols[g_planCount]  = colGreen;
        }
      else
        {
         g_planTexts[g_planCount] = StringFormat("SL %s (-1.0R)", DoubleToString(effStop, g_digits));
         g_planCols[g_planCount]  = colRed;
        }
      g_planStyles[g_planCount] = STYLE_SOLID;
      NRTR_DrawPlanLine(g_planCount, tFrom, tTo, effStop, g_planCols[g_planCount], STYLE_SOLID);
      g_planCount++;
     }

   // Next Slot: TP1 (or NEXT stepped target once TP1 is already banked)
   g_planPrices[g_planCount] = curTarg;
   g_planTexts[g_planCount]  = (inTrade && tp1Hit)
                               ? StringFormat("NEXT %s (%+.1fR)", DoubleToString(curTarg, g_digits), rTp1)
                               : StringFormat("TP1 %s (%+.1fR)", DoubleToString(curTarg, g_digits), rTp1);
   g_planCols[g_planCount]   = colGreen;
   g_planStyles[g_planCount] = STYLE_DASH;
   NRTR_DrawPlanLine(g_planCount, tFrom, tTo, curTarg, colGreen, STYLE_DASH);
   g_planCount++;

   // Next Slot: TP2 Runner Extension
   g_planPrices[g_planCount] = tp2Px;
   g_planTexts[g_planCount]  = StringFormat("TP2 %s (%+.1fR)", DoubleToString(tp2Px, g_digits), rTp2);
   g_planCols[g_planCount]   = colPurp;
   g_planStyles[g_planCount] = STYLE_DOT;
   NRTR_DrawPlanLine(g_planCount, tFrom, tTo, tp2Px, colPurp, STYLE_DOT);
   g_planCount++;

   // Delete unused line slot if mergeBeAndEntry reduced count from 4 to 3
   for(int s = g_planCount; s < 4; s++)
      NRTR_DrawPlanLine(s, tFrom, tTo, EMPTY_VALUE, clrNONE, STYLE_SOLID);

   NRTR_LayoutPlanLabels();
  }

//+------------------------------------------------------------------+
//| Refresh Trade Plan synchronously outside OnCalculate             |
//| (closed-market Probe, Dark/Light switch, NRTR_Repair dot restore)|
//+------------------------------------------------------------------+
void NRTR_RefreshTradePlanFromHistory()
  {
   if(!g_onChart || !InpShowTradePlan || g_lastCalcTotal < 12 || g_lastBarTime <= 0)
      return;
   int evalIdx = (g_lastCalcTotal >= 2) ? (g_lastCalcTotal - 2) : (g_lastCalcTotal - 1);
   if(evalIdx < 10 || evalIdx >= ArraySize(B_Trend) || B_Trend[evalIdx] == EMPTY_VALUE)
      return;

   int warmup   = MathMax(InpAtrPeriod, MathMax(InpLookback, InpPearsonPeriod)) + 2;
   int minHist  = MathMax(4, warmup - 1);
   int scanFrom = MathMax(minHist, evalIdx - 260);
   while(scanFrom > minHist && B_Trend[scanFrom] == B_Trend[scanFrom - 1])
      scanFrom--;

   int req = MathMin(g_lastCalcTotal, MathMax(12, g_lastCalcTotal - MathMax(0, scanFrom - 1)));
   MqlRates rates[];
   ArraySetAsSeries(rates, false);
   int copied = CopyRates(_Symbol, _Period, g_lastBarTime, req, rates);
   if(copied < 12)
      return;

   datetime tm[];
   double   op[], hi[], lo[], cl[];
   if(ArrayResize(tm, copied, 1000) != copied || ArrayResize(op, copied, 1000) != copied ||
      ArrayResize(hi, copied, 1000) != copied || ArrayResize(lo, copied, 1000) != copied ||
      ArrayResize(cl, copied, 1000) != copied)
      return;
   for(int j = 0; j < copied; j++)
     {
      tm[j] = rates[j].time;
      op[j] = rates[j].open;
      hi[j] = rates[j].high;
      lo[j] = rates[j].low;
      cl[j] = rates[j].close;
     }
   int baseOffset = g_lastCalcTotal - copied;
   NRTR_UpdateTradePlanCore(g_lastCalcTotal, baseOffset, copied, tm, op, hi, lo, cl);
   g_lastPlanBar = g_lastBarTime;
   g_planDirty   = false;
  }

//+------------------------------------------------------------------+
//| Full Chart UI Render Helper (for delayed NRTR_Probe on weekends) |
//+------------------------------------------------------------------+
void NRTR_RefreshChartUI()
  {
   if(!g_onChart || g_lastCalcTotal < 12 || g_lastEvalIdx < 4)
      return;
   if(InpShowPanel)
      NRTR_PanelUpdateAt(g_lastEvalIdx, g_lastEvalTime, g_lastEvalClose);
   if(InpShowPriceTags && !InpShowTradePlan)
     {
      int tagIdx = InpCloseConfirm ? g_lastEvalIdx : (g_lastCalcTotal - 1);
      g_lastTagTime = g_lastBarTime;
      g_lastTagIdx  = tagIdx;
      NRTR_UpdatePriceTags(g_lastBarTime, tagIdx);
     }
   if(InpShowTradePlan)
      NRTR_RefreshTradePlanFromHistory();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Single Distance/Width Formatter (MQLPASS s11.4 Condition 1)      |
//+------------------------------------------------------------------+
string NRTR_FmtDist(const double dist, const double atr)
  {
   double d      = MathAbs(dist);
   string sPrice = DoubleToString(d, g_digits);
   string sPts   = StringFormat("%.0f pts", (g_point > DBL_EPSILON) ? (d / g_point) : 0.0);
   string sAtr   = StringFormat("%.2f ATR", (atr > DBL_EPSILON) ? (d / atr) : 0.0);

   if(InpDistUnit == NRTR_UNIT_PRICE)  return sPrice;
   if(InpDistUnit == NRTR_UNIT_POINTS) return sPts;
   if(InpDistUnit == NRTR_UNIT_ATR)    return sAtr;
   return sPrice + " \xB7 " + sPts + " \xB7 " + sAtr;
  }

//+------------------------------------------------------------------+
//| Dashboard Panel Engine (MQLPASS s11)                             |
//+------------------------------------------------------------------+
void NRTR_ReadChart()
  {
   g_chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int panelCap = (int)MathMax(260, MathMin(g_chartW - 20, 660));
   g_valMax = (int)MathMax(80, panelCap - g_keyW - 20);
  }

void NRTR_PanelOrigin()
  {
   if(InpPanelDrag && !MQLInfoInteger(MQL_TESTER) &&
      GlobalVariableCheck(g_gvName + "X") && GlobalVariableCheck(g_gvName + "Y"))
     {
      g_ox = (int)GlobalVariableGet(g_gvName + "X");
      g_oy = (int)GlobalVariableGet(g_gvName + "Y");
     }
   else
     {
      bool right  = (InpPanelCorner == CORNER_RIGHT_UPPER || InpPanelCorner == CORNER_RIGHT_LOWER);
      bool bottom = (InpPanelCorner == CORNER_LEFT_LOWER  || InpPanelCorner == CORNER_RIGHT_LOWER);
      g_ox = right  ? (g_chartW - g_panelW - InpCornerX) : InpCornerX;
      g_oy = bottom ? (g_chartH - g_panelH - InpCornerY) : InpCornerY;
     }
   int maxX = (int)MathMax(0, g_chartW - g_panelW);
   int maxY = (int)MathMax(0, g_chartH - g_panelH);
   g_ox = (int)MathMax(0, MathMin(g_ox, maxX));
   g_oy = (int)MathMax(0, MathMin(g_oy, maxY));
  }

bool NRTR_FontResolves()
  {
   uint w1 = 0, h1 = 0, w2 = 0, h2 = 0;
   TextSetFont(NRTR_F_DATA, -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w1, h1);
   TextSetFont("NrtrFaceThatCannotExist", -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w2, h2);
   return (w1 > 0 && w1 != w2);
  }

int NRTR_TextW(const string s, const string face, const int size)
  {
   if(s == "")
      return 0;
   if(g_fontOk)
     {
      uint w = 0, h = 0;
      TextSetFont(face, -size * 10);
      TextGetSize(s, w, h);
      if(w > 0)
         return (int)w;
     }
   double pxPerPt = MathMax(96, (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI)) / 72.0;
   return (int)MathRound(StringLen(s) * size * pxPerPt * 0.62) + 4;
  }

int NRTR_WrapValue(const int row, const string text, const int maxw)
  {
   int lines = 0;
   string rest = text;
   while(lines < NRTR_MAXLINES && rest != "")
     {
      if(NRTR_TextW(rest, NRTR_F_DATA, InpPanelFont) <= maxw)
        {
         g_lineText[row][lines] = rest;
         g_lineW[row][lines]    = NRTR_TextW(rest, NRTR_F_DATA, InpPanelFont);
         lines++;
         rest = "";
         break;
        }
      int cut = -1;
      for(int i = StringLen(rest) - 1; i > 0; i--)
        {
         if(StringGetCharacter(rest, i) != ' ')
            continue;
         if(NRTR_TextW(StringSubstr(rest, 0, i), NRTR_F_DATA, InpPanelFont) <= maxw)
           {
            cut = i;
            break;
           }
        }
      if(cut <= 0)
        {
         int n = StringLen(rest);
         while(n > 1 && NRTR_TextW(StringSubstr(rest, 0, n), NRTR_F_DATA, InpPanelFont) > maxw)
            n--;
         g_lineText[row][lines] = StringSubstr(rest, 0, n);
         rest = StringSubstr(rest, n);
        }
      else
        {
         g_lineText[row][lines] = StringSubstr(rest, 0, cut);
         rest = StringSubstr(rest, cut + 1);
        }
      g_lineW[row][lines] = NRTR_TextW(g_lineText[row][lines], NRTR_F_DATA, InpPanelFont);
      while(StringLen(rest) > 0 && StringGetCharacter(rest, 0) == 0xB7)
        {
         rest = StringSubstr(rest, 1);
         StringTrimLeft(rest);
        }
      lines++;
     }
   if(rest != "")
     {
      string t = g_lineText[row][NRTR_MAXLINES - 1];
      while(StringLen(t) > 4 && NRTR_TextW(t + "...", NRTR_F_DATA, InpPanelFont) > maxw)
         t = StringSubstr(t, 0, StringLen(t) - 1);
      g_lineText[row][NRTR_MAXLINES - 1] = t + "...";
      g_lineW[row][NRTR_MAXLINES - 1]    = NRTR_TextW(t + "...", NRTR_F_DATA, InpPanelFont);
     }
   for(int k = lines; k < NRTR_MAXLINES; k++)
     {
      g_lineText[row][k] = "";
      g_lineW[row][k]    = 0;
     }
   return (int)MathMax(lines, 1);
  }

void NRTR_ShowObj(const string name, const bool on)
  {
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, on ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
  }

void NRTR_RegisterObj(const string name, const int dx, const int dy)
  {
   if(g_objCount >= ArraySize(g_objName))
      return;
   g_objName[g_objCount] = name;
   g_objDX[g_objCount]   = dx;
   g_objDY[g_objCount]   = dy;
   g_objCount++;
   //--- MQLPASS s11.1: EVERY object uses CORNER_LEFT_UPPER
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, g_ox + dx);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, g_oy + dy);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
  }

void NRTR_CreateLabel(const string name, const int dx, const int dy, const int size,
                      const string font, const color col, const string text)
  {
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetString (0, name, OBJPROP_FONT, font);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
   ObjectSetString (0, name, OBJPROP_TEXT, text);
   //--- MQLPASS s11.10: hide empty labels so MT5 never prints "Label"
   NRTR_ShowObj(name, text != "");
   NRTR_RegisterObj(name, dx, dy);
  }

string NRTR_FooterText()
  {
   return "algoteknik \xB7 v" + NRTR_VERSION + " \xB7 NRTR Channel";
  }

string NRTR_HeaderSub()
  {
   return _Symbol + " " + StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7);
  }

void NRTR_PanelBuild()
  {
   int pad = 10;
   string plate = g_panelPrefix + "PLATE";
   ObjectCreate(0, plate, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, plate, OBJPROP_XSIZE, g_panelW);
   ObjectSetInteger(0, plate, OBJPROP_YSIZE, g_panelH);
   ObjectSetInteger(0, plate, OBJPROP_BGCOLOR, NRTR_C_PLATE);
   ObjectSetInteger(0, plate, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, plate, OBJPROP_COLOR, NRTR_C_EDGE);
   NRTR_RegisterObj(plate, 0, 0);

   NRTR_CreateLabel(g_panelPrefix + "T", pad, pad, InpPanelFont + 1, NRTR_F_HEAD, NRTR_C_EDGE, "NRTR CHANNEL");
   NRTR_CreateLabel(g_panelPrefix + "S", 0, pad, InpPanelFont, NRTR_F_HEAD, NRTR_C_EDGE, NRTR_HeaderSub());
   ObjectSetInteger(0, g_panelPrefix + "S", OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);

   string rule = g_panelPrefix + "RULE";
   ObjectCreate(0, rule, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, rule, OBJPROP_XSIZE, 1);
   ObjectSetInteger(0, rule, OBJPROP_YSIZE, 1);
   ObjectSetInteger(0, rule, OBJPROP_BGCOLOR, NRTR_C_EDGE);
   ObjectSetInteger(0, rule, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, rule, OBJPROP_COLOR, NRTR_C_EDGE);
   NRTR_RegisterObj(rule, pad, 0);

   string keys[NRTR_ROWS] = { "REGIME", "STOP", "TARGET", "BAND", "QUALITY", "MARKET", "LAST BAR" };
   for(int r = 0; r < NRTR_ROWS; r++)
     {
      NRTR_CreateLabel(g_panelPrefix + "K" + IntegerToString(r), pad, 0,
                       InpPanelFont, NRTR_F_DATA, NRTR_C_KEY, keys[r]);
      for(int k = 0; k < NRTR_MAXLINES; k++)
         NRTR_CreateLabel(g_panelPrefix + "V" + IntegerToString(r) + IntegerToString(k), pad + g_keyW, 0,
                          InpPanelFont, NRTR_F_DATA, NRTR_C_VALUE, "");
     }

   NRTR_CreateLabel(g_panelPrefix + "Ver", pad, 0, (int)MathMax(7, InpPanelFont - 2),
                    NRTR_F_DATA, NRTR_C_FOOT, NRTR_FooterText());
   g_panelBuilt  = true;
   g_layoutDirty = true;
  }

void NRTR_PanelLayout()
  {
   int pad = 10, footSize = (int)MathMax(7, InpPanelFont - 2);
   int need = NRTR_TextW("NRTR CHANNEL", NRTR_F_HEAD, InpPanelFont + 1)
              + 16 + NRTR_TextW(NRTR_HeaderSub(), NRTR_F_HEAD, InpPanelFont);
   need = (int)MathMax(need, NRTR_TextW(NRTR_FooterText(), NRTR_F_DATA, footSize));
   for(int r = 0; r < NRTR_ROWS; r++)
      for(int k = 0; k < g_rowLines[r]; k++)
         need = (int)MathMax(need, g_keyW + g_lineW[r][k]);

   int w   = need + pad * 2;
   int cap = (int)MathMax(260, g_chartW - 2 * pad);
   if(w > cap)
      w = cap;

   int y = pad + g_headH;
   g_objDY[1] = pad;
   g_objDY[2] = pad;
   g_objDX[2] = w - pad;
   g_objDY[3] = y;
   y += (int)MathRound(g_rowH * 0.5);

   for(int r = 0; r < NRTR_ROWS; r++)
     {
      int ix = NRTR_IX_ROW(r);
      g_objDY[ix] = y;
      for(int k = 0; k < NRTR_MAXLINES; k++)
         g_objDY[ix + 1 + k] = y + k * g_rowH;
      y += g_rowH * g_rowLines[r];
     }

   g_objDY[NRTR_IX_FOOT] = y + 4;
   int h = y + 4 + g_footH + pad;

   int  prevOx      = g_ox;
   int  prevOy      = g_oy;
   bool sizeChanged = (w != g_panelW || h != g_panelH);
   if(sizeChanged)
     {
      g_panelW = w;
      g_panelH = h;
      ObjectSetInteger(0, g_panelPrefix + "PLATE", OBJPROP_XSIZE, w);
      ObjectSetInteger(0, g_panelPrefix + "PLATE", OBJPROP_YSIZE, h);
      ObjectSetInteger(0, g_panelPrefix + "RULE",  OBJPROP_XSIZE, w - pad * 2);
     }
   if(!g_dragging)
      NRTR_PanelOrigin();
   NRTR_PanelMove();
   if((sizeChanged || prevOx != g_ox || prevOy != g_oy) && InpShowTradePlan && g_planCount > 0)
      NRTR_LayoutPlanLabels();
   g_layoutDirty = false;
  }

void NRTR_PanelMove()
  {
   for(int k = 0; k < g_objCount; k++)
     {
      ObjectSetInteger(0, g_objName[k], OBJPROP_XDISTANCE, g_ox + g_objDX[k]);
      ObjectSetInteger(0, g_objName[k], OBJPROP_YDISTANCE, g_oy + g_objDY[k]);
     }
  }

void NRTR_SetRow(const int row, const string text, const color col)
  {
   if(g_cacheText[row] == text && g_cacheCol[row] == col)
      return;
   g_cacheText[row] = text;
   g_cacheCol[row]  = col;
   g_panelChanged   = true;

   int n = NRTR_WrapValue(row, text, g_valMax);
   if(n != g_rowLines[row])
      g_layoutDirty = true;
   g_rowLines[row] = n;

   for(int k = 0; k < NRTR_MAXLINES; k++)
     {
      string nm = g_panelPrefix + "V" + IntegerToString(row) + IntegerToString(k);
      bool   on = (k < n && g_lineText[row][k] != "");
      ObjectSetString (0, nm, OBJPROP_TEXT, on ? g_lineText[row][k] : "");
      ObjectSetInteger(0, nm, OBJPROP_COLOR, col);
      NRTR_ShowObj(nm, on);
     }
   g_layoutDirty = true;
  }

void NRTR_PanelUpdateAt(const int last, const datetime evalTime, const double evalClose)
  {
   if(last < 4 || last >= ArraySize(B_Trend) || B_Trend[last] == EMPTY_VALUE)
      return;
   if(!g_panelBuilt)
      NRTR_PanelBuild();

   bool  isUp    = (B_Trend[last] > 0.0);
   color sideCol = isUp ? NRTR_C_GOOD : NRTR_C_WARN;

   //--- Regime age & cached fake-flip telemetry over recent 2,000 bars (evaluated once per closed bar)
   int since = last;
   while(since > 4 && B_Trend[since - 1] == B_Trend[last])
      since--;
   int heldBars  = last - since + 1;
   int stepCount = (int)MathRound(B_StepCount[last]);
   int flatBars  = (int)MathRound(B_FlatBars[last]);

   if(evalTime != g_statBarTime || g_statBarTime == 0)
     {
      int statFrom   = MathMax(4, last - 2000);
      int totalFlips = 0, fakeFlips = 0, runLen = 1;
      for(int k = statFrom; k <= last; k++)
        {
         if(B_Trend[k] == EMPTY_VALUE || B_Trend[k - 1] == EMPTY_VALUE)
            continue;
         if(B_Trend[k] != B_Trend[k - 1])
           {
            if(totalFlips > 0 && runLen <= InpFakeFlipBars)
               fakeFlips++;
            totalFlips++;
            runLen = 1;
           }
         else
            runLen++;
        }
      g_cachedTotalFlips = totalFlips;
      g_cachedFakeFlips  = fakeFlips;
      g_statBarTime      = evalTime;
     }
   int totalFlips = g_cachedTotalFlips;
   int fakeFlips  = g_cachedFakeFlips;

   //--- Row 0: REGIME (includes Consensus Hybrid Gate status + optional HTF direction)
   string gateText = "";
   if(InpMode == NRTR_MODE_CONSENSUS_HYBRID)
     {
      bool gateAligned = (B_Consensus[last] == B_Trend[last]);
      gateText = gateAligned ? " \xB7 GATE ALIGNED" : " \xB7 WAIT RYPOCK GATE";
      if(!gateAligned)
         sideCol = NRTR_C_WARN;
     }
   string htfText = "";
   if(InpHtfPeriod != PERIOD_CURRENT && InpHtfPeriod > _Period && B_HtfTrend[last] != 0.0)
     {
      string htfTf = StringSubstr(EnumToString(InpHtfPeriod), 7);
      bool   htfUp = (B_HtfTrend[last] > 0.0);
      htfText = StringFormat(" \xB7 HTF %s %s", htfTf, htfUp ? "LONG" : "SHORT");
     }
   NRTR_SetRow(0, StringFormat("%s \xB7 %d bar%s \xB7 %d step%s%s%s",
                               isUp ? "LONG" : "SHORT",
                               heldBars, heldBars == 1 ? "" : "s",
                               stepCount, stepCount == 1 ? "" : "s",
                               gateText, htfText), sideCol);

   //--- Row 1: STOP
   double stopLv = B_ActiveStop[last];
   double targLv = B_ActiveTarget[last];
   double width  = MathAbs(targLv - stopLv);
   double atrNow = (B_WidthAtr[last] > DBL_EPSILON) ? (width / B_WidthAtr[last]) : g_point;
   NRTR_SetRow(1, StringFormat("%s (%s) \xB7 %s",
                               DoubleToString(stopLv, g_digits),
                               isUp ? "Long Support" : "Short Resist",
                               NRTR_FmtDist(evalClose - stopLv, atrNow)), NRTR_C_VALUE);

   //--- Row 2: TARGET
   string stepState = (flatBars == 0) ? "stepped this bar"
                                      : StringFormat("flat %d bar%s", flatBars, flatBars == 1 ? "" : "s");
   NRTR_SetRow(2, StringFormat("%s (%s) \xB7 %s \xB7 %s",
                               DoubleToString(targLv, g_digits),
                               isUp ? "Ceiling" : "Floor",
                               NRTR_FmtDist(targLv - evalClose, atrNow),
                               stepState), NRTR_C_VALUE);

   //--- Row 3: BAND
   double bot = MathMin(stopLv, targLv);
   double top = MathMax(stopLv, targLv);
   NRTR_SetRow(3, StringFormat("%s .. %s \xB7 %s",
                               DoubleToString(bot, g_digits),
                               DoubleToString(top, g_digits),
                               NRTR_FmtDist(top - bot, atrNow)), NRTR_C_VALUE);

   //--- Row 4: QUALITY (Pearson R & Fake-Flip ratio)
   double pr    = B_PearsonR[last];
   double absR  = MathAbs(pr);
   string rTier = (absR >= InpPearsonStrong)   ? "Strong"   :
                  (absR >= InpPearsonModerate) ? "Moderate" : "Weak";
   double fakePct = (totalFlips > 1) ? (100.0 * fakeFlips / (totalFlips - 1)) : 0.0;
   color  qCol    = (absR >= InpPearsonStrong)   ? NRTR_C_GOOD  :
                    (absR >= InpPearsonModerate) ? NRTR_C_VALUE : NRTR_C_KEY;
   NRTR_SetRow(4, StringFormat("R %+.2f (%s) \xB7 Flips %d (%.0f%% <=%db)",
                               pr, rTier, totalFlips, fakePct, InpFakeFlipBars), qCol);

   //--- Row 5: MARKET (Quiet Market Gate, MQLPASS s6.8)
   bool   costed = (g_spreadKnown || g_commCost > DBL_EPSILON);
   string sAtr   = costed ? StringFormat("ATR %.1fx cost", B_CostRatio[last])
                          : StringFormat("ATR %.0f pts, no spread on record", B_CostRatio[last]);
   string sBusy  = StringFormat("busier than %.0f%% of 1,000 bars", B_CostRank[last] * 100.0);
   bool   floorQ = costed && InpQuietFloor > 0.0 && B_CostRatio[last] < InpQuietFloor;
   string mText;
   color  mCol;
   if(B_QuietPays[last] < 0.0)
     {
      mText = sAtr;
      mCol  = NRTR_C_VALUE;
     }
   else if(B_QuietPays[last] > 0.5)
     {
      mText = sAtr + " \xB7 " + sBusy;
      mCol  = NRTR_C_GOOD;
     }
   else if(floorQ)
     {
      mText = StringFormat("QUIET \xB7 %s, under %gx floor", sAtr, InpQuietFloor);
      mCol  = NRTR_C_WARN;
     }
   else
     {
      mText = "QUIET \xB7 " + sAtr + " \xB7 " + sBusy;
      mCol  = NRTR_C_WARN;
     }
   NRTR_SetRow(5, mText, mCol);

   //--- Row 6: LAST BAR
   string modeLabel = (InpMode == NRTR_MODE_CONSENSUS_HYBRID) ? "Consensus Hybrid" :
                      (InpMode == NRTR_MODE_STEP_ATR)         ? "Step ATR" :
                      (InpMode == NRTR_MODE_CONT_ATR)         ? "Cont ATR" :
                      (InpMode == NRTR_MODE_KOPYRKIN_PCT)     ? StringFormat("Kopyrkin K%% (%.2f%%)", NRTR_EffectivePctK(_Period))
                                                              : "Lookback ATR";
   NRTR_SetRow(6, StringFormat("%s \xB7 %s",
                               TimeToString(evalTime, TIME_DATE | TIME_MINUTES),
                               modeLabel), NRTR_C_VALUE);

   if(g_layoutDirty)
     {
      NRTR_PanelLayout();
      g_panelChanged = true;
     }
   if(g_panelChanged)
      ChartRedraw(0);
   g_panelChanged = false;
  }

//+------------------------------------------------------------------+
//| ChartEvent handler: resize, theme/colour change & drag engine    |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(!g_onChart)
      return;

   if(id == CHARTEVENT_CHART_CHANGE)
     {
      bool redraw = false;
      long curBg    = ChartGetInteger(0, CHART_COLOR_BACKGROUND);
      long curMode  = ChartGetInteger(0, CHART_MODE);
      long curUp    = ChartGetInteger(0, CHART_COLOR_CHART_UP);
      long curDown  = ChartGetInteger(0, CHART_COLOR_CHART_DOWN);
      long curBull  = ChartGetInteger(0, CHART_COLOR_CANDLE_BULL);
      long curBear  = ChartGetInteger(0, CHART_COLOR_CANDLE_BEAR);
      long curLine  = ChartGetInteger(0, CHART_COLOR_CHART_LINE);

      if(curBg != g_bg || curMode != g_chartMode || curUp != g_cUp || curDown != g_cDown ||
         curBull != g_cBull || curBear != g_cBear || curLine != g_cLine)
        {
         long prevBg   = g_bg;
         long prevMode = g_chartMode;
         NRTR_ApplyPlotStyles();
         if(g_chartMode != prevMode)
            NRTR_RefreshPriceCloudAllBars();
         if(g_bg != prevBg && InpShowTradePlan)
            NRTR_RefreshTradePlanFromHistory();
         redraw = true;
        }

      long prevScale = g_chartScale;
      ChartGetInteger(0, CHART_SCALE, 0, g_chartScale);
      if(g_chartScale != prevScale && InpShowPriceTags && !InpShowTradePlan && g_lastTagIdx >= 0)
        {
         NRTR_UpdatePriceTags(g_lastTagTime, g_lastTagIdx);
         redraw = true;
        }

      if(g_panelBuilt)
        {
         int ox = g_ox, oy = g_oy, vw = g_valMax;
         NRTR_ReadChart();
         if(vw != g_valMax)
           {
            // Synchronously re-wrap cached rows without clearing g_cacheText (works on closed markets)
            for(int r = 0; r < NRTR_ROWS; r++)
              {
               if(g_cacheText[r] == "")
                  continue;
               int n = NRTR_WrapValue(r, g_cacheText[r], g_valMax);
               g_rowLines[r] = n;
               for(int k = 0; k < NRTR_MAXLINES; k++)
                 {
                  string nm = g_panelPrefix + "V" + IntegerToString(r) + IntegerToString(k);
                  bool   on = (k < n && g_lineText[r][k] != "");
                  ObjectSetString (0, nm, OBJPROP_TEXT, on ? g_lineText[r][k] : "");
                  ObjectSetInteger(0, nm, OBJPROP_COLOR, g_cacheCol[r]);
                  NRTR_ShowObj(nm, on);
                 }
              }
            NRTR_PanelLayout();
            redraw = true;
           }
         else
           {
            NRTR_PanelOrigin();
            if(g_dragging)
              {
               g_ox = ox;
               g_oy = oy;
              }
            else if(ox != g_ox || oy != g_oy)
              {
               NRTR_PanelMove();
               redraw = true;
              }
           }
        }
      else
        {
         NRTR_ReadChart();
        }
      if(InpShowTradePlan && g_planCount > 0)
        {
         NRTR_LayoutPlanLabels();
         redraw = true;
        }
      if(redraw)
         ChartRedraw(0);
      return;
     }

   if(id != CHARTEVENT_MOUSE_MOVE || !InpPanelDrag || !g_panelBuilt)
      return;

   int  mx          = (int)lparam;
   int  my          = (int)dparam;
   bool leftPressed = ((StringToInteger(sparam) & 1) == 1);
   bool justPressed = (leftPressed && !g_prevLeft);
   g_prevLeft       = leftPressed;

   if(justPressed && mx >= g_ox && mx <= g_ox + g_panelW && my >= g_oy && my <= g_oy + g_panelH)
     {
      g_dragging  = true;
      g_dragMoved = false;
      g_dragDX    = mx - g_ox;
      g_dragDY    = my - g_oy;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
      return;
     }
   if(g_dragging && leftPressed)
     {
      int maxX = (int)MathMax(0, g_chartW - g_panelW);
      int maxY = (int)MathMax(0, g_chartH - g_panelH);
      int nx = (int)MathMax(0, MathMin(maxX, mx - g_dragDX));
      int ny = (int)MathMax(0, MathMin(maxY, my - g_dragDY));
      if(nx != g_ox || ny != g_oy)
        {
         g_ox        = nx;
         g_oy        = ny;
         g_dragMoved = true;
         NRTR_PanelMove();
         if(InpShowTradePlan && g_planCount > 0)
            NRTR_LayoutPlanLabels();
         ChartRedraw(0);
        }
      return;
     }
   if(g_dragging && !leftPressed)
     {
      g_dragging = false;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      if(g_dragMoved)
         NRTR_SavePanelPos(true);
      g_dragMoved = false;
     }
  }
//+------------------------------------------------------------------+
