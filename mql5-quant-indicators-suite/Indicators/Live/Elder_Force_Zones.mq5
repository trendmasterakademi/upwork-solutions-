//+------------------------------------------------------------------+
//|                                        Elder Force Zones.mq5     |
//|                                  Copyright 2026, algoteknik      |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#define EFI_VERSION "1.0"   // first Market release starts at 1.0 (upload checklist 2); numbers up to 1.3 were private builds

#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     EFI_VERSION
#property description "Elder's Force Index as Dr. Elder defined it: an EMA of volume x change of close."
#property description "Classic and Dual 2/13 views, Triple Screen buy and sell zones from the next higher timeframe,"
#property description "normalised scale, force spikes, divergences and closed-bar alerts. An analysis tool: it does not trade."

#property indicator_separate_window
#property indicator_buffers 24
#property indicator_plots   9

//--- Draw types are constants and never follow an input (MQLPASS 3 Blok 10): a plot that has nothing
//--- to show holds EMPTY_VALUE. ApplyPlotStyles() writes them again on the first calculation, because
//--- the chart re-applies the draw type it stored for an older build (MQLPASS 7.1).
//--- plot 1: the Force Index as candle bodies from zero to the value, so a bar is as wide as a price candle
//--- at every zoom. Its four values stay out of the Data Window; plot 8 carries the one value that matters.
#property indicator_label1  "Force Index (buyers vs sellers)"
#property indicator_type1   DRAW_COLOR_CANDLES
#property indicator_color1  clrLimeGreen, clrCrimson, clrDodgerBlue, clrOrange
#property indicator_style1  STYLE_SOLID
#property indicator_width1  1

//--- plots 2-3: the signal line first, so the Force Index line is drawn over it and its colour change
//--- at a crossing stays visible. Colours and widths come from the Line colours input (ApplyLineStyles).
#property indicator_label2  "Signal line (crosses mark turns)"
#property indicator_type2   DRAW_COLOR_LINE
#property indicator_color2  clrSpringGreen, clrRed, clrSilver, clrYellow
#property indicator_style2  STYLE_SOLID
#property indicator_width2  2

#property indicator_label3  "Force Index line (Dual view only)"
#property indicator_type3   DRAW_COLOR_LINE
#property indicator_color3  clrSpringGreen, clrRed, clrGold, clrYellow
#property indicator_style3  STYLE_SOLID
#property indicator_width3  2

#property indicator_label4  "Force spike (strongest push)"
#property indicator_type4   DRAW_ARROW
#property indicator_color4  clrMagenta
#property indicator_width4  1

//--- plots 5-6: the divergence events for iCustom (the Force Index at the confirming bar), not drawn. The arrows
//--- are chart objects: a plot's tooltip always adds the plot's value, and for an arrow placed clear of the
//--- bar that value was its height (owner's screenshot 2026-09-25: "...buyers fading: 2043.712", a number
//--- that means nothing to the reader). An object's tooltip is only its own sentence.
#property indicator_label5  "Bullish divergence value"
#property indicator_type5   DRAW_NONE

#property indicator_label6  "Bearish divergence value"
#property indicator_type6   DRAW_NONE

//--- plots 7-9: values that are not drawn - the header, Data Window and iCustom read them. The drawn plots
//--- stay out of the Data Window, so their labels are the short sentence the mouse tooltip shows (what it is,
//--- what it is for). Plot 8 is the signal's own value: with slope colours the drawn signal is widened.
#property indicator_label7  "Force Index line value (Dual)"
#property indicator_type7   DRAW_NONE

#property indicator_label8  "Signal line value (EMA 13)"
#property indicator_type8   DRAW_NONE

#property indicator_label9  "Force Index value (13 bars)"
#property indicator_type9   DRAW_NONE

//--- the zero line is set in code (ApplyZeroLine): the #property level with a level text was not drawn on a
//--- chart the indicator was added to (NAS100 M5, 2026-09-24: 0 grey pixels on the zero row, 730 before)

//+------------------------------------------------------------------+
//| Enumerations                                                     |
//+------------------------------------------------------------------+
enum ENUM_EFI_MODE
  {
   EFI_MODE_DUAL    = 0, // Dual: short Force Index as candles + Force Index line
   EFI_MODE_CLASSIC = 1  // Classic: Force Index as candles
  };

enum ENUM_SIGNAL_METHOD
  {
   SIGNAL_NONE  = 0, // Disabled
   SIGNAL_EMA   = 1, // EMA (Exponential Moving Average)
   SIGNAL_VIDYA = 2  // VIDYA (Variable Index Dynamic Average)
  };

enum ENUM_EFI_SCALE
  {
   EFI_SCALE_RAW  = 0, // Raw: volume x price change
   EFI_SCALE_NORM = 1  // Normalised: 1.0 = an average-volume bar moving one average range
  };

//--- three line looks; the owner keeps all three for now (2026-09-25)
enum ENUM_EFI_LINES
  {
   EFI_LINES_CROSS = 0, // Traffic light: crossings, yellow against zero
   EFI_LINES_SLOPE = 1, // Traffic light by slope, signal gap widened
   EFI_LINES_PLAIN = 2  // One colour each
  };

enum ENUM_EFI_TREND_TF
  {
   EFI_TTF_AUTO    = 0, // Next higher timeframe (Elder: about x5)
   EFI_TTF_CURRENT = 1, // Chart timeframe
   EFI_TTF_M15     = 2, // M15
   EFI_TTF_M30     = 3, // M30
   EFI_TTF_H1      = 4, // H1
   EFI_TTF_H4      = 5, // H4
   EFI_TTF_D1      = 6, // D1
   EFI_TTF_W1      = 7, // W1
   EFI_TTF_MN1     = 8  // MN1
  };

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
#ifdef EFI_DEV
input string              InpDevTag       = "";             // DEV: dump tag (empty = no dump)
input int                 InpDevBars      = 8000;           // DEV: bars written
input int                 InpDevReplay    = 400;            // DEV: bars replayed tick by tick
input string              InpDevCfg       = "";             // DEV: key=value;... overrides
#endif

input group "Force Index"
input ENUM_EFI_MODE       InpMode         = EFI_MODE_CLASSIC; // Display mode
input int                 InpPeriod       = 13;             // Force Index period (Elder: 13)
input int                 InpShortPeriod  = 2;              // Short Force Index period, Dual mode (Elder: 2)
input ENUM_APPLIED_VOLUME InpVolume       = VOLUME_TICK;    // Volume
input ENUM_EFI_SCALE      InpScale        = EFI_SCALE_RAW;  // Scale
input int                 InpNormPeriod   = 100;            // Normalised scale: average over this many bars
input bool                InpLiveBar      = true;           // Draw the forming bar live

input group "Candles"
input color               InpColBull      = clrLimeGreen;   // Candle colour: buyers in control (above zero)
input color               InpColBear      = clrCrimson;     // Candle colour: sellers in control (below zero)
input color               InpColBuyZone   = clrDodgerBlue;  // Candle colour: buy zone (pullback in an uptrend)
input color               InpColSellZone  = clrOrange;      // Candle colour: sell zone (rally in a downtrend)
input int                 InpCandleOpacity = 55;            // Candle opacity, % (lower lets the lines stand out)

input group "Lines"
input ENUM_EFI_LINES      InpLineStyle    = EFI_LINES_CROSS; // Line colours
input color               InpZeroColour   = clrDimGray;     // Zero line colour (None hides it)

input group "Signal line"
input ENUM_SIGNAL_METHOD  InpSignalMethod = SIGNAL_EMA;     // Signal line method
input int                 InpSignalPeriod = 13;             // Signal line period (VIDYA: up to 20)

input group "Triple Screen trend"
input bool                InpTrendFilter  = true;           // Colour buy and sell zones (pullbacks within the trend)
input ENUM_EFI_TREND_TF   InpTrendTF      = EFI_TTF_AUTO;   // Trend timeframe
input int                 InpTrendPeriod  = 13;             // Trend EMA period, on closes

input group "Force spikes"
input bool                InpShowSpikes   = true;           // Mark force spikes
input int                 InpSpikeWindow  = 100;            // Spike: new high or low of the candles over this many bars

input group "Divergence"
input bool                InpShowDiv      = true;           // Mark divergences
input int                 InpDivPivot     = 5;              // Pivot: bars on each side
input int                 InpDivMaxGap    = 60;             // Max bars between the two pivots
input bool                InpDivZeroCross = true;           // Force Index must cross zero between the peaks (Elder)
input bool                InpDivLines     = true;           // Draw divergence lines
input color               InpColDivBull   = clrDeepSkyBlue; // Divergence colour: bullish
input color               InpColDivBear   = clrOrangeRed;   // Divergence colour: bearish

input group "Alerts (on closed bars)"
input bool                InpAlertSetup   = false;          // Alert when a buy or sell zone starts
input bool                InpAlertDiv     = true;           // Alert on a divergence
input bool                InpAlertSpike   = false;          // Alert on a force spike
input bool                InpAlertZero    = false;          // Alert when the Force Index crosses zero
input bool                InpAlertSignal  = false;          // Alert when the Force Index crosses the signal line
input bool                InpAlertPopup   = false;          // Popup
input bool                InpAlertPush    = false;          // Push notification
input bool                InpAlertEmail   = false;          // E-mail

//+------------------------------------------------------------------+
//| Constants                                                        |
//+------------------------------------------------------------------+
#define EFI_PREFIX    "EFI_"     // bare product prefix: the OnInit sweep uses it (MQLPASS 3 Blok 2)
#define EFI_EPS       1e-9       // seed weight below which a recursive line no longer depends on history depth (MQLPASS 6.2)
#define EFI_DIV_KEEP  100        // divergence line pairs kept on the chart
#define EFI_HTF_MAX   100000     // higher-timeframe bars read at most
#define EFI_PLOTS     9          // must equal #property indicator_plots (verify_efi.py checks it)
#define EFI_FONT      "Tahoma"   // one family name, no style suffix (MQLPASS 11.5)
#define DIV_TIP_BULL  "Bullish divergence: sellers fading"   // arrow label, Colors tab row and line tooltip
#define DIV_TIP_BEAR  "Bearish divergence: buyers fading"

#define EV_SETUP_BUY   1
#define EV_SETUP_SELL  2
#define EV_ZERO_UP     4
#define EV_ZERO_DN     8
#define EV_SIG_UP      16
#define EV_SIG_DN      32
#define EV_SPIKE_UP    64
#define EV_SPIKE_DN    128
#define EV_DIV_BULL    256
#define EV_DIV_BEAR    512

#define CLR_BULL       0
#define CLR_BEAR       1
#define CLR_BUYZONE    2
#define CLR_SELLZONE   3

