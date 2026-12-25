//+------------------------------------------------------------------+
//|                                            Trend Regime Line.mq5 |
//|                                                       algoteknik |
//|                                                                  |
//| One line on the price chart, a Larry Williams triad behind its   |
//| colour: Williams %R, the Ultimate Oscillator and Williams        |
//| Accumulation/Distribution, each answering its own question.      |
//|                                                                  |
//| THE LINE is the middle of the %R range, (HH + LL) / 2 over the   |
//| %R period: the price at which %R reads -50. It is a continuous   |
//| line; only its colour turns, so there is no support-to-          |
//| resistance jump to hide.                                         |
//|                                                                  |
//| THE COLOUR, per closed bar:                                      |
//|   %R sets the side - Williams' thrust. A close with %R in the    |
//|   top zone (-10) makes it bullish, a close in the bottom zone    |
//|   (-90) bearish; between the zones the side holds.               |
//|   The UO confirms a new side: it is shown once the UO closes     |
//|   over its midline (under it, for bearish). Until then: grey.    |
//|   Williams A/D is the second opinion: when its change over the   |
//|   last 28 bars turns against the side, the line goes grey and    |
//|   stays grey until %R thrusts again that way with A/D back in    |
//|   favour - a top that price makes and A/D does not.              |
//|                                                                  |
//| WHY (measured on gold, EURUSD and US100 from M15 to D1, the      |
//| colour graded against the price legs seen in hindsight): an      |
//| earlier design took its side from Williams A/D at intermediate   |
//| swings, which are known a swing late - 51-62% of its coloured    |
//| bars matched the leg, a coin. This one matches on 67-78% of its  |
//| coloured bars and turns 77-99 times per 1,000 bars.              |
//|                                                                  |
//| THREE VIEWS of the same colour, chosen in the dialog:            |
//|   Regime Dashboard (the default): the %R range itself - the band |
//|   the line is the middle of - shaded in the regime colour, the   |
//|   candles redrawn over it, and a panel that says which of the    |
//|   three tools holds the colour where it is, with the same colour |
//|   on four other timeframes.                                      |
//|   Regime Cloud: the band and the line, no panel.                 |
//|   Paint Bars: every candle in the regime colour, hollow when it  |
//|   closed up and filled when it closed down.                      |
//| MT5 draws an indicator's fill OVER the chart's candles, with no  |
//| transparency, and XORs two fills that meet on a pixel. Every     |
//| candle sits inside its own %R range. So the band is a tint of    |
//| the regime colour toward the chart's background, the fillings    |
//| never overlap, and the candles are drawn again above the band in |
//| the chart's own colours.                                         |
//|                                                                  |
//| THE A MARKER (off by default) is Williams' UO divergence         |
//| trigger, drawn as a filled arrow - to watch, not to trade. The   |
//| three-indicator simulator's B rule (%R pullback timing) is still |
//| computed and published for research, but it is not drawn:       |
//| measured, the price leg ran against it about two times in three. |
//|                                                                  |
//| Closed bars never change: the live bar keeps the last closed     |
//| bar's colour and gets no marker, and a timeframe square shows    |
//| that timeframe's last CLOSED bar. Nothing here trades; every     |
//| value is published for iCustom.                                   |
//+------------------------------------------------------------------+
#define TRL_VERSION "1.1"

#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   TRL_VERSION
#property description "A Larry Williams triad in one colour: the %R thrust sets the side, the Ultimate Oscillator confirms it, and Williams A/D greys it out when accumulation stops backing it."
#property description "Three views: Regime Dashboard (the %R range as a cloud, a panel and four timeframes), Regime Cloud, and Paint Bars. Green bullish, red bearish, grey neutral."
#property description "Closed bars never change. It draws only and places no orders; every value is published for iCustom."
#property indicator_chart_window
#property indicator_buffers 54
#property indicator_plots   14

//--- Plots are drawn in index order, each over the ones before it: the cloud
//--- first, then its seams and edges, then the candles, then the line and the
//--- markers.
//--- plots 0-2: the cloud, one filling per regime (MQL5 has no colour filling)
#property indicator_label1  "Cloud bullish"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  clrNONE, clrNONE
#property indicator_label2  "Cloud bearish"
#property indicator_type2   DRAW_FILLING
#property indicator_color2  clrNONE, clrNONE
#property indicator_label3  "Cloud neutral"
#property indicator_type3   DRAW_FILLING
#property indicator_color3  clrNONE, clrNONE
//--- plots 3-5: the seams over the diagonal where the colour changes
#property indicator_label4  "Cloud seam 1"
#property indicator_type4   DRAW_COLOR_LINE
#property indicator_color4  clrNONE, clrNONE, clrNONE
#property indicator_label5  "Cloud seam 2"
#property indicator_type5   DRAW_COLOR_LINE
#property indicator_color5  clrNONE, clrNONE, clrNONE
#property indicator_label6  "Cloud seam 3"
#property indicator_type6   DRAW_COLOR_LINE
#property indicator_color6  clrNONE, clrNONE, clrNONE
//--- plots 6-7: the cloud's edges, the %R range high and low
#property indicator_label7  "Range high"
#property indicator_type7   DRAW_COLOR_LINE
#property indicator_color7  clrNONE, clrNONE, clrNONE
#property indicator_label8  "Range low"
#property indicator_type8   DRAW_COLOR_LINE
#property indicator_color8  clrNONE, clrNONE, clrNONE
//--- plots 8-10: the candles, drawn over the cloud (or painted, in Paint Bars)
#property indicator_label9  "Candles 1"
#property indicator_type9   DRAW_CANDLES
#property indicator_color9  clrNONE, clrNONE, clrNONE
#property indicator_label10 "Candles 2"
#property indicator_type10  DRAW_CANDLES
#property indicator_color10 clrNONE, clrNONE, clrNONE
#property indicator_label11 "Candles 3"
#property indicator_type11  DRAW_CANDLES
#property indicator_color11 clrNONE, clrNONE, clrNONE
//--- plot 11: the regime line - a continuous line whose colour is the regime
#property indicator_label12 "Regime line"
#property indicator_type12  DRAW_COLOR_LINE
#property indicator_color12 clrLimeGreen, clrRed, clrDarkGray
#property indicator_style12 STYLE_SOLID
#property indicator_width12 3
//--- plots 12-13: the A marker (empty unless shown)
#property indicator_label13 "A long (UO divergence)"
#property indicator_type13  DRAW_ARROW
#property indicator_color13 clrLimeGreen
#property indicator_width13 2
#property indicator_label14 "A short (UO divergence)"
#property indicator_type14  DRAW_ARROW
#property indicator_color14 clrRed
#property indicator_width14 2

#define TRL_PREFIX     "TRL_"          // the product; every object name starts with it
#define TRL_ROWS       5                // REGIME, %R, UO, A/D, LAST A
#define TRL_ROW_LASTA  4
#define TRL_MAXLINES   3                // a value that does not fit wraps, at most this far
#define TRL_MTF_N      4
#define TRL_MTF_BARS   1000             // bars a timeframe square is computed over (verify: MTF gate)
#define TRL_MTF_NONE   9                // a square whose timeframe has no data yet
#define TRL_CELL_UNSET -99              // a square nothing was sent to yet - NOT -1, which is bearish
#define TRL_OBJ_MAX    40

//--- MQLPASS 11.2: the house dashboard palette
#define TRL_C_PLATE    C'15,15,15'      // onyx dark
#define TRL_C_EDGE     C'200,120,0'     // gold, and the same gold for the headers
#define TRL_C_KEY      clrSilver
#define TRL_C_VALUE    clrWhite
#define TRL_C_FOOT     C'120,120,120'
//--- MQLPASS 11.5: one family name per role, no style suffix
#define TRL_F_HEAD     "Trebuchet MS"
#define TRL_F_DATA     "Consolas"

//--- the three views; the dialog shows the text after each member
enum ENUM_TRL_VIEW
  {
   TRL_VIEW_DASHBOARD = 0,   // Regime Dashboard (cloud, candles, panel, MTF)
   TRL_VIEW_CLOUD     = 1,   // Regime Cloud (cloud, candles, line)
   TRL_VIEW_PAINT     = 2    // Paint Bars (candles in the regime colour)
  };

//--- MQLPASS 11.1: the corner only decides where the panel's origin is
enum ENUM_TRL_CORNER
  {
   TRL_CORNER_TOP_LEFT     = 0,   // Top left
   TRL_CORNER_TOP_RIGHT    = 1,   // Top right
   TRL_CORNER_BOTTOM_LEFT  = 2,   // Bottom left
   TRL_CORNER_BOTTOM_RIGHT = 3    // Bottom right
  };

//--- inputs: every indicator default is Larry Williams' own value
input group "1. VIEW"
input ENUM_TRL_VIEW InpView = TRL_VIEW_DASHBOARD; // View
input int    InpCloudPct    = 20;             // Cloud strength (percent toward the regime colour, 0 = no cloud)
input group "2. WILLIAMS %R"
input int    InpWprPeriod   = 10;             // %R period; the line is the middle of this range (Williams: 10)
input double InpWprTop      = -10.0;          // Top zone: a close here turns the side bullish (Williams: -10)
input double InpWprBottom   = -90.0;          // Bottom zone: a close here turns the side bearish (Williams: -90)
input group "3. ULTIMATE OSCILLATOR"
input int    InpUoFast      = 7;              // Fast period (Williams: 7)
input int    InpUoMiddle    = 14;             // Middle period (Williams: 14)
input int    InpUoSlow      = 28;             // Slow period (Williams: 28)
input double InpUoWFast     = 4.0;            // Fast weight (Williams: 4)
input double InpUoWMiddle   = 2.0;            // Middle weight (Williams: 2)
input double InpUoWSlow     = 1.0;            // Slow weight (Williams: 1)
input double InpUoMidline   = 50.0;           // Midline: a new side is shown once UO closes beyond it (Williams: 50)
input group "4. WILLIAMS A/D"
input int    InpWadPeriod   = 28;             // Momentum period: A/D moving against the side greys it (28 = UO slow)
input group "5. LINE AND COLOURS"
//--- renamed so a colour stored on a chart by an earlier build does not
//--- override the red default (MT5 binds stored inputs by name, MQLPASS 5.2)
input color  InpLineBull    = clrLimeGreen;   // Bullish colour
input color  InpLineBear    = clrRed;         // Bearish colour
input color  InpLineNeutral = clrDarkGray;    // Neutral colour
input int    InpLineWidth   = 3;              // Line width (1-5)
input group "6. PANEL (Regime Dashboard view)"
input ENUM_TRL_CORNER InpPanelCorner = TRL_CORNER_TOP_LEFT; // Panel corner
input int    InpCornerX     = 12;             // Panel distance from that corner, across
input int    InpCornerY     = 22;             // Panel distance from that corner, down
input int    InpPanelFont   = 9;              // Panel text size (7-16)
input bool   InpPanelDrag   = true;           // Let the panel be dragged with the mouse
input ENUM_TIMEFRAMES InpMtf1 = PERIOD_M15;   // Timeframe square 1
input ENUM_TIMEFRAMES InpMtf2 = PERIOD_H1;    // Timeframe square 2
input ENUM_TIMEFRAMES InpMtf3 = PERIOD_H4;    // Timeframe square 3
input ENUM_TIMEFRAMES InpMtf4 = PERIOD_D1;    // Timeframe square 4
input group "7. UO DIVERGENCE MARKER (A)"
input bool   InpShowMarkers = false;          // Show the A signal: Williams' UO divergence trigger
input double InpAUoBuyZone  = 30.0;           // A buy setup: first UO low under (Williams: 30)
input double InpAUoSellZone = 70.0;           // A sell setup: first UO high over (Williams: 70)
input int    InpADivMin     = 4;              // A: fewest bars between the two swings
input int    InpADivMax     = 60;             // A: most bars between the two swings
input group "8. ALERTS"
input bool   InpAlertPopup  = false;          // Alert when the colour turns on a closed bar (popup)
input bool   InpAlertPush   = false;          // The same alert, pushed to the phone

