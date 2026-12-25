//+------------------------------------------------------------------+
//|                                            Quant Trend Cloud.mq5 |
//|                                                       algoteknik |
//|                                                                  |
//| A cloud that is a regime, and a panel that says what it is.       |
//|                                                                  |
//| THE CLOUD is the band between Kaufman's adaptive average and the  |
//| VIDYA line. Both are slow, and they part only where a trend has   |
//| actually turned: measured on gold M5, M20 and H1 and on EURUSD M5 |
//| and H1, the band changes colour about twenty times in a thousand  |
//| bars and a colour lives a median of thirty-odd bars. A band drawn |
//| between IE/2 and the average instead turns over about ninety      |
//| times and lives seven or eight - a thread that follows price, not |
//| a regime. IE/2 is drawn as a line over the cloud, where a fast    |
//| line belongs, and it holds one veto: see below.                   |
//|                                                                  |
//| THE CLOUD IS THE SIGNAL, AND IT IS THE WHOLE OF IT. There are no  |
//| arrows and no dots on this chart: where the band turns over and   |
//| where price leaves it are both plain to see, and a mark on top of |
//| them is a second opinion nobody asked for.                        |
//|                                                                  |
//| THE BRIGHTNESS DOES NOT CONFIRM A TURN. A bar is drawn in full    |
//| colour when its candle OPENED and CLOSED clear of the whole band  |
//| AND the IE/2 line stands clear of it too, on the cloud's side,    |
//| and faded otherwise. At a crossing the two slow lines are equal,  |
//| so the band has no thickness, and price - which moved the lines   |
//| across each other - is already beyond it: measured on seven       |
//| series, the turn bar itself is bright on 90 to 93% of turns. What |
//| the brightness separates is inside a regime: faded is price back  |
//| in the band, a pullback; bright is price standing clear of it.    |
//| The line's half is the owner's rule - a candle clear of the band  |
//| while the fast line is not does not count. At the shipped period  |
//| that is four or five bars in a thousand, under one in a hundred   |
//| of the bars where the candle is clear; at a period of twenty it   |
//| is a third of them or more. The panel says the same in words,     |
//| and every value is published for an expert.                      |
//|                                                                  |
//| The panel follows the house dashboard standard (MQLPASS 11): one  |
//| coordinate system whatever corner it is anchored to, the Onyx and |
//| gold palette, Trebuchet for the headers and Consolas for the      |
//| data, every value compared in memory before it is written, and    |
//| nothing read back from the chart on a tick.                       |
//|                                                                  |
//| Nothing here trades. Every value is published for iCustom, so an  |
//| expert can read exactly what this chart shows.                    |
//+------------------------------------------------------------------+
#define QTC_VERSION "1.0"

#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   QTC_VERSION
#property description "The cloud is the band between the adaptive average and VIDYA - a regime that changes about twenty times in a thousand bars, not a thread that follows price."
#property description "No arrows and no dots. The colour is the regime; the brightness shows whether the candle and the IE/2 line stand clear of the band - it marks pullbacks inside a regime and does not confirm a turn."
#property description "It draws only and places no orders. Every value is published for iCustom."
#property indicator_chart_window
#property indicator_buffers 15
#property indicator_plots   5

//--- plot 0: the cloud, filled between the two slow lines
#property indicator_label1  "Cloud"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  clrTeal, clrChocolate
//--- plot 1: the same band while price has not left it, faded
#property indicator_label2  "Cloud (price still inside)"
#property indicator_type2   DRAW_FILLING
#property indicator_color2  clrTeal, clrChocolate
//--- plot 2: IE/2 - the fast line, drawn over the cloud and nothing more
#property indicator_label3  "IE/2"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrTeal
#property indicator_width3  1
//--- plot 3: the adaptive average, one edge of the band
#property indicator_label4  "Adaptive average"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrSlateGray
#property indicator_width4  2
//--- plot 4: VIDYA, the other edge
#property indicator_label5  "VIDYA"
#property indicator_type5   DRAW_LINE
#property indicator_style5  STYLE_DOT
#property indicator_color5  clrGray
#property indicator_width5  1

#define QTC_PREFIX      "QTC_"
#define QTC_PANEL       QTC_PREFIX "P_"
#define QTC_MAXWARM     20000          // the walk that seeds IE/2 on a cold start
#define QTC_SPREAD_BARS 72             // the window the cost average is read over
#define QTC_ATR_PERIOD  14
#define QTC_QUIET_BARS  1000           // the history a market is called quiet against - its own
#define QTC_ROWS        6
#define QTC_MAXLINES    3              // a value that does not fit wraps, at most this far
#define QTC_KEYCHARS    9              // the key column, in characters of a monospace face
#define QTC_MAX_PERIOD  200            // the longest period any line accepts
#define QTC_MAX_DEBIAS  5000           // the longest IE/2 de-bias window

//--- MQLPASS 11.2: the house dashboard palette
#define QTC_C_PLATE  C'15,15,15'       // onyx dark
#define QTC_C_EDGE   C'200,120,0'      // gold, and the same gold for the headers
#define QTC_C_KEY    clrSilver
#define QTC_C_VALUE  clrWhite
#define QTC_C_FOOT   C'120,120,120'
#define QTC_C_GOOD   C'62,158,140'
#define QTC_C_WARN   C'200,134,47'
#define QTC_C_AMA    C'112,128,144'    // the adaptive average's own line (slate grey)
//--- MQLPASS 11.5: one family name per role, and no style suffix. "Consolas
//--- Bold" is not a family and resolves to a different face on some machines.
#define QTC_F_HEAD   "Trebuchet MS"
#define QTC_F_DATA   "Consolas"

//--- MQLPASS 11.4: a number a reader may reasonably want in another unit is an
//--- input, not the product's opinion. The band's width is dollars to one
//--- trader and points to the next.
enum ENUM_QTC_WIDTH
  {
   QTC_W_PRICE  = 0,   // Price
   QTC_W_POINTS = 1,   // Points
   QTC_W_BOTH   = 2    // Price and points
  };

input group "1. THE CLOUD"
input int    InpAmaPeriod    = 9;          // Adaptive average period
input int    InpAmaFast      = 2;          // Adaptive average fast constant
input int    InpAmaSlow      = 30;         // Adaptive average slow constant
input int    InpVidyaCmo     = 9;          // VIDYA momentum period
input int    InpVidyaEma     = 13;         // VIDYA average period

input group "2. THE FAST LINE"
input bool   InpShowIe2      = true;       // Draw the IE/2 line (hiding it does not change the rule)
input int    InpIe2Period    = 5;          // IE/2 regression period
input int    InpIe2Debias    = 500;        // IE/2 de-bias window (0 = raw: the level then follows chart depth)

input group "3. THE CHART"
input int    InpCloudPct     = 28;         // Cloud strength (percent toward the regime colour, 0 = off)
input bool   InpFadeCloud    = true;       // Fade the cloud where the candle or IE/2 is back inside it
input int    InpFadeStrength = 60;         // How strong the faded cloud still is (% of the strength above)
input bool   InpShowLines    = true;       // Draw the two edges of the cloud
input color  InpLongColour   = C'62,158,140';   // Long regime colour (the average above VIDYA)
input color  InpShortColour  = C'200,134,47';   // Short regime colour (the average below VIDYA)
input color  InpVidyaColour  = C'150,160,168';  // VIDYA line colour

input group "4. QUIET MARKET"
input int    InpQuietPct     = 20;         // Quiet: the range per unit of cost is in the lowest N% of the last 1,000 bars (0 = never)
input double InpQuietFloor   = 0.0;        // Also demand ATR be this many times the cost (0 = off; 12 was gold's number)
input double InpCommissionLot = 0.0;       // Commission per lot per round trip, account currency (0 = none)