//--- colour indexes of the two lines
#define LINE_UP        0          // above the signal (crossing colours) or rising (slope colours)
#define LINE_DN        1          // below the signal or falling
#define LINE_FLAT      2          // one colour, or flat within the slope dead band
#define LINE_WARN      3          // direction against the line's side of zero (traffic light: yellow)
#define EFI_SLOPE_GAP   2.5        // slope colours: the drawn signal's distance to the Force Index x2.5 (Trix Trend)
#define EFI_SLOPE_AVG   20         // slope colours: the dead band is 5 % of the mean |Force Index| of 20 bars

//+------------------------------------------------------------------+
//| Buffers: every INDICATOR_DATA first, INDICATOR_CALCULATIONS last |
//| (MQLPASS 7.2)                                                    |
//+------------------------------------------------------------------+
double CandleO[];     // 0  plot 0: candle open, always 0
double CandleH[];     // 1  plot 0: candle high, max(0, value)
double CandleL[];     // 2  plot 0: candle low, min(0, value)
double CandleC[];     // 3  plot 0: candle close, the value
double HistClr[];     // 4  plot 0: colour index
double SigBuf[];      // 5  plot 1: signal line as drawn, both views (slope colours: gap widened)
double SigClr[];      // 6  plot 1: colour index (LINE_*)
double LineBuf[];     // 7  plot 2: Force Index line (Dual only)
double LineClr[];     // 8  plot 2: colour index (LINE_*)
double SpikeBuf[];    // 9  plot 3: spike marker, closed bars only
double DivBullBuf[];  // 10 plot 4: bullish divergence, on the bar that confirms it
double DivBearBuf[];  // 11 plot 5: bearish divergence, on the bar that confirms it
double FiVal[];       // 12 plot 6: the Force Index line's value (Dual), not drawn
double SigVal[];      // 13 plot 7: the signal line's own value, not drawn
double HistBuf[];     // 14 plot 8: the candles' value (Dual: short FI, Classic: FI), not drawn
double FiMain[];      // 15 EMA(InpPeriod) of the raw force, never blanked
double FiShort[];     // 16 EMA(InpShortPeriod) of the raw force (Dual)
double SigRaw[];      // 17 signal line of FiMain
double SigSeed[];     // 18 log of the weight the signal's seed still carries (depth gate)
double TrendEma[];    // 19 EMA of closes, chart-timeframe trend
double TrendDir[];    // 20 +1 up, -1 down, 0 none, as used for this bar
double ScaleBuf[];    // 21 divisor of the display: 1 (raw) or average volume x average range; 0 = not yet
double PivFlag[];     // 22 bit 1 swing high, bit 2 swing low, written when the pivot is confirmed
double EventFlags[];  // 23 EV_* bits of a closed bar

//+------------------------------------------------------------------+
//| Configuration: inputs are copied once, so the DEV build can      |
//| override them without touching the calculation                   |
//+------------------------------------------------------------------+
struct EfiCfg
  {
   int               mode;
   int               period;
   int               shortPeriod;
   int               volume;
   int               scale;
   int               normPeriod;
   bool              liveBar;
   color             colBull;
   color             colBear;
   color             colBuyZone;
   color             colSellZone;
   int               candleOpacity;
   int               lineStyle;
   color             zeroColour;
   int               sigMethod;
   int               sigPeriod;
   bool              trend;
   int               trendTF;
   int               trendPeriod;
   bool              spikes;
   int               spikeWindow;
   bool              div;
   int               divPivot;
   int               divMaxGap;
   bool              divZero;
   bool              divLines;
   color             colDivBull;
   color             colDivBear;
   bool              aSetup;
   bool              aDiv;
   bool              aSpike;
   bool              aZero;
   bool              aSignal;
   bool              aPopup;
   bool              aPush;
   bool              aEmail;
  };

struct EfiDiv
  {
   bool              bull;
   datetime          tP1;       // price pivots
   double            pr1;
   datetime          tP2;
   double            pr2;
   datetime          tF1;       // Force Index extremes
   double            f1;        // display units; EMPTY_VALUE when the scale was not ready
   datetime          tF2;
   double            f2;
   datetime          tC;        // the confirming bar, where the arrow is drawn
   double            yA;        // clear of everything drawn on that bar (DivArrowAt); EMPTY_VALUE = no arrow
  };

EfiCfg   C;

//--- derived once per init
bool     g_dual, g_norm, g_sigOn, g_vidya, g_spikeOn, g_divOn, g_htf;
int      g_vMain, g_vShort, g_vHist;          // first bar whose Force Index no longer depends on history depth
int      g_sigSeed, g_sigGate0;               // signal seed bar; bar from which its seed weight is counted
int      g_vTrend;                            // first bar with a depth-independent trend slope
double   g_alphaSig, g_logEps;
int      g_alertMask;
ENUM_TIMEFRAMES g_trendTF;

//--- run state
bool     g_useReal, g_volFallback, g_volWarned;
bool     g_fewWarned, g_stylesApplied, g_replaying, g_noDraw;
bool     g_alertArmed, g_pushWarned, g_mailWarned;
int      g_plotsAvail;                        // plots this instance really has (see PlotsAvailable)
datetime g_lastAlertTime;
string   g_inst;                              // instance prefix: product prefix + token, never ChartID
int      g_subwin;
color    g_clrBull, g_clrBear;
EfiDiv   g_divs[];
int      g_divN, g_divOldest, g_divDrawnTo;

//--- higher-timeframe trend: closed bars only, oldest first
datetime g_hT[];
double   g_hC[];
double   g_hEma[];
int      g_hDir[];
int      g_hN;
datetime g_hForming;
bool     g_hReady, g_hEverReady, g_hWarned;

#ifdef EFI_DEV
bool     g_devDone = false;
int      g_devHtfDelay = 0;          // DEV: HtfSync answers "not ready" this many times first
int      g_devHtfDelayReq = 0;       // DEV: the delay that was asked for
int      g_devLateHtf = 0;           // DEV: full passes forced by a higher-timeframe series that arrived late
int      g_devFirstNonZero = -1;     // DEV: bars with a trend direction after the very first calculation
void     DevOverrides(const string cfg);
void     DevRun(const int n, const datetime &time[], const double &open[], const double &high[],
                const double &low[], const double &close[], const long &tick_volume[],
                const long &volume[], const int &spread[]);
#endif

//+------------------------------------------------------------------+
//| Bars after an EMA seed until the seed's weight (1-a)^n < EPS     |
//+------------------------------------------------------------------+
int EmaWarm(const int period)
  {
   if(period <= 1)
      return(0);
   double a = 2.0 / (period + 1.0);
   return((int)MathCeil(MathLog(EFI_EPS) / MathLog(1.0 - a)));
  }

string TfName(const ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);
   StringReplace(s, "PERIOD_", "");
   return(s);
  }

ENUM_TIMEFRAMES NextHigher(const ENUM_TIMEFRAMES p)
  {
   switch(p)
     {
      case PERIOD_M1:
         return(PERIOD_M5);
      case PERIOD_M2:
      case PERIOD_M3:
      case PERIOD_M4:
         return(PERIOD_M15);
      case PERIOD_M5:
      case PERIOD_M6:
         return(PERIOD_M30);
      case PERIOD_M10:
      case PERIOD_M12:
      case PERIOD_M15:
         return(PERIOD_H1);
      case PERIOD_M20:
      case PERIOD_M30:
         return(PERIOD_H2);
      case PERIOD_H1:
         return(PERIOD_H4);
      case PERIOD_H2:
      case PERIOD_H3:
         return(PERIOD_H12);
      case PERIOD_H4:
      case PERIOD_H6:
      case PERIOD_H8:
      case PERIOD_H12:
         return(PERIOD_D1);
      case PERIOD_D1:
         return(PERIOD_W1);
      case PERIOD_W1:
         return(PERIOD_MN1);
      default:
         break;
     }
   return(p);
  }

//--- timeframe the trend is read from; the chart's own when the choice is not above it
ENUM_TIMEFRAMES ResolveTrendTF()
  {
   ENUM_TIMEFRAMES cur = (ENUM_TIMEFRAMES)_Period;
   ENUM_TIMEFRAMES tf = cur;
   switch(C.trendTF)
     {
      case EFI_TTF_AUTO:
         tf = NextHigher(cur);
         break;
      case EFI_TTF_M15:
         tf = PERIOD_M15;
         break;
      case EFI_TTF_M30:
         tf = PERIOD_M30;
         break;
      case EFI_TTF_H1:
         tf = PERIOD_H1;
         break;
      case EFI_TTF_H4:
         tf = PERIOD_H4;
         break;
      case EFI_TTF_D1:
         tf = PERIOD_D1;
         break;
      case EFI_TTF_W1:
         tf = PERIOD_W1;
         break;
      case EFI_TTF_MN1:
         tf = PERIOD_MN1;
         break;
      default:
         tf = cur;
         break;
     }
   if(PeriodSeconds(tf) <= PeriodSeconds(cur))
      tf = cur;
   return(tf);
  }

void LoadConfig()
  {
   C.mode        = (int)InpMode;
   C.period      = InpPeriod;
   C.shortPeriod = InpShortPeriod;
   C.volume      = (int)InpVolume;
   C.scale       = (int)InpScale;
   C.normPeriod  = InpNormPeriod;
   C.liveBar     = InpLiveBar;
   C.colBull     = InpColBull;
   C.colBear     = InpColBear;
   C.colBuyZone  = InpColBuyZone;
   C.colSellZone = InpColSellZone;
   C.candleOpacity = InpCandleOpacity;
   C.lineStyle   = (int)InpLineStyle;
   C.zeroColour  = InpZeroColour;
   C.sigMethod   = (int)InpSignalMethod;
   C.sigPeriod   = InpSignalPeriod;
   C.trend       = InpTrendFilter;
   C.trendTF     = (int)InpTrendTF;
   C.trendPeriod = InpTrendPeriod;
   C.spikes      = InpShowSpikes;
   C.spikeWindow = InpSpikeWindow;
   C.div         = InpShowDiv;
   C.divPivot    = InpDivPivot;
   C.divMaxGap   = InpDivMaxGap;
   C.divZero     = InpDivZeroCross;
   C.divLines    = InpDivLines;
   C.colDivBull  = InpColDivBull;
   C.colDivBear  = InpColDivBear;
   C.aSetup      = InpAlertSetup;
   C.aDiv        = InpAlertDiv;
   C.aSpike      = InpAlertSpike;
   C.aZero       = InpAlertZero;
   C.aSignal     = InpAlertSignal;
   C.aPopup      = InpAlertPopup;
   C.aPush       = InpAlertPush;
   C.aEmail      = InpAlertEmail;
#ifdef EFI_DEV
   DevOverrides(InpDevCfg);
#endif
  }

int Reject(const string why)
  {
   Print("Elder Force Zones: ", why);
   return(INIT_PARAMETERS_INCORRECT);
  }