//--- plotted
double F_Bull1[], F_Bull2[];                  // the cloud, one filling per regime: open on the
double F_Bear1[], F_Bear2[];                  // regime's own bars, closed flat on one edge
double F_Neu1[],  F_Neu2[];                   // everywhere else
double S_0[], S_0Clr[], S_1[], S_1Clr[];      // the seams over the colour-change diagonals,
double S_2[], S_2Clr[];                       // three plots taking turns by bar
double E_High[], E_HighClr[];                 // the %R range high, coloured by regime
double E_Low[],  E_LowClr[];                  // the %R range low
double K_AO[], K_AH[], K_AL[], K_AC[];        // candle slot 1: up bars / bullish (Paint Bars)
double K_BO[], K_BH[], K_BL[], K_BC[];        // candle slot 2: down bars / bearish
double K_CO[], K_CH[], K_CL[], K_CC[];        // candle slot 3: unused / neutral
double B_Line[];                              // the middle of the %R range
double B_Color[];                             // 0 bullish, 1 bearish, 2 neutral
double B_ALong[], B_AShort[];                 // A markers at the bar's low / high
//--- published for iCustom, not drawn
double B_Regime[];                            // +1 bullish, 0 neutral, -1 bearish
double B_Side[];                              // the %R thrust side: +1, -1, 0 none yet
double B_SigA[];                              // the A signal on this bar: +1, -1, 0
double B_SigB[];                              // the B signal on this bar: +1, -1, 0 (research, not drawn)
double B_WadMom[];                            // Williams A/D change over the momentum period, in points
double B_Wpr[];                               // Williams %R
double B_Uo[];                                // Ultimate Oscillator
double B_Wad[];                               // Williams A/D in points (its level depends on the loaded
                                              // history; only its increments are used)
//--- working: per-bar values in whole points, their rolling sums, the %R range
double A_Bp[], A_Tr[], A_Inc[];
double A_SbF[], A_StF[], A_SbM[], A_StM[], A_SbS[], A_StS[], A_SInc[];
double A_Hh[], A_Ll[];
double A_BScrL[], A_BScrS[];                  // where the core writes B markers; never shown

//=== CORE BEGIN ======================================================
//--- Everything from here to CORE END is the calculation. The native parity
//--- build (verify_TriadRegimeLine.py) translates this section mechanically to
//--- C++ and compares every output cell with the Python port, so only plain
//--- arithmetic, structs and MathMin/MathMax/MathRound live here.

struct TRLParams
  {
   int               wprN;
   double            wprTop, wprBottom;
   int               uoF, uoM, uoS;
   double            wF, wM, wS, uoMid;
   int               wadK;
   double            aBuyZone, aSellZone;
   int               divMin, divMax;
   int               markers;
   double            point;
  };

struct TRLState
  {
   int               side;                    // the line: the %R thrust side
   int               conf;                    // the UO has confirmed this side
   int               faded;                   // Williams A/D has turned against it
   int               regime;
   int               stL1, stL2, stH1, stH2;  // markers: the last two Williams short-term lows / highs
   int               iL1, iL2, iH1, iH2;      // the last two intermediate lows / highs
   int               bias;                    // W A/D at the latest intermediate swing vs the previous one
   int               bullOn, bullL2;          // an A buy setup waiting for its trigger
   double            bullTrig;
   int               bearOn, bearH2;          // an A sell setup waiting for its trigger
   double            bearTrig;
   int               touchL, touchH;          // the last bar %R touched -100 / 0
   int               evAL, evAS, evBL, evBS;  // this bar's signals
  };

int TRL_MaxP(const TRLParams &p)
  {
   int m = p.uoF;
   if(p.uoM > m)
      m = p.uoM;
   if(p.uoS > m)
      m = p.uoS;
   return m;
  }

int TRL_Begin(const TRLParams &p)
  {
   int m = TRL_MaxP(p);
   if(p.wprN - 1 > m)
      m = p.wprN - 1;
   if(p.wadK > m)
      m = p.wadK;
   return m;
  }

void TRL_Reset(TRLState &s)
  {
   s.side = 0; s.conf = 0; s.faded = 0; s.regime = 0;
   s.stL1 = -1; s.stL2 = -1; s.stH1 = -1; s.stH2 = -1;
   s.iL1 = -1;  s.iL2 = -1;  s.iH1 = -1;  s.iH2 = -1;
   s.bias = 0;
   s.bullOn = 0; s.bullL2 = -1; s.bullTrig = 0.0;
   s.bearOn = 0; s.bearH2 = -1; s.bearTrig = 0.0;
   s.touchL = -1000000; s.touchH = -1000000;
   s.evAL = 0; s.evAS = 0; s.evBL = 0; s.evBS = 0;
  }

//--- a rolling window sum of whole numbers: exact, so it is the same value
//--- whatever history is loaded (MQLPASS 6.2), for one add and one subtract
double TRL_Roll(const int i, const int n, const double &x[], const double &sum[])
  {
   double s = (i > 0) ? sum[i - 1] : 0.0;
   s += x[i];
   if(i - n >= 0)
      s -= x[i - n];
   return s;
  }

//--- the three indicators and the line on bar i; the same values however
//--- often the bar is recomputed. BP, TR and the W A/D increment are kept in
//--- whole points, so the UO and momentum windows are exact rolling sums and
//--- a bar costs the same whatever the periods.
void TRL_Bar(const int i, const double &high[], const double &low[], const double &close[],
             const TRLParams &p, double &bp[], double &tr[], double &inc[], double &sbF[],
             double &stF[], double &sbM[], double &stM[], double &sbS[], double &stS[],
             double &sInc[], double &hh[], double &ll[], double &wad[], double &wmom[],
             double &wpr[], double &uo[], double &line[])
  {
   int maxP = TRL_MaxP(p);
   int begin = TRL_Begin(p);
   if(i > 0)
     {
      double pc = close[i - 1];
      double tl = low[i] < pc ? low[i] : pc;
      double th = high[i] > pc ? high[i] : pc;
      bp[i] = MathRound((close[i] - tl) / p.point);
      tr[i] = MathRound((th - tl) / p.point);
      inc[i] = 0.0;
      if(close[i] - pc > 0.5 * p.point)
         inc[i] = bp[i];                          // up close: C - TRL
      else
         if(pc - close[i] > 0.5 * p.point)
            inc[i] = bp[i] - tr[i];               // down close: C - TRH
      wad[i] = wad[i - 1] + inc[i];
     }
   else
     {
      bp[i] = 0.0;
      tr[i] = 0.0;
      inc[i] = 0.0;
      wad[i] = 0.0;
     }
   sbF[i] = TRL_Roll(i, p.uoF, bp, sbF);
   stF[i] = TRL_Roll(i, p.uoF, tr, stF);
   sbM[i] = TRL_Roll(i, p.uoM, bp, sbM);
   stM[i] = TRL_Roll(i, p.uoM, tr, stM);
   sbS[i] = TRL_Roll(i, p.uoS, bp, sbS);
   stS[i] = TRL_Roll(i, p.uoS, tr, stS);
   sInc[i] = TRL_Roll(i, p.wadK, inc, sInc);
   wmom[i] = (i >= p.wadK) ? sInc[i] : EMPTY_VALUE;
//--- the %R range. The previous bar's range is kept: only when the bar leaving
//--- the window held the high (or the low) is the window scanned again
   double mid = EMPTY_VALUE;
   if(i >= p.wprN - 1)
     {
      double H = 0.0, L = 0.0;
      int scanH = 1, scanL = 1;
      if(i >= p.wprN)
        {
         if(high[i - p.wprN] < hh[i - 1])
           {
            H = (high[i] > hh[i - 1]) ? high[i] : hh[i - 1];
            scanH = 0;
           }
         if(low[i - p.wprN] > ll[i - 1])
           {
            L = (low[i] < ll[i - 1]) ? low[i] : ll[i - 1];
            scanL = 0;
           }
        }
      if(scanH != 0)
        {
         H = high[i - p.wprN + 1];
         for(int j = i - p.wprN + 2; j <= i; j++)
            if(high[j] > H)
               H = high[j];
        }
      if(scanL != 0)
        {
         L = low[i - p.wprN + 1];
         for(int j = i - p.wprN + 2; j <= i; j++)
            if(low[j] < L)
               L = low[j];
        }
      hh[i] = H;
      ll[i] = L;
      mid = (H + L) / 2.0;
      if(H > L)
         wpr[i] = -(H - close[i]) * 100.0 / (H - L);
      else
         wpr[i] = (i > p.wprN - 1) ? wpr[i - 1] : -50.0;
     }
   else
     {
      hh[i] = EMPTY_VALUE;
      ll[i] = EMPTY_VALUE;
      wpr[i] = EMPTY_VALUE;
     }
   if(i >= maxP)
     {
      if(stF[i] > 0.0 && stM[i] > 0.0 && stS[i] > 0.0)
        {
         double a = p.wF * (sbF[i] / stF[i]) + p.wM * (sbM[i] / stM[i]) + p.wS * (sbS[i] / stS[i]);
         uo[i] = 100.0 * a / (p.wF + p.wM + p.wS);
        }
      else
         uo[i] = (i > maxP) ? uo[i - 1] : 50.0;
     }
   else
      uo[i] = EMPTY_VALUE;
   line[i] = (i >= begin) ? mid : EMPTY_VALUE;
  }