input group "5. PANEL"
input bool   InpShowPanel    = true;       // Show the panel
input ENUM_BASE_CORNER InpPanelCorner = CORNER_LEFT_UPPER; // Panel corner
input int    InpCornerX      = 12;         // Panel distance from that corner, across
input int    InpCornerY      = 22;         // Panel distance from that corner, down
input int    InpPanelFont    = 9;          // Panel text size
input ENUM_QTC_WIDTH InpWidthUnit = QTC_W_BOTH; // Show the band's width in
input bool   InpPanelDrag    = true;       // Let the panel be dragged with the mouse

input group "6. ALERTS"
input bool   InpAlertPopup   = false;      // Alert when the cloud turns, or price leaves it (terminal popup)
input bool   InpAlertPush    = false;      // The same alerts, pushed to the phone

//--- plotted
double B_CloudA[], B_CloudB[];             // the cloud once price has left the band
double B_FadeA[],  B_FadeB[];              // the same band while price is still inside it
double B_Ie2[], B_Ama[], B_Vidya[];
//--- published for iCustom, not drawn
double B_Side[];                           // +1 the average is above VIDYA, -1 below
double B_Beyond[];                         // 1 the candle AND IE/2 are clear of the band, 0 not
double B_Fast[];                           // where IE/2 stands: +1 above the band, 0 inside it, -1 below
double B_Pays[];                           // 1 not quiet, 0 quiet, -1 the rule is off
double B_Ratio[];                          // ATR / cost: the range this bar offers per unit of cost
double B_Rank[];                           // where that number stands in the last 1,000 bars, 0 to 1
//--- working
double A_Ilrs[], A_Bias[];

int      g_digits = 5;
double   g_point  = 0.00001;
color    g_tintLong, g_tintShort, g_fadeLong, g_fadeShort;
datetime g_lastEvent = 0;                // the closed bar whose events were last handled
bool     g_spreadKnown = true;             // does this broker's history record a spread at all
bool     g_stylesApplied = false;          // the plot styles were re-applied on the first OnCalculate
long     g_bg = 0;
//--- the panel's geometry, all of it in one coordinate system (MQLPASS 11.1)
int      g_ox = 0, g_oy = 0;               // the panel's origin, top-left of the chart
int      g_panelW = 0, g_panelH = 0;
int      g_rowH = 17, g_keyW = 64, g_valMax = 300, g_headH = 28, g_footH = 16;
int      g_chartW = 1280, g_chartH = 800;
bool     g_fontOk = false;                 // the data face resolved and can be measured
bool     g_panelBuilt = false;
bool     g_layoutDirty = true;
bool     g_panelChanged = false;           // something was written since the last redraw
bool     g_dragging = false;
int      g_dragDX = 0, g_dragDY = 0;
bool     g_prevLeft = false;
bool     g_gvDirty = false;
string   g_gvName = "";
//--- every panel object with its offset from the origin: the plate, the rule,
//--- the two header labels, a key and up to QTC_MAXLINES value lines per row,
//--- and the footer
string   g_objName[QTC_ROWS * (QTC_MAXLINES + 1) + 5];
int      g_objDX[QTC_ROWS * (QTC_MAXLINES + 1) + 5], g_objDY[QTC_ROWS * (QTC_MAXLINES + 1) + 5];
int      g_objCount = 0;
//--- what was last SENT, so a comparison never reads the chart (MQLPASS 11.7)
string   g_cacheText[QTC_ROWS];
color    g_cacheCol[QTC_ROWS];
string   g_lineText[QTC_ROWS][QTC_MAXLINES];
int      g_rowLines[QTC_ROWS];
int      g_lineW[QTC_ROWS][QTC_MAXLINES];

void QTC_Panel(const int rates_total, const datetime &time[]);
void QTC_Events(const int rates_total, const int prev_calculated, const datetime &time[]);
void QTC_ReadChart();
void QTC_PanelOrigin();
void QTC_PanelMove();
void QTC_PanelLayout();
bool QTC_FontResolves();
int  QTC_TextW(const string s, const string face, const int size);

//+------------------------------------------------------------------+
//| A colour blended toward the chart's background, so the cloud is a |
//| tint and not a slab. 100 keeps the colour, 0 disappears into it.  |
//+------------------------------------------------------------------+
color QTC_Tint(const color c, const int pct)
  {
   int p  = (int)MathMax(0, MathMin(100, pct));
   int ci = (int)c, bi = (int)g_bg;
   int r = ((ci & 0xFF) * p + (bi & 0xFF) * (100 - p)) / 100;
   int g = (((ci >> 8) & 0xFF) * p + ((bi >> 8) & 0xFF) * (100 - p)) / 100;
   int b = (((ci >> 16) & 0xFF) * p + ((bi >> 16) & 0xFF) * (100 - p)) / 100;
   return (color)(r | (g << 8) | (b << 16));
  }