//+------------------------------------------------------------------+
//| Plot definition in one place, applied in OnInit and again on    |
//| the first calculation (MQLPASS 7.1)                              |
//+------------------------------------------------------------------+
void ApplyPlotStyles()
  {
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, DRAW_COLOR_CANDLES);
   PlotIndexSetInteger(1, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(2, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(3, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(4, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(5, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(6, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(7, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(8, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(3, PLOT_ARROW, 108);
   for(int p = 0; p < EFI_PLOTS; p++)
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);

   PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, g_vHist);
   PlotIndexSetInteger(8, PLOT_DRAW_BEGIN, g_vHist);
   PlotIndexSetInteger(2, PLOT_DRAW_BEGIN, g_vMain);
   PlotIndexSetInteger(6, PLOT_DRAW_BEGIN, g_vMain);
   PlotIndexSetInteger(1, PLOT_DRAW_BEGIN, g_sigGate0);
   PlotIndexSetInteger(7, PLOT_DRAW_BEGIN, g_sigGate0);

   string sp = IntegerToString(C.shortPeriod), mp = IntegerToString(C.period), gp = IntegerToString(C.sigPeriod);
   //--- a drawn plot's label is its Colors tab row and the start of its mouse tooltip, to which MetaTrader
   //--- adds the name, the bar's time and ": value" (owner's screenshot 2026-09-25). "Name (meaning)" makes
   //--- that number read as the value of the name. At most 34 characters (the Colors tab cut the longer
   //--- ones), no two rows alike.
   PlotIndexSetString(0, PLOT_LABEL, g_dual ? "Short Force Index (timing)" : "Force Index (buyers vs sellers)");
   PlotIndexSetString(1, PLOT_LABEL, "Signal line (crosses mark turns)");
   PlotIndexSetString(2, PLOT_LABEL, g_dual ? "Force Index line (who leads)" : "Force Index line (Dual view only)");
   PlotIndexSetString(3, PLOT_LABEL, "Force spike (strongest push)");
   PlotIndexSetString(4, PLOT_LABEL, "Bullish divergence value");
   PlotIndexSetString(5, PLOT_LABEL, "Bearish divergence value");
   //--- the value rows: the Data Window and the numbers at the top of the window
   PlotIndexSetString(6, PLOT_LABEL, g_dual ? "Force Index line value (" + mp + " bars)" : "Force Index line value (Dual)");
   PlotIndexSetString(7, PLOT_LABEL, "Signal line value (" + (g_vidya ? "VIDYA " : "EMA ") + gp + ")");
   PlotIndexSetString(8, PLOT_LABEL, g_dual ? "Short Force Index value (" + sp + " bars)" : "Force Index value (" + mp + " bars)");
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(1, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(2, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(3, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(4, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(5, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(6, PLOT_SHOW_DATA, g_dual);
   PlotIndexSetInteger(7, PLOT_SHOW_DATA, g_sigOn);
   PlotIndexSetInteger(8, PLOT_SHOW_DATA, true);
   ApplyCandleColours();
   ApplyLineStyles();
   ApplyZeroLine();
  }

//--- the three line looks. The two colour looks are a traffic light (owner, 2026-09-25): green = rising with
//--- buyers in control (the line at or above zero), red = falling with sellers in control, yellow = the
//--- direction against the line's side of zero. Measured contrast against the 55 % candles on black (green /
//--- red / blue / orange): SpringGreen 4.55 / 8.29 / 6.19 / 4.32, Red 1.53 / 2.79 / 2.08 / 1.45 (solid red was
//--- the owner's choice over pink), Yellow 5.70 / 10.39 / 7.76 / 5.41, Silver 3.37 / 6.13 / 4.58 / 3.20,
//--- LimeGreen 2.75 and DimGray 1.06 against orange. The signal line beside a line that can turn yellow is
//--- silver: gold against yellow is 1.31 to 1 in nearly the same hue. Written again on the first calculation.
void ApplyLineStyles()
  {
   color up = clrSpringGreen, dn = clrRed, flat = clrGold, sig = clrSilver, warn = clrYellow;
   int sigStyle = STYLE_SOLID, sigWidth = 2;
   if(C.lineStyle == EFI_LINES_SLOPE)
     {
      up = clrLimeGreen;
      flat = clrDimGray;
      sigStyle = STYLE_DOT;                        // MetaTrader draws a dotted line only at width 1
      sigWidth = 1;
     }
   PlotIndexSetInteger(2, PLOT_COLOR_INDEXES, 4);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, LINE_UP, up);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, LINE_DN, dn);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, LINE_FLAT, flat);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, LINE_WARN, warn);
   PlotIndexSetInteger(2, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(2, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(1, PLOT_COLOR_INDEXES, 4);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, LINE_UP, up);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, LINE_DN, dn);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, LINE_FLAT, sig);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, LINE_WARN, warn);
   PlotIndexSetInteger(1, PLOT_LINE_STYLE, sigStyle);
   PlotIndexSetInteger(1, PLOT_LINE_WIDTH, sigWidth);
  }

//--- the zero line in code, as Trix Trend sets its levels (drawn on its published screenshots). Written
//--- again on the first calculation: the colour is an input, so the chart must not keep an older one.
void ApplyZeroLine()
  {
   IndicatorSetInteger(INDICATOR_LEVELS, 1);
   IndicatorSetDouble(INDICATOR_LEVELVALUE, 0, 0.0);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 0, C.zeroColour);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 0, STYLE_SOLID);
   IndicatorSetInteger(INDICATOR_LEVELWIDTH, 0, 1);
   //--- no level text: MetaTrader writes it on the chart over the candles, and the zero line needs no words
   //--- (owner, 2026-09-25)
  }

//--- MetaTrader plots have no transparency: opacity is the input colour mixed toward the chart
//--- background, R = bg + (c - bg) x opacity (MQLPASS 4, alpha blending). Measured on black: at 55 % the
//--- gold line keeps 4.15:1 and the silver line 3.20:1 against the brightest candle; at 100 % 1.41 and 1.09.
color BlendColour(const color c)
  {
   double a = C.candleOpacity / 100.0;
   int cr = (int)(c & 0xFF), cg = (int)((c >> 8) & 0xFF), cb = (int)((c >> 16) & 0xFF);
   int br = (int)(g_bg & 0xFF), bgc = (int)((g_bg >> 8) & 0xFF), bb = (int)((g_bg >> 16) & 0xFF);
   int r = (int)MathRound(br + (cr - br) * a);
   int g = (int)MathRound(bgc + (cg - bgc) * a);
   int b = (int)MathRound(bb + (cb - bb) * a);
   return((color)(r | (g << 8) | (b << 16)));
  }

//--- the colours come from the Inputs tab: they are blended here and written to the plot, so the Colors
//--- tab cannot hold them (MQLPASS 7.1). The count is written too: a chart saved by an older build may
//--- re-apply fewer colours.
void ApplyCandleColours()
  {
   PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, 4);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, CLR_BULL, BlendColour(C.colBull));
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, CLR_BEAR, BlendColour(C.colBear));
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, CLR_BUYZONE, BlendColour(C.colBuyZone));
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, CLR_SELLZONE, BlendColour(C.colSellZone));
  }