//--- the simulator's A and B signals on closed bar i (simulator_engine.js)
void TRL_Signals(const int i, TRLState &s, const double &high[], const double &low[],
                 const double &wad[], const double &wpr[], const double &uo[], const TRLParams &p)
  {
   int maxP = TRL_MaxP(p);
   s.evAL = 0; s.evAS = 0; s.evBL = 0; s.evBS = 0;
//--- Williams swings confirmed by this bar; the bias follows W A/D at every intermediate swing
   if(i >= 2)
     {
      int j = i - 1;
      if(low[j] < low[j - 1] && low[j] < low[i])
        {
         if(s.stL1 >= 0 && low[s.stL2] < low[s.stL1] && low[s.stL2] < low[j])
           {
            s.iL1 = s.iL2;
            s.iL2 = s.stL2;
            if(s.iL1 >= 0)
              {
               int L1 = s.iL1, L2 = s.iL2;
               s.bias = (wad[L2] > wad[L1]) ? 1 : -1;
               if(L1 - 1 >= maxP)
                 {
                  double u1 = MathMin(uo[L1 - 1], MathMin(uo[L1], uo[L1 + 1]));
                  double u2 = MathMin(uo[L2 - 1], MathMin(uo[L2], uo[L2 + 1]));
                  int gap = L2 - L1;
                  if(low[L2] < low[L1] && u2 > u1 && u1 < p.aBuyZone && gap >= p.divMin && gap <= p.divMax)
                    {
                     double trig = uo[L1 + 1];
                     for(int k = L1 + 2; k < L2; k++)
                        if(uo[k] > trig)
                           trig = uo[k];
                     s.bullOn = 1;
                     s.bullL2 = L2;
                     s.bullTrig = trig;
                    }
                 }
              }
           }
         s.stL1 = s.stL2;
         s.stL2 = j;
        }
      if(high[j] > high[j - 1] && high[j] > high[i])
        {
         if(s.stH1 >= 0 && high[s.stH2] > high[s.stH1] && high[s.stH2] > high[j])
           {
            s.iH1 = s.iH2;
            s.iH2 = s.stH2;
            if(s.iH1 >= 0)
              {
               int H1 = s.iH1, H2 = s.iH2;
               s.bias = (wad[H2] > wad[H1]) ? 1 : -1;
               if(H1 - 1 >= maxP)
                 {
                  double u1 = MathMax(uo[H1 - 1], MathMax(uo[H1], uo[H1 + 1]));
                  double u2 = MathMax(uo[H2 - 1], MathMax(uo[H2], uo[H2 + 1]));
                  int gap = H2 - H1;
                  if(high[H2] > high[H1] && u2 < u1 && u1 > p.aSellZone && gap >= p.divMin && gap <= p.divMax)
                    {
                     double trig = uo[H1 + 1];
                     for(int k = H1 + 2; k < H2; k++)
                        if(uo[k] < trig)
                           trig = uo[k];
                     s.bearOn = 1;
                     s.bearH2 = H2;
                     s.bearTrig = trig;
                    }
                 }
              }
           }
         s.stH1 = s.stH2;
         s.stH2 = j;
        }
     }
//--- A: a waiting setup is cancelled by price or triggered by UO
   if(s.bullOn != 0)
     {
      if(low[i] < low[s.bullL2])
         s.bullOn = 0;
      else
         if(uo[i] > s.bullTrig)
           {
            s.evAL = 1;
            s.bullOn = 0;
           }
     }
   if(s.bearOn != 0)
     {
      if(high[i] > high[s.bearH2])
         s.bearOn = 0;
      else
         if(uo[i] < s.bearTrig)
           {
            s.evAS = 1;
            s.bearOn = 0;
           }
     }
//--- B: %R leaves its zone in the direction of the bias; five bars after a blow-off
   if(i >= TRL_Begin(p) && i >= p.wprN)
     {
      if(wpr[i] <= -99.0)
         s.touchL = i;
      if(wpr[i] >= -1.0)
         s.touchH = i;
      if(s.bias > 0 && s.bearOn == 0)
        {
         if(i - s.touchL <= 20)
            s.evBL = (i - s.touchL >= 5 && wpr[i - 1] <= -95.0 && wpr[i] > -95.0) ? 1 : 0;
         else
            s.evBL = (wpr[i - 1] <= p.wprBottom && wpr[i] > p.wprBottom) ? 1 : 0;
        }
      if(s.bias < 0 && s.bullOn == 0)
        {
         if(i - s.touchH <= 20)
            s.evBS = (i - s.touchH >= 5 && wpr[i - 1] >= -5.0 && wpr[i] < -5.0) ? 1 : 0;
         else
            s.evBS = (wpr[i - 1] >= p.wprTop && wpr[i] < p.wprTop) ? 1 : 0;
        }
     }
  }

//--- the state on closed bar i, from the state on bar i-1 and bars up to i
void TRL_Step(const int i, const TRLState &prev, TRLState &s, const double &high[],
              const double &low[], const double &wad[], const double &wpr[], const double &uo[],
              const double &wmom[], const TRLParams &p)
  {
   s = prev;
   TRL_Signals(i, s, high, low, wad, wpr, uo, p);
   if(i < TRL_Begin(p))
     {
      s.regime = 0;
      return;
     }
//--- 1. the %R thrust sets the side; between the zones it holds
   int up = (wpr[i] >= p.wprTop) ? 1 : 0;
   int dn = (wpr[i] <= p.wprBottom) ? 1 : 0;
   int ns = s.side;
   if(up != 0)
      ns = 1;
   else
      if(dn != 0)
         ns = -1;
   if(ns != s.side)
     {
      s.side = ns;
      s.conf = 0;
      s.faded = 0;
     }
//--- 2. the UO confirms a new side
   if(s.conf == 0 && ((s.side > 0 && uo[i] > p.uoMid) || (s.side < 0 && uo[i] < p.uoMid)))
      s.conf = 1;
//--- 3. Williams A/D against the side greys it until a new thrust with A/D back in favour
   int against = ((s.side > 0 && wmom[i] < 0.0) || (s.side < 0 && wmom[i] > 0.0)) ? 1 : 0;
   if(s.conf != 0 && against != 0)
      s.faded = 1;
   else
      if(s.faded != 0 && against == 0 && ((s.side > 0 && up != 0) || (s.side < 0 && dn != 0)))
         s.faded = 0;
   s.regime = (s.side != 0 && s.conf != 0 && s.faded == 0) ? s.side : 0;
  }

//--- the whole calculation for one OnCalculate call. Only ONE state is kept
//--- between calls: the last closed bar's (carry, and its bar index). A call
//--- recomputes from prev_calculated - 1, whose previous bar is exactly that
//--- one; if it is not, everything is recomputed. Recomputing a bar any number
//--- of times gives the same result; the live bar shows the last closed state
//--- and carries no signal.
int TRL_Calculate(const int rates_total, const int prev_calculated, const double &high[],
                  const double &low[], const double &close[], const TRLParams &p, TRLState &carry,
                  int &carryIdx, double &line[], double &clr[], double &aL[], double &aS[],
                  double &bL[], double &bS[], double &regime[], double &side[], double &sigA[],
                  double &sigB[], double &wmom[], double &wpr[], double &uo[], double &wad[],
                  double &bp[], double &tr[], double &inc[], double &sbF[], double &stF[],
                  double &sbM[], double &stM[], double &sbS[], double &stS[], double &sInc[],
                  double &hh[], double &ll[])
  {
   if(rates_total < 1)
      return 0;
   int start = 0;
   if(prev_calculated > 0 && prev_calculated <= rates_total)
      start = prev_calculated - 1;
   if(start > 0 && carryIdx != start - 1)
      start = 0;
   if(start == 0)
     {
      TRL_Reset(carry);
      carryIdx = -1;
     }
   TRLState cur = carry;
   TRLState nxt;
   TRLState out;
   for(int i = start; i < rates_total; i++)
     {
      TRL_Bar(i, high, low, close, p, bp, tr, inc, sbF, stF, sbM, stM, sbS, stS, sInc, hh, ll,
              wad, wmom, wpr, uo, line);
      if(i < rates_total - 1)
        {
         TRL_Step(i, cur, nxt, high, low, wad, wpr, uo, wmom, p);
         cur = nxt;
         carry = cur;
         carryIdx = i;
         out = cur;
        }
      else
        {
         out = cur;
         out.evAL = 0;
         out.evAS = 0;
         out.evBL = 0;
         out.evBS = 0;
        }
      regime[i] = (double)out.regime;
      side[i] = (double)out.side;
      clr[i] = (out.regime > 0) ? 0.0 : ((out.regime < 0) ? 1.0 : 2.0);
      sigA[i] = (double)(out.evAL - out.evAS);
      sigB[i] = (double)(out.evBL - out.evBS);
      aL[i] = (p.markers != 0 && out.evAL != 0) ? low[i] : EMPTY_VALUE;
      aS[i] = (p.markers != 0 && out.evAS != 0) ? high[i] : EMPTY_VALUE;
      bL[i] = (p.markers != 0 && out.evBL != 0) ? low[i] : EMPTY_VALUE;
      bS[i] = (p.markers != 0 && out.evBS != 0) ? high[i] : EMPTY_VALUE;
     }
   return rates_total;
  }
//=== CORE END ========================================================

//=== VIEW BEGIN ======================================================
//--- The layers drawn around the line: the cloud and its edges, and the
//--- candles. Plain functions of the core's buffers, translated to C++ by the
//--- same native build and checked bar by bar (verify_TriadRegimeLine.py, V).

//--- the regime as a plot slot: 0 bullish, 1 bearish, 2 neutral
int TRL_Slot(const double r)
  {
   if(r > 0.5)
      return 0;
   if(r < -0.5)
      return 1;
   return 2;
  }

//--- A closed cloud filling's place on bar j: the open one starts at the low
//--- edge; the one whose run just ended takes the far side of the change's
//--- diagonal; any other stays on the edge it was on.
double TRL_CloudFlat(const int k, const int cur, const int prv, const bool newHigh, const double h,
                     const double l, const double before, const double hBefore, const double lBefore)
  {
   if(k == cur)
      return l;
   if(k == prv)
      return newHigh ? l : h;
   return (before == hBefore && hBefore != lBefore) ? h : l;
  }

//--- THE CLOUD on bar j: the band from the %R low to the %R high, one filling
//--- per regime (MQL5 has no colour filling).
//--- MT5 paints fillings in XOR: where two cover the same pixel, their colours
//--- are XORed. Measured on the owner's GOLD M15 chart (2026-09-23): grey over
//--- green read (43,8,43), exactly (33,33,33) XOR (10,41,10); red over grey
//--- (18,33,33). So no pixel may be covered by two fillings.
//--- On a bar the regime's filling is OPEN (low..high); the other two are
//--- CLOSED flat on an edge - never empty, because a filling bridges an empty
//--- gap with a wedge (MQLPASS 4 Ek) - and a closed filling STAYS on its edge,
//--- so its zero-area trace runs under the edge line and never crosses the
//--- band.
//--- The segment into the first bar of a new run is cut along one diagonal:
//--- the old filling keeps one triangle and the new one the other, and they
//--- tile it exactly. The diagonal is the one that starts where the new
//--- filling already sits on the bar before, so it never has to move.
//--- The diagonal itself belongs to both triangles and is painted twice; a
//--- seam line in the new regime's tint is drawn over it. The three seam
//--- plots take turns by bar (j % 3), so two seams never join into a line.
void TRL_Cloud(const int j, const int begin, const double &regime[], const double &hh[],
               const double &ll[], double &f0a[], double &f0b[], double &f1a[], double &f1b[],
               double &f2a[], double &f2b[], double &s0[], double &s0c[], double &s1[], double &s1c[],
               double &s2[], double &s2c[], double &eh[], double &ehc[], double &el[], double &elc[])
  {
   s0[j] = EMPTY_VALUE; s1[j] = EMPTY_VALUE; s2[j] = EMPTY_VALUE;
   s0c[j] = 0.0; s1c[j] = 0.0; s2c[j] = 0.0;
   if(j < begin || hh[j] == EMPTY_VALUE || ll[j] == EMPTY_VALUE)
     {
      f0a[j] = EMPTY_VALUE; f0b[j] = EMPTY_VALUE;
      f1a[j] = EMPTY_VALUE; f1b[j] = EMPTY_VALUE;
      f2a[j] = EMPTY_VALUE; f2b[j] = EMPTY_VALUE;
      eh[j] = EMPTY_VALUE; el[j] = EMPTY_VALUE;
      ehc[j] = 2.0; elc[j] = 2.0;
      return;
     }
   int cur = TRL_Slot(regime[j]);
   int prv = (j > begin) ? TRL_Slot(regime[j - 1]) : cur;
   double h = hh[j], l = ll[j];
   double hb = (j > begin) ? hh[j - 1] : EMPTY_VALUE;
   double lb = (j > begin) ? ll[j - 1] : EMPTY_VALUE;
   double b0 = (j > begin) ? f0a[j - 1] : EMPTY_VALUE;
   double b1 = (j > begin) ? f1a[j - 1] : EMPTY_VALUE;
   double b2 = (j > begin) ? f2a[j - 1] : EMPTY_VALUE;
   bool newHigh = false;
   if(prv != cur)
     {
      double nb = (cur == 0) ? b0 : ((cur == 1) ? b1 : b2);
      newHigh = (nb == hb && hb != lb);
     }
   f0a[j] = TRL_CloudFlat(0, cur, prv, newHigh, h, l, b0, hb, lb);
   f0b[j] = (cur == 0) ? h : f0a[j];
   f1a[j] = TRL_CloudFlat(1, cur, prv, newHigh, h, l, b1, hb, lb);
   f1b[j] = (cur == 1) ? h : f1a[j];
   f2a[j] = TRL_CloudFlat(2, cur, prv, newHigh, h, l, b2, hb, lb);
   f2b[j] = (cur == 2) ? h : f2a[j];
   eh[j] = h;
   el[j] = l;
   ehc[j] = (double)cur;
   elc[j] = (double)cur;
   if(prv != cur)
     {
      double from = newHigh ? hb : lb;            // where the new filling sits on bar j-1
      double to   = newHigh ? l : h;              // where the old one closes on bar j
      int r = j % 3;
      if(r == 0)      { s0[j - 1] = from; s0c[j - 1] = (double)cur; s0[j] = to; s0c[j] = (double)cur; }
      else if(r == 1) { s1[j - 1] = from; s1c[j - 1] = (double)cur; s1[j] = to; s1c[j] = (double)cur; }
      else            { s2[j - 1] = from; s2c[j - 1] = (double)cur; s2[j] = to; s2c[j] = (double)cur; }
     }
  }