//+------------------------------------------------------------------+
//| EVERY PLOT PROPERTY, IN ONE PLACE, APPLIED MORE THAN ONCE         |
//|                                                                   |
//| Two rules from other products' live failures (MQLPASS 3 block 10  |
//| and 7.1):                                                         |
//|                                                                   |
//| 1. The draw types are CONSTANT. A plot consumes as many buffers    |
//|    as its type needs and the buffers are dealt to the plots in     |
//|    order, so turning a DRAW_FILLING plot into DRAW_NONE frees one  |
//|    buffer and slides every plot after it down by one. Here, with   |
//|    "Fade the cloud" off, the IE/2 line drew the average and the    |
//|    dotted VIDYA drew the average too - the cloud's edge vanished.  |
//|    A plot is hidden by its COLOUR (clrNONE), which leaves the      |
//|    buffers, and therefore every iCustom index, exactly where they  |
//|    are.                                                           |
//| 2. The chart stores every plot's type, style, width and colour    |
//|    and imposes them again AFTER the indicator has started, by plot |
//|    index. A chart that ran an older build - nine plots, arrows -  |
//|    would draw that build's definition over this one. So this runs |
//|    in OnInit and again on the first OnCalculate, once, and on a   |
//|    chart change for the background-dependent tints.               |
//+------------------------------------------------------------------+
void QTC_ApplyPlotStyles()
  {
   g_bg = ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   //--- The faded cloud has to stay a CLOUD. At a third of the strength it
   //--- disappeared into a dark background, and the chart then said nothing at
   //--- all about where the regime was (EURUSD M5, 2026-09-20).
   int fade = (int)MathMax(InpCloudPct * InpFadeStrength / 100, 4);
   g_tintLong  = QTC_Tint(InpLongColour,  InpCloudPct);
   g_tintShort = QTC_Tint(InpShortColour, InpCloudPct);
   g_fadeLong  = QTC_Tint(InpLongColour,  fade);
   g_fadeShort = QTC_Tint(InpShortColour, fade);

   bool showCloud = (InpCloudPct > 0);
   bool showFade  = showCloud && InpFadeCloud;

   //--- plot 0: the cloud
   PlotIndexSetString (0, PLOT_LABEL, "Cloud");
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, DRAW_FILLING);
   PlotIndexSetInteger(0, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(0, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, showCloud ? g_tintLong  : clrNONE);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, showCloud ? g_tintShort : clrNONE);
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, showCloud);
   //--- plot 1: the same band, faded
   PlotIndexSetString (1, PLOT_LABEL, "Cloud (price still inside)");
   PlotIndexSetInteger(1, PLOT_DRAW_TYPE, DRAW_FILLING);
   PlotIndexSetInteger(1, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(1, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, 0, showFade ? g_fadeLong  : clrNONE);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, 1, showFade ? g_fadeShort : clrNONE);
   PlotIndexSetInteger(1, PLOT_SHOW_DATA, showFade);
   //--- plot 2: IE/2
   PlotIndexSetString (2, PLOT_LABEL, "IE/2");
   PlotIndexSetInteger(2, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(2, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(2, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(2, PLOT_LINE_COLOR, InpShowIe2 ? InpLongColour : clrNONE);
   PlotIndexSetInteger(2, PLOT_SHOW_DATA, InpShowIe2);
   //--- plot 3: the adaptive average - it used to take its look from the
   //--- #property block alone, which is exactly what a stored chart overrides
   PlotIndexSetString (3, PLOT_LABEL, "Adaptive average");
   PlotIndexSetInteger(3, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(3, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(3, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(3, PLOT_LINE_COLOR, InpShowLines ? QTC_C_AMA : clrNONE);
   PlotIndexSetInteger(3, PLOT_SHOW_DATA, InpShowLines);
   //--- plot 4: VIDYA
   PlotIndexSetString (4, PLOT_LABEL, "VIDYA");
   PlotIndexSetInteger(4, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(4, PLOT_LINE_STYLE, STYLE_DOT);
   PlotIndexSetInteger(4, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(4, PLOT_LINE_COLOR, InpShowLines ? InpVidyaColour : clrNONE);
   PlotIndexSetInteger(4, PLOT_SHOW_DATA, InpShowLines);

   for(int p = 0; p < 5; p++)
     {
      PlotIndexSetInteger(p, PLOT_SHIFT, 0);
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
     }
  }

//+------------------------------------------------------------------+
//| OnInit                                                            |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- A period far past the chart's history used to leave the indicator
   //--- silently empty (rates_total < first). The limits below are named in
   //--- the message and in the manual, so a refusal says what would be accepted.
   if(InpIe2Period < 2 || InpAmaPeriod < 2 || InpVidyaCmo < 2 || InpVidyaEma < 2
      || InpIe2Period > QTC_MAX_PERIOD || InpAmaPeriod > QTC_MAX_PERIOD
      || InpVidyaCmo > QTC_MAX_PERIOD || InpVidyaEma > QTC_MAX_PERIOD)
     {
      Print(StringFormat("Quant Trend Cloud: every period must be between 2 and %d.", QTC_MAX_PERIOD));
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpAmaFast < 1 || InpAmaSlow <= InpAmaFast || InpAmaSlow > QTC_MAX_PERIOD)
     {
      Print(StringFormat("Quant Trend Cloud: the adaptive average's slow constant must be larger than the fast "
                         "one and at most %d.", QTC_MAX_PERIOD));
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpIe2Debias < 0 || InpIe2Debias > QTC_MAX_DEBIAS || InpQuietFloor < 0.0 || InpCommissionLot < 0.0)
     {
      Print(StringFormat("Quant Trend Cloud: the de-bias window is 0 to %d; the quiet floor and the commission "
                         "cannot be negative.", QTC_MAX_DEBIAS));
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpCloudPct < 0 || InpCloudPct > 100)
     {
      Print("Quant Trend Cloud: the cloud strength is a percentage, 0 to 100.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpCornerX < 0 || InpCornerY < 0)
     {
      Print("Quant Trend Cloud: the panel's distance from its corner cannot be negative.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpQuietPct < 0 || InpQuietPct > 90)
     {
      Print("Quant Trend Cloud: the quiet share is a percentage of the last 1,000 bars, 0 to 90.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpFadeStrength < 0 || InpFadeStrength > 100)
     {
      Print("Quant Trend Cloud: the faded cloud's strength is a percentage of the cloud's own, 0 to 100.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpPanelFont < 7 || InpPanelFont > 16)
     {
      Print("Quant Trend Cloud: the panel text size is 7 to 16 - below seven the face stops hinting.");
      return INIT_PARAMETERS_INCORRECT;
     }

   //--- MQLPASS 3 block 2: a bare product prefix. A prefix carrying the
   //--- chart id misses its own objects after a restart, because the id
   //--- changes and the objects come back from the chart profile.
   ObjectsDeleteAll(0, QTC_PREFIX);
   g_panelBuilt = false;
   g_objCount = 0;
   g_dragging = false;
   g_prevLeft = false;
   for(int k = 0; k < QTC_ROWS; k++)
     { g_cacheText[k] = ""; g_cacheCol[k] = clrNONE; }

   g_digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   g_point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(g_point <= 0.0)
      g_point = 1.0;

   int b = 0;
   SetIndexBuffer(b++, B_CloudA, INDICATOR_DATA);
   SetIndexBuffer(b++, B_CloudB, INDICATOR_DATA);
   SetIndexBuffer(b++, B_FadeA,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_FadeB,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Ie2,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_Ama,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_Vidya,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Side,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_Beyond, INDICATOR_DATA);
   SetIndexBuffer(b++, B_Fast,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_Pays,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_Ratio,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Rank,   INDICATOR_DATA);
   //--- MQLPASS 7.2: every INDICATOR_DATA first, the working buffers last
   SetIndexBuffer(b++, A_Ilrs,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_Bias,   INDICATOR_CALCULATIONS);

   //--- the first of the two applications; the second, the one that holds
   //--- against a chart's stored definition, is the first OnCalculate
   g_stylesApplied = false;
   QTC_ApplyPlotStyles();

   //--- MQLPASS 11.5: the layout is MEASURED, and the face is resolved before
   //--- anything is measured with it. 11.4 still holds, and more honestly than
   //--- before: the width unit changes the BAND row's text and the frame
   //--- follows the text, instead of a character grid guessing at it.
   g_fontOk = QTC_FontResolves();
   if(!g_fontOk)
      Print("Quant Trend Cloud: the panel face did not resolve for measuring - "
            "the layout falls back to a wide estimate.");
   g_rowH  = (int)MathMax(11, MathRound(InpPanelFont * 4.0 / 3.0 * 1.55));
   g_headH = (int)MathRound(InpPanelFont * 4.0 / 3.0 * 1.9);
   g_footH = (int)MathRound(MathMax(7, InpPanelFont - 2) * 4.0 / 3.0 * 1.4);
   g_keyW  = QTC_TextW("LAST BAR  ", QTC_F_DATA, InpPanelFont);
   for(int r = 0; r < QTC_ROWS; r++)
     {
      g_rowLines[r] = 1;
      for(int k = 0; k < QTC_MAXLINES; k++)
        { g_lineText[r][k] = ""; g_lineW[r][k] = 0; }
     }
   g_panelW = 0; g_panelH = 0;
   g_layoutDirty = true;

   //--- The dragged position is keyed by the corner and the offsets too. Keyed by
   //--- symbol and timeframe alone, one drag overrode those three inputs for
   //--- ever: a user who then changed the corner saw nothing happen.
   g_gvName = QTC_PREFIX + "POS_" + _Symbol + "_" + IntegerToString((int)_Period) + "_"
              + IntegerToString((int)InpPanelCorner) + "_" + IntegerToString(InpCornerX) + "_"
              + IntegerToString(InpCornerY) + "_";
   QTC_ReadChart();
   QTC_PanelOrigin();
   if(InpPanelDrag)
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);

   IndicatorSetString(INDICATOR_SHORTNAME,
                      StringFormat("Quant Trend Cloud %s (AMA %d %d/%d against VIDYA %d/%d)",
                                   QTC_VERSION, InpAmaPeriod, InpAmaFast, InpAmaSlow,
                                   InpVidyaCmo, InpVidyaEma));
   IndicatorSetInteger(INDICATOR_DIGITS, g_digits);
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| OnDeinit - the chart goes back to what it was, and the panel's    |
//| position survives the restart (MQLPASS 3.13: the flush is what    |
//| actually writes a global variable to disk).                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   //--- removed in the middle of a drag, the chart would keep its mouse scroll
   //--- switched off - the one chart property this indicator borrows
   if(g_dragging)
     {
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      g_dragging = false;
     }
   if(g_gvDirty)
     {
      GlobalVariablesFlush();
      g_gvDirty = false;
     }
   ObjectsDeleteAll(0, QTC_PREFIX);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| The linear regression over the last n closes ending at i          |
//+------------------------------------------------------------------+
void QTC_RegAt(const int i, const int n, const double &price[], double &slope, double &mean)
  {
   double s1 = 0.0, sk = 0.0;
   for(int k = 0; k < n; k++)
     {
      double y = price[i - n + 1 + k];
      s1 += y; sk += k * y;
     }
   double xbar = (n - 1) * 0.5;
   double sxx  = n * (n * n - 1.0) / 12.0;
   slope = (sk - xbar * s1) / sxx;
   mean  = s1 / n;
  }

//+------------------------------------------------------------------+
//| One bar's three lines.                                            |
//|                                                                   |
//| IE/2 accumulates the regression slope, so it is walked forward    |
//| from the bar before it. The de-bias average - a slow mean of the  |
//| integral's distance to price - is what keeps the level from       |
//| depending on where that walk began. Measured with the shipped     |
//| window: a chart with 1,000 bars and one with 6,000 agree on the   |
//| side of every sampled bar, the largest difference 0.13 of a       |
//| dollar on gold. Set the window to 0 and that stops being true.    |
//+------------------------------------------------------------------+
void QTC_Lines(const int i, const int n, const double &price[])
  {
   double sl, mn;
   QTC_RegAt(i, n, price, sl, mn);
   double a = (InpIe2Debias > 0) ? 2.0 / (InpIe2Debias + 1.0) : 0.0;

   if(B_Ie2[i - 1] == EMPTY_VALUE)
     { A_Ilrs[i] = price[i]; A_Bias[i] = 0.0; }
   else
     {
      A_Ilrs[i] = A_Ilrs[i - 1] + sl;
      A_Bias[i] = (InpIe2Debias > 0)
                  ? A_Bias[i - 1] + a * ((A_Ilrs[i] - price[i]) - A_Bias[i - 1])
                  : 0.0;
     }
   double il   = A_Ilrs[i] - A_Bias[i];
   double lsma = mn + sl * (n - 1) * 0.5;
   B_Ie2[i] = (il + lsma) * 0.5;

   //--- Kaufman's adaptive average
   double fa = 2.0 / (InpAmaFast + 1.0), sa = 2.0 / (InpAmaSlow + 1.0);
   if(B_Ama[i - 1] == EMPTY_VALUE)
      B_Ama[i] = price[i];
   else
     {
      double vol = 0.0;
      for(int k = 0; k < InpAmaPeriod; k++)
         vol += MathAbs(price[i - k] - price[i - k - 1]);
      double chg = MathAbs(price[i] - price[i - InpAmaPeriod]);
      double er  = (vol > 0.0) ? MathMin(chg / vol, 1.0) : 0.0;
      double sc  = MathPow(er * (fa - sa) + sa, 2);
      B_Ama[i] = B_Ama[i - 1] + sc * (price[i] - B_Ama[i - 1]);
     }

   //--- VIDYA: the step is scaled by how one-sided the last moves were,
   //--- so the line stalls in chop and tracks price in a trend
   double up = 0.0, dn = 0.0;
   for(int k = 0; k < InpVidyaCmo; k++)
     {
      double d = price[i - k] - price[i - k - 1];
      if(d > 0.0) up += d;
      else        dn += -d;
     }
   double den = up + dn;
   double pur = (den > 0.0) ? MathAbs(up - dn) / den : 0.0;
   double F   = 2.0 / (InpVidyaEma + 1.0);
   B_Vidya[i] = (B_Vidya[i - 1] == EMPTY_VALUE)
                ? price[i]
                : B_Vidya[i - 1] + F * pur * (price[i] - B_Vidya[i - 1]);
  }

//+------------------------------------------------------------------+
//| What a round trip costs on this bar, in price units: the average  |
//| spread of the last bars plus any commission entered.              |
//+------------------------------------------------------------------+
double QTC_Cost(const int i, const int &spread[])
  {
   double cost = 0.0;
   if(g_spreadKnown)
     {
      int n = 0; double sum = 0.0;
      for(int k = 0; k < QTC_SPREAD_BARS && i - k >= 0; k++)
        { sum += (double)spread[i - k]; n++; }
      if(n > 0)
         cost = sum / n * g_point;
     }
   if(InpCommissionLot > 0.0)
     {
      double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      if(ts > 0.0 && tv > 0.0)
         cost += InpCommissionLot * ts / tv;
     }
   //--- no cost on record at all: the ratio becomes ATR in points, whose rank
   //--- means the same thing a rank of ATR/cost means when the cost is constant
   if(cost <= 0.0)
      cost = g_point;
   return cost;
  }

//--- the average true range the quiet rule was measured with: a mean
//--- of the last 14 true ranges, which is what MetaTrader's ATR is too
double QTC_Atr(const int i, const double &high[], const double &low[], const double &close[])
  {
   if(i < QTC_ATR_PERIOD)
      return 0.0;
   double sum = 0.0;
   for(int k = 0; k < QTC_ATR_PERIOD; k++)
     {
      int j = i - k;
      sum += MathMax(high[j] - low[j],
                     MathMax(MathAbs(high[j] - close[j - 1]), MathAbs(low[j] - close[j - 1])));
     }
   return sum / QTC_ATR_PERIOD;
  }

//+------------------------------------------------------------------+
//| OnCalculate                                                       |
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
   //--- MQLPASS 7.1: the chart has imposed its stored plot definitions by now,
   //--- so this is the application that holds. Once per attach.
   if(!g_stylesApplied)
     {
      QTC_ApplyPlotStyles();
      g_stylesApplied = true;
     }
   int first = MathMax(InpIe2Period, MathMax(InpAmaPeriod + 1, InpVidyaCmo + 1)) + 2;
   if(rates_total < first + QTC_ATR_PERIOD + 4)
      return 0;

   int start;
   if(prev_calculated <= 0)
     {
      ArrayInitialize(B_CloudA, EMPTY_VALUE); ArrayInitialize(B_CloudB, EMPTY_VALUE);
      ArrayInitialize(B_FadeA,  EMPTY_VALUE); ArrayInitialize(B_FadeB,  EMPTY_VALUE);
      ArrayInitialize(B_Ie2,    EMPTY_VALUE); ArrayInitialize(B_Ama,    EMPTY_VALUE);
      ArrayInitialize(B_Vidya,  EMPTY_VALUE); ArrayInitialize(B_Side,   EMPTY_VALUE);
      ArrayInitialize(B_Beyond, EMPTY_VALUE); ArrayInitialize(B_Fast,   EMPTY_VALUE);
      ArrayInitialize(B_Pays,   EMPTY_VALUE);
      ArrayInitialize(B_Ratio,  EMPTY_VALUE); ArrayInitialize(B_Rank,   EMPTY_VALUE);
      ArrayInitialize(A_Ilrs, 0.0);  ArrayInitialize(A_Bias, 0.0);
      //--- a deep chart is not walked from its first bar: the de-bias
      //--- makes the level independent of the seed long before that
      start = MathMax(first, rates_total - QTC_MAXWARM);
      //--- Not every broker records a spread in its bar history. Measured on
      //--- Bybit EURUSD: the field is zero on 94.8% of bars and the live spread
      //--- is zero too. There the cost is zero, the ratio is zero, and the
      //--- panel said QUIET on every bar that ever existed. So the history is
      //--- asked once: when most of it carries no spread, the rank is taken of
      //--- ATR itself, in points - the rank does not care about a constant cost,
      //--- so "quiet for this market" keeps its meaning - and the panel says so.
      //--- Decided for the whole chart, never bar by bar: a window mixing
      //--- ratios to a spread with ratios to a point would rank nonsense.
      int zeros = 0, counted = 0;
      for(int k = start; k < rates_total; k++)
        {
         counted++;
         if(spread[k] <= 0)
            zeros++;
        }
      g_spreadKnown = (counted == 0) || (zeros * 2 < counted);
     }
   else
      start = MathMax(prev_calculated - 1, first);

   for(int i = start; i < rates_total; i++)
     {
      QTC_Lines(i, InpIe2Period, close);

      double cost   = QTC_Cost(i, spread);
      double atrNow = QTC_Atr(i, high, low, close);
      double ratio  = (cost > 0.0) ? atrNow / cost : 0.0;
      B_Ratio[i] = ratio;

      //--- QUIET IS A RANK, NOT A MULTIPLE. Twelve years of gold M20 say that
      //--- crossings taken while ATR was under twelve times the cost lost
      //--- money - but twelve is GOLD's number. Measured on this broker's own
      //--- data, that ratio has a median of 19.6 on gold M20 and 1.3 on EURUSD
      //--- M5: read as a law, the limit would call a EURUSD M5 chart quiet for
      //--- ever, because the ratio never once reaches it. The same idea as a
      //--- rank in the market's OWN last 1,000 bars flags the quietest fifth of
      //--- every series alike, which is what the rule was always for - the dead
      //--- hours, not the cheap symbols.
      double rank = 1.0;
      if(i > 0)
        {
         int from = MathMax(i - QTC_QUIET_BARS, 0), seenN = 0, below = 0;
         for(int k = from; k < i; k++)
           {
            double rk = B_Ratio[k];
            if(rk == EMPTY_VALUE)
               continue;
            seenN++;
            if(rk < ratio)
               below++;
           }
         rank = (seenN > 0) ? (double)below / seenN : 1.0;
        }
      B_Rank[i] = rank;

      bool pays = true;
      if(InpQuietPct > 0)
         pays = (rank >= InpQuietPct * 0.01);
      if(InpQuietFloor > 0.0 && (g_spreadKnown || InpCommissionLot > 0.0))
         pays = pays && (ratio >= InpQuietFloor);
      B_Pays[i] = (InpQuietPct > 0 || InpQuietFloor > 0.0) ? (pays ? 1.0 : 0.0) : -1.0;

      //--- THE CLOUD: the slow band. The average above VIDYA is a long regime,
      //--- below it a short one, and the band between them is the cloud.
      double gap = B_Ama[i] - B_Vidya[i];
      int side = (gap > 0.0) ? 1 : ((gap < 0.0) ? -1 : 0);
      B_Side[i] = side;
      bool up = (side > 0);
      double top = MathMax(B_Ama[i], B_Vidya[i]);
      double bot = MathMin(B_Ama[i], B_Vidya[i]);

      //--- WHAT MAKES A BAR BRIGHT: the candle AND the fast line, both clear
      //--- of the WHOLE band. This is a state of the bar, not a confirmation
      //--- of the turn: at a crossing the band has no thickness, and the turn
      //--- bar is already bright on 90-93% of turns (seven series,
      //--- turn_brightness.py). The owner's rule is the line's half - if IE/2
      //--- has not crossed the band, a candle that has does not count.
      //---
      //--- At the shipped IE/2 period that costs almost nothing, and the
      //--- measurement says why: the line sits a median of a quarter of an ATR
      //--- from the close and is almost never the late one - the candle is clear
      //--- of the band while the line is still inside on four or five bars in a
      //--- thousand (0.38-0.51% on gold M5 to H4, EURUSD M5 and H1, US100 M5),
      //--- under one in a hundred of the bars where the candle is clear, and
      //--- those are the bars this condition removes. It is not decoration,
      //--- though: set the line's period to 20 and it removes a third or more
      //--- of the candle-clear bars (18-23% of all bars), at 50 about three
      //--- quarters of them (41-45% of all bars).
      bool body = (side != 0) && (up ? (open[i] > top && close[i] > top)
                                     : (open[i] < bot && close[i] < bot));
      bool fastOut = (side != 0) && (up ? (B_Ie2[i] > top) : (B_Ie2[i] < bot));
      B_Fast[i] = (B_Ie2[i] > top) ? 1.0 : ((B_Ie2[i] < bot) ? -1.0 : 0.0);
      bool clear = body && fastOut;
      B_Beyond[i] = clear ? 1.0 : 0.0;

      //--- The cloud is faded while price has not left the band, and in full
      //--- colour once it has. Exactly one of the two filling plots is live on
      //--- a bar and the other is flattened, never left empty: DRAW_FILLING
      //--- bridges gaps and would paint a wedge across them (MQLPASS 4).
      bool faded = InpFadeCloud && !clear;
      if(faded)
        {
         B_FadeA[i]  = B_Ama[i]; B_FadeB[i]  = B_Vidya[i];
         B_CloudA[i] = B_Ama[i]; B_CloudB[i] = B_Ama[i];
        }
      else
        {
         B_CloudA[i] = B_Ama[i]; B_CloudB[i] = B_Vidya[i];
         B_FadeA[i]  = B_Ama[i]; B_FadeB[i]  = B_Ama[i];
        }
     }

   //--- the events run whether or not the panel is shown: hiding the panel
   //--- used to hide the alerts with it, because they lived inside it
   QTC_Events(rates_total, prev_calculated, time);
   if(InpShowPanel)
      QTC_Panel(rates_total, time);
   return rates_total;
  }

//+------------------------------------------------------------------+
//| The alert. Two events, both read from the last CLOSED bar: the    |
//| band turning over, and the FIRST bar of that regime on which the  |
//| candle and IE/2 are both clear of it. Once each per regime, and   |
//| never for a bar that is still forming.                            |
//+------------------------------------------------------------------+
void QTC_Alert(const string what)
  {
   if(!InpAlertPopup && !InpAlertPush)
      return;
   string msg = StringFormat("Quant Trend Cloud %s %s: %s", _Symbol,
                             StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7), what);
   if(InpAlertPopup) Alert(msg);
   if(InpAlertPush)  SendNotification(msg);
  }

void QTC_Events(const int rates_total, const int prev_calculated, const datetime &time[])
  {
   int last = rates_total - 2;                 // the last CLOSED bar
   if(last < 4 || B_Side[last] == EMPTY_VALUE)
      return;
   //--- A fresh attach, a changed setting or a new timeframe reads a bar that
   //--- closed before this instance existed. That bar is history, not news:
   //--- alerting for it sent the same alert again every time a setting was
   //--- touched, hours after the fact on an H4 chart.
   if(prev_calculated <= 0)
     {
      g_lastEvent = time[last];
      return;
     }
   if(time[last] == g_lastEvent)
      return;
   g_lastEvent = time[last];

   int since = last;
   while(since > 3 && B_Side[since - 1] == B_Side[last])
      since--;
   bool isUp = (B_Side[last] > 0);
   bool lit  = (B_Beyond[last] > 0.5);
   //--- the FIRST bright bar of this regime. Keyed on the start of a bright run
   //--- instead, the alert fired 2.5 times per regime on gold M5 - every time
   //--- price dipped into the band and came back out - while the manual
   //--- promised one.
   bool first = lit;
   for(int k = since; k < last && first; k++)
      if(B_Beyond[k] > 0.5)
         first = false;

   if(since == last)
      //--- a turn bar that is already bright is ONE event, said once. As an
      //--- else-if the second half was simply lost
      QTC_Alert(lit ? StringFormat("the cloud turned %s, and the candle and IE/2 are already clear of it",
                                   isUp ? "LONG" : "SHORT")
                    : StringFormat("the cloud turned %s", isUp ? "LONG" : "SHORT"));
   else if(first)
      QTC_Alert(StringFormat("the candle and IE/2 closed clear %s the cloud for the first time since it turned",
                             isUp ? "above" : "below"));
  }

//+------------------------------------------------------------------+
//| MQLPASS 11.4 condition 1: ONE formatter. A number formatted by    |
//| hand in a second place is the setting applied in one place and    |
//| forgotten in the other, and the forgotten one is always found.    |
//+------------------------------------------------------------------+
string QTC_FmtWidth(const double w)
  {
   string price  = DoubleToString(w, g_digits);
   string points = StringFormat("%.0f pts", (g_point > 0.0) ? w / g_point : 0.0);
   if(InpWidthUnit == QTC_W_PRICE)  return price;
   if(InpWidthUnit == QTC_W_POINTS) return points;
   return price + " \xB7 " + points;
  }

//+------------------------------------------------------------------+
//| THE PANEL - MQLPASS 11                                            |
//|                                                                   |
//| 11.1  every object is anchored to CORNER_LEFT_UPPER, whatever     |
//|       corner the user chose; the corner only decides the origin,  |
//|       computed from the chart's pixel size. Offsets that grow     |
//|       with x and y are only correct in one corner otherwise, and  |
//|       a Market review paid for that lesson once already.          |
//| 11.2  onyx plate, gold border and headers, silver keys, white     |
//|       values coloured by what they say.                           |
//| 11.3  Trebuchet for the headers, Consolas for the data so the     |
//|       columns line up, and every write compared first.            |
//| 11.7  that comparison is against MEMORY. Nothing in this path     |
//|       reads the chart back.                                       |
//+------------------------------------------------------------------+
//--- The only place the chart's size is read: OnInit and CHARTEVENT_CHART_CHANGE.
//--- Everything downstream works from these two numbers, so no path that runs
//--- on a bar or a tick ever waits on the chart thread (MQLPASS 11.7).
void QTC_ReadChart()
  {
   g_chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   //--- how wide a value may be before it wraps: a share of the chart, capped
   //--- so the panel never becomes a banner across a wide screen
   g_valMax = (int)MathMax(140, MathMin(g_chartW - 40, 640) - g_keyW - 20);
  }

void QTC_PanelOrigin()
  {
   if(InpPanelDrag && GlobalVariableCheck(g_gvName + "X") && GlobalVariableCheck(g_gvName + "Y"))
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
   if(g_chartW > g_panelW) g_ox = (int)MathMax(0, MathMin(g_ox, g_chartW - g_panelW));
   else                    g_ox = (int)MathMax(0, g_ox);
   if(g_chartH > g_panelH) g_oy = (int)MathMax(0, MathMin(g_oy, g_chartH - g_panelH));
   else                    g_oy = (int)MathMax(0, g_oy);
  }

//+------------------------------------------------------------------+
//| MEASURING THE TEXT (MQLPASS 11.5)                                 |
//|                                                                   |
//| A layout built on a character count is a guess, and the guess was |
//| wrong: the MARKET row is 45 characters on gold H1 and ran past    |
//| the border, because the value column was fixed at 38. So the text |
//| is measured - and a measured layout has to resolve the face       |
//| first. TextGetSize answers for the fallback face when the name    |
//| does not resolve, and a measurement taken on the wrong face is    |
//| not a measurement. The test the standard prescribes: a name that  |
//| cannot exist must measure DIFFERENTLY from the name asked for.    |
//+------------------------------------------------------------------+
bool QTC_FontResolves()
  {
   uint w1 = 0, h1 = 0, w2 = 0, h2 = 0;
   TextSetFont(QTC_F_DATA, -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w1, h1);
   TextSetFont("QtcFaceThatCannotExist", -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w2, h2);
   return (w1 > 0 && w1 != w2);
  }

int QTC_TextW(const string s, const string face, const int size)
  {
   if(g_fontOk)
     {
      uint w = 0, h = 0;
      TextSetFont(face, -size * 10);
      TextGetSize(s, w, h);
      if(w > 0)
         return (int)w;
     }
   //--- no trustworthy measurement: estimate wide rather than clip
   return (int)MathRound(StringLen(s) * size * 4.0 / 3.0 * 0.62) + 4;
  }

//+------------------------------------------------------------------+
//| Wrap a value into the lines it needs. The break is at a space, so |
//| a word is never cut in half, and a continuation never opens with  |
//| the separator. If it still does not fit in QTC_MAXLINES lines the |
//| last line ends in "..." - MQLPASS 10.4: text that was cut says    |
//| that it was cut.                                                   |
//+------------------------------------------------------------------+
int QTC_WrapValue(const int row, const string text, const int maxw)
  {
   int lines = 0;
   string rest = text;
   while(lines < QTC_MAXLINES)
     {
      if(QTC_TextW(rest, QTC_F_DATA, InpPanelFont) <= maxw)
        {
         g_lineText[row][lines] = rest;
         g_lineW[row][lines] = QTC_TextW(rest, QTC_F_DATA, InpPanelFont);
         lines++;
         rest = "";
         break;
        }
      int cut = -1;
      for(int i = StringLen(rest) - 1; i > 0; i--)
        {
         if(StringGetCharacter(rest, i) != ' ')
            continue;
         if(QTC_TextW(StringSubstr(rest, 0, i), QTC_F_DATA, InpPanelFont) <= maxw)
           { cut = i; break; }
        }
      if(cut <= 0)
        {
         //--- one unbroken word wider than the column: cut it where it fits
         int n = StringLen(rest);
         while(n > 1 && QTC_TextW(StringSubstr(rest, 0, n), QTC_F_DATA, InpPanelFont) > maxw)
            n--;
         g_lineText[row][lines] = StringSubstr(rest, 0, n);
         rest = StringSubstr(rest, n);
        }
      else
        {
         g_lineText[row][lines] = StringSubstr(rest, 0, cut);
         rest = StringSubstr(rest, cut + 1);
        }
      g_lineW[row][lines] = QTC_TextW(g_lineText[row][lines], QTC_F_DATA, InpPanelFont);
      //--- the continuation starts with the next word, not with the dot
      while(StringLen(rest) > 1 && StringGetCharacter(rest, 0) == 0xB7)
         rest = StringSubstr(rest, 2);
      lines++;
     }
   if(rest != "")
     {
      string t = g_lineText[row][QTC_MAXLINES - 1];
      while(StringLen(t) > 4 && QTC_TextW(t + "...", QTC_F_DATA, InpPanelFont) > maxw)
         t = StringSubstr(t, 0, StringLen(t) - 1);
      g_lineText[row][QTC_MAXLINES - 1] = t + "...";
      g_lineW[row][QTC_MAXLINES - 1] = QTC_TextW(t + "...", QTC_F_DATA, InpPanelFont);
     }
   for(int k = lines; k < QTC_MAXLINES; k++)
     { g_lineText[row][k] = ""; g_lineW[row][k] = 0; }
   return (int)MathMax(lines, 1);
  }

void QTC_Obj(const string name, const int dx, const int dy)
  {
   if(g_objCount >= ArraySize(g_objName))
      return;
   g_objName[g_objCount] = name;
   g_objDX[g_objCount] = dx;
   g_objDY[g_objCount] = dy;
   g_objCount++;
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, g_ox + dx);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, g_oy + dy);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
  }

//--- ⛔ An OBJ_LABEL with an empty text is NOT an invisible label: MetaTrader
//--- draws its placeholder, the word "Label", in its place. The panel keeps a
//--- line object for every row it might need, so most of them are empty most
//--- of the time - and four of them printed "Label" across a BTCUSD M15 panel
//--- (the owner's screenshot, 2026-09-20). A label with nothing to say is
//--- HIDDEN, with the timeframe mask that hides an object on every period.
void QTC_Show(const string name, const bool on)
  {
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, on ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
  }

void QTC_Label(const string name, const int dx, const int dy, const int size,
               const string font, const color col, const string text)
  {
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetString(0, name, OBJPROP_FONT, font);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   QTC_Show(name, text != "");
   QTC_Obj(name, dx, dy);
  }

//--- the objects, in the order the layout walks them:
//---   0 plate, 1 title, 2 symbol, 3 rule,
//---   then per row a key and QTC_MAXLINES value lines, then the footer
#define QTC_IX_ROW(r)  (4 + (r) * (QTC_MAXLINES + 1))
#define QTC_IX_FOOT    (4 + QTC_ROWS * (QTC_MAXLINES + 1))

string QTC_Footer()
  {
   return "algoteknik \xB7 " + QTC_VERSION + " \xB7 build "
          + TimeToString(__DATETIME__, TIME_DATE | TIME_MINUTES) + " \xB7 draws only";
  }

string QTC_Head()
  {
   return _Symbol + " " + StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7);
  }

void QTC_PanelBuild()
  {
   int pad = 10;
   string plate = QTC_PANEL + "PLATE";
   ObjectCreate(0, plate, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, plate, OBJPROP_XSIZE, g_panelW);
   ObjectSetInteger(0, plate, OBJPROP_YSIZE, g_panelH);
   ObjectSetInteger(0, plate, OBJPROP_BGCOLOR, QTC_C_PLATE);
   ObjectSetInteger(0, plate, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, plate, OBJPROP_COLOR, QTC_C_EDGE);
   QTC_Obj(plate, 0, 0);

   QTC_Label(QTC_PANEL + "T", pad, pad, InpPanelFont + 1, QTC_F_HEAD, QTC_C_EDGE,
             "QUANT TREND CLOUD");
   //--- the symbol hangs off the plate's right edge, so it needs no measuring
   QTC_Label(QTC_PANEL + "S", 0, pad, InpPanelFont, QTC_F_HEAD, QTC_C_EDGE, QTC_Head());
   ObjectSetInteger(0, QTC_PANEL + "S", OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);

   string rule = QTC_PANEL + "RULE";
   ObjectCreate(0, rule, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, rule, OBJPROP_XSIZE, 1);
   ObjectSetInteger(0, rule, OBJPROP_YSIZE, 1);
   ObjectSetInteger(0, rule, OBJPROP_BGCOLOR, QTC_C_EDGE);
   ObjectSetInteger(0, rule, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, rule, OBJPROP_COLOR, QTC_C_EDGE);
   QTC_Obj(rule, pad, 0);

   string keys[QTC_ROWS] = { "REGIME", "TURNED", "PRICE", "BAND", "MARKET", "LAST BAR" };
   for(int r = 0; r < QTC_ROWS; r++)
     {
      QTC_Label(QTC_PANEL + "K" + IntegerToString(r), pad, 0,
                InpPanelFont, QTC_F_DATA, QTC_C_KEY, keys[r]);
      for(int k = 0; k < QTC_MAXLINES; k++)
         QTC_Label(QTC_PANEL + "V" + IntegerToString(r) + IntegerToString(k), pad + g_keyW, 0,
                   InpPanelFont, QTC_F_DATA, QTC_C_VALUE, "");
     }
   //--- the build's own compile time, so a chart can be asked which code it is
   //--- running instead of the answer being guessed from what it draws
   QTC_Label(QTC_PANEL + "F", pad, 0, (int)MathMax(7, InpPanelFont - 2),
             QTC_F_DATA, QTC_C_FOOT, QTC_Footer());
   g_panelBuilt = true;
   g_layoutDirty = true;
  }

//+------------------------------------------------------------------+
//| THE FRAME FOLLOWS THE TEXT.                                       |
//|                                                                   |
//| The plate is as wide as the widest line it actually holds and as  |
//| tall as the number of lines those values actually need - a row    |
//| that wrapped to two lines pushes everything below it down, and    |
//| the border moves with it. Nothing is written unless a number      |
//| changed, and nothing here reads the chart (MQLPASS 11.7).         |
//+------------------------------------------------------------------+
void QTC_PanelLayout()
  {
   int pad = 10, footSize = (int)MathMax(7, InpPanelFont - 2);
   int need = QTC_TextW("QUANT TREND CLOUD", QTC_F_HEAD, InpPanelFont + 1)
              + 14 + QTC_TextW(QTC_Head(), QTC_F_HEAD, InpPanelFont);
   need = (int)MathMax(need, QTC_TextW(QTC_Footer(), QTC_F_DATA, footSize));
   for(int r = 0; r < QTC_ROWS; r++)
      for(int k = 0; k < g_rowLines[r]; k++)
         need = (int)MathMax(need, g_keyW + g_lineW[r][k]);
   int w = need + pad * 2;
   int cap = (int)MathMax(260, g_chartW - 2 * pad);
   if(w > cap)
      w = cap;

   int y = pad + g_headH;
   g_objDY[1] = pad; g_objDY[2] = pad;            // title and symbol
   g_objDX[2] = w - pad;                          // the symbol is right-anchored
   g_objDY[3] = y;                                // the rule
   y += (int)MathRound(g_rowH * 0.5);
   for(int r = 0; r < QTC_ROWS; r++)
     {
      int ix = QTC_IX_ROW(r);
      g_objDY[ix] = y;                            // the key sits on the first line
      for(int k = 0; k < QTC_MAXLINES; k++)
         g_objDY[ix + 1 + k] = y + k * g_rowH;
      y += g_rowH * g_rowLines[r];
     }
   g_objDY[QTC_IX_FOOT] = y + 4;
   int h = y + 4 + g_footH + pad;

   if(w != g_panelW || h != g_panelH)
     {
      g_panelW = w; g_panelH = h;
      ObjectSetInteger(0, QTC_PANEL + "PLATE", OBJPROP_XSIZE, w);
      ObjectSetInteger(0, QTC_PANEL + "PLATE", OBJPROP_YSIZE, h);
      ObjectSetInteger(0, QTC_PANEL + "RULE",  OBJPROP_XSIZE, w - pad * 2);
      if(!g_dragging)
         QTC_PanelOrigin();
     }
   QTC_PanelMove();
   g_layoutDirty = false;
  }

void QTC_PanelMove()
  {
   for(int k = 0; k < g_objCount; k++)
     {
      ObjectSetInteger(0, g_objName[k], OBJPROP_XDISTANCE, g_ox + g_objDX[k]);
      ObjectSetInteger(0, g_objName[k], OBJPROP_YDISTANCE, g_oy + g_objDY[k]);
     }
  }

//--- MQLPASS 11.3 and 11.7: compare with what was last SENT, in memory
void QTC_Set(const int row, const string text, const color col)
  {
   if(g_cacheText[row] == text && g_cacheCol[row] == col)
      return;
   g_cacheText[row] = text; g_cacheCol[row] = col;
   g_panelChanged = true;
   int n = QTC_WrapValue(row, text, g_valMax);
   if(n != g_rowLines[row])
      g_layoutDirty = true;
   g_rowLines[row] = n;
   for(int k = 0; k < QTC_MAXLINES; k++)
     {
      string nm = QTC_PANEL + "V" + IntegerToString(row) + IntegerToString(k);
      ObjectSetString(0, nm, OBJPROP_TEXT, (k < n) ? g_lineText[row][k] : "");
      ObjectSetInteger(0, nm, OBJPROP_COLOR, col);
      QTC_Show(nm, k < n && g_lineText[row][k] != "");   // never show an empty one
     }
   g_layoutDirty = true;      // the widest line may have changed with the text
  }

void QTC_Panel(const int rates_total, const datetime &time[])
  {
   int last = rates_total - 2;                 // the last CLOSED bar
   if(last < 3 || B_Ama[last] == EMPTY_VALUE || B_Vidya[last] == EMPTY_VALUE)
      return;
   if(!g_panelBuilt)
      QTC_PanelBuild();

   bool  isUp = (B_Side[last] > 0);
   color side = isUp ? QTC_C_GOOD : QTC_C_WARN;

   int since = last;
   while(since > 3 && B_Side[since - 1] == B_Side[last])
      since--;
   int held = last - since + 1;

   int clearFor = 0;
   while(clearFor < held && B_Beyond[last - clearFor] > 0.5)
      clearFor++;

   QTC_Set(0, StringFormat("%s \xB7 %d bar%s", isUp ? "LONG" : "SHORT", held, held == 1 ? "" : "s"), side);
   QTC_Set(1, StringFormat("%s \xB7 at %s", TimeToString(time[since], TIME_DATE | TIME_MINUTES),
                           DoubleToString((B_Ama[since] + B_Vidya[since]) * 0.5, g_digits)), QTC_C_VALUE);
   //--- three states, and the faded one says which half is back in the band.
   //--- It does not say "unconfirmed": the brightness is not a confirmation of
   //--- the turn (the turn bar is already bright on 90-93% of turns), it is
   //--- where price stands against the band on this bar
   if(clearFor > 0)
      QTC_Set(2, StringFormat("clear %s the cloud \xB7 %d bar%s", isUp ? "above" : "below",
                              clearFor, clearFor == 1 ? "" : "s"), side);
   else if(B_Fast[last] == B_Side[last])
      QTC_Set(2, "the candle is back in the cloud, IE/2 is clear", QTC_C_KEY);
   else
      QTC_Set(2, "back in the cloud, IE/2 too", QTC_C_KEY);
   double top = MathMax(B_Ama[last], B_Vidya[last]);
   double bot = MathMin(B_Ama[last], B_Vidya[last]);
   QTC_Set(3, StringFormat("%s .. %s \xB7 %s", DoubleToString(bot, g_digits),
                           DoubleToString(top, g_digits), QTC_FmtWidth(top - bot)), QTC_C_VALUE);
   //--- with no cost on record the ratio is ATR in points, and it says so
   bool   costed = g_spreadKnown || InpCommissionLot > 0.0;
   string atr    = costed ? StringFormat("ATR %.1fx cost", B_Ratio[last])
                          : StringFormat("ATR %.0f pts, no spread on record", B_Ratio[last]);
   string busy   = StringFormat("busier than %.0f%% of 1,000 bars", B_Rank[last] * 100.0);
   //--- and when it is quiet, it says WHICH rule made it quiet: "busier than
   //--- 80%" next to QUIET read as a contradiction when the floor was the cause
   bool floorQuiet = costed && InpQuietFloor > 0.0 && B_Ratio[last] < InpQuietFloor;
   string mtext; color mcol;
   if(InpQuietPct <= 0 && InpQuietFloor <= 0.0)
     { mtext = atr; mcol = QTC_C_VALUE; }
   else if(B_Pays[last] > 0.5)
     { mtext = atr + " \xB7 " + busy; mcol = QTC_C_GOOD; }
   else if(floorQuiet)
     { mtext = StringFormat("QUIET \xB7 %s, under the %gx floor", atr, InpQuietFloor); mcol = QTC_C_WARN; }
   else
     { mtext = "QUIET \xB7 " + atr + " \xB7 " + busy; mcol = QTC_C_WARN; }
   QTC_Set(4, mtext, mcol);
   QTC_Set(5, TimeToString(time[last], TIME_DATE | TIME_MINUTES), QTC_C_VALUE);

   if(g_layoutDirty)
     {
      QTC_PanelLayout();
      g_panelChanged = true;
     }
   //--- MQLPASS 11.7 rule 3: redraw only when something was written. The panel
   //--- runs on every tick and its values only change once a bar
   if(g_panelChanged)
      ChartRedraw();
   g_panelChanged = false;
  }

//+------------------------------------------------------------------+
//| The chart's background can change under the cloud's tint, the     |
//| chart can be resized under a panel anchored to a far corner, and  |
//| the panel can be dragged (MQLPASS 11.1).                          |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      bool redraw = false;
      if(ChartGetInteger(0, CHART_COLOR_BACKGROUND) != g_bg)
        {
         QTC_ApplyPlotStyles();
         redraw = true;
        }
      if(g_panelBuilt)
        {
         int ox = g_ox, oy = g_oy, vw = g_valMax;
         QTC_ReadChart();
         QTC_PanelOrigin();
         if(vw != g_valMax)
           {
            //--- the column changed width, so every value has to be wrapped
            //--- again: forget what was sent and let the next pass redo it
            for(int r = 0; r < QTC_ROWS; r++)
               g_cacheText[r] = "";
            g_layoutDirty = true;
            redraw = true;
           }
         if(g_dragging)
           { g_ox = ox; g_oy = oy; }
         else if(ox != g_ox || oy != g_oy)
           {
            QTC_PanelMove();
            redraw = true;
           }
        }
      if(redraw)
         ChartRedraw();
      return;
     }

   if(id != CHARTEVENT_MOUSE_MOVE || !InpPanelDrag || !g_panelBuilt)
      return;
   int mx = (int)lparam, my = (int)dparam;
   //--- the button state is a MASK (1 left, 2 right, 4 shift, 8 ctrl, 16
   //--- middle): compared with == 1, a drag with ctrl or shift held was never
   //--- a drag, and pressing shift mid-drag dropped the panel
   bool left = ((StringToInteger(sparam) & 1) == 1);
   bool justPressed = (left && !g_prevLeft);
   g_prevLeft = left;

   if(justPressed && mx >= g_ox && mx <= g_ox + g_panelW && my >= g_oy && my <= g_oy + g_panelH)
     {
      g_dragging = true;
      g_dragDX = mx - g_ox;
      g_dragDY = my - g_oy;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
      return;
     }
   if(g_dragging && left)
     {
      g_ox = (int)MathMax(0, mx - g_dragDX);
      g_oy = (int)MathMax(0, my - g_dragDY);
      QTC_PanelMove();
      ChartRedraw();
      return;
     }
   if(g_dragging && !left)
     {
      g_dragging = false;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      //--- MQLPASS 3.13: a global variable reaches the disk when it is flushed,
      //--- and the release of a drag is the one moment per drag that needs it
      GlobalVariableSet(g_gvName + "X", g_ox);
      GlobalVariableSet(g_gvName + "Y", g_oy);
      g_gvDirty = true;
      GlobalVariablesFlush();
      g_gvDirty = false;
     }
  }