string ShortName()
  {
   //--- the name heads every tooltip and the window: no parameters (they are on the Inputs tab). Only a
   //--- setting that could not be honoured is said: real volume the symbol does not have.
   string s = "Elder Force Zones";
   if(C.volume == VOLUME_REAL && g_volFallback)
      s += " (tick volume: no real volume)";
   return(s);
  }

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
  {
   LoadConfig();

   //--- inputs (only the ones the chosen setup uses, so an unused field never blocks a start). A list
   //--- value outside its list can only come from a file or iCustom; the signal method would then skip
   //--- its own period check and a negative period would index before the first bar.
   if(C.mode < EFI_MODE_DUAL || C.mode > EFI_MODE_CLASSIC || C.scale < EFI_SCALE_RAW || C.scale > EFI_SCALE_NORM ||
      C.sigMethod < SIGNAL_NONE || C.sigMethod > SIGNAL_VIDYA || C.trendTF < EFI_TTF_AUTO || C.trendTF > EFI_TTF_MN1 ||
      C.lineStyle < EFI_LINES_CROSS || C.lineStyle > EFI_LINES_PLAIN ||
      (C.volume != VOLUME_TICK && C.volume != VOLUME_REAL))
      return(Reject("A setting chosen from a list holds a value that is not on its list."));
   if(C.period < 1 || C.period > 500)
      return(Reject("Force Index period must be between 1 and 500."));
   if(C.mode == EFI_MODE_DUAL)
     {
      if(C.shortPeriod < 1 || C.shortPeriod > 50)
         return(Reject("Short Force Index period must be between 1 and 50."));
      if(C.shortPeriod >= C.period)
         return(Reject("In Dual mode the short period must be smaller than the Force Index period."));
     }
   if(C.sigMethod == SIGNAL_EMA && (C.sigPeriod < 1 || C.sigPeriod > 500))
      return(Reject("EMA signal period must be between 1 and 500."));
   if(C.sigMethod == SIGNAL_VIDYA && (C.sigPeriod < 1 || C.sigPeriod > 20))
      return(Reject("VIDYA signal period must be between 1 and 20: a longer VIDYA forgets its start so slowly that its line would depend on how much history the chart holds."));
   if(C.candleOpacity < 10 || C.candleOpacity > 100)
      return(Reject("Candle opacity must be between 10 and 100 %."));
   if(C.scale == EFI_SCALE_NORM && (C.normPeriod < 5 || C.normPeriod > 1000))
      return(Reject("Normalised scale window must be between 5 and 1000 bars."));
   if(C.trend && (C.trendPeriod < 2 || C.trendPeriod > 500))
      return(Reject("Trend EMA period must be between 2 and 500."));
   if((C.spikes || C.aSpike) && (C.spikeWindow < 10 || C.spikeWindow > 1000))
      return(Reject("Spike window must be between 10 and 1000 bars."));
   if(C.div || C.aDiv)
     {
      if(C.divPivot < 1 || C.divPivot > 20)
         return(Reject("Pivot bars must be between 1 and 20."));
      if(C.divMaxGap <= 2 * C.divPivot || C.divMaxGap > 500)
         return(Reject("Max bars between pivots must be above twice the pivot bars and at most 500."));
     }

   //--- derived
   g_dual    = (C.mode == EFI_MODE_DUAL);
   g_norm    = (C.scale == EFI_SCALE_NORM);
   g_sigOn   = (C.sigMethod != SIGNAL_NONE);
   g_vidya   = (C.sigMethod == SIGNAL_VIDYA);
   g_spikeOn = (C.spikes || C.aSpike);
   g_divOn   = (C.div || C.aDiv);
   g_logEps  = MathLog(EFI_EPS);
   g_vMain   = C.period + EmaWarm(C.period);
   g_vShort  = C.shortPeriod + EmaWarm(C.shortPeriod);
   g_vHist   = g_dual ? g_vShort : g_vMain;
   g_sigSeed = C.period + C.sigPeriod;
   g_alphaSig = 2.0 / (C.sigPeriod + 1.0);
   g_sigGate0 = MathMax(g_sigSeed + 1, g_vidya ? g_vMain + C.sigPeriod : g_vMain);
   g_vTrend  = (C.trendPeriod - 1) + EmaWarm(C.trendPeriod) + 1;
   g_trendTF = ResolveTrendTF();
   g_htf     = C.trend && (g_trendTF != (ENUM_TIMEFRAMES)_Period);

   g_alertMask = 0;
   if(C.aSetup)
      g_alertMask |= EV_SETUP_BUY | EV_SETUP_SELL;
   if(C.aDiv)
      g_alertMask |= EV_DIV_BULL | EV_DIV_BEAR;
   if(C.aSpike)
      g_alertMask |= EV_SPIKE_UP | EV_SPIKE_DN;
   if(C.aZero)
      g_alertMask |= EV_ZERO_UP | EV_ZERO_DN;
   if(C.aSignal && g_sigOn)
      g_alertMask |= EV_SIG_UP | EV_SIG_DN;
   if(!(C.aPopup || C.aPush || C.aEmail))
      g_alertMask = 0;

   //--- run state
   g_useReal = false;
   g_volFallback = false;
   g_volWarned = false;
   g_fewWarned = false;
   g_stylesApplied = false;
   g_replaying = false;
   g_alertArmed = false;
   g_pushWarned = false;
   g_mailWarned = false;
   g_lastAlertTime = 0;
   g_subwin = -1;
   g_plotsAvail = EFI_PLOTS;
   g_divN = 0;
   g_divOldest = 0;
   g_divDrawnTo = 0;
   ArrayResize(g_divs, 0, 1000);
   g_hN = 0;
   g_hForming = 0;
   g_hReady = false;
   g_hEverReady = false;
   g_hWarned = false;
   g_noDraw = (bool)MQLInfoInteger(MQL_TESTER) && !(bool)MQLInfoInteger(MQL_VISUAL_MODE);

   //--- buffers
   SetIndexBuffer(0, CandleO, INDICATOR_DATA);
   SetIndexBuffer(1, CandleH, INDICATOR_DATA);
   SetIndexBuffer(2, CandleL, INDICATOR_DATA);
   SetIndexBuffer(3, CandleC, INDICATOR_DATA);
   SetIndexBuffer(4, HistClr, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(5, SigBuf, INDICATOR_DATA);
   SetIndexBuffer(6, SigClr, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(7, LineBuf, INDICATOR_DATA);
   SetIndexBuffer(8, LineClr, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(9, SpikeBuf, INDICATOR_DATA);
   SetIndexBuffer(10, DivBullBuf, INDICATOR_DATA);
   SetIndexBuffer(11, DivBearBuf, INDICATOR_DATA);
   SetIndexBuffer(12, FiVal, INDICATOR_DATA);
   SetIndexBuffer(13, SigVal, INDICATOR_DATA);
   SetIndexBuffer(14, HistBuf, INDICATOR_DATA);
   SetIndexBuffer(15, FiMain, INDICATOR_CALCULATIONS);
   SetIndexBuffer(16, FiShort, INDICATOR_CALCULATIONS);
   SetIndexBuffer(17, SigRaw, INDICATOR_CALCULATIONS);
   SetIndexBuffer(18, SigSeed, INDICATOR_CALCULATIONS);
   SetIndexBuffer(19, TrendEma, INDICATOR_CALCULATIONS);
   SetIndexBuffer(20, TrendDir, INDICATOR_CALCULATIONS);
   SetIndexBuffer(21, ScaleBuf, INDICATOR_CALCULATIONS);
   SetIndexBuffer(22, PivFlag, INDICATOR_CALCULATIONS);
   SetIndexBuffer(23, EventFlags, INDICATOR_CALCULATIONS);

   g_bg = (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND);   // before the colours are blended
   ApplyPlotStyles();
   IndicatorSetString(INDICATOR_SHORTNAME, ShortName());
   if(g_norm)
      IndicatorSetInteger(INDICATOR_DIGITS, 3);   // a normalised value has the same size on every symbol

   //--- objects: sweep every earlier session's leftovers first, then name ours with an instance token.
   //--- The DEV build runs through iCustom next to the owner's chart and must not touch it.
#ifndef EFI_DEV
   ObjectsDeleteAll(0, EFI_PREFIX);
#endif
   g_inst = EFI_PREFIX + IntegerToString((long)(GetMicrosecondCount() % 100000000)) + "_";
   if(DivObjectsOn())
      EventSetTimer(1);
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   //--- only this instance's objects: a new instance may already be running (MQLPASS 3 Blok 2)
   ObjectsDeleteAll(0, g_inst);
  }

bool DivObjectsOn()
  {
   return(C.div && !g_noDraw);
  }

//+------------------------------------------------------------------+
//| Force Index: EMA of volume x change of close, SMA seed at bar p  |
//+------------------------------------------------------------------+
double RawForce(const int i, const double &close[], const long &tick_volume[], const long &volume[])
  {
   double v = g_useReal ? (double)volume[i] : (double)tick_volume[i];
   return(v * (close[i] - close[i - 1]));
  }

void ForceEmaAt(double &buf[], const int p, const int i, const double &close[],
                const long &tick_volume[], const long &volume[])
  {
   if(i < p)
     {
      buf[i] = 0.0;
      return;
     }
   if(i == p)
     {
      double s = 0.0;
      for(int k = 1; k <= p; k++)
         s += RawForce(k, close, tick_volume, volume);
      buf[i] = s / (double)p;
      return;
     }
   double a = 2.0 / (p + 1.0);
   buf[i] = RawForce(i, close, tick_volume, volume) * a + buf[i - 1] * (1.0 - a);
  }

bool SigShown(const int i)
  {
   return(g_sigOn && i >= g_sigGate0 && SigSeed[i] <= g_logEps);
  }

void SignalAt(const int i)
  {
   if(i < g_sigSeed)
     {
      SigRaw[i] = 0.0;
      SigSeed[i] = 0.0;
      return;
     }
   if(i == g_sigSeed)
     {
      double s = 0.0;
      for(int k = C.period + 1; k <= g_sigSeed; k++)
         s += FiMain[k];
      SigRaw[i] = s / (double)C.sigPeriod;
      SigSeed[i] = 0.0;
      return;
     }
   double k = g_alphaSig;
   if(g_vidya)
     {
      double pos = 0.0, neg = 0.0;
      for(int j = 0; j < C.sigPeriod; j++)
        {
         double d = FiMain[i - j] - FiMain[i - j - 1];
         if(d > 0.0)
            pos += d;
         else
            neg -= d;
        }
      double cmo = (pos + neg > 0.0) ? MathAbs(pos - neg) / (pos + neg) : 0.0;
      k = g_alphaSig * cmo;
     }
   SigRaw[i] = FiMain[i] * k + SigRaw[i - 1] * (1.0 - k);
   //--- the seed's weight shrinks by (1 - k) per bar; the line is drawn once it is below EFI_EPS
   if(i < g_sigGate0)
      SigSeed[i] = 0.0;
   else
     {
      double f = 1.0 - k;
      SigSeed[i] = SigSeed[i - 1] + ((f > 0.0) ? MathLog(f) : -1.0e6);
     }
  }

//+------------------------------------------------------------------+
//| Trend                                                            |
//+------------------------------------------------------------------+
//--- 1 when the higher-timeframe arrays were rebuilt, 0 when unchanged, -1 when the series is not ready.
//--- Closed bars only; a failed read keeps the arrays from the last good read.
int HtfSync()
  {
#ifdef EFI_DEV
   if(g_devHtfDelay > 0)                         // DEV: a series that has not loaded yet
     {
      g_devHtfDelay--;
      return(-1);
     }
#endif
   datetime cur[];
   if(CopyTime(_Symbol, g_trendTF, 0, 1, cur) != 1)
      return(-1);
   if(g_hReady && cur[0] == g_hForming)
      return(0);
   for(int attempt = 0; attempt < 3; attempt++)
     {
      datetime c0[], c1[];
      if(CopyTime(_Symbol, g_trendTF, 0, 1, c0) != 1)
         return(-1);
      int total = Bars(_Symbol, g_trendTF);
      if(total < 2)
         return(-1);
      int n = MathMin(total - 1, EFI_HTF_MAX);
      datetime t[];
      double c[];
      if(CopyTime(_Symbol, g_trendTF, 1, n, t) != n || CopyClose(_Symbol, g_trendTF, 1, n, c) != n)
         return(-1);
      if(CopyTime(_Symbol, g_trendTF, 0, 1, c1) != 1)
         return(-1);
      if(c0[0] != c1[0] || t[n - 1] >= c1[0])
         continue;                               // a new bar opened during the read: read again
      ArrayResize(g_hT, n);
      ArrayResize(g_hC, n);
      ArrayResize(g_hEma, n);
      ArrayResize(g_hDir, n);
      ArrayCopy(g_hT, t);
      ArrayCopy(g_hC, c);
      int T = C.trendPeriod;
      double a = 2.0 / (T + 1.0);
      for(int j = 0; j < n; j++)
        {
         if(j < T - 1)
            g_hEma[j] = 0.0;
         else
            if(j == T - 1)
              {
               double s = 0.0;
               for(int k = 0; k < T; k++)
                  s += g_hC[k];
               g_hEma[j] = s / (double)T;
              }
            else
               g_hEma[j] = g_hC[j] * a + g_hEma[j - 1] * (1.0 - a);
         if(j < g_vTrend)
            g_hDir[j] = 0;
         else
           {
            double d = g_hEma[j] - g_hEma[j - 1];
            g_hDir[j] = (d > 0.0) ? 1 : ((d < 0.0) ? -1 : 0);
           }
        }
      g_hN = n;
      g_hForming = c1[0];
      g_hReady = true;
      return(1);
     }
   return(-1);
  }

//--- trend of the newest higher-timeframe bar that had CLOSED when this chart bar opened:
//--- constant while the chart bar forms, identical in history and live (no look-ahead, no repaint)
double HtfDirAt(const datetime tOpen)
  {
   if(!g_hReady || g_hN < 1)
      return(0.0);
   int k = -1;                                   // HTF bar in progress at tOpen, index in closed bars + forming
   if(tOpen >= g_hForming)
      k = g_hN;
   else
     {
      int lo = 0, hi = g_hN - 1;
      while(lo <= hi)
        {
         int mid = (lo + hi) >> 1;
         if(g_hT[mid] <= tOpen)
           {
            k = mid;
            lo = mid + 1;
           }
         else
            hi = mid - 1;
        }
     }
   int j = k - 1;
   if(j < 0)
      return(0.0);
   return((double)g_hDir[j]);
  }

void TrendAt(const int i, const datetime &time[], const double &close[])
  {
   if(!C.trend)
     {
      TrendEma[i] = 0.0;
      TrendDir[i] = 0.0;
      return;
     }
   if(g_htf)
     {
      TrendEma[i] = 0.0;
      TrendDir[i] = HtfDirAt(time[i]);
      return;
     }
   int T = C.trendPeriod;
   if(i < T - 1)
      TrendEma[i] = 0.0;
   else
      if(i == T - 1)
        {
         double s = 0.0;
         for(int k = 0; k < T; k++)
            s += close[k];
         TrendEma[i] = s / (double)T;
        }
      else
        {
         double a = 2.0 / (T + 1.0);
         TrendEma[i] = close[i] * a + TrendEma[i - 1] * (1.0 - a);
        }
   if(i < g_vTrend)
     {
      TrendDir[i] = 0.0;
      return;
     }
   double d = TrendEma[i] - TrendEma[i - 1];
   TrendDir[i] = (d > 0.0) ? 1.0 : ((d < 0.0) ? -1.0 : 0.0);
  }

//+------------------------------------------------------------------+
//| Scale: 1 (raw) or average volume x average true range of the N  |
//| bars BEFORE this one, so it does not move while the bar forms    |
//+------------------------------------------------------------------+
void ScaleAt(const int i, const double &high[], const double &low[], const double &close[],
             const long &tick_volume[], const long &volume[])
  {
   if(!g_norm)
     {
      ScaleBuf[i] = 1.0;
      return;
     }
   int N = C.normPeriod;
   if(i < N + 1)
     {
      ScaleBuf[i] = 0.0;
      return;
     }
   double sv = 0.0, st = 0.0;
   for(int j = i - N; j < i; j++)
     {
      sv += g_useReal ? (double)volume[j] : (double)tick_volume[j];
      double hi = MathMax(high[j], close[j - 1]);
      double lo = MathMin(low[j], close[j - 1]);
      st += hi - lo;
     }
   double s = (sv / N) * (st / N);
   ScaleBuf[i] = (s > 0.0) ? s : 0.0;
  }

void DisplayAt(const int i)
  {
   double sc = ScaleBuf[i];
   double h = g_dual ? FiShort[i] : FiMain[i];
   HistBuf[i] = (i >= g_vHist && sc > 0.0) ? h / sc : EMPTY_VALUE;
   int dir = (int)TrendDir[i];
   double clr;
   if(h > 0.0)
      clr = (dir < 0) ? CLR_SELLZONE : CLR_BULL;
   else
      if(h < 0.0)
         clr = (dir > 0) ? CLR_BUYZONE : CLR_BEAR;
      else
         clr = (i > 0) ? HistClr[i - 1] : CLR_BULL;
   HistClr[i] = clr;
   double v = HistBuf[i];
   if(v == EMPTY_VALUE)
     {
      CandleO[i] = EMPTY_VALUE;
      CandleH[i] = EMPTY_VALUE;
      CandleL[i] = EMPTY_VALUE;
      CandleC[i] = EMPTY_VALUE;
     }
   else
     {
      CandleO[i] = 0.0;
      CandleH[i] = (v > 0.0) ? v : 0.0;
      CandleL[i] = (v < 0.0) ? v : 0.0;
      CandleC[i] = v;
     }
   LineBuf[i] = (g_dual && i >= g_vMain && sc > 0.0) ? FiMain[i] / sc : EMPTY_VALUE;
   FiVal[i] = LineBuf[i];
   bool sh = SigShown(i) && sc > 0.0;
   SigVal[i] = sh ? SigRaw[i] / sc : EMPTY_VALUE;
   SigBuf[i] = SigVal[i];
   //--- slope colours draw the signal as Trix Trend does: its distance to the Force Index x2.5, so a crossing
   //--- stays on its bar but the drawn line no longer sits at its own value (SigVal keeps that)
   if(sh && C.lineStyle == EFI_LINES_SLOPE)
      SigBuf[i] = (FiMain[i] - (FiMain[i] - SigRaw[i]) * EFI_SLOPE_GAP) / sc;
   LineColours(i);
  }

//--- traffic light: a direction that points back toward zero - rising below it, falling above it - is yellow.
//--- The sign is read from raw values, so both scales colour alike (the normalised scale divides by a positive
//--- number). Measured (measure_traffic.py, 3 markets x M15-H4): yellow on 50-60 % of the Classic signal
//--- line's bars and 30-44 % of the Dual Force Index line's - a line swinging around zero spends about half
//--- its time heading back to it.
double AgainstZero(const double clr, const double v)
  {
   if((clr == LINE_UP && v < 0.0) || (clr == LINE_DN && v > 0.0))
      return(LINE_WARN);
   return(clr);
  }

//--- colours of the two lines on bar i, from raw values so that both scales colour alike
void LineColours(const int i)
  {
   double side = SigShown(i) ? ((FiMain[i] >= SigRaw[i]) ? LINE_UP : LINE_DN) : LINE_FLAT;
   if(C.lineStyle == EFI_LINES_CROSS)
     {
      //--- Dual: the Force Index line changes colour at a crossing, judged against its own side of zero;
      //--- Classic: the signal line itself does (for an EMA, above the signal = the signal rising)
      LineClr[i] = AgainstZero(side, FiMain[i]);
      SigClr[i] = g_dual ? LINE_FLAT : AgainstZero(side, SigRaw[i]);
      return;
     }
   SigClr[i] = LINE_FLAT;
   //--- the slope's dead band averages 20 bars of the Force Index: counted only once all of them are drawn
   //--- values, so the colour does not depend on how much history the chart holds (MQLPASS 6.2)
   if(C.lineStyle == EFI_LINES_PLAIN || i < g_vMain + EFI_SLOPE_AVG)
     {
      LineClr[i] = LINE_FLAT;
      return;
     }
   //--- Trix Trend's rule: a move smaller than 5 % of the mean |value| of the last 20 bars is flat
   double amp = 0.0;
   for(int k = i - EFI_SLOPE_AVG + 1; k <= i; k++)
      amp += MathAbs(FiMain[k]);
   amp /= EFI_SLOPE_AVG;
   double ref = (amp > DBL_EPSILON) ? amp : MathAbs(FiMain[i]) * 0.1;
   double thr = MathMax(ref * 0.05, DBL_EPSILON * 100);
   double d = FiMain[i] - FiMain[i - 1];
   LineClr[i] = AgainstZero((d > thr) ? LINE_UP : ((d < -thr) ? LINE_DN : LINE_FLAT), FiMain[i]);
  }

//--- a divergence arrow sits past everything drawn on its bar - above for bearish, below for bullish - so it
//--- lands on the background, not on a candle of a similar colour
double DivArrowAt(const int c, const bool top)
  {
   double v = EMPTY_VALUE;
   double cand[3];
   cand[0] = top ? CandleH[c] : CandleL[c];
   cand[1] = LineBuf[c];
   cand[2] = SigBuf[c];
   for(int k = 0; k < 3; k++)
     {
      if(cand[k] == EMPTY_VALUE)
         continue;
      if(v == EMPTY_VALUE || (top ? cand[k] > v : cand[k] < v))
         v = cand[k];
     }
   return(v);
  }

double MainDisp(const int i)
  {
   return(g_dual ? LineBuf[i] : HistBuf[i]);
  }

double DispOf(const int i)
  {
   return((ScaleBuf[i] > 0.0) ? FiMain[i] / ScaleBuf[i] : EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
//| Divergence between price pivots and the Force Index              |
//+------------------------------------------------------------------+
int FiExtreme(const int p, const bool top)
  {
   int R = C.divPivot, best = p - R;
   for(int k = p - R + 1; k <= p + R; k++)
      if(top ? (FiMain[k] > FiMain[best]) : (FiMain[k] < FiMain[best]))
         best = k;
   return(best);
  }

int DivSide(const int c, const int p2, const bool top, const datetime &time[], const double &px[])
  {
   int R = C.divPivot, bit = top ? 1 : 2;
   int p1 = -1;
   int lo = MathMax(p2 - C.divMaxGap, 0);
   for(int q = p2 - 1; q >= lo; q--)
      if((((int)PivFlag[q]) & bit) != 0)
        {
         p1 = q;
         break;
        }
   if(p1 < 0 || p1 - R < g_vMain)
      return(0);
   if(top && !(px[p2] > px[p1]))
      return(0);
   if(!top && !(px[p2] < px[p1]))
      return(0);
   int b1 = FiExtreme(p1, top), b2 = FiExtreme(p2, top);
   if(b2 <= b1)                                  // both pivots share one Force Index swing: not two peaks
      return(0);
   double f1 = FiMain[b1], f2 = FiMain[b2];
   bool ok = top ? (f1 > 0.0 && f2 < f1) : (f1 < 0.0 && f2 > f1);
   if(!ok)
      return(0);
   if(C.divZero)
     {
      bool crossed = false;
      for(int k = b1 + 1; k < b2; k++)
         if(top ? (FiMain[k] < 0.0) : (FiMain[k] > 0.0))
           {
            crossed = true;
            break;
           }
      if(!crossed)
         return(0);
     }
   if(C.div)
     {
      if(top)
         DivBearBuf[c] = MainDisp(c);
      else
         DivBullBuf[c] = MainDisp(c);
     }
   if(!g_replaying)
     {
      if(g_divN >= ArraySize(g_divs))
         ArrayResize(g_divs, g_divN + 1, 1000);
      g_divs[g_divN].bull = !top;
      g_divs[g_divN].tP1 = time[p1];
      g_divs[g_divN].pr1 = px[p1];
      g_divs[g_divN].tP2 = time[p2];
      g_divs[g_divN].pr2 = px[p2];
      g_divs[g_divN].tF1 = time[b1];
      g_divs[g_divN].f1 = DispOf(b1);
      g_divs[g_divN].tF2 = time[b2];
      g_divs[g_divN].f2 = DispOf(b2);
      g_divs[g_divN].tC = time[c];
      g_divs[g_divN].yA = DivArrowAt(c, top);
      g_divN++;
     }
   return(top ? EV_DIV_BEAR : EV_DIV_BULL);
  }

int DivergenceAt(const int c, const datetime &time[], const double &high[], const double &low[])
  {
   int R = C.divPivot;
   int p = c - R;
   if(p - R < 0)
      return(0);
   bool isHigh = true, isLow = true;
   for(int k = p - R; k < p; k++)
     {
      if(!(high[p] > high[k]))
         isHigh = false;
      if(!(low[p] < low[k]))
         isLow = false;
     }
   for(int k = p + 1; k <= c; k++)
     {
      if(!(high[p] >= high[k]))
         isHigh = false;
      if(!(low[p] <= low[k]))
         isLow = false;
     }
   PivFlag[p] = (isHigh ? 1.0 : 0.0) + (isLow ? 2.0 : 0.0);
   int ev = 0;
   if(isHigh)
      ev |= DivSide(c, p, true, time, high);
   if(isLow)
      ev |= DivSide(c, p, false, time, low);
   return(ev);
  }

//+------------------------------------------------------------------+
//| Everything that needs a CLOSED bar. Called once per closed bar,  |
//| in order; the forming bar never reaches it (MQLPASS 3 Blok 10)   |
//+------------------------------------------------------------------+
void ClosedBar(const int c, const datetime &time[], const double &high[], const double &low[])
  {
   int ev = 0;
   SpikeBuf[c] = EMPTY_VALUE;
   DivBullBuf[c] = EMPTY_VALUE;
   DivBearBuf[c] = EMPTY_VALUE;
   double h0 = g_dual ? FiShort[c] : FiMain[c];
   double h1 = g_dual ? FiShort[c - 1] : FiMain[c - 1];

   //--- Triple Screen setup: the candles turn against the trend
   if(C.trend && c - 1 >= g_vHist)
     {
      int dir = (int)TrendDir[c];
      if(dir > 0 && h0 < 0.0 && h1 >= 0.0)
         ev |= EV_SETUP_BUY;
      if(dir < 0 && h0 > 0.0 && h1 <= 0.0)
         ev |= EV_SETUP_SELL;
     }
   //--- Force Index crosses zero
   if(c - 1 >= g_vMain)
     {
      if(FiMain[c - 1] <= 0.0 && FiMain[c] > 0.0)
         ev |= EV_ZERO_UP;
      if(FiMain[c - 1] >= 0.0 && FiMain[c] < 0.0)
         ev |= EV_ZERO_DN;
     }
   //--- Force Index crosses the signal line (both views)
   if(g_sigOn && SigShown(c - 1) && SigShown(c))
     {
      double d1 = FiMain[c - 1] - SigRaw[c - 1], d0 = FiMain[c] - SigRaw[c];
      if(d1 <= 0.0 && d0 > 0.0)
         ev |= EV_SIG_UP;
      if(d1 >= 0.0 && d0 < 0.0)
         ev |= EV_SIG_DN;
     }
   //--- spike: the candle leaves the range of its previous W bars (raw values, so both scales agree)
   int W = C.spikeWindow;
   if(g_spikeOn && c - W >= g_vHist)
     {
      double mx = -DBL_MAX, mn = DBL_MAX;
      for(int j = c - W; j < c; j++)
        {
         double v = g_dual ? FiShort[j] : FiMain[j];
         if(v > mx)
            mx = v;
         if(v < mn)
            mn = v;
        }
      bool up = (h0 > 0.0 && h0 > mx);
      bool dn = (h0 < 0.0 && h0 < mn);
      if(up || dn)
        {
         ev |= up ? EV_SPIKE_UP : EV_SPIKE_DN;
         if(C.spikes)
            SpikeBuf[c] = HistBuf[c];
        }
     }
   if(g_divOn)
      ev |= DivergenceAt(c, time, high, low);
   EventFlags[c] = ev;
  }

//+------------------------------------------------------------------+
//| Alerts: once per closed bar, never for a bar that closed before  |
//| the indicator started                                            |
//+------------------------------------------------------------------+
string JoinEv(const string a, const string b)
  {
   return(a == "" ? b : a + ", " + b);
  }

void FireAlerts(const int ev, const datetime barTime)
  {
   string what = "";
   if((ev & EV_SETUP_BUY) != 0)
      what = JoinEv(what, "buy zone started (pullback in an uptrend)");
   if((ev & EV_SETUP_SELL) != 0)
      what = JoinEv(what, "sell zone started (rally in a downtrend)");
   if((ev & EV_DIV_BULL) != 0)
      what = JoinEv(what, "bullish divergence");
   if((ev & EV_DIV_BEAR) != 0)
      what = JoinEv(what, "bearish divergence");
   if((ev & EV_SPIKE_UP) != 0)
      what = JoinEv(what, "bullish force spike");
   if((ev & EV_SPIKE_DN) != 0)
      what = JoinEv(what, "bearish force spike");
   if((ev & EV_ZERO_UP) != 0)
      what = JoinEv(what, "Force Index above zero");
   if((ev & EV_ZERO_DN) != 0)
      what = JoinEv(what, "Force Index below zero");
   if((ev & EV_SIG_UP) != 0)
      what = JoinEv(what, "Force Index above the signal line");
   if((ev & EV_SIG_DN) != 0)
      what = JoinEv(what, "Force Index below the signal line");
   if(what == "")
      return;
   string msg = "Elder Force Zones " + _Symbol + " " + TfName((ENUM_TIMEFRAMES)_Period) + ": " + what +
                " (bar " + TimeToString(barTime, TIME_DATE | TIME_MINUTES) + ")";
   if(C.aPopup)
      Alert(msg);
   if(C.aPush)
     {
      //--- a push notification carries at most 255 characters; a longer text says it was cut (MQLPASS 10.4)
      string push = (StringLen(msg) > 255) ? StringSubstr(msg, 0, 250) + " ..." : msg;
      if(!SendNotification(push) && !g_pushWarned)
        {
         Print("Elder Force Zones: push notification failed (error ", GetLastError(), "). Check Tools > Options > Notifications.");
         g_pushWarned = true;
        }
     }
   if(C.aEmail)
     {
      if(!SendMail("Elder Force Zones " + _Symbol, msg) && !g_mailWarned)
        {
         Print("Elder Force Zones: e-mail failed (error ", GetLastError(), "). Check Tools > Options > Email.");
         g_mailWarned = true;
        }
     }
  }

//+------------------------------------------------------------------+
//| Divergence lines: drawn once, named by bar time (MQLPASS 11.8),  |
//| no read-back from the chart on the drawing path (MQLPASS 11.7)   |
//+------------------------------------------------------------------+
//--- the chart background is read in OnInit and on CHARTEVENT_CHART_CHANGE, never on the drawing path (MQLPASS 11.7)
color    g_bg = clrBlack;

//--- the divergence colours come from the Inputs tab (the arrows are objects, the Colors tab has no row for
//--- them). A colour equal to the chart background, or None, falls back to the default so they stay visible.
color VisibleColour(const color c, const color fallback)
  {
   return((c == clrNONE || c == g_bg) ? fallback : c);
  }

void ResolveLineColours()
  {
   g_clrBull = VisibleColour(C.colDivBull, clrDeepSkyBlue);
   g_clrBear = VisibleColour(C.colDivBear, clrOrangeRed);
  }

string DivName(const int k)
  {
   return(g_inst + (g_divs[k].bull ? "DU_" : "DD_") + IntegerToString((long)g_divs[k].tP2));
  }

void Segment(const string name, const int sub, const datetime t1, const double v1,
             const datetime t2, const double v2, const color clr, const string tip)
  {
   if(!ObjectCreate(0, name, OBJ_TREND, sub, t1, v1, t2, v2))
     {
      ObjectMove(0, name, 0, t1, v1);
      ObjectMove(0, name, 1, t2, v2);
     }
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, 2);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, tip);
  }

//--- the divergence arrow: three times the normal size, anchored at the edge of the bar's drawing so it sits
//--- on the background (OrangeRed has 1.7:1 against an orange candle, 6.1:1 against black)
void ArrowObj(const string name, const datetime t, const double v, const bool bull, const color clr, const string tip)
  {
   if(!ObjectCreate(0, name, OBJ_ARROW, g_subwin, t, v))
      ObjectMove(0, name, 0, t, v);
   ObjectSetInteger(0, name, OBJPROP_ARROWCODE, bull ? 233 : 234);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, bull ? ANCHOR_TOP : ANCHOR_BOTTOM);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, 3);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, tip);
  }