//--- THE CANDLES on bar j, into one of three slots. Over the cloud (paint = 0)
//--- they are the chart's own candles: slot 1 takes the bars that closed up,
//--- slot 2 the ones that closed down, each in the chart's colours for them.
//--- In Paint Bars (paint = 1) the slot is the regime.
void TRL_Candles(const int j, const int paint, const double &open[], const double &high[],
                 const double &low[], const double &close[], const double &regime[],
                 double &ao[], double &ah[], double &al[], double &ac[], double &bo[],
                 double &bh[], double &bl[], double &bc[], double &co[], double &ch[],
                 double &cl[], double &cc[])
  {
   int s = (paint != 0) ? TRL_Slot(regime[j]) : ((close[j] >= open[j]) ? 0 : 1);
   ao[j] = (s == 0) ? open[j] : EMPTY_VALUE;
   ah[j] = (s == 0) ? high[j] : EMPTY_VALUE;
   al[j] = (s == 0) ? low[j] : EMPTY_VALUE;
   ac[j] = (s == 0) ? close[j] : EMPTY_VALUE;
   bo[j] = (s == 1) ? open[j] : EMPTY_VALUE;
   bh[j] = (s == 1) ? high[j] : EMPTY_VALUE;
   bl[j] = (s == 1) ? low[j] : EMPTY_VALUE;
   bc[j] = (s == 1) ? close[j] : EMPTY_VALUE;
   co[j] = (s == 2) ? open[j] : EMPTY_VALUE;
   ch[j] = (s == 2) ? high[j] : EMPTY_VALUE;
   cl[j] = (s == 2) ? low[j] : EMPTY_VALUE;
   cc[j] = (s == 2) ? close[j] : EMPTY_VALUE;
  }
//=== VIEW END ========================================================

TRLParams g_p;
bool      g_pushFailLogged = false;           // a failed push is written to the journal once
TRLState  g_carry;                            // the last closed bar's state
int       g_carryIdx = -1;                    // and its bar index
int       g_begin = 0;
bool      g_styled = false;
datetime  g_alertBar = 0;
bool      g_draw = true;                      // false in a non-visual test: nothing is drawn there
//--- the chart's colours, read in OnInit and on a chart change only (MQLPASS 11.7)
long      g_bg = 0, g_cUp = 0, g_cDown = 0, g_cBull = 0, g_cBear = 0;
//--- the panel's geometry, one coordinate system (MQLPASS 11.1)
int       g_ox = 0, g_oy = 0, g_panelW = 0, g_panelH = 0;
int       g_rowH = 17, g_keyW = 64, g_valMax = 300, g_headH = 28, g_footH = 16;
int       g_cellW = 40, g_cellH = 18, g_cellGap = 6;
int       g_chartW = 1280, g_chartH = 800;
bool      g_fontOk = false, g_panelBuilt = false, g_layoutDirty = true, g_panelChanged = false;
bool      g_dragging = false, g_prevLeft = false, g_gvDirty = false;
int       g_dragDX = 0, g_dragDY = 0;
string    g_gvName = "";
string    g_pfx = TRL_PREFIX;            // THIS instance's objects: the product prefix and a token
string    g_panel = TRL_PREFIX "P_";
datetime  g_panelBar = 0;                     // the closed bar the panel's values were read on
string    g_objName[TRL_OBJ_MAX];
int       g_objDX[TRL_OBJ_MAX], g_objDY[TRL_OBJ_MAX];
int       g_objCount = 0;
//--- what was last SENT, so a comparison never reads the chart (MQLPASS 11.7)
string    g_cacheText[TRL_ROWS];
color     g_cacheCol[TRL_ROWS];
bool      g_rowOn[TRL_ROWS];
string    g_lineText[TRL_ROWS][TRL_MAXLINES];
int       g_rowLines[TRL_ROWS];
int       g_lineW[TRL_ROWS][TRL_MAXLINES];
//--- the timeframe squares
ENUM_TIMEFRAMES g_mtfTf[TRL_MTF_N];
datetime  g_mtfBar[TRL_MTF_N];                // the bar each square was last computed on
int       g_mtfReg[TRL_MTF_N];                // +1, 0, -1 or TRL_MTF_NONE
int       g_cellShown[TRL_MTF_N];             // what each square last showed
//--- scratch for a square: one run of the core over another timeframe's bars
double M_H[], M_L[], M_C[];
double M_Line[], M_Clr[], M_AL[], M_AS[], M_BL[], M_BS[], M_Reg[], M_Side[], M_SA[], M_SB[];
double M_Wm[], M_Wpr[], M_Uo[], M_Wad[], M_Bp[], M_Tr[], M_Inc[], M_SbF[], M_StF[], M_SbM[];
double M_StM[], M_SbS[], M_StS[], M_SInc[], M_Hh[], M_Ll[];

string TRL_TfName(const ENUM_TIMEFRAMES tf);
bool   TRL_FontResolves();
int    TRL_TextW(const string s, const string face, const int size);
void   TRL_PanelOrigin();
void   TRL_PanelMove();
void   TRL_PanelFlush();

//+------------------------------------------------------------------+
//| A colour blended toward the chart's background, so the cloud is a |
//| tint and not a slab (MQLPASS 4: R = bg + (c - bg) x pct).         |
//+------------------------------------------------------------------+
color TRL_Tint(const color c, const int pct)
  {
   int p  = (int)MathMax(0, MathMin(100, pct));
   int ci = (int)c, bi = (int)g_bg;
   int r = ((ci & 0xFF) * p + (bi & 0xFF) * (100 - p)) / 100;
   int g = (((ci >> 8) & 0xFF) * p + ((bi >> 8) & 0xFF) * (100 - p)) / 100;
   int b = (((ci >> 16) & 0xFF) * p + ((bi >> 16) & 0xFF) * (100 - p)) / 100;
   return (color)(r | (g << 8) | (b << 16));
  }

//--- the only place the chart's size and colours are read: OnInit and
//--- CHARTEVENT_CHART_CHANGE (MQLPASS 11.7)
void TRL_ReadChart()
  {
   g_chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   g_valMax = (int)MathMax(140, MathMin(g_chartW - 40, 520) - g_keyW - 20);
   g_bg    = ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   g_cUp   = ChartGetInteger(0, CHART_COLOR_CHART_UP);
   g_cDown = ChartGetInteger(0, CHART_COLOR_CHART_DOWN);
   g_cBull = ChartGetInteger(0, CHART_COLOR_CANDLE_BULL);
   g_cBear = ChartGetInteger(0, CHART_COLOR_CANDLE_BEAR);
  }

//--- one DRAW_CANDLES plot's three colours: outline, bullish body, bearish body
void TRL_CandleColours(const int plot, const color edge, const color bull, const color bear)
  {
   PlotIndexSetInteger(plot, PLOT_COLOR_INDEXES, 3);
   PlotIndexSetInteger(plot, PLOT_LINE_COLOR, 0, edge);
   PlotIndexSetInteger(plot, PLOT_LINE_COLOR, 1, bull);
   PlotIndexSetInteger(plot, PLOT_LINE_COLOR, 2, bear);
  }