void DrawDiv(const int k)
  {
   string base = DivName(k);
   color clr = g_divs[k].bull ? g_clrBull : g_clrBear;
   string tip = g_divs[k].bull ? DIV_TIP_BULL : DIV_TIP_BEAR;   // arrow and lines say the same
   if(g_subwin > 0 && g_divs[k].yA != EMPTY_VALUE)
      ArrowObj(base + "_A", g_divs[k].tC, g_divs[k].yA, g_divs[k].bull, clr, tip);
   if(!C.divLines)
      return;
   Segment(base + "_P", 0, g_divs[k].tP1, g_divs[k].pr1, g_divs[k].tP2, g_divs[k].pr2, clr, tip);
   if(g_subwin > 0 && g_divs[k].f1 != EMPTY_VALUE && g_divs[k].f2 != EMPTY_VALUE)
      Segment(base + "_F", g_subwin, g_divs[k].tF1, g_divs[k].f1, g_divs[k].tF2, g_divs[k].f2, clr, tip);
  }

void DeleteDiv(const int k)
  {
   string base = DivName(k);
   ObjectDelete(0, base + "_A");
   ObjectDelete(0, base + "_P");
   ObjectDelete(0, base + "_F");
  }

//--- keeps the newest EFI_DIV_KEEP divergences on the chart (arrow and lines): adds new ones, removes the ones
//--- that fell out
void SyncLines(const bool rebuilt)
  {
   if(!DivObjectsOn() || g_subwin < 0)
      return;
   int first = MathMax(0, g_divN - EFI_DIV_KEEP);
   bool changed = false;
   if(rebuilt)
     {
      g_divOldest = first;
      g_divDrawnTo = first;
     }
   for(int k = g_divOldest; k < first; k++)
     {
      DeleteDiv(k);
      changed = true;
     }
   for(int k = MathMax(g_divDrawnTo, first); k < g_divN; k++)
     {
      DrawDiv(k);
      changed = true;
     }
   g_divOldest = first;
   g_divDrawnTo = g_divN;
   if(changed)
      ChartRedraw();
  }

//--- a second copy of this indicator sweeps the bare prefix in its OnInit and takes our lines with it;
//--- once a second, the newest line is looked up (timer, not the tick path) and the set redrawn from memory
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_CHART_CHANGE)
      return;
   color was = g_bg;
   g_bg = (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   if(g_bg == was)
      return;
   ApplyCandleColours();                         // the blend is toward the background
   if(DivObjectsOn() && g_subwin >= 0)
     {
      ResolveLineColours();
      for(int k = g_divOldest; k < g_divDrawnTo; k++)
         DrawDiv(k);
     }
   ChartRedraw();
  }

void OnTimer()
  {
   if(!DivObjectsOn() || g_subwin < 0 || g_divDrawnTo <= g_divOldest)
      return;
   if(ObjectFind(0, DivName(g_divDrawnTo - 1) + (C.divLines ? "_P" : "_A")) < 0)
     {
      for(int k = g_divOldest; k < g_divDrawnTo; k++)
         DrawDiv(k);
      ChartRedraw();
     }
  }

//+------------------------------------------------------------------+
//| A chart or template that stored this indicator from an older     |
//| build restores only the plots it stored. Measured 2026-09-24     |
//| (Bybit, NAS100 H1/M5, a chart saved with 1.2): plots 0-1 intact, |
//| on plots 2-5 every PlotIndexGet/Set call failed with 4603 and    |
//| draw=0 - the code cannot add them back (MQLPASS 7.4).            |
//+------------------------------------------------------------------+
int PlotsAvailable()
  {
   int want[EFI_PLOTS] = {DRAW_COLOR_CANDLES, DRAW_COLOR_LINE, DRAW_COLOR_LINE, DRAW_ARROW, DRAW_NONE, DRAW_NONE,
                          DRAW_NONE, DRAW_NONE, DRAW_NONE};
   for(int p = 0; p < EFI_PLOTS; p++)
     {
      ResetLastError();
      long t = PlotIndexGetInteger(p, PLOT_DRAW_TYPE);
      if(GetLastError() != 0 || t != want[p])
         return(p);
     }
   return(EFI_PLOTS);
  }