//--- the whole plot definition in one place, applied in OnInit AND on the
//--- first OnCalculate: the chart re-applies the plot it stored after OnInit
//--- (MQLPASS 7.1), so the second call is the one that holds; and again when
//--- the chart's colours change. Draw types are constants; a layer the view
//--- does not use is hidden by clrNONE and empty buffers, never by switching a
//--- draw type (MQLPASS 3 Blok 10).
void ApplyPlotStyles()
  {
   bool cloud = (InpView != TRL_VIEW_PAINT && InpCloudPct > 0);
   int  edge  = (int)MathMin(100, InpCloudPct * 2);
   color tint[3], line[3], edges[3];
   line[0] = InpLineBull; line[1] = InpLineBear; line[2] = InpLineNeutral;
   for(int k = 0; k < 3; k++)
     {
      tint[k]  = cloud ? TRL_Tint(line[k], InpCloudPct) : clrNONE;
      edges[k] = cloud ? TRL_Tint(line[k], edge) : clrNONE;
     }
   //--- plots 0-2: the cloud
   string fillName[3] = { "Cloud bullish", "Cloud bearish", "Cloud neutral" };
   for(int k = 0; k < 3; k++)
     {
      PlotIndexSetInteger(k, PLOT_DRAW_TYPE, DRAW_FILLING);
      PlotIndexSetInteger(k, PLOT_LINE_COLOR, 0, tint[k]);
      PlotIndexSetInteger(k, PLOT_LINE_COLOR, 1, tint[k]);
      PlotIndexSetInteger(k, PLOT_SHOW_DATA, false);
      PlotIndexSetInteger(k, PLOT_DRAW_BEGIN, g_begin);
      PlotIndexSetString(k, PLOT_LABEL, fillName[k]);
     }
   //--- plots 3-5: the seams, in the cloud's own tints
   PlotIndexSetInteger(3, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(4, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(5, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   for(int e = 3; e <= 5; e++)
     {
      PlotIndexSetInteger(e, PLOT_COLOR_INDEXES, 3);
      for(int k = 0; k < 3; k++)
         PlotIndexSetInteger(e, PLOT_LINE_COLOR, k, tint[k]);
      PlotIndexSetInteger(e, PLOT_LINE_STYLE, STYLE_SOLID);
      PlotIndexSetInteger(e, PLOT_LINE_WIDTH, 1);
      PlotIndexSetInteger(e, PLOT_SHOW_DATA, false);
      PlotIndexSetInteger(e, PLOT_DRAW_BEGIN, g_begin);
      PlotIndexSetString(e, PLOT_LABEL, "Cloud seam " + IntegerToString(e - 2));
     }
   //--- plots 6-7: the edges
   PlotIndexSetInteger(6, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(7, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   for(int e = 6; e <= 7; e++)
     {
      PlotIndexSetInteger(e, PLOT_COLOR_INDEXES, 3);
      for(int k = 0; k < 3; k++)
         PlotIndexSetInteger(e, PLOT_LINE_COLOR, k, edges[k]);
      PlotIndexSetInteger(e, PLOT_LINE_STYLE, STYLE_SOLID);
      PlotIndexSetInteger(e, PLOT_LINE_WIDTH, 1);
      PlotIndexSetInteger(e, PLOT_SHOW_DATA, cloud);
      PlotIndexSetInteger(e, PLOT_DRAW_BEGIN, g_begin);
     }
   PlotIndexSetString(6, PLOT_LABEL, "Range high");
   PlotIndexSetString(7, PLOT_LABEL, "Range low");
   //--- plots 8-10: the candles
   PlotIndexSetInteger(8, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(9, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(10, PLOT_DRAW_TYPE, DRAW_CANDLES);
   if(InpView == TRL_VIEW_PAINT)
     {
      //--- hollow when the bar closed up, filled when it closed down: the body
      //--- of an up bar is the chart's background, so the chart's own candle
      //--- underneath does not show through
      TRL_CandleColours(8, InpLineBull, (color)g_bg, InpLineBull);
      TRL_CandleColours(9, InpLineBear, (color)g_bg, InpLineBear);
      TRL_CandleColours(10, InpLineNeutral, (color)g_bg, InpLineNeutral);
     }
   else
     {
      //--- the chart's own candles, in its own colours: up bars in slot 1,
      //--- down bars in slot 2, so each keeps its own outline colour
      TRL_CandleColours(8, (color)g_cUp, (color)g_cBull, (color)g_cBear);
      TRL_CandleColours(9, (color)g_cDown, (color)g_cBull, (color)g_cBear);
      TRL_CandleColours(10, clrNONE, clrNONE, clrNONE);
     }
   for(int k = 8; k <= 10; k++)
     {
      PlotIndexSetInteger(k, PLOT_LINE_WIDTH, 1);
      PlotIndexSetInteger(k, PLOT_SHOW_DATA, false);
      PlotIndexSetInteger(k, PLOT_DRAW_BEGIN, 0);
     }
   PlotIndexSetString(8, PLOT_LABEL, "Candles 1");
   PlotIndexSetString(9, PLOT_LABEL, "Candles 2");
   PlotIndexSetString(10, PLOT_LABEL, "Candles 3");
   //--- plot 11: the line
   PlotIndexSetInteger(11, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(11, PLOT_COLOR_INDEXES, 3);
   PlotIndexSetInteger(11, PLOT_LINE_COLOR, 0, InpLineBull);
   PlotIndexSetInteger(11, PLOT_LINE_COLOR, 1, InpLineBear);
   PlotIndexSetInteger(11, PLOT_LINE_COLOR, 2, InpLineNeutral);
   PlotIndexSetInteger(11, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(11, PLOT_LINE_WIDTH, InpLineWidth);
   PlotIndexSetInteger(11, PLOT_DRAW_BEGIN, g_begin);
   PlotIndexSetInteger(11, PLOT_SHOW_DATA, true);
   PlotIndexSetString(11, PLOT_LABEL, "Regime line");
   //--- plots 12-13: the A marker
   PlotIndexSetInteger(12, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(13, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(12, PLOT_ARROW, 233);  // filled arrow up
   PlotIndexSetInteger(13, PLOT_ARROW, 234);  // filled arrow down
   PlotIndexSetInteger(12, PLOT_ARROW_SHIFT, 24);
   PlotIndexSetInteger(13, PLOT_ARROW_SHIFT, -24);
   PlotIndexSetInteger(12, PLOT_LINE_COLOR, InpLineBull);
   PlotIndexSetInteger(13, PLOT_LINE_COLOR, InpLineBear);
   PlotIndexSetInteger(12, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(13, PLOT_LINE_WIDTH, 2);
   PlotIndexSetString(12, PLOT_LABEL, "A long (UO divergence)");
   PlotIndexSetString(13, PLOT_LABEL, "A short (UO divergence)");
   for(int k = 12; k <= 13; k++)
     {
      PlotIndexSetInteger(k, PLOT_DRAW_BEGIN, g_begin);
      PlotIndexSetInteger(k, PLOT_SHOW_DATA, InpShowMarkers);
     }
   for(int k = 0; k <= 13; k++)
     {
      PlotIndexSetInteger(k, PLOT_SHIFT, 0);
      PlotIndexSetDouble(k, PLOT_EMPTY_VALUE, EMPTY_VALUE);
     }
  }

bool Reject(const string why)
  {
   Print("Trend Regime Line: ", why);
   return false;
  }

bool InputsValid()
  {
   if(InpView < TRL_VIEW_DASHBOARD || InpView > TRL_VIEW_PAINT)
      return Reject("unknown view");
   if(InpCloudPct < 0 || InpCloudPct > 100)
      return Reject("the cloud strength is a percentage, 0 to 100");
   if(InpWprPeriod < 2 || InpWprPeriod > 500)
      return Reject("the %R period must be 2 to 500");
   if(!(InpWprBottom > -100.0 && InpWprBottom < InpWprTop && InpWprTop < 0.0))
      return Reject("the %R zones must satisfy -100 < bottom zone < top zone < 0");
   if(InpUoFast < 1 || InpUoMiddle < 1 || InpUoSlow < 1 || InpUoFast > 5000 || InpUoMiddle > 5000 || InpUoSlow > 5000)
      return Reject("the UO periods must be 1 to 5000");
   if(InpUoWFast < 0.0 || InpUoWMiddle < 0.0 || InpUoWSlow < 0.0 || InpUoWFast + InpUoWMiddle + InpUoWSlow <= 0.0)
      return Reject("the UO weights must not be negative and must not all be zero");
   if(!(InpUoMidline > 0.0 && InpUoMidline < 100.0))
      return Reject("the UO midline must be between 0 and 100");
   if(InpWadPeriod < 1 || InpWadPeriod > 5000)
      return Reject("the Williams A/D momentum period must be 1 to 5000");
   if(InpLineWidth < 1 || InpLineWidth > 5)
      return Reject("the line width must be 1 to 5");
   if(InpPanelCorner < TRL_CORNER_TOP_LEFT || InpPanelCorner > TRL_CORNER_BOTTOM_RIGHT)
      return Reject("unknown panel corner");
   if(InpCornerX < 0 || InpCornerY < 0)
      return Reject("the panel's distance from its corner cannot be negative");
   if(InpPanelFont < 7 || InpPanelFont > 16)
      return Reject("the panel text size is 7 to 16 - below seven the face stops hinting");
   if(!(InpAUoBuyZone > 0.0 && InpAUoBuyZone < InpAUoSellZone && InpAUoSellZone < 100.0))
      return Reject("the A setup zones must satisfy 0 < buy zone < sell zone < 100");
   if(InpADivMin < 2 || InpADivMax <= InpADivMin || InpADivMax > 1000)
      return Reject("the A swing distance must satisfy 2 <= fewest < most <= 1000");
   return true;
  }

int OnInit()
  {
   if(!InputsValid())
      return INIT_PARAMETERS_INCORRECT;

   g_p.wprN = InpWprPeriod;
   g_p.wprTop = InpWprTop;
   g_p.wprBottom = InpWprBottom;
   g_p.uoF = InpUoFast;
   g_p.uoM = InpUoMiddle;
   g_p.uoS = InpUoSlow;
   g_p.wF = InpUoWFast;
   g_p.wM = InpUoWMiddle;
   g_p.wS = InpUoWSlow;
   g_p.uoMid = InpUoMidline;
   g_p.wadK = InpWadPeriod;
   g_p.aBuyZone = InpAUoBuyZone;
   g_p.aSellZone = InpAUoSellZone;
   g_p.divMin = InpADivMin;
   g_p.divMax = InpADivMax;
   g_p.markers = InpShowMarkers ? 1 : 0;
   g_p.point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(g_p.point <= 0.0)
      g_p.point = _Point;
   g_begin = TRL_Begin(g_p);

   int b = 0;
   SetIndexBuffer(b++, F_Bull1,   INDICATOR_DATA);
   SetIndexBuffer(b++, F_Bull2,   INDICATOR_DATA);
   SetIndexBuffer(b++, F_Bear1,   INDICATOR_DATA);
   SetIndexBuffer(b++, F_Bear2,   INDICATOR_DATA);
   SetIndexBuffer(b++, F_Neu1,    INDICATOR_DATA);
   SetIndexBuffer(b++, F_Neu2,    INDICATOR_DATA);
   SetIndexBuffer(b++, S_0,       INDICATOR_DATA);
   SetIndexBuffer(b++, S_0Clr,    INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, S_1,       INDICATOR_DATA);
   SetIndexBuffer(b++, S_1Clr,    INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, S_2,       INDICATOR_DATA);
   SetIndexBuffer(b++, S_2Clr,    INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, E_High,    INDICATOR_DATA);
   SetIndexBuffer(b++, E_HighClr, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, E_Low,     INDICATOR_DATA);
   SetIndexBuffer(b++, E_LowClr,  INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, K_AO,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_AH,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_AL,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_AC,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_BO,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_BH,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_BL,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_BC,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_CO,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_CH,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_CL,      INDICATOR_DATA);
   SetIndexBuffer(b++, K_CC,      INDICATOR_DATA);
   SetIndexBuffer(b++, B_Line,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_Color,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, B_ALong,   INDICATOR_DATA);
   SetIndexBuffer(b++, B_AShort,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Regime,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Side,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_SigA,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_SigB,    INDICATOR_DATA);
   SetIndexBuffer(b++, B_WadMom,  INDICATOR_DATA);
   SetIndexBuffer(b++, B_Wpr,     INDICATOR_DATA);
   SetIndexBuffer(b++, B_Uo,      INDICATOR_DATA);
   SetIndexBuffer(b++, B_Wad,     INDICATOR_DATA);
   //--- MQLPASS 7.2: every INDICATOR_DATA first, the working buffers last
   SetIndexBuffer(b++, A_Bp,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_Tr,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_Inc,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_SbF,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_StF,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_SbM,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_StM,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_SbS,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_StS,     INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_SInc,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_Hh,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_Ll,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_BScrL,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, A_BScrS,   INDICATOR_CALCULATIONS);

   //--- MQLPASS 3 Blok 2: the bare product prefix is swept before anything is
   //--- drawn - whatever a crash left behind goes here. Then this instance's
   //--- own prefix: when a setting changes, MT5 loads the NEW instance first and
   //--- removes the old one about 40 ms later (the terminal's journal, GOLD M5,
   //--- 2026-09-23), so an OnDeinit that swept the bare prefix deleted the new
   //--- instance's panel, and the panel never came back. OnDeinit deletes only
   //--- the objects of the instance that is going.
   ObjectsDeleteAll(0, TRL_PREFIX);
   MathSrand((int)(GetTickCount() ^ GetMicrosecondCount()));
   g_pfx = TRL_PREFIX + IntegerToString((long)(GetTickCount64() % 100000000)) + IntegerToString(MathRand() % 1000) + "_";
   g_panel = g_pfx + "P_";
   //--- MQLPASS 11.8 rule 3: a test that is not visual draws nothing
   g_draw = !(MQLInfoInteger(MQL_TESTER) != 0 && MQLInfoInteger(MQL_VISUAL_MODE) == 0);

   g_fontOk = TRL_FontResolves();
   g_rowH  = (int)MathMax(11, MathRound(InpPanelFont * 4.0 / 3.0 * 1.55));
   g_headH = (int)MathRound(InpPanelFont * 4.0 / 3.0 * 1.9);
   g_footH = (int)MathRound(MathMax(7, InpPanelFont - 2) * 4.0 / 3.0 * 1.4);
   g_keyW  = TRL_TextW("LAST A  ", TRL_F_DATA, InpPanelFont);
   g_cellH = g_rowH + 2;
   g_cellGap = (int)MathMax(4, InpPanelFont / 2 + 2);
   TRL_ReadChart();

   ENUM_TIMEFRAMES tfs[TRL_MTF_N];
   tfs[0] = InpMtf1; tfs[1] = InpMtf2; tfs[2] = InpMtf3; tfs[3] = InpMtf4;
   int widest = 0;
   for(int k = 0; k < TRL_MTF_N; k++)
     {
      g_mtfTf[k] = (tfs[k] == PERIOD_CURRENT) ? (ENUM_TIMEFRAMES)_Period : tfs[k];
      g_mtfBar[k] = 0;
      g_mtfReg[k] = TRL_MTF_NONE;
      g_cellShown[k] = TRL_CELL_UNSET;
      widest = (int)MathMax(widest, TRL_TextW(TRL_TfName(g_mtfTf[k]), TRL_F_DATA, InpPanelFont));
     }
   g_cellW = widest + 14;

   g_panelBuilt = false;
   g_objCount = 0;
   g_dragging = false;
   g_prevLeft = false;
   g_panelBar = 0;
   for(int r = 0; r < TRL_ROWS; r++)
     {
      g_cacheText[r] = "";
      g_cacheCol[r] = clrNONE;
      g_rowOn[r] = (r != TRL_ROW_LASTA || InpShowMarkers);
      g_rowLines[r] = g_rowOn[r] ? 1 : 0;
      for(int k = 0; k < TRL_MAXLINES; k++)
        {
         g_lineText[r][k] = "";
         g_lineW[r][k] = 0;
        }
     }
   g_panelW = 0;
   g_panelH = 0;
   g_layoutDirty = true;
   //--- the dragged position is keyed by the corner and the offsets too, so a
   //--- changed corner is not overridden by an old drag
   g_gvName = TRL_PREFIX + "POS_" + _Symbol + "_" + IntegerToString((int)_Period) + "_"
              + IntegerToString((int)InpPanelCorner) + "_" + IntegerToString(InpCornerX) + "_"
              + IntegerToString(InpCornerY) + "_";
   TRL_PanelOrigin();
   if(g_draw && InpView == TRL_VIEW_DASHBOARD)
     {
      if(InpPanelDrag)
         ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
      //--- a square's timeframe closes bars between this chart's ticks, and
      //--- its history may still be loading: the timer picks both up
      EventSetTimer(1);
     }
   if(InpView == TRL_VIEW_PAINT && ChartGetInteger(0, CHART_FOREGROUND) != 0)
      Print("Trend Regime Line: 'Chart on foreground' is on, so the chart's own candles are drawn over "
            "the painted ones. Turn it off in the chart's properties (Common) to see Paint Bars.");

   ApplyPlotStyles();
   g_styled = false;
   TRL_Reset(g_carry);
   g_carryIdx = -1;
   g_alertBar = 0;
   g_pushFailLogged = false;
   IndicatorSetString(INDICATOR_SHORTNAME,
                      StringFormat("Trend Regime Line (%d | %d,%d,%d | %d)", InpWprPeriod, InpUoFast, InpUoMiddle, InpUoSlow, InpWadPeriod));
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| OnDeinit - the chart gets back what the panel borrowed, and the   |
//| panel's position is flushed (MQLPASS 3.13).                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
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
   ObjectsDeleteAll(0, g_pfx);                    // this instance's objects only
   ChartRedraw();
  }

string RegimeName(const double r)
  {
   if(r > 0.5)
      return "BULLISH";
   if(r < -0.5)
      return "BEARISH";
   return "NEUTRAL";
  }

string TRL_TfName(const ENUM_TIMEFRAMES tf)
  {
   return StringSubstr(EnumToString(tf), 7);
  }

//+------------------------------------------------------------------+
//| A TIMEFRAME SQUARE: the core run once over that timeframe's last  |
//| TRL_MTF_BARS bars, and the state of its last CLOSED bar - the     |
//| same value the indicator shows on a chart of that timeframe.      |
//| verify_TriadRegimeLine.py (section V) runs the core the same way  |
//| over a tail at every cut point of every dataset and requires the  |
//| same regime as the full history.                                  |
//+------------------------------------------------------------------+
int TRL_MtfCompute(const ENUM_TIMEFRAMES tf, datetime &barTime)
  {
   MqlRates r[];
   //--- measured, the tail agrees with the full history from about three
   //--- warm-ups on; ten warm-ups is the floor for long periods
   int n = CopyRates(_Symbol, tf, 0, (int)MathMax(TRL_MTF_BARS, 10 * g_begin), r);
   if(n < g_begin + 3)
      return TRL_MTF_NONE;                        // still loading, or too short a history
   int ok = ArrayResize(M_H, n, 1000) + ArrayResize(M_L, n, 1000) + ArrayResize(M_C, n, 1000)
            + ArrayResize(M_Line, n, 1000) + ArrayResize(M_Clr, n, 1000) + ArrayResize(M_AL, n, 1000) + ArrayResize(M_AS, n, 1000)
            + ArrayResize(M_BL, n, 1000) + ArrayResize(M_BS, n, 1000) + ArrayResize(M_Reg, n, 1000) + ArrayResize(M_Side, n, 1000)
            + ArrayResize(M_SA, n, 1000) + ArrayResize(M_SB, n, 1000) + ArrayResize(M_Wm, n, 1000) + ArrayResize(M_Wpr, n, 1000)
            + ArrayResize(M_Uo, n, 1000) + ArrayResize(M_Wad, n, 1000) + ArrayResize(M_Bp, n, 1000) + ArrayResize(M_Tr, n, 1000)
            + ArrayResize(M_Inc, n, 1000) + ArrayResize(M_SbF, n, 1000) + ArrayResize(M_StF, n, 1000) + ArrayResize(M_SbM, n, 1000)
            + ArrayResize(M_StM, n, 1000) + ArrayResize(M_SbS, n, 1000) + ArrayResize(M_StS, n, 1000) + ArrayResize(M_SInc, n, 1000)
            + ArrayResize(M_Hh, n, 1000) + ArrayResize(M_Ll, n, 1000);
   if(ok != 29 * n)
      return TRL_MTF_NONE;
   for(int i = 0; i < n; i++)
     {
      M_H[i] = r[i].high;
      M_L[i] = r[i].low;
      M_C[i] = r[i].close;
     }
   TRLState st;
   TRL_Reset(st);
   int idx = -1;
   TRL_Calculate(n, 0, M_H, M_L, M_C, g_p, st, idx, M_Line, M_Clr, M_AL, M_AS, M_BL, M_BS, M_Reg,
                 M_Side, M_SA, M_SB, M_Wm, M_Wpr, M_Uo, M_Wad, M_Bp, M_Tr, M_Inc, M_SbF, M_StF, M_SbM,
                 M_StM, M_SbS, M_StS, M_SInc, M_Hh, M_Ll);
   barTime = r[n - 1].time;
   return st.regime;                              // the carried state is the last closed bar's
  }

//--- recompute the squares whose timeframe has a new bar; true if one changed
bool TRL_MtfRefresh()
  {
   bool changed = false;
   for(int k = 0; k < TRL_MTF_N; k++)
     {
      if(g_mtfTf[k] == (ENUM_TIMEFRAMES)_Period)
         continue;                                // this chart's own timeframe: its buffers say it
      datetime last = (datetime)SeriesInfoInteger(_Symbol, g_mtfTf[k], SERIES_LASTBAR_DATE);
      if(last != 0 && last == g_mtfBar[k] && g_mtfReg[k] != TRL_MTF_NONE)
         continue;
      datetime bt = 0;
      int reg = TRL_MtfCompute(g_mtfTf[k], bt);
      if(reg != TRL_MTF_NONE)
         g_mtfBar[k] = bt;
      if(reg != g_mtfReg[k])
        {
         g_mtfReg[k] = reg;
         changed = true;
        }
     }
   return changed;
  }

//+------------------------------------------------------------------+
//| MEASURING THE TEXT (MQLPASS 11.5, 11.9): the face is resolved     |
//| before anything is measured with it - a name that cannot exist    |
//| must measure differently from the one asked for.                  |
//+------------------------------------------------------------------+
bool TRL_FontResolves()
  {
   uint w1 = 0, h1 = 0, w2 = 0, h2 = 0;
   TextSetFont(TRL_F_DATA, -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w1, h1);
   TextSetFont("TrlFaceThatCannotExist", -InpPanelFont * 10);
   TextGetSize("WWWWWWWWWWWWWWWWWWWW", w2, h2);
   return (w1 > 0 && w1 != w2);
  }

int TRL_TextW(const string s, const string face, const int size)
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

//--- wrap a value at spaces into the lines it needs; a value that still does
//--- not fit says so with "..." (MQLPASS 10.4)
int TRL_WrapValue(const int row, const string text, const int maxw)
  {
   int lines = 0;
   string rest = text;
   while(lines < TRL_MAXLINES)
     {
      if(TRL_TextW(rest, TRL_F_DATA, InpPanelFont) <= maxw)
        {
         g_lineText[row][lines] = rest;
         g_lineW[row][lines] = TRL_TextW(rest, TRL_F_DATA, InpPanelFont);
         lines++;
         rest = "";
         break;
        }
      int cut = -1;
      for(int i = StringLen(rest) - 1; i > 0; i--)
        {
         if(StringGetCharacter(rest, i) != ' ')
            continue;
         if(TRL_TextW(StringSubstr(rest, 0, i), TRL_F_DATA, InpPanelFont) <= maxw)
           {
            cut = i;
            break;
           }
        }
      if(cut <= 0)
        {
         int n = StringLen(rest);
         while(n > 1 && TRL_TextW(StringSubstr(rest, 0, n), TRL_F_DATA, InpPanelFont) > maxw)
            n--;
         g_lineText[row][lines] = StringSubstr(rest, 0, n);
         rest = StringSubstr(rest, n);
        }
      else
        {
         g_lineText[row][lines] = StringSubstr(rest, 0, cut);
         rest = StringSubstr(rest, cut + 1);
        }
      g_lineW[row][lines] = TRL_TextW(g_lineText[row][lines], TRL_F_DATA, InpPanelFont);
      //--- a continuation starts with the next word, not with the dot
      while(StringLen(rest) > 1 && StringGetCharacter(rest, 0) == 0xB7)
         rest = StringSubstr(rest, 2);
      lines++;
     }
   if(rest != "")
     {
      string t = g_lineText[row][TRL_MAXLINES - 1];
      while(StringLen(t) > 4 && TRL_TextW(t + "...", TRL_F_DATA, InpPanelFont) > maxw)
         t = StringSubstr(t, 0, StringLen(t) - 1);
      g_lineText[row][TRL_MAXLINES - 1] = t + "...";
      g_lineW[row][TRL_MAXLINES - 1] = TRL_TextW(t + "...", TRL_F_DATA, InpPanelFont);
     }
   for(int k = lines; k < TRL_MAXLINES; k++)
     {
      g_lineText[row][k] = "";
      g_lineW[row][k] = 0;
     }
   return (int)MathMax(lines, 1);
  }

void TRL_PanelOrigin()
  {
   if(InpPanelDrag && GlobalVariableCheck(g_gvName + "X") && GlobalVariableCheck(g_gvName + "Y"))
     {
      g_ox = (int)GlobalVariableGet(g_gvName + "X");
      g_oy = (int)GlobalVariableGet(g_gvName + "Y");
     }
   else
     {
      bool right  = (InpPanelCorner == TRL_CORNER_TOP_RIGHT || InpPanelCorner == TRL_CORNER_BOTTOM_RIGHT);
      bool bottom = (InpPanelCorner == TRL_CORNER_BOTTOM_LEFT || InpPanelCorner == TRL_CORNER_BOTTOM_RIGHT);
      g_ox = right  ? (g_chartW - g_panelW - InpCornerX) : InpCornerX;
      g_oy = bottom ? (g_chartH - g_panelH - InpCornerY) : InpCornerY;
     }
   if(g_chartW > g_panelW)
      g_ox = (int)MathMax(0, MathMin(g_ox, g_chartW - g_panelW));
   else
      g_ox = (int)MathMax(0, g_ox);
   if(g_chartH > g_panelH)
      g_oy = (int)MathMax(0, MathMin(g_oy, g_chartH - g_panelH));
   else
      g_oy = (int)MathMax(0, g_oy);
  }

//--- MQLPASS 11.1: every panel object in ONE coordinate system - the chosen
//--- corner only moves the origin
void TRL_Obj(const string name, const int dx, const int dy)
  {
   if(g_objCount >= TRL_OBJ_MAX)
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

//--- ⛔ MQLPASS 11.10: an OBJ_LABEL with an empty text is NOT invisible -
//--- MetaTrader draws the word "Label" in its place. A label with nothing to
//--- say is hidden with the mask that hides it on every timeframe.
void TRL_Show(const string name, const bool on)
  {
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, on ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
  }

void TRL_Label(const string name, const int dx, const int dy, const int size,
               const string font, const color col, const string text)
  {
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetString(0, name, OBJPROP_FONT, font);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   TRL_Show(name, text != "");
   TRL_Obj(name, dx, dy);
  }

void TRL_Rect(const string name, const int dx, const int dy, const int w, const int h,
              const color fill, const color edge)
  {
   ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, fill);
   ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, name, OBJPROP_COLOR, edge);
   TRL_Obj(name, dx, dy);
  }

//--- the objects, in the order the layout walks them:
//---   0 plate, 1 title, 2 symbol, 3 rule, then per row a key and
//---   TRL_MAXLINES value lines, then the MTF key, the squares, their names,
//---   and the footer. The plate is created first, so everything is over it.
#define TRL_IX_ROW(r)   (4 + (r) * (TRL_MAXLINES + 1))
#define TRL_IX_MTFKEY   (4 + TRL_ROWS * (TRL_MAXLINES + 1))
#define TRL_IX_CELL(k)  (TRL_IX_MTFKEY + 1 + (k))
#define TRL_IX_CTXT(k)  (TRL_IX_MTFKEY + 1 + TRL_MTF_N + (k))
#define TRL_IX_FOOT     (TRL_IX_MTFKEY + 1 + 2 * TRL_MTF_N)

string TRL_Footer()
  {
   return "algoteknik \xB7 " + TRL_VERSION + " \xB7 build "
          + TimeToString(__DATETIME__, TIME_DATE | TIME_MINUTES) + " \xB7 draws only";
  }

string TRL_Head()
  {
   return _Symbol + " " + TRL_TfName((ENUM_TIMEFRAMES)_Period);
  }

void TRL_PanelBuild()
  {
   int pad = 10;
   TRL_Rect(g_panel + "PLATE", 0, 0, 10, 10, TRL_C_PLATE, TRL_C_EDGE);
   TRL_Label(g_panel + "T", pad, pad, InpPanelFont + 1, TRL_F_HEAD, TRL_C_EDGE, "TREND REGIME LINE");
   //--- the symbol hangs off the plate's right edge, so it needs no measuring
   TRL_Label(g_panel + "S", 0, pad, InpPanelFont, TRL_F_HEAD, TRL_C_EDGE, TRL_Head());
   ObjectSetInteger(0, g_panel + "S", OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);
   TRL_Rect(g_panel + "RULE", pad, 0, 1, 1, TRL_C_EDGE, TRL_C_EDGE);

   string keys[TRL_ROWS];
   keys[0] = "REGIME";
   keys[1] = "%R " + IntegerToString(InpWprPeriod);
   keys[2] = "UO";
   keys[3] = "A/D " + IntegerToString(InpWadPeriod);
   keys[4] = "LAST A";
   for(int r = 0; r < TRL_ROWS; r++)
     {
      TRL_Label(g_panel + "K" + IntegerToString(r), pad, 0, InpPanelFont, TRL_F_DATA, TRL_C_KEY,
                g_rowOn[r] ? keys[r] : "");
      for(int k = 0; k < TRL_MAXLINES; k++)
         TRL_Label(g_panel + "V" + IntegerToString(r) + IntegerToString(k), pad + g_keyW, 0,
                   InpPanelFont, TRL_F_DATA, TRL_C_VALUE, "");
     }
   TRL_Label(g_panel + "MK", pad, 0, InpPanelFont, TRL_F_DATA, TRL_C_KEY, "MTF");
   for(int k = 0; k < TRL_MTF_N; k++)
      TRL_Rect(g_panel + "C" + IntegerToString(k), pad + g_keyW + k * (g_cellW + g_cellGap), 0,
               g_cellW, g_cellH, TRL_C_PLATE, TRL_C_KEY);
   for(int k = 0; k < TRL_MTF_N; k++)
     {
      string nm = g_panel + "CT" + IntegerToString(k);
      TRL_Label(nm, pad + g_keyW + k * (g_cellW + g_cellGap) + g_cellW / 2, 0, InpPanelFont,
                TRL_F_DATA, TRL_C_KEY, TRL_TfName(g_mtfTf[k]));
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_CENTER);
     }
   //--- the build's own compile time, so a chart can be asked which code it runs
   TRL_Label(g_panel + "F", pad, 0, (int)MathMax(7, InpPanelFont - 2), TRL_F_DATA, TRL_C_FOOT,
             TRL_Footer());
   g_panelBuilt = true;
   g_layoutDirty = true;
  }

//+------------------------------------------------------------------+
//| THE FRAME FOLLOWS THE TEXT (MQLPASS 11.9): as wide as the widest  |
//| line it holds, as tall as the lines the values need. Nothing here |
//| reads the chart (MQLPASS 11.7).                                   |
//+------------------------------------------------------------------+
void TRL_PanelLayout()
  {
   int pad = 10, footSize = (int)MathMax(7, InpPanelFont - 2);
   int need = TRL_TextW("TREND REGIME LINE", TRL_F_HEAD, InpPanelFont + 1)
              + 14 + TRL_TextW(TRL_Head(), TRL_F_HEAD, InpPanelFont);
   need = (int)MathMax(need, TRL_TextW(TRL_Footer(), TRL_F_DATA, footSize));
   need = (int)MathMax(need, g_keyW + TRL_MTF_N * g_cellW + (TRL_MTF_N - 1) * g_cellGap);
   for(int r = 0; r < TRL_ROWS; r++)
      for(int k = 0; k < g_rowLines[r]; k++)
         need = (int)MathMax(need, g_keyW + g_lineW[r][k]);
   int w = need + pad * 2;
   int cap = (int)MathMax(260, g_chartW - 2 * pad);
   if(w > cap)
      w = cap;

   int y = pad + g_headH;
   g_objDY[1] = pad;
   g_objDY[2] = pad;
   g_objDX[2] = w - pad;                          // the symbol is right-anchored
   g_objDY[3] = y;                                // the rule
   y += (int)MathRound(g_rowH * 0.5);
   for(int r = 0; r < TRL_ROWS; r++)
     {
      int ix = TRL_IX_ROW(r);
      g_objDY[ix] = y;
      for(int k = 0; k < TRL_MAXLINES; k++)
         g_objDY[ix + 1 + k] = y + k * g_rowH;
      y += g_rowH * g_rowLines[r];                // a hidden row takes no height
     }
   y += 3;
   g_objDY[TRL_IX_MTFKEY] = y + (g_cellH - g_rowH) / 2;
   for(int k = 0; k < TRL_MTF_N; k++)
     {
      g_objDY[TRL_IX_CELL(k)] = y;
      g_objDY[TRL_IX_CTXT(k)] = y + g_cellH / 2;
     }
   y += g_cellH + 6;
   g_objDY[TRL_IX_FOOT] = y;
   int h = y + g_footH + pad;

   if(w != g_panelW || h != g_panelH)
     {
      g_panelW = w;
      g_panelH = h;
      ObjectSetInteger(0, g_panel + "PLATE", OBJPROP_XSIZE, w);
      ObjectSetInteger(0, g_panel + "PLATE", OBJPROP_YSIZE, h);
      ObjectSetInteger(0, g_panel + "RULE", OBJPROP_XSIZE, w - pad * 2);
      if(!g_dragging)
         TRL_PanelOrigin();
     }
   TRL_PanelMove();
   g_layoutDirty = false;
  }

void TRL_PanelMove()
  {
   for(int k = 0; k < g_objCount; k++)
     {
      ObjectSetInteger(0, g_objName[k], OBJPROP_XDISTANCE, g_ox + g_objDX[k]);
      ObjectSetInteger(0, g_objName[k], OBJPROP_YDISTANCE, g_oy + g_objDY[k]);
     }
  }

//--- MQLPASS 11.3 and 11.7: compare with what was last SENT, in memory
void TRL_Set(const int row, const string text, const color col)
  {
   if(!g_rowOn[row] || (g_cacheText[row] == text && g_cacheCol[row] == col))
      return;
   g_cacheText[row] = text;
   g_cacheCol[row] = col;
   g_panelChanged = true;
   int n = TRL_WrapValue(row, text, g_valMax);
   g_rowLines[row] = n;
   for(int k = 0; k < TRL_MAXLINES; k++)
     {
      string nm = g_panel + "V" + IntegerToString(row) + IntegerToString(k);
      ObjectSetString(0, nm, OBJPROP_TEXT, (k < n) ? g_lineText[row][k] : "");
      ObjectSetInteger(0, nm, OBJPROP_COLOR, col);
      TRL_Show(nm, k < n && g_lineText[row][k] != "");   // never show an empty one
     }
   g_layoutDirty = true;
  }

//--- MQLPASS 11.6: the name on a square takes whichever end of the palette
//--- stands farther from the square's colour
color TRL_Contrast(const color c)
  {
   int ci = (int)c;
   double luma = 0.299 * (ci & 0xFF) + 0.587 * ((ci >> 8) & 0xFF) + 0.114 * ((ci >> 16) & 0xFF);
   return (luma > 140.0) ? clrBlack : clrWhite;
  }

void TRL_SetCell(const int k, const int reg)
  {
   if(g_cellShown[k] == reg)
      return;
   g_cellShown[k] = reg;
   g_panelChanged = true;
   string cell = g_panel + "C" + IntegerToString(k);
   string txt  = g_panel + "CT" + IntegerToString(k);
   color fill = TRL_C_PLATE, edge = TRL_C_KEY, ink = TRL_C_KEY;
   if(reg != TRL_MTF_NONE)
     {
      fill = (reg > 0) ? InpLineBull : ((reg < 0) ? InpLineBear : InpLineNeutral);
      edge = fill;
      ink  = TRL_Contrast(fill);
     }
   //--- MQLPASS 11.6: the plate and the text are set together
   ObjectSetInteger(0, cell, OBJPROP_BGCOLOR, fill);
   ObjectSetInteger(0, cell, OBJPROP_COLOR, edge);
   ObjectSetInteger(0, txt, OBJPROP_COLOR, ink);
  }

string TRL_FmtPts(const double v)
  {
   string s = IntegerToString((long)MathRound(MathAbs(v)));
   string out = "";
   int n = StringLen(s);
   for(int i = 0; i < n; i++)
     {
      if(i > 0 && (n - i) % 3 == 0)
         out += ",";
      out += StringSubstr(s, i, 1);
     }
   return ((v < 0.0) ? "-" : "+") + out;
  }

string TRL_Bars(const int n)
  {
   return IntegerToString(n) + ((n == 1) ? " bar" : " bars");
  }

//+------------------------------------------------------------------+
//| THE PANEL says which of the three tools holds the colour where it |
//| is - the rule's own states, not the raw readings: a bullish line  |
//| next to "UO 45" reads as a contradiction when the UO's job was    |
//| done at the flip. Read on the last CLOSED bar, once per bar.      |
//+------------------------------------------------------------------+
void TRL_Panel(const int rates_total, const datetime &time[])
  {
   int last = rates_total - 2;                    // the last CLOSED bar
   if(last < g_begin + 1 || g_carryIdx != last)
      return;
   if(!g_panelBuilt)
      TRL_PanelBuild();
   if(time[last] != g_panelBar)
     {
      g_panelBar = time[last];
      double reg = B_Regime[last];
      color rc = (reg > 0.5) ? InpLineBull : ((reg < -0.5) ? InpLineBear : InpLineNeutral);
      int since = last;
      while(since > g_begin && B_Regime[since - 1] == reg)
         since--;
      TRL_Set(0, RegimeName(reg) + " \xB7 " + TRL_Bars(last - since + 1), rc);

      int side = g_carry.side;
      string sideName = (side > 0) ? "bull" : "bear";
      string now = StringFormat("now %.1f", B_Wpr[last]);
      if(side == 0)
         TRL_Set(1, "no thrust yet \xB7 " + now, TRL_C_VALUE);
      else
        {
         //--- the last close in the side's own zone: the thrust that holds it
         int k = last;
         while(k > g_begin && !(side > 0 ? B_Wpr[k] >= InpWprTop : B_Wpr[k] <= InpWprBottom))
            k--;
         string when = (k == last) ? " thrust on the last bar" : " thrust " + TRL_Bars(last - k) + " ago";
         TRL_Set(1, sideName + when + " \xB7 " + now, TRL_C_VALUE);
        }

      string uoNow = StringFormat("now %.1f", B_Uo[last]);
      if(side == 0)
         TRL_Set(2, uoNow, TRL_C_VALUE);
      else
         if(g_carry.conf != 0)
            TRL_Set(2, "confirmed the " + sideName + " side \xB7 " + uoNow, TRL_C_VALUE);
         else
            TRL_Set(2, StringFormat("waiting for a close %s %g \xB7 %s", side > 0 ? "over" : "under",
                                    InpUoMidline, uoNow), InpLineNeutral);

      double wm = B_WadMom[last];
      if(wm == EMPTY_VALUE)
         TRL_Set(3, "warming up", TRL_C_VALUE);
      else
        {
         string pts = TRL_FmtPts(wm) + " pts";
         bool against = (side > 0 && wm < 0.0) || (side < 0 && wm > 0.0);
         if(side == 0)
            TRL_Set(3, pts, TRL_C_VALUE);
         else
            if(g_carry.faded != 0)
               TRL_Set(3, pts + (against ? " \xB7 against the side, grey until it turns and %R thrusts "
                                 : " \xB7 back in favour, grey until the next ") + sideName
                       + (against ? " again" : " thrust"), InpLineNeutral);
            else
               TRL_Set(3, pts + (against ? " \xB7 against the side" : " \xB7 backs the side"), TRL_C_VALUE);
        }

      if(InpShowMarkers)
        {
         int a = last;
         while(a >= g_begin && B_SigA[a] == 0.0)
            a--;
         if(a < g_begin)
            TRL_Set(TRL_ROW_LASTA, "none on this chart", TRL_C_VALUE);
         else
            TRL_Set(TRL_ROW_LASTA, (B_SigA[a] > 0.0 ? "buy" : "sell") + string(" \xB7 ")
                    + TimeToString(time[a], TIME_DATE | TIME_MINUTES) + " \xB7 " + TRL_Bars(last - a) + " ago",
                    B_SigA[a] > 0.0 ? InpLineBull : InpLineBear);
        }
     }
   for(int k = 0; k < TRL_MTF_N; k++)
      TRL_SetCell(k, (g_mtfTf[k] == (ENUM_TIMEFRAMES)_Period) ? (int)B_Regime[last] : g_mtfReg[k]);
   TRL_PanelFlush();
  }

void TRL_PanelFlush()
  {
   if(g_layoutDirty)
     {
      TRL_PanelLayout();
      g_panelChanged = true;
     }
   //--- MQLPASS 11.7 rule 3: redraw only when something was written
   if(g_panelChanged)
      ChartRedraw();
   g_panelChanged = false;
  }

//+------------------------------------------------------------------+
//| THE PANEL REBUILDS ITSELF when another instance swept it away.    |
//| Two copies on one chart - a Dashboard and a Paint Bars, say - both |
//| restart on a timeframe change, and the one that starts second      |
//| sweeps the bare prefix (MQLPASS 3 Blok 2, for crash orphans) and   |
//| with it the panel the first had just drawn (the terminal's         |
//| journal, GOLD M15/H1/H4, 2026-09-23: two loads, two removals on    |
//| every change). The sweep stays; the panel that lost its objects    |
//| draws them again, from what it last sent.                          |
//+------------------------------------------------------------------+
void TRL_PanelRebuild()
  {
   ObjectsDeleteAll(0, g_pfx);                    // whatever survived goes, so the plate is again first
   g_objCount = 0;
   g_panelW = 0;
   g_panelH = 0;
   TRL_PanelBuild();
   for(int r = 0; r < TRL_ROWS; r++)
     {
      string t = g_cacheText[r];
      color c = g_cacheCol[r];
      g_cacheText[r] = "";
      g_cacheCol[r] = clrNONE;
      if(g_rowOn[r] && t != "")
         TRL_Set(r, t, c);
     }
   for(int k = 0; k < TRL_MTF_N; k++)
     {
      int shown = g_cellShown[k];
      g_cellShown[k] = TRL_CELL_UNSET;
      if(shown != TRL_CELL_UNSET)
         TRL_SetCell(k, shown);
     }
   g_layoutDirty = true;
   TRL_PanelFlush();
  }

//--- once a second, off the drawing path: the one synchronous read this
//--- indicator makes (MQLPASS 11.7 keeps reads out of the tick path)
void TRL_PanelWatch()
  {
   if(g_panelBuilt && !g_dragging && ObjectFind(0, g_panel + "PLATE") < 0)
      TRL_PanelRebuild();
  }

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
   if(!g_styled)
     {
      ApplyPlotStyles();
      g_styled = true;
     }
   int prev = prev_calculated;
   //--- where the core will start: the same rule TRL_Calculate applies
   int start = (prev > 0 && prev <= rates_total) ? prev - 1 : 0;
   if(start > 0 && g_carryIdx != start - 1)
      start = 0;
   int done = TRL_Calculate(rates_total, prev, high, low, close, g_p, g_carry, g_carryIdx,
                            B_Line, B_Color, B_ALong, B_AShort, A_BScrL, A_BScrS,
                            B_Regime, B_Side, B_SigA, B_SigB, B_WadMom,
                            B_Wpr, B_Uo, B_Wad, A_Bp, A_Tr, A_Inc,
                            A_SbF, A_StF, A_SbM, A_StM, A_SbS, A_StS, A_SInc, A_Hh, A_Ll);
   if(done <= 0)
      return done;
//--- the chart layers, from the core's first recomputed bar: a bar's cloud
//--- reads its own regime and bar j-1's, both final, and writes a seam's
//--- first point on bar j-1
   int paint = (InpView == TRL_VIEW_PAINT) ? 1 : 0;
   for(int j = start; j < rates_total; j++)
     {
      if(paint == 0)
         TRL_Cloud(j, g_begin, B_Regime, A_Hh, A_Ll, F_Bull1, F_Bull2, F_Bear1, F_Bear2,
                   F_Neu1, F_Neu2, S_0, S_0Clr, S_1, S_1Clr, S_2, S_2Clr, E_High, E_HighClr,
                   E_Low, E_LowClr);
      else
        {
         F_Bull1[j] = EMPTY_VALUE; F_Bull2[j] = EMPTY_VALUE;
         F_Bear1[j] = EMPTY_VALUE; F_Bear2[j] = EMPTY_VALUE;
         F_Neu1[j]  = EMPTY_VALUE; F_Neu2[j]  = EMPTY_VALUE;
         S_0[j] = EMPTY_VALUE; S_1[j] = EMPTY_VALUE; S_2[j] = EMPTY_VALUE;
         S_0Clr[j] = 0.0; S_1Clr[j] = 0.0; S_2Clr[j] = 0.0;
         E_High[j]  = EMPTY_VALUE; E_Low[j]   = EMPTY_VALUE;
         E_HighClr[j] = 2.0; E_LowClr[j] = 2.0;
        }
      TRL_Candles(j, paint, open, high, low, close, B_Regime, K_AO, K_AH, K_AL, K_AC,
                  K_BO, K_BH, K_BL, K_BC, K_CO, K_CH, K_CL, K_CC);
     }
//--- alerts only for bars that close while the indicator is attached, and for
//--- EVERY such bar - but in ONE message per call: after a reconnect several
//--- bars close at once, and MT5 drops pushes beyond two a second and ten a
//--- minute. A full recalculation re-arms without firing on history.
   if(rates_total >= 3)
     {
      int last = rates_total - 2;
      if(prev <= 0 || g_alertBar == 0)
         g_alertBar = time[last];
      else
         if(time[last] > g_alertBar)
           {
            int first = last;
            while(first > 1 && time[first - 1] > g_alertBar)
               first--;
            int changes = 0, lastChange = -1;
            for(int k = first; k <= last; k++)
               if(B_Regime[k] != B_Regime[k - 1])
                 {
                  changes++;
                  lastChange = k;
                 }
            if(changes > 0 && (InpAlertPopup || InpAlertPush))
              {
               string tf = TRL_TfName((ENUM_TIMEFRAMES)_Period);
               string msg;
               if(changes == 1)
                  msg = StringFormat("Trend Regime Line %s %s: %s (bar %s)", _Symbol, tf, RegimeName(B_Regime[lastChange]),
                                     TimeToString(time[lastChange], TIME_DATE | TIME_MINUTES));
               else
                  msg = StringFormat("Trend Regime Line %s %s: %d changes since %s, last %s at %s", _Symbol, tf, changes,
                                     TimeToString(time[first], TIME_DATE | TIME_MINUTES), RegimeName(B_Regime[lastChange]),
                                     TimeToString(time[lastChange], TIME_DATE | TIME_MINUTES));
               if(InpAlertPopup)
                  Alert(msg);
               if(InpAlertPush)
                 {
                  if(SendNotification(msg))
                     g_pushFailLogged = false;
                  else
                     if(!g_pushFailLogged)
                       {
                        Print("Trend Regime Line: push notification not sent (error ", GetLastError(),
                              ") - check Tools > Options > Notifications");
                        g_pushFailLogged = true;
                       }
                 }
              }
            g_alertBar = time[last];
           }
     }
   if(g_draw && InpView == TRL_VIEW_DASHBOARD)
     {
      if(prev <= 0)
         TRL_MtfRefresh();
      TRL_Panel(rates_total, time);
     }
   return done;
  }

//--- the squares' timeframes close bars between this chart's ticks, and a
//--- history that was still loading arrives here
void OnTimer()
  {
   if(!g_draw || InpView != TRL_VIEW_DASHBOARD || !g_panelBuilt)
      return;
   TRL_PanelWatch();
   if(TRL_MtfRefresh())
     {
      for(int k = 0; k < TRL_MTF_N; k++)
         if(g_mtfTf[k] != (ENUM_TIMEFRAMES)_Period)
            TRL_SetCell(k, g_mtfReg[k]);
      TRL_PanelFlush();
     }
  }

//+------------------------------------------------------------------+
//| The chart's colours can change under the cloud and the candles,   |
//| the chart can be resized under a panel anchored to a far corner,  |
//| and the panel can be dragged (MQLPASS 11.1).                      |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      long bg = g_bg, up = g_cUp, dn = g_cDown, bu = g_cBull, be = g_cBear;
      int ox = g_ox, oy = g_oy, vw = g_valMax;
      TRL_ReadChart();
      bool redraw = false;
      if(bg != g_bg || up != g_cUp || dn != g_cDown || bu != g_cBull || be != g_cBear)
        {
         ApplyPlotStyles();
         redraw = true;
        }
      if(g_panelBuilt)
        {
         TRL_PanelOrigin();
         if(vw != g_valMax)
           {
            //--- the value column changed width: every value is wrapped again
            for(int r = 0; r < TRL_ROWS; r++)
               g_cacheText[r] = "";
            g_panelBar = 0;
            g_layoutDirty = true;
            redraw = true;
           }
         if(g_dragging)
           {
            g_ox = ox;
            g_oy = oy;
           }
         else
            if(ox != g_ox || oy != g_oy)
              {
               TRL_PanelMove();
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
   //--- the button state is a MASK (1 left, 2 right, 4 shift, 8 ctrl, 16 middle)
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
      TRL_PanelMove();
      ChartRedraw();
      return;
     }
   if(g_dragging && !left)
     {
      g_dragging = false;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      //--- MQLPASS 3.13: a global variable reaches the disk when it is flushed
      GlobalVariableSet(g_gvName + "X", g_ox);
      GlobalVariableSet(g_gvName + "Y", g_oy);
      g_gvDirty = true;
      GlobalVariablesFlush();
      g_gvDirty = false;
     }
  }
//+------------------------------------------------------------------+