void NoticeLabel(const string name, const string text, const int y)
  {
   ObjectCreate(0, name, OBJ_LABEL, g_subwin, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, 8);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrOrange);
   ObjectSetString(0, name, OBJPROP_FONT, EFI_FONT);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, "\n");   // the notice is its own text; no tooltip repeating it
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
  }

//--- the missing plots are said on the chart itself, not only in the journal: nobody reads the journal
//--- to find out why a setting does nothing
void ShowLayoutNotice()
  {
   if(g_noDraw || g_subwin < 0)
      return;
   int line = (int)MathCeil(9 * 4.0 / 3.0) + 4;   // 9 pt at 96 dpi plus spacing (MQLPASS 11.5)
   //--- a label shows at most 63 characters: the two long lines of the first build were cut on the harness
   //--- chart ("...some lines, mar", "...then save"), so the notice is four short lines (MQLPASS 10.4)
   string note[4] = {"This chart kept the layout of an older version:",
                     "some lines, markers or values cannot be drawn.",
                     "Remove the indicator from the chart and add it again,",
                     "then save your templates again."};
   for(int k = 0; k < 4; k++)
      NoticeLabel(g_inst + "NOTE" + IntegerToString(k + 1), note[k], 20 + k * line);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| The calculation. OnCalculate passes the terminal's arrays; the  |
//| DEV build passes its own to replay bars tick by tick.            |
//+------------------------------------------------------------------+
int EfiCalc(const int rates_total, const int prev_calculated, const datetime &time[],
            const double &open[], const double &high[], const double &low[], const double &close[],
            const long &tick_volume[], const long &volume[], const int &spread[])
  {
   if(rates_total < 3)
      return(0);
   if(!g_stylesApplied && !g_replaying)
     {
      ApplyPlotStyles();                          // after the chart has re-applied what it stored (MQLPASS 7.1)
      g_plotsAvail = PlotsAvailable();
      if(g_plotsAvail < EFI_PLOTS)
         Print("Elder Force Zones: this chart restored the indicator with ", g_plotsAvail, " of its ", EFI_PLOTS,
               " plots, the layout of an older version. Remove it from the chart and add it again, then save your templates again.");
      g_stylesApplied = true;
     }
   bool full = (prev_calculated <= 0 || prev_calculated > rates_total);

   //--- higher-timeframe trend: read on a full pass or a new chart bar; history is recoloured once
   //--- when that series first arrives
   if(g_htf && (full || rates_total != prev_calculated || !g_hReady))
     {
      int st = HtfSync();
      if(st == 1 && !g_hEverReady)
        {
         g_hEverReady = true;
         full = true;
        }
      if(st == -1 && !g_hReady && !g_hWarned && !g_replaying)
        {
         Print("Elder Force Zones: waiting for ", TfName(g_trendTF), " history; the trend colours appear when it has loaded.");
         g_hWarned = true;
        }
     }

   int start;
   if(full)
     {
      //--- real volume: many CFD symbols report none; fall back to tick volume instead of drawing a flat line
      bool wasFallback = g_volFallback;
      if(C.volume == VOLUME_REAL)
        {
         long s = 0;
         for(int k = MathMax(0, rates_total - 100); k < rates_total; k++)
            s += volume[k];
         g_useReal = (s > 0);
         g_volFallback = !g_useReal;
         if(g_volFallback && !g_volWarned && !g_replaying)
           {
            Print("Elder Force Zones: ", _Symbol, " reports no real volume (last 100 bars); tick volume is used instead.");
            g_volWarned = true;
           }
        }
      else
        {
         g_useReal = false;
         g_volFallback = false;
        }
      if(wasFallback != g_volFallback && !g_replaying)
         IndicatorSetString(INDICATOR_SHORTNAME, ShortName());
      if(!g_replaying)
        {
         g_divN = 0;
         if(!g_noDraw)
           {
            ObjectsDeleteAll(0, g_inst);
            g_subwin = ChartWindowFind();
            ResolveLineColours();
            if(g_plotsAvail < EFI_PLOTS)
               ShowLayoutNotice();
           }
        }
      if(rates_total < g_vHist + 10 && !g_fewWarned && !g_replaying)
        {
         Print("Elder Force Zones: ", rates_total, " bars on the chart; at least ", g_vHist + 10, " are needed before it draws.");
         g_fewWarned = true;
        }
      start = 0;
     }
   else
     {
      start = prev_calculated - 1;
      if(g_subwin < 0 && !g_noDraw && !g_replaying && rates_total != prev_calculated)
         g_subwin = ChartWindowFind();
     }

   for(int i = start; i < rates_total && !IsStopped(); i++)
     {
      ForceEmaAt(FiMain, C.period, i, close, tick_volume, volume);
      if(g_dual)
         ForceEmaAt(FiShort, C.shortPeriod, i, close, tick_volume, volume);
      else
         FiShort[i] = 0.0;
      if(g_sigOn)
         SignalAt(i);
      else
        {
         SigRaw[i] = 0.0;
         SigSeed[i] = 0.0;
        }
      TrendAt(i, time, close);
      ScaleAt(i, high, low, close, tick_volume, volume);
      DisplayAt(i);
      //--- closed-bar products are written by ClosedBar() once this bar has closed
      SpikeBuf[i] = EMPTY_VALUE;
      DivBullBuf[i] = EMPTY_VALUE;
      DivBearBuf[i] = EMPTY_VALUE;
      EventFlags[i] = 0.0;
      PivFlag[i] = 0.0;
     }
   if(IsStopped())
      return(0);
   for(int c = MathMax(start, 1); c <= rates_total - 2; c++)
      ClosedBar(c, time, high, low);

   if(!C.liveBar)
     {
      HistBuf[rates_total - 1] = EMPTY_VALUE;
      CandleO[rates_total - 1] = EMPTY_VALUE;
      CandleH[rates_total - 1] = EMPTY_VALUE;
      CandleL[rates_total - 1] = EMPTY_VALUE;
      CandleC[rates_total - 1] = EMPTY_VALUE;
      LineBuf[rates_total - 1] = EMPTY_VALUE;
      SigBuf[rates_total - 1] = EMPTY_VALUE;
      SigVal[rates_total - 1] = EMPTY_VALUE;
      FiVal[rates_total - 1] = EMPTY_VALUE;
     }

   if(!g_replaying)
     {
      int cb = rates_total - 2;
      if(!g_alertArmed)
        {
         g_lastAlertTime = time[cb];
         g_alertArmed = true;
        }
      else
         if(time[cb] > g_lastAlertTime)
           {
            g_lastAlertTime = time[cb];
            int ev = ((int)EventFlags[cb]) & g_alertMask;
            if(ev != 0 && !MQLInfoInteger(MQL_TESTER))
               FireAlerts(ev, time[cb]);
           }
      SyncLines(full);
     }
   return(rates_total);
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
#ifdef EFI_DEV
   bool wasReady = g_hEverReady;
#endif
   int r = EfiCalc(rates_total, prev_calculated, time, open, high, low, close, tick_volume, volume, spread);
#ifdef EFI_DEV
   if(r > 0 && g_devFirstNonZero < 0)
     {
      g_devFirstNonZero = 0;
      for(int i = 0; i < rates_total; i++)
         if(TrendDir[i] != 0.0)
            g_devFirstNonZero++;
     }
   else
      if(r > 0 && !wasReady && g_hEverReady)
         g_devLateHtf++;
   //--- the dump waits for the higher-timeframe series, so it shows the state a user sees once it has loaded
   if(r > 0 && !g_devDone && InpDevTag != "" && (!g_htf || g_hReady))
      DevRun(rates_total, time, open, high, low, close, tick_volume, volume, spread);
#endif
   return(r);
  }

#ifdef EFI_DEV
//+------------------------------------------------------------------+
//| DEV ONLY - never in the release build.                           |
//| After the first complete calculation: replays the last bars      |
//| through EfiCalc tick by tick and counts every buffer value that  |
//| differs from the full calculation (MQLPASS 3 Blok 10 acceptance  |
//| test, in the terminal), then writes the inputs actually used,    |
//| the bars, every buffer and the higher-timeframe series           |
//| to MQL5\Files\EFI\ for verify_efi.py.                            |
//+------------------------------------------------------------------+
void DevOverrides(const string cfg)
  {
   string parts[];
   int n = StringSplit(cfg, (ushort)';', parts);
   for(int i = 0; i < n; i++)
     {
      string kv[];
      if(StringSplit(parts[i], (ushort)'=', kv) != 2)
         continue;
      string k = kv[0];
      double v = StringToDouble(kv[1]);
      int iv = (int)v;
      if(k == "mode")
         C.mode = iv;
      else if(k == "period")
         C.period = iv;
      else if(k == "short")
         C.shortPeriod = iv;
      else if(k == "vol")
         C.volume = iv;
      else if(k == "scale")
         C.scale = iv;
      else if(k == "norm")
         C.normPeriod = iv;
      else if(k == "live")
         C.liveBar = (iv != 0);
      else if(k == "sig")
         C.sigMethod = iv;
      else if(k == "sigp")
         C.sigPeriod = iv;
      else if(k == "trend")
         C.trend = (iv != 0);
      else if(k == "ttf")
         C.trendTF = iv;
      else if(k == "tper")
         C.trendPeriod = iv;
      else if(k == "spikes")
         C.spikes = (iv != 0);
      else if(k == "swin")
         C.spikeWindow = iv;
      else if(k == "div")
         C.div = (iv != 0);
      else if(k == "dpiv")
         C.divPivot = iv;
      else if(k == "dgap")
         C.divMaxGap = iv;
      else if(k == "dzero")
         C.divZero = (iv != 0);
      else if(k == "dlines")
         C.divLines = (iv != 0);
      else if(k == "a_setup")
         C.aSetup = (iv != 0);
      else if(k == "a_div")
         C.aDiv = (iv != 0);
      else if(k == "a_spike")
         C.aSpike = (iv != 0);
      else if(k == "a_zero")
         C.aZero = (iv != 0);
      else if(k == "a_signal")
         C.aSignal = (iv != 0);
      else if(k == "lines")
         C.lineStyle = iv;
      else if(k == "htfdelay")
        {
         g_devHtfDelay = iv;
         g_devHtfDelayReq = iv;
        }
     }
  }

#define DEV_NBUF 24

//--- buffer q in SetIndexBuffer order
double DevBuf(const int q, const int i)
  {
   switch(q)
     {
      case 0:
         return(CandleO[i]);
      case 1:
         return(CandleH[i]);
      case 2:
         return(CandleL[i]);
      case 3:
         return(CandleC[i]);
      case 4:
         return(HistClr[i]);
      case 5:
         return(SigBuf[i]);
      case 6:
         return(SigClr[i]);
      case 7:
         return(LineBuf[i]);
      case 8:
         return(LineClr[i]);
      case 9:
         return(SpikeBuf[i]);
      case 10:
         return(DivBullBuf[i]);
      case 11:
         return(DivBearBuf[i]);
      case 12:
         return(FiVal[i]);
      case 13:
         return(SigVal[i]);
      case 14:
         return(HistBuf[i]);
      case 15:
         return(FiMain[i]);
      case 16:
         return(FiShort[i]);
      case 17:
         return(SigRaw[i]);
      case 18:
         return(SigSeed[i]);
      case 19:
         return(TrendEma[i]);
      case 20:
         return(TrendDir[i]);
      case 21:
         return(ScaleBuf[i]);
      case 22:
         return(PivFlag[i]);
      default:
         break;
     }
   return(EventFlags[i]);
  }

void DevWriteD(const int fh, const double v)
  {
   FileWriteDouble(fh, v);
  }

void DevRun(const int n, const datetime &time[], const double &open[], const double &high[],
            const double &low[], const double &close[], const long &tick_volume[],
            const long &volume[], const int &spread[])
  {
   g_devDone = true;
   int N = MathMin(InpDevBars, n);
   int from = n - N;
   //--- 1. what the full calculation produced
   double snap[];
   ArrayResize(snap, DEV_NBUF * n);
   for(int q = 0; q < DEV_NBUF; q++)
      for(int i = 0; i < n; i++)
         snap[q * n + i] = DevBuf(q, i);
   //--- 2. replay the last K bars: 1, 3 or 10 ticks per bar, the forming bar partly built
   int K = MathMax(0, MathMin(InpDevReplay, n - 50));
   datetime T[];
   double O[], H[], L[], Cl[];
   long TV[], RV[];
   int SP[];
   ArrayCopy(T, time, 0, 0, n);
   ArrayCopy(O, open, 0, 0, n);
   ArrayCopy(H, high, 0, 0, n);
   ArrayCopy(L, low, 0, 0, n);
   ArrayCopy(Cl, close, 0, 0, n);
   ArrayCopy(TV, tick_volume, 0, 0, n);
   ArrayCopy(RV, volume, 0, 0, n);
   ArrayCopy(SP, spread, 0, 0, n);
   int calls = 0;
   g_replaying = true;
   int prev = EfiCalc(n - K, 0, T, O, H, L, Cl, TV, RV, SP);
   calls++;
   int ticksCycle[3] = {1, 3, 10};
   for(int b = n - K; b < n && !IsStopped(); b++)
     {
      int ticks = ticksCycle[(b - (n - K)) % 3];
      double o = open[b], c = close[b], hh = high[b], ll = low[b];
      long tv = tick_volume[b], rv = volume[b];
      for(int t = 1; t <= ticks; t++)
        {
         if(t < ticks)
           {
            double fr = (double)t / ticks;
            Cl[b] = o + (c - o) * fr + (hh - ll) * 0.15 * MathSin(3.0 * t + b);
            H[b] = MathMax(o, Cl[b]);
            L[b] = MathMin(o, Cl[b]);
            long pv = (long)(tv * fr);
            TV[b] = (pv < 1) ? 1 : pv;
            RV[b] = (long)(rv * fr);
           }
         else
           {
            Cl[b] = c;
            H[b] = hh;
            L[b] = ll;
            TV[b] = tv;
            RV[b] = rv;
           }
         prev = EfiCalc(b + 1, prev, T, O, H, L, Cl, TV, RV, SP);
         calls++;
        }
     }
   int mism[DEV_NBUF];
   ArrayInitialize(mism, 0);
   for(int q = 0; q < DEV_NBUF; q++)
      for(int i = 0; i < n; i++)
         if(DevBuf(q, i) != snap[q * n + i])
            mism[q]++;
   g_replaying = false;
   //--- 3. back to the terminal's own arrays
   EfiCalc(n, 0, time, open, high, low, close, tick_volume, volume, spread);

   //--- 4. write
   string tfn = TfName((ENUM_TIMEFRAMES)_Period);
   string base = "EFI\\" + InpDevTag + "_" + _Symbol + "_" + tfn;
   int fh = FileOpen(base + ".bin", FILE_WRITE | FILE_BIN);
   if(fh == INVALID_HANDLE)
     {
      Print("EFI DEV: cannot write ", base, ".bin, error ", GetLastError());
      return;
     }
   FileWriteInteger(fh, 0x31494645);              // "EFI1"
   FileWriteInteger(fh, 6);                       // layout version (6: 24 buffers, value plots for the tooltips)
   //--- inputs actually used (after the DEV overrides) and what was derived from them
   double cfg[];
   ArrayResize(cfg, 37);
   cfg[0] = C.mode;
   cfg[1] = C.period;
   cfg[2] = C.shortPeriod;
   cfg[3] = C.volume;
   cfg[4] = C.scale;
   cfg[5] = C.normPeriod;
   cfg[6] = C.liveBar ? 1.0 : 0.0;
   cfg[7] = C.sigMethod;
   cfg[8] = C.sigPeriod;
   cfg[9] = C.trend ? 1.0 : 0.0;
   cfg[10] = C.trendTF;
   cfg[11] = C.trendPeriod;
   cfg[12] = C.spikes ? 1.0 : 0.0;
   cfg[13] = C.spikeWindow;
   cfg[14] = C.div ? 1.0 : 0.0;
   cfg[15] = C.divPivot;
   cfg[16] = C.divMaxGap;
   cfg[17] = C.divZero ? 1.0 : 0.0;
   cfg[18] = C.divLines ? 1.0 : 0.0;
   cfg[19] = C.aSetup ? 1.0 : 0.0;
   cfg[20] = C.aDiv ? 1.0 : 0.0;
   cfg[21] = C.aSpike ? 1.0 : 0.0;
   cfg[22] = C.aZero ? 1.0 : 0.0;
   cfg[23] = C.aSignal ? 1.0 : 0.0;
   cfg[24] = g_vMain;
   cfg[25] = g_vShort;
   cfg[26] = g_vHist;
   cfg[27] = g_sigSeed;
   cfg[28] = g_sigGate0;
   cfg[29] = g_vTrend;
   cfg[30] = g_useReal ? 1.0 : 0.0;
   cfg[31] = g_htf ? 1.0 : 0.0;
   cfg[32] = PeriodSeconds(g_trendTF);
   cfg[33] = PeriodSeconds((ENUM_TIMEFRAMES)_Period);
   cfg[34] = g_devHtfDelayReq;
   cfg[35] = g_plotsAvail;
   cfg[36] = C.lineStyle;
   FileWriteInteger(fh, ArraySize(cfg));
   FileWriteArray(fh, cfg);
   FileWriteInteger(fh, N);
   FileWriteInteger(fh, DEV_NBUF);
   double col[];
   ArrayResize(col, N);
   for(int q = 0; q < 7; q++)
     {
      for(int i = 0; i < N; i++)
        {
         int s = from + i;
         col[i] = (q == 0) ? (double)time[s] : (q == 1) ? open[s] : (q == 2) ? high[s] : (q == 3) ? low[s] :
                  (q == 4) ? close[s] : (q == 5) ? (double)tick_volume[s] : (double)volume[s];
        }
      FileWriteArray(fh, col);
     }
   for(int q = 0; q < DEV_NBUF; q++)
     {
      for(int i = 0; i < N; i++)
         col[i] = snap[q * n + from + i];
      FileWriteArray(fh, col);
     }
   FileWriteInteger(fh, K);
   FileWriteInteger(fh, calls);
   FileWriteArray(fh, mism);
   FileWriteInteger(fh, g_htf ? g_hN : 0);
   if(g_htf && g_hN > 0)
     {
      double ht[];
      ArrayResize(ht, g_hN);
      for(int j = 0; j < g_hN; j++)
         ht[j] = (double)g_hT[j];
      FileWriteArray(fh, ht);
      FileWriteArray(fh, g_hC, 0, g_hN);
      FileWriteDouble(fh, (double)g_hForming);
     }
   //--- divergences whose second pivot lies in the written window
   int nd = 0;
   for(int k = 0; k < g_divN; k++)
      if(g_divs[k].tP2 >= time[from])
         nd++;
   FileWriteInteger(fh, nd);
   for(int k = 0; k < g_divN; k++)
     {
      if(g_divs[k].tP2 < time[from])
         continue;
      DevWriteD(fh, g_divs[k].bull ? 1.0 : 0.0);
      DevWriteD(fh, (double)g_divs[k].tP1);
      DevWriteD(fh, g_divs[k].pr1);
      DevWriteD(fh, (double)g_divs[k].tP2);
      DevWriteD(fh, g_divs[k].pr2);
      DevWriteD(fh, (double)g_divs[k].tF1);
      DevWriteD(fh, g_divs[k].f1);
      DevWriteD(fh, (double)g_divs[k].tF2);
      DevWriteD(fh, g_divs[k].f2);
     }
   //--- layout 2: how the higher-timeframe series reached this instance
   FileWriteInteger(fh, g_devFirstNonZero);
   FileWriteInteger(fh, g_devLateHtf);
   FileClose(fh);
   int dh = FileOpen(base + ".done", FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(dh != INVALID_HANDLE)
     {
      FileWriteString(dh, "bars " + IntegerToString(n) + " written " + IntegerToString(N) + " replayed " +
                      IntegerToString(K) + " calls " + IntegerToString(calls) + "\r\nDONE\r\n");
      FileClose(dh);
     }
   Print("EFI DEV: wrote ", base, " (", N, " bars, replay ", K, " bars / ", calls, " calls)");
  }
#endif
//+------------------------------------------------------------------+
