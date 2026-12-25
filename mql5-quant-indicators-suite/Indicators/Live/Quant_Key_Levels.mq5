//+------------------------------------------------------------------+
//|                                             Quant Key Levels.mq5 |
//|                                       Copyright 2026, algoteknik |
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   "1.0"
#property description "Eleven families of reference level on one chart, each fixed once its period closed:"
#property description "Camarilla pivots matching the terminal's own indicator, the central pivot range, fair"
#property description "value gaps, the true New York midnight open, high and low of today, yesterday, last"
#property description "week and last month, Tokyo London and New York sessions at published exchange hours,"
#property description "an ARC trend pair, Murrey 4/8, a session VWAP. Alerts on any of them, a multi symbol"
#property description "readout of what sits nearest a level, and a running read of where price stands."
#property indicator_chart_window
#property indicator_buffers 50
#property indicator_plots   40

//--- Product object prefix. Standard block 2: bare prefix, never ChartID() derived.
#define QKL_PREFIX      "QKL_"
#define QKL_VERSION     "1.0"
#define QKL_REFRESH_SEC 3          // light refresh once per N seconds, not on every tick

//--- Camarilla label prefix. FIX 1: FIXED, not derived from GetTickCount64().
#define QKL_CAM_PREFIX         "QKL_CAM_"
#define QKL_CAM_HIST_BARS      512 // bulk request size that triggers a daily history download
#define QKL_CAM_HIST_MAX_TRIES 12  // retry ceiling: with the 1s timer and a
                                   // backoff capping at 60s this is about six
                                   // minutes of asking, which is a download
                                   // that is genuinely not coming rather than
                                   // one that is merely slow. Five attempts on
                                   // a doubling backoff gave up after thirty
                                   // seconds.

//--- Right edge label column. Every family hands its label to one shared queue
//--- and a single pass resolves the overlaps, so the column is laid out once
//--- with full knowledge of what is in it. Priority decides who keeps its true
//--- position when two labels want the same pixels: the lower number wins and
//--- never moves.
#define QKL_MAX_LABELS 48
#define QKL_P_CAM      0           // Camarilla H3 H4 L3 L4, the spine
#define QKL_P_NYMID    1           // true New York midnight open
#define QKL_P_ARC      2           // ARC Tenkensen and Kijunsen
#define QKL_P_MM       3           // Murrey Math 4/8 pivot
#define QKL_P_CAMEXT   4           // Camarilla H1 H2 H5 L1 L2 L5
#define QKL_P_DAY      5           // today and yesterday high/low
#define QKL_P_LONG     6           // last week and last month high/low
#define QKL_P_SESSION  7           // session open and close
#define QKL_P_VWAP     2           // session VWAP, same rank as the ARC pair

//+------------------------------------------------------------------+
//| Enums and types                                                  |
//+------------------------------------------------------------------+
enum ENUM_QKL_CORNER
  {
   QKL_CORNER_TL,   // Top left
   QKL_CORNER_TR,   // Top right
   QKL_CORNER_BL,   // Bottom left
   QKL_CORNER_BR    // Bottom right
  };

enum ENUM_KL_VWAP_ANCHOR
  {
   QKL_VWAP_BROKER_DAY = 0, // Broker daily bar - matches the D1 bars on your chart
   QKL_VWAP_NY_MIDNIGHT = 1 // True 00:00 New York - the real start of the FX day
  };

enum ENUM_KL_OFFSET_MODE
  {
   QKL_OFF_AUTO   = 0, // Auto - derive from reference market weekly open
   QKL_OFF_MANUAL = 1  // Manual - use the winter/summer offsets below
  };

//--- one complete Camarilla set for one day
struct KLCamSet
  {
   double h5,h4,h3,h2,h1,l1,l2,l3,l4,l5;
   bool   h5ok;                  // FIX 4: was the (High/Low) division safe
  };

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
input group "=== GENERAL ==="
input bool   InpShowLabels     = true;              // Show price labels next to levels (ON)
input int    InpLabelFontSize  = 8;                 // Label font size
input int    InpRightPadBars   = 6;                 // Right edge padding, in bars
input bool   InpLabelDeclutter = true;              // Keep right edge labels from overlapping (ON)
input int    InpLabelMinGapPx  = 0;                 // Minimum gap between labels in pixels, 0 = auto from font
input int    InpLabelRowMax    = 6;                 // Max labels written side by side on one row

//--- The broker UTC offset, on the chart.
//---
//--- It is the single most fragile number in this product. Three
//--- families are built directly on it - the true New York midnight
//--- open, the six session open and close levels, and both daylight
//--- saving calendars - and when it is wrong the levels sit on wrong
//--- prices while the chart looks entirely reasonable. Silent
//--- wrongness, which is the one failure this product is supposed not
//--- to have: an ATR estimated R is labelled an estimate, a position
//--- with no stop prints a dash instead of a number, and the H5/L5
//--- convention is written on the level's own tooltip. The number that
//--- decides whether three families are right was in the Experts log.
//---
//--- OFF by default. When the clock HAS been measured the tag is a line
//--- of text confirming that nothing is wrong, which is the state that
//--- is true almost always and asks nothing of anybody - on a chart it
//--- reads as clutter, and it was reported as exactly that.
//---
//--- This switch controls the CONFIRMATION only. It does not control
//--- the warning: an offset that could NOT be measured stays on the
//--- chart whatever this says, because that is the case where three
//--- families sit on prices derived from a guess while the chart looks
//--- entirely reasonable. Same reason a position with no stop is always
//--- named rather than averaged into a percentage.
//--- RENAMED, and the rename is the fix.
//---
//--- The default was flipped to false and the tag stayed on the chart,
//--- because MetaTrader restores inputs by NAME: a chart that already
//--- had the indicator on it kept its stored true and never saw the new
//--- default. Measured, not guessed - chart01.chr carries the line
//--- InpOffsetTagShow=true.
//---
//--- Renaming the input makes the stored name unable to bind, so the
//--- new default applies everywhere with nobody resetting anything.
//--- Same remedy this product already used on the Camarilla colours and
//--- the session hours, and it is safe here because the old name shipped
//--- to nobody: it was born and retired in the same day's work.
input bool   InpOffsetTagShow  = false;             // Show the broker UTC offset on the chart (OFF)
input ENUM_QKL_CORNER InpOffsetCorner = QKL_CORNER_TL; // Which corner the offset tag sits in (right ones sit on labels)
input color  InpColOffsetWarn  = C'232,168,72';     // The offset tag when it could NOT be measured

input group "=== FAMILY 1: CAMARILLA PIVOTS (centerpiece) ==="
input bool   InpShowCamarilla  = true;              // Camarilla pivots from the previous daily bar (ON)
input bool   InpCamShowLabel   = true;              // Show a right edge price label per Camarilla level (ON)

//--- Which of the five pairs are drawn.
//---
//--- The ladder used to be all or nothing, on the reasoning that the
//--- Camarilla channel is the whole ladder or it is not the Camarilla
//--- channel. That is true of the CALCULATION and it is still true -
//--- every level is computed on every bar and the values still match
//--- the terminal's own indicator exactly. It is not true of the
//--- DRAWING: ten lines is a wall, and the two that a trader actually
//--- works from are H3 and L3.
//---
//--- So the mean reversion pair ships on and the rest ship off, one
//--- switch per pair because a level and its mirror are read together.
//--- Turn them all on to compare the channel line for line against the
//--- stock indicator; the numbers will not have moved.
//---
//--- Hidden means EMPTY_VALUE in the buffer, never PLOT_DRAW_TYPE.
//--- Binding the draw type to an input collapses the plot onto one
//--- buffer and slides every plot after it - that fault made the ARC
//--- lines invisible in this very product once already.
input bool   InpCamPairMid     = true;              // H3 and L3, the mean reversion pair (ON)
input bool   InpCamPairBreak   = false;             // H4 and L4, the volatility breakout pair (OFF)
input bool   InpCamPairInner   = false;             // H1 H2 L1 L2, the inner ladder (OFF)
input bool   InpCamPairExt     = false;             // H5 and L5, the extension pair (OFF)
//--- Not the stock green and red any more.
//---
//--- Those were inherited from the MetaTrader indicator this family is
//--- built on, back when matching its PICTURE was part of the promise.
//--- It is not: the values match bar for bar and that is the half a
//--- buyer can check. Wearing the terminal's own colours only made the
//--- family look like something that shipped free with the platform.
//---
//--- Muted rose above the close, muted teal below it - resistance and
//--- support, the same pair the ARC family already speaks in.
//---
//--- Measured, not picked by eye. Contrast against black, white and the
//--- onyx template: rose 5.9 / 3.6 / 5.4, teal 5.9 / 3.5 / 5.4, against
//--- the 3.0 a line of this weight needs. The two sit 156 apart in RGB
//--- so the pair itself cannot be confused, and the nearest other LINE
//--- in the product - today's steel blue - is 91 away.
//---
//--- The first teal tried was lighter and measured 46 from that steel
//--- blue, which is inside the range where two lines start reading as
//--- one. The bullish gap fill sits closer still, at 47, and that one
//--- does not matter: a filled box and a line are never confused
//--- whatever their hue, and measuring one against the other was
//--- comparing the wrong two things.
input color  InpColCamHigh     = C'198,110,120';     // H1 H2 H3 H4 H5, every level above the close
input color  InpColCamLow      = C'48,152,130';      // L1 L2 L3 L4 L5, every level below the close

input group "=== FAMILY 1b: CAMARILLA TOUCH ALERTS (every alert OFF by default) ==="
input bool   InpAlertH4        = false;             // Alert when a bar closes above H4 (OFF)
input bool   InpAlertH3        = false;             // Alert when a bar closes above H3 (OFF)
input bool   InpAlertL3        = false;             // Alert when a bar closes below L3 (OFF)
input bool   InpAlertL4        = false;             // Alert when a bar closes below L4 (OFF)
input bool   InpAlertPopup     = true;              // Deliver fired alerts as a terminal popup (ON)
input bool   InpAlertPush      = false;             // Deliver fired alerts as a push notification (OFF)
input bool   InpAlertEmail     = false;             // Deliver fired alerts by email (OFF, needs terminal mail setup)

input group "=== FAMILY 1c: LEVEL ALERTS ON THE OTHER FAMILIES (every alert OFF by default) ==="

//--- Eight families are drawn and only one of them could ever raise an
//--- alert. For a product that measures everything else, watching one
//--- family and ignoring seven is the wrong shape.
//---
//--- These carry the SAME discipline as the Camarilla alerts and it is
//--- not negotiable: the last CLOSED bar is judged and never the
//--- forming one, nothing fires for history that was already on the
//--- chart when the indicator loaded, each bar is judged once, and each
//--- level fires at most once per day.
//---
//--- Direction is per family, because the event is not the same thing
//--- in each. A previous high is broken UPWARD and a previous low
//--- DOWNWARD; a midnight open or a session open has no side to break,
//--- so those fire on a CROSS in either direction, which needs two
//--- closed bars rather than one.
input bool   InpAlertPeriodHL  = false;             // Alert on the previous day, week and month high/low (OFF)
input bool   InpAlertNyMid     = false;             // Alert on a cross of the true New York midnight open (OFF)
input bool   InpAlertSessions  = false;             // Alert on a cross of a session open or close (OFF)

input group "=== FAMILY 2: FAIR VALUE GAPS ==="
input bool   InpShowFvg        = false;             // Fair value gaps, 3 candle imbalance (OFF)
input int    InpFvgLookback    = 300;               // Bars scanned for fair value gaps
input int    InpFvgMaxObjects  = 20;                // Max gaps on chart, unfilled ones take the slots first
input bool   InpFvgKeepFilled  = false;             // Keep filled gaps on the chart, dimmed (OFF)
input color  InpColFvgBull     = C'70,110,130';     // Bullish gap fill, muted blue-teal
input color  InpColFvgBear     = C'150,120,70';     // Bearish gap fill, muted amber-brown
input color  InpColFvgBullDim  = C'28,44,52';       // Bullish gap once filled, about 40 percent
input color  InpColFvgBearDim  = C'60,48,28';       // Bearish gap once filled, about 40 percent

input group "=== FAMILY 3: TRUE NEW YORK MIDNIGHT OPEN ==="
input bool   InpShowNyMid      = true;              // True 00:00 New York open, DST aware (ON)
input int    InpNyMidDays      = 3;                 // How many past midnight opens to draw
input color  InpColNyMid       = C'170,140,60';     // New York midnight open, muted gold

input group "=== FAMILY 4: MULTI PERIOD HIGH / LOW ==="
//--- OFF by default, and it is the only family that is.
//---
//--- Every other level here is fixed once the period that defines it
//--- has closed. This one moves all day, which is correct and is what
//--- a running high and low ARE - but a trader meeting the product for
//--- the first time sees a line that moved and has no reason yet to
//--- trust that nothing else does. One "it repaints" review in the
//--- first week costs more than this level earns out of the box. The
//--- tilde on the label is still there for anyone who turns it on.
input bool   InpShowToday      = false;             // Today high/low, running (OFF)
input bool   InpShowPD         = true;              // Yesterday high/low, PDH-PDL (ON)
input bool   InpShowPW         = true;              // Last week high/low, PWH-PWL (ON)
input bool   InpShowPM         = true;              // Last month high/low, PMH-PML (ON)
input color  InpColToday       = C'130,150,170';    // Today, brightest steel blue-gray
input color  InpColPD          = C'110,130,150';    // Yesterday
input color  InpColPW          = C'90,110,130';     // Last week
input color  InpColPM          = C'75,90,110';      // Last month, most muted

input group "=== FAMILY 5: SESSION OPEN / CLOSE ==="
input bool   InpShowSessions   = true;              // Session open and close price levels (ON)
input bool   InpSessAsia       = true;              // Tokyo open and close (ON)
input bool   InpSessLondon     = true;              // London open and close (ON)
input bool   InpSessNY         = true;              // New York open and close (ON)
input int    InpSessionDays    = 1;                 // Days of session levels, 1 = current day only
//--- Every time below is the EXCHANGE'S OWN LOCAL TIME, exactly as that
//--- exchange publishes it. The conversion to UTC, and the summer time shift
//--- that goes with it, is done in the code. You never enter a UTC number and
//--- you never enter a summer or winter variant.
input int    InpTseOpenH       = 9;                 // Tokyo TSE open hour, exchange local time JST
input int    InpTseOpenM       = 0;                 // Tokyo TSE open minute
input int    InpTseCloseH      = 15;                // Tokyo TSE close hour, exchange local time JST
input int    InpTseCloseM      = 30;                // Tokyo TSE close minute, closing auction 15:25 to 15:30
input int    InpLseOpenH       = 8;                 // London LSE open hour, exchange local time GMT or BST
input int    InpLseOpenM       = 0;                 // London LSE open minute, opening auction ends 08:00
input int    InpLseCloseH      = 16;                // London LSE close hour, exchange local time GMT or BST
input int    InpLseCloseM      = 30;                // London LSE close minute, closing auction 16:30 to 16:35
input int    InpNyseOpenH      = 9;                 // New York NYSE open hour, exchange local time EST or EDT
input int    InpNyseOpenM      = 30;                // New York NYSE open minute, core open auction 09:30
input int    InpNyseCloseH     = 16;                // New York NYSE close hour, exchange local time EST or EDT
input int    InpNyseCloseM     = 0;                 // New York NYSE close minute, closing auction 16:00
input color  InpColSessAsia    = C'105,90,115';     // Tokyo, dimmest violet
input color  InpColSessLondon  = C'140,120,150';    // London, mid violet
input color  InpColSessNY      = C'170,150,185';    // New York, brightest violet

input group "=== FAMILY 6: ARC TREND PAIR (Tenkensen / Kijunsen) ==="
input bool   InpShowArc        = true;              // ARC trend lines, Tenkensen and Kijunsen (ON)
input bool   InpArcTen         = false;             // Tenkensen, the fast ARC line (OFF)
input int    InpArcTenPeriod   = 9;                 // Tenkensen ATR period
input double InpArcTenFactor   = 1.0;               // Tenkensen ATR factor
input bool   InpArcKij         = true;              // Kijunsen, the slow ARC line (ON)
input int    InpArcKijPeriod   = 26;                // Kijunsen ATR period
input double InpArcKijFactor   = 2.9;               // Kijunsen ATR factor
input color  InpColArcTenUp    = clrWhite;          // Tenkensen while support is below price
input color  InpColArcTenDn    = clrWhite;          // Tenkensen while resistance is above price
input color  InpColArcKijUp    = clrAqua;           // Kijunsen while support is below price
input color  InpColArcKijDn    = clrAqua;           // Kijunsen while resistance is above price

input group "=== FAMILY 7: MURREY MATH 4/8 OCTAVE ==="
input bool   InpShowMM48       = true;              // Murrey Math 4/8 pivot (ON)
input int    InpMMPeriod       = 64;                // Octave period, bars looked back
input color  InpColMM48        = clrOrange;         // Murrey Math 4/8 pivot colour

input group "=== FAMILY 8: SESSION VWAP ==="
input bool   InpShowVwap       = false;             // Session anchored VWAP (OFF)
input ENUM_KL_VWAP_ANCHOR InpVwapAnchor = QKL_VWAP_BROKER_DAY; // Where the VWAP day starts
input bool   InpVwapBand1      = false;             // Deviation band 1 (OFF)
input double InpVwapMult1      = 1.0;               // Band 1 multiplier
input bool   InpVwapBand2      = false;             // Deviation band 2 (OFF)
input double InpVwapMult2      = 2.0;               // Band 2 multiplier
input bool   InpVwapBand3      = false;             // Deviation band 3 (OFF)
input double InpVwapMult3      = 3.0;               // Band 3 multiplier
input color  InpColVwap        = C'235,120,200';    // VWAP line
input color  InpColVwapBand    = C'150,80,130';     // Deviation bands, dimmer than the line

input group "=== FAMILY 9: CENTRAL PIVOT RANGE ==="

//--- CPR is the floor pivot with the two lines that make it a RANGE
//--- rather than a point, and the range is the whole idea: its WIDTH
//--- is the reading. A narrow central range says yesterday closed near
//--- the middle of its own day and the market has not decided, which
//--- is the setup a breakout trader waits for; a wide one says the
//--- close was far from the midpoint and the day trended.
//---
//--- It shares its input - the previous daily bar - with the Camarilla
//--- family, so it costs nothing to compute and nothing new can go
//--- wrong with the data behind it.
input bool   InpShowCpr        = true;              // Central Pivot Range from the previous day (ON)
input bool   InpCprShowSR      = false;             // Also draw the classic R1 S1 R2 S2 pivots (OFF)
input color  InpColCprPivot    = C'200,170,90';     // The pivot itself
input color  InpColCprEdge     = C'150,130,80';     // The top and bottom central lines
input color  InpColCprSR       = C'110,100,70';     // R1 S1 R2 S2, dimmer than the range

input group "=== FAMILY 10: MULTI SYMBOL PROXIMITY ==="

//--- The one thing this product could not answer until now: not "where
//--- are the levels on THIS chart", but "which of the things I trade is
//--- sitting on one RIGHT NOW".
//---
//--- The unit is the whole idea. Points are not comparable across
//--- symbols - forty points is nothing on gold and a day on EURUSD - and
//--- percent ignores how much a symbol actually moves. So distance is
//--- measured in DAILY ATR: 0.05 ATR means price is on the level, 1.0
//--- means a full average day away from it. That makes a row about gold
//--- and a row about EURUSD readable against each other, which is the
//--- only thing that makes the list worth having.
//---
//--- ON by default, and this reverses an earlier decision on purpose.
//--- It shipped off because it reads other symbols' history and puts a
//--- block on the chart. Both are true, and both are bounded: at most
//--- sixteen symbols, once every fifteen seconds, on a plate that can be
//--- dragged or switched off. Against that, most buyers never open the
//--- properties dialog, and a feature nobody finds is a feature nobody
//--- bought - it is the one thing in this category no competitor has.
input bool   InpShowScan       = true;              // Multi symbol proximity readout (ON)
input string InpScanSymbols    = "";                // Symbols, comma separated. Empty = Market Watch
input int    InpScanMax        = 16;                // How many symbols to scan at most
input int    InpScanRows       = 8;                 // How many rows to show
input int    InpScanSecs       = 15;                // Rescan every N seconds
input ENUM_QKL_CORNER InpScanCorner = QKL_CORNER_BL; // Which corner the readout sits in (right ones sit on labels)
input bool   InpScanDrag       = true;              // Let the readout be dragged with the mouse (ON)
input int    InpScanOpacity    = 82;                // Plate opacity, 0 = invisible, 100 = solid
input color  InpColScanPlate   = C'26,30,38';       // Plate, before it is blended into your chart
input color  InpColScanHead    = C'150,150,150';    // Heading
input color  InpColScanNear    = C'232,168,72';     // A symbol within a quarter ATR of a level
input color  InpColScanFar     = C'128,128,128';    // Everything else

input group "=== FAMILY 11: THE READ ==="

//--- A running read of where price is against its own levels, in the
//--- language a desk would use.
//---
//--- WHAT IT IS: a deterministic classifier. It measures the distance
//--- from price to every level on this chart in daily ATR, decides
//--- which situation that is out of a fixed set, and prints the
//--- sentence for that situation with the real numbers in it. Same
//--- inputs, same sentence, every time.
//---
//--- WHAT IT IS NOT, and this matters because the product is sold on
//--- not doing it: there is no model, no forecast and no network. It
//--- never says where price is going. Everything below is a statement
//--- about what HAS happened, which is the only thing a chart can
//--- actually tell you.
input bool   InpShowRead       = true;              // Running read of price against the levels (ON)
input int    InpReadBars       = 30;                // How many closed bars count as "recent"
input color  InpColReadHead    = C'150,150,150';    // Heading
input color  InpColReadText    = C'216,216,216';    // The read itself
input color  InpColReadKey     = C'232,168,72';     // The level being read
//--- OFF by default, and the reasoning is the product's own.
//---
//--- Typing text out character by character is the visual grammar of
//--- something being GENERATED. This product's whole defence is the
//--- opposite: no model, no generation, same inputs and the same
//--- sentence every time. An animation that borrows the look of an LLM
//--- chat undercuts the claim on the page above it, and it would be the
//--- first thing a buyer sees and the thing a product-page recording
//--- would show.
//---
//--- It stays as an input because it is genuinely nice to watch once
//--- the reader knows what they are looking at. It just does not get to
//--- be the first impression.
input bool   InpReadType       = false;             // Type the read out instead of printing it (OFF)
input int    InpReadTypeMs     = 55;                // Milliseconds per typing step
input int    InpReadTypeChars  = 2;                 // Characters revealed per step
input bool   InpReadDrag       = true;              // Let the read panel be dragged (ON)
//--- Top LEFT, not top right.
//---
//--- The right edge of the chart is the level label column - every
//--- family writes its name and price there - so a panel in either
//--- right corner lands on top of the thing it is describing. Bottom
//--- left is the time scale and bottom right is the proximity panel.
//--- Top left, under the terminal\'s own two-line header, is the only
//--- corner this product does not already use.
input ENUM_QKL_CORNER InpReadCorner = QKL_CORNER_TL; // Which corner the read panel starts in (right ones sit on labels)

input group "=== BROKER TIME TO UTC ==="
input ENUM_KL_OFFSET_MODE InpOffsetMode = QKL_OFF_AUTO; // Broker UTC offset source
input string InpRefSymbolCore  = "XAUUSD,GOLD,XAU"; // Reference market name tokens, comma separated, tried in order
input int    InpManualWinterH  = 2;                 // Fallback broker UTC offset, US winter, hours
input int    InpManualSummerH  = 3;                 // Fallback broker UTC offset, US summer, hours

//+------------------------------------------------------------------+
//| Indicator buffers                                                |
//| Camarilla only. Every other family is drawn with chart objects,   |
//| so the buffer/plot budget stays small and readable.               |
//| Four main levels are DRAW_COLOR_LINE: colour 0 = current day,     |
//| colour 1 = faded historical trail. Six extended levels are plain  |
//| DRAW_LINE, dotted, width 1.                                      |
//+------------------------------------------------------------------+
//--- Data Window carriers.
//---
//--- These families are drawn as chart OBJECTS, which is right: they
//--- are rays from the bar that defined them, not a value per bar. But
//--- an object cannot be read in the Data Window, so a trader wanting
//--- the exact number had to read it off a right edge label that
//--- shortens when the column is crowded. In a product called Quant
//--- that is the wrong place to lose a digit.
//---
//--- So each of them also carries a DRAW_NONE data plot: nothing is
//--- drawn twice, the object stays the only thing on the chart, and
//--- the number appears in the Data Window under its own name.
//---
//--- The draw type is DRAW_NONE unconditionally and is never bound to
//--- an input. Binding it collapses the plot onto one buffer and
//--- slides every plot after it - that fault has hit this product
//--- twice, once on the ARC lines and once on the VWAP.
double D_PDH[];
double D_PDL[];
double D_PWH[];
double D_PWL[];
double D_PMH[];
double D_PML[];
double D_TDH[];
double D_TDL[];
double D_NYM[];
double D_CPP[];
double D_CPT[];
double D_CPB[];
double D_SAO[];
double D_SAC[];
double D_SLO[];
double D_SLC[];
double D_SNO[];
double D_SNC[];

double B_CAM_H5[], B_CAM_H4[], B_CAM_H3[], B_CAM_H2[], B_CAM_H1[];
double B_CAM_L1[], B_CAM_L2[], B_CAM_L3[], B_CAM_L4[], B_CAM_L5[];

//--- ARC trend pair. Each line is TWO separate plots, one holding the level
//--- only while it is support and one only while it is resistance, the other
//--- being EMPTY_VALUE. That is what keeps the line BROKEN at a flip. Drawing
//--- one line in two colours instead looks correct until the trend turns, and
//--- then the terminal joins the last support to the first resistance with a
//--- near vertical segment - two full band widths tall on the Kijunsen, which
//--- is roughly 70 points on gold. Those spikes are not levels and there is no
//--- way to suppress them inside a single buffer.
//---
//--- Everything the recursion needs is kept in CALCULATION buffers, never in a
//--- global, so a partial recalculation reads committed values from bar i-1 and
//--- reprocessing the forming bar can never change a settled bar (block 10).
double B_TEN_UP[], B_TEN_DN[];
double B_KIJ_UP[], B_KIJ_DN[];
double A_TEN_ATR[], A_TEN_LVL[], A_TEN_DIR[];
double A_KIJ_ATR[], A_KIJ_LVL[], A_KIJ_DIR[];

//--- Murrey Math 4/8. The raw value lives in a calculation buffer and the plot
//--- buffer is derived from it, because the plot deliberately BREAKS wherever
//--- the level steps: a Murrey level is a flat shelf, and joining two shelves
//--- with a diagonal would draw a price that was never a level.
double B_MM48[], A_MM48[];
int      g_vw_cleared    = -1;
bool     g_vw_ok         = false;
bool     g_vw_force_full = true;
double   g_vw_val        = 0.0;
double   g_vw_sd         = 0.0;
datetime g_vw_from       = 0;

//--- FAMILY 8: VWAP. One plot for the line, six for the three band pairs.
//--- The three cumulative sums are calculation buffers so a partial
//--- recalculation can resume from the previous bar instead of re-walking
//--- the whole session.
double B_VWAP[];
double B_VWU1[], B_VWD1[], B_VWU2[], B_VWD2[], B_VWU3[], B_VWD3[];
double A_VW_W[], A_VW_WP[], A_VW_WP2[];

//+------------------------------------------------------------------+
//| Globals                                                          |
//+------------------------------------------------------------------+
datetime g_last_bar     = 0;
datetime g_last_refresh = 0;

//--- broker clock to UTC
int      g_off_sec      = 0;      // broker_time = utc + g_off_sec
bool     g_off_auto_ok  = false;
datetime g_off_stamp    = 0;
datetime g_off_try      = 0;
string   g_off_source   = "";
string   g_ref_symbol   = "";
int      g_ref_agree    = 0;
int      g_off_reported = 999999;

//--- per family object counters, the object budget is enforced through these
int      g_n_fvg   = 0;
int      g_n_nymid = 0;
int      g_n_sess  = 0;

//--- right edge label queue, filled during a refresh and laid out by FlushLabels
string   g_lb_name [QKL_MAX_LABELS];
string   g_lb_tag  [QKL_MAX_LABELS];
string   g_lb_tip  [QKL_MAX_LABELS];
double   g_lb_price[QKL_MAX_LABELS];
color    g_lb_clr  [QKL_MAX_LABELS];
datetime g_lb_time [QKL_MAX_LABELS];
int      g_lb_prio [QKL_MAX_LABELS];
int      g_lb_n = 0;

//--- Camarilla state
KLCamSet g_cam_now;
datetime g_cam_cur_day    = 0;
bool     g_cam_force_full = true;
bool     g_plots_applied  = false;   // see ApplyPlotStyles
int      g_cam_cleared    = -1;
int      g_cam_hist_tries = 0;
ulong    g_cam_hist_last  = 0;     // GetTickCount64, NOT TimeCurrent
int      g_cam_hist_wait  = 2;     // seconds
bool     g_cam_hist_timer = false; // the retry timer is running
bool     g_cam_hist_kick  = false; // one forced recalculation is owed
bool     g_cam_hist_msg   = false;
datetime g_cam_alert_from = 0;

//--- the CPR's current values, kept for the Data Window plots
int    g_rt = 0;                       // rates_total, for the Data Window fill
double g_cpr_p = 0.0, g_cpr_tc = 0.0, g_cpr_bc = 0.0;
bool   g_cpr_ok = false;

//--- EVERY LEVEL CURRENTLY ON THIS CHART.
//---
//--- The alert registry only holds levels whose alert is switched on,
//--- so it cannot answer "what is price sitting on". This one holds
//--- them all, filled by the same two drawing funnels for the same
//--- reason: a family cannot draw a level and be invisible to the read.
//---
//--- Family weight is not decoration. When two levels are the same
//--- distance away the read has to name one, and naming the one a desk
//--- would actually be watching is the difference between a sentence
//--- that sounds right and one that is right.
#define QKL_MAX_LVL 40
#define QKL_W_CAM   5
#define QKL_W_PD    5
#define QKL_W_CPR   4
#define QKL_W_LONG  3
#define QKL_W_SESS  2
#define QKL_W_OTHER 1

string g_lv_name [QKL_MAX_LVL];
double g_lv_price[QKL_MAX_LVL];
int    g_lv_w    [QKL_MAX_LVL];
int    g_lv_n = 0;

int LvlWeight(const string label)
  {
   if(label=="H3" || label=="L3" || label=="H4" || label=="L4") return(QKL_W_CAM);
   if(label=="PDH" || label=="PDL")                             return(QKL_W_PD);
   if(label=="P" || label=="TC" || label=="BC")                 return(QKL_W_CPR);
   if(label=="PWH" || label=="PWL" || label=="PMH" || label=="PML") return(QKL_W_LONG);
   if(label=="KIJUN")                                           return(QKL_W_LONG);
   if(label=="TENKAN" || label=="MM 4/8" || label=="VWAP")      return(QKL_W_SESS);
   if(StringFind(label," OPEN")>0 || StringFind(label," CLOSE")>0)  return(QKL_W_SESS);
   if(label=="NY MIDNIGHT")                                     return(QKL_W_SESS);
   return(QKL_W_OTHER);
  }

//+------------------------------------------------------------------+
//| WHAT EACH LEVEL IS                                                |
//|                                                                   |
//| The read used to name a level and stop: "Pinned to TC 4463.86".   |
//| A trader who knows what TC is did not need the sentence, and one  |
//| who does not was told nothing. So every level carries a clause    |
//| saying what it is, and the read says the name AND the thing.      |
//|                                                                   |
//| Short on purpose. This is a line on a chart, not a textbook, and  |
//| it has to fit beside a price without pushing the panel wider than |
//| the thing it is describing.                                       |
//+------------------------------------------------------------------+
string LvlMeaning(const string label)
  {
   if(label=="H3" || label=="L3")   return("the Camarilla mean reversion level");
   if(label=="H4" || label=="L4")   return("the Camarilla breakout level");
   if(label=="H1" || label=="H2" || label=="L1" || label=="L2")
                                    return("an inner Camarilla step");
   if(label=="H5" || label=="L5")   return("the Camarilla extension");

   if(label=="PDH")                 return("yesterday\'s high");
   if(label=="PDL")                 return("yesterday\'s low");
   if(label=="PWH")                 return("last week\'s high");
   if(label=="PWL")                 return("last week\'s low");
   if(label=="PMH")                 return("last month\'s high");
   if(label=="PML")                 return("last month\'s low");

   if(label=="P")                   return("yesterday\'s floor pivot");
   if(label=="TC")                  return("the top of yesterday\'s central range");
   if(label=="BC")                  return("the bottom of yesterday\'s central range");
   if(label=="R1" || label=="R2")   return("a classic resistance pivot");
   if(label=="S1" || label=="S2")   return("a classic support pivot");

   if(label=="NY MIDNIGHT")         return("where the institutional day started");
   if(label=="TOKYO OPEN")          return("where Tokyo opened");
   if(label=="TOKYO CLOSE")         return("where Tokyo closed");
   if(label=="LONDON OPEN")         return("where London opened");
   if(label=="LONDON CLOSE")        return("where London closed");
   if(label=="NEW YORK OPEN")       return("where New York opened");
   if(label=="NEW YORK CLOSE")      return("where New York closed");

   if(label=="KIJUN")               return("the slow ARC trailing stop");
   if(label=="TENKAN")              return("the fast ARC trailing stop");
   if(label=="MM 4/8")              return("the middle of the Murrey octave");
   if(label=="VWAP")                return("the session volume weighted average");

   return("");
  }

//--- What being AT this particular level tends to mean. One clause,
//--- and only where the family actually changes the reading.
string LvlNote(const string label)
  {
   if(label=="H3" || label=="L3")
      return("This is the level the Camarilla set is built to fade.");
   if(label=="H4" || label=="L4")
      return("This is the level the Camarilla set is built to break.");
   if(label=="PDH" || label=="PDL")
      return("Yesterday\'s extreme is where yesterday\'s losers are.");
   if(label=="TC" || label=="BC")
      return("The central range is the band the market last agreed on.");
   if(label=="P")
      return("The floor pivot is the day\'s reference, not a signal.");
   if(label=="KIJUN" || label=="TENKAN")
      return("An ARC line does not move until price leaves its range.");
   if(label=="MM 4/8")
      return("The 4/8 is the octave midpoint - the range\'s own middle.");
   if(label=="VWAP")
      return("The average paid today, not a level anyone defended.");
   if(label=="NY MIDNIGHT")
      return("The reference the desks opened their books against.");
   if(StringFind(label," OPEN")>0 || StringFind(label," CLOSE")>0)
      return("A session boundary, and only that: nobody defended it.");
   return("");
  }

void LvlReset() { g_lv_n = 0; }

void LvlAdd(const string label,const double price)
  {
   if(g_lv_n>=QKL_MAX_LVL || price<=0.0 || price==EMPTY_VALUE) return;
   if(StringLen(label)==0) return;
   //--- the running high and low move all day; a read built on them
   //--- would change its mind every tick and say nothing
   if(label=="TDH~" || label=="TDL~") return;
   g_lv_name [g_lv_n] = label;
   g_lv_price[g_lv_n] = price;
   g_lv_w    [g_lv_n] = LvlWeight(label);
   g_lv_n++;
  }

//--- The level alert registry.
//---
//--- Filled by the families as they draw, judged once per closed bar.
//--- It holds the level's NAME rather than an index, because the set
//--- changes with which families are on and an index would silently
//--- point at a different level the moment one was switched off.
#define QKL_MAX_ALERTS 32
string   g_al_name [QKL_MAX_ALERTS];
double   g_al_price[QKL_MAX_ALERTS];
int      g_al_dir  [QKL_MAX_ALERTS];   // +1 above, -1 below, 2 cross either way
int      g_al_n = 0;

string   g_al_fired[QKL_MAX_ALERTS];   // already fired TODAY, by name
int      g_al_firedN = 0;
datetime g_al_day = 0;
datetime g_al_bar = 0;
datetime g_cam_alert_bar  = 0;
datetime g_cam_alert_day  = 0;
bool     g_cam_fired[4];

//--- ARC state. Only the LAST values are cached, for the right edge label; the
//--- recursion itself lives entirely in the calculation buffers.
int      g_arc_ten_cleared = -1;
int      g_arc_kij_cleared = -1;
int      g_mm_cleared      = -1;
bool     g_mm_ok           = false;
double   g_mm_val          = 0.0;
bool     g_arc_ten_ok      = false;
bool     g_arc_kij_ok      = false;
double   g_arc_ten_val     = 0.0;
double   g_arc_kij_val     = 0.0;
int      g_arc_ten_dir     = 0;
int      g_arc_kij_dir     = 0;

bool     g_cam_now_ok     = false;
datetime g_cam_now_time   = 0;
datetime g_cam_now_src    = 0;
double   g_cam_now_h      = 0.0;
double   g_cam_now_l      = 0.0;
double   g_cam_now_c      = 0.0;

//+------------------------------------------------------------------+
//| Calendar helpers                                                 |
//+------------------------------------------------------------------+
datetime MakeT(const int y,const int mo,const int d,const int h,const int mi)
  {
   MqlDateTime s;
   ZeroMemory(s);
   s.year=y; s.mon=mo; s.day=d; s.hour=h; s.min=mi; s.sec=0;
   return(StructToTime(s));
  }

datetime DayStart(const datetime t)
  {
   return((datetime)((((long)t)/86400)*86400));
  }

int DaysInMonth(const int y,const int m)
  {
   int d[12]={31,28,31,30,31,30,31,31,30,31,30,31};
   if(m==2 && ((y%4==0 && y%100!=0) || y%400==0))
      return(29);
   if(m<1 || m>12)
      return(30);
   return(d[m-1]);
  }

//--- day of month of the nth <dow> in that month (dow: Sunday = 0)
int NthDowOfMonth(const int year,const int mon,const int dow,const int nth)
  {
   datetime first = MakeT(year,mon,1,0,0);
   MqlDateTime g;
   TimeToStruct(first,g);
   int firstDow = 1 + ((dow - g.day_of_week) + 7) % 7;
   return(firstDow + 7*(nth-1));
  }

//--- day of month of the LAST <dow> in that month (dow: Sunday = 0)
int LastDowOfMonth(const int year,const int mon,const int dow)
  {
   int dim = DaysInMonth(year,mon);
   datetime last = MakeT(year,mon,dim,0,0);
   MqlDateTime g;
   TimeToStruct(last,g);
   int back = ((g.day_of_week - dow) + 7) % 7;
   return(dim - back);
  }

//+------------------------------------------------------------------+
//| United States daylight saving time, rule in force since 2007.    |
//| Starts: 2nd Sunday of March    02:00 EST = 07:00 UTC             |
//| Ends  : 1st Sunday of November 02:00 EDT = 06:00 UTC             |
//| The argument is UTC, never broker time.                          |
//+------------------------------------------------------------------+
bool IsUSDST(const datetime utc)
  {
   MqlDateTime d;
   TimeToStruct(utc,d);
   int y = d.year;
   datetime dstStart = MakeT(y, 3, NthDowOfMonth(y, 3,0,2), 7,0);
   datetime dstEnd   = MakeT(y,11, NthDowOfMonth(y,11,0,1), 6,0);
   return(utc>=dstStart && utc<dstEnd);
  }

//+------------------------------------------------------------------+
//| United Kingdom / European summer time, rule in force since 1996. |
//| Starts: last Sunday of March   01:00 UTC                         |
//| Ends  : last Sunday of October 01:00 UTC                         |
//| Both boundaries are defined directly in UTC, so unlike the US    |
//| rule there is no local-time conversion to get wrong.             |
//+------------------------------------------------------------------+
bool IsUKDST(const datetime utc)
  {
   MqlDateTime d;
   TimeToStruct(utc,d);
   int y = d.year;
   datetime dstStart = MakeT(y, 3,LastDowOfMonth(y, 3,0),1,0);
   datetime dstEnd   = MakeT(y,10,LastDowOfMonth(y,10,0),1,0);
   return(utc>=dstStart && utc<dstEnd);
  }

datetime BrokerToUtc(const datetime bt) { return((datetime)(((long)bt)-g_off_sec)); }
datetime UtcToBroker(const datetime ut) { return((datetime)(((long)ut)+g_off_sec)); }

//+------------------------------------------------------------------+
//| Find the reference symbol. The symbol list is NOT hardcoded: the  |
//| name tokens to look for are a user input (comma separated) and    |
//| they are searched inside the broker own symbol tree. An exact     |
//| match always wins, otherwise the SHORTEST name containing the     |
//| token is taken, so the token "GOLD" lands on spot gold and not on |
//| an equity such as "BarrickGold" or "GoldmanSachs".                |
//+------------------------------------------------------------------+
string FindSymbolByToken(const string token)
  {
   string tk = token;
   StringTrimLeft(tk);
   StringTrimRight(tk);
   StringToUpper(tk);
   if(StringLen(tk)<3)
      return("");

   string best = "";
   int total = SymbolsTotal(false);
   for(int i=0;i<total;i++)
     {
      string nm = SymbolName(i,false);
      string up = nm;
      StringToUpper(up);
      if(up==tk)
         return(nm);                       // exact match always wins
      if(StringFind(up,tk)<0)
         continue;
      if(best=="" || StringLen(nm)<StringLen(best))
         best = nm;
     }
   return(best);
  }

//--- Find the single whole-hour offset that makes the given broker stamp fall
//--- on "Sunday in UTC at the expected hour". The candidate is unique: 22:00
//--- (DST) and 23:00 (no DST) cannot both hold on the same calendar day.
bool SolveOffsetHours(const datetime brokerOpen,int &offHours)
  {
   for(int off=-12;off<=14;off++)
     {
      datetime utc = (datetime)(((long)brokerOpen) - off*3600);
      MqlDateTime d;
      TimeToStruct(utc,d);
      if(d.day_of_week!=0)                 // must be Sunday in UTC
         continue;
      if(d.hour != (IsUSDST(utc) ? 22 : 23))
         continue;
      offHours = off;
      return(true);
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| Derive the broker UTC offset from the weekly open of a reference  |
//| market. No WebRequest, no external URL, and the local PC clock is |
//| not trusted either. Globex cleared instruments (gold, indices)    |
//| start the week at 18:00 New York, which is 22:00 UTC during US    |
//| summer time and 23:00 UTC during US winter time.                  |
//|                                                                   |
//| !! THE CHART OWN SYMBOL CANNOT BE USED AS THE ANCHOR. Measured    |
//| on a live feed: on the same broker the gold and index weekly open |
//| lands on Sun 22:00 UTC (correct, UTC+3) while EURUSD opens at     |
//| broker Monday 00:00 and the same test silently produces UTC+2.    |
//| FX is trimmed to broker midnight at many brokers, so the anchor   |
//| must always be a Globex cleared reference.                        |
//+------------------------------------------------------------------+
bool TryDeriveWith(const string sym,int &out_sec,int &agree)
  {
   MqlRates r[];
   ArraySetAsSeries(r,false);
   int n = CopyRates(sym,PERIOD_M15,0,3000,r);
   if(n<700)
      return(false);

   int  firstOff = 0;
   bool got      = false;
   int  solved   = 0;
   int  gaps     = 0;
   agree = 0;

   //--- newest first: the last few weekend gaps (a holiday gap can come first)
   for(int i=n-2;i>=1 && solved<3 && gaps<10;i--)
     {
      if(r[i+1].time - r[i].time < 24*3600)
         continue;
      gaps++;

      int off;
      if(!SolveOffsetHours(r[i+1].time,off))
         continue;
      solved++;

      if(!got)
        {
         firstOff = off;
         got      = true;
         agree    = 1;
        }
      else if(off==firstOff)
         agree++;
     }

   if(!got)
      return(false);

   //--- THE MOST RECENT weekend is binding: when the broker itself changes DST
   //--- the older weekends still show the old offset, so a majority vote is wrong.
   out_sec = firstOff*3600;
   return(true);
  }

bool DeriveOffsetFromRef(int &out_sec)
  {
   //--- if a reference was already resolved, try that one first
   if(g_ref_symbol!="")
     {
      int agree=0;
      if(TryDeriveWith(g_ref_symbol,out_sec,agree))
        {
         g_ref_agree = agree;
         return(true);
        }
      g_ref_symbol = "";
     }

   string toks[];
   int k = StringSplit(InpRefSymbolCore,(ushort)',',toks);
   if(k<=0)
      return(false);

   for(int t=0;t<k;t++)
     {
      string sym = FindSymbolByToken(toks[t]);
      if(sym=="")
         continue;
      if(!SymbolSelect(sym,true))
         continue;

      int agree=0;
      if(TryDeriveWith(sym,out_sec,agree))
        {
         g_ref_symbol = sym;
         g_ref_agree  = agree;
         return(true);
        }
     }
   return(false);
  }

void ApplyManualOffset()
  {
   //--- rough UTC estimate to pick winter or summer: convert with the winter
   //--- offset first, then correct according to the DST state that implies
   datetime approx = (datetime)(((long)TimeCurrent()) - InpManualWinterH*3600);
   g_off_sec = (IsUSDST(approx) ? InpManualSummerH : InpManualWinterH)*3600;
  }

void EnsureOffset()
  {
   if(InpOffsetMode==QKL_OFF_MANUAL)
     {
      ApplyManualOffset();
      g_off_source = "manual input";
     }
   else
     {
      bool needTry = (!g_off_auto_ok) || (TimeCurrent()-g_off_stamp >= 6*3600);
      if(needTry && (TimeCurrent()-g_off_try >= 60))
        {
         g_off_try = TimeCurrent();
         int sec = 0;
         if(DeriveOffsetFromRef(sec))
           {
            g_off_sec     = sec;
            g_off_auto_ok = true;
            g_off_stamp   = TimeCurrent();
            g_off_source  = "auto from " + g_ref_symbol + " weekly open (" +
                            IntegerToString(g_ref_agree) + " of the last weekends agree)";
           }
         else
           {
            ApplyManualOffset();
            g_off_auto_ok = false;
            g_off_source  = "fallback manual input (reference market unavailable)";
           }
        }
     }

   //--- Reported when it CHANGES, and the anchor survives a re-init so
   //--- a chart reload does not reprint the same number. The kick can
   //--- re-run OnInit several times a minute and the log filled with
   //--- one identical offset line per pass.
   const string offGV = QKL_PREFIX+"off_"+_Symbol;
   //--- 999999 is the "not yet" value set at init; this compared it with
   //--- zero, so the anchor was never read and every re-init reprinted
   //--- the same line the anchor exists to suppress
   if(g_off_reported==999999 && GlobalVariableCheck(offGV))
      g_off_reported = (int)GlobalVariableGet(offGV);

   if(g_off_sec!=g_off_reported)
     {
      g_off_reported = g_off_sec;
      GlobalVariableSet(offGV,g_off_sec);
      PrintFormat("Quant Key Levels %s: broker UTC offset = %+d h, source: %s",
                  QKL_VERSION,g_off_sec/3600,g_off_source);
     }
  }

//+------------------------------------------------------------------+
//| THE OFFSET TAG                                                    |
//|                                                                   |
//| Pixel anchored in the bottom left, which is the one corner this    |
//| product does not use: the level labels are a right edge column and |
//| the terminal writes its own text top left.                        |
//|                                                                   |
//| Bottom left is the POSITION, not the anchor. Standard 11 requires  |
//| one coordinate system - every pixel object gets CORNER_LEFT_UPPER  |
//| - because XDISTANCE and YDISTANCE are measured INWARD from         |
//| whichever corner is named, so an object given CORNER_LEFT_LOWER    |
//| grows upward and mirrors against everything else the moment a      |
//| second object exists. The corner choice belongs in the ORIGIN:     |
//| the Y is computed from CHART_HEIGHT_IN_PIXELS on every draw, and   |
//| a chart resize recomputes it through OnChartEvent.                 |
//|                                                                   |
//| Three states, and they do not read the same on purpose:           |
//|                                                                   |
//|   measured   dim grey, one line, a fact                           |
//|   manual     dim grey, and it says manual, because the trader      |
//|              chose that and it is not a fault                     |
//|   fallback   the warn colour, and it says what is at risk, because |
//|              this is the case where the chart looks right and is   |
//|              not                                                  |
//|                                                                   |
//| The tester gets its own sentence. The Market demo of any product   |
//| runs ONLY in the Strategy Tester, the tester runs a single symbol, |
//| and the reference symbol this offset is measured from is often not |
//| there - so the one environment where a buyer evaluates before      |
//| paying is also the one where the fallback is most likely, and it   |
//| used to say nothing at all.                                       |
//+------------------------------------------------------------------+
void OffsetTagDraw()
  {
   const string nm = QKL_PREFIX+"OFFTAG";

   const bool manual   = (InpOffsetMode==QKL_OFF_MANUAL);
   const bool measured = (!manual && g_off_auto_ok);
   const bool fallback = (!manual && !g_off_auto_ok);

   //--- the confirmation is optional, the warning is not
   if(!fallback && !InpOffsetTagShow)
     {
      ObjectDelete(0,nm);
      return;
     }

   const int  hh = g_off_sec/3600;
   const int  mm = (int)MathAbs((g_off_sec%3600)/60);
   string     off = StringFormat("UTC%+d",hh);
   if(mm!=0)
      off = StringFormat("UTC%+d:%02d",hh,mm);

   string txt, tip;
   color  clr;

   if(measured)
     {
      clr = C'128,128,128';
      //--- "UTC+3 measured from GOLD" is true and reads as a stray
      //--- string, because it names the answer and not the question.
      //--- The number only matters through the lines it positions, so
      //--- it says which ones.
      txt = "clock: "+off+" measured from "+g_ref_symbol;
      tip = "Broker server time is "+off+", measured from the weekly opening of "+
            g_ref_symbol+" rather than assumed. The true New York midnight open, the "
            "six session levels and both daylight saving calendars are all built on "
            "this number, so it is shown rather than hidden in the log. "
            "To read that market the symbol has to be selected, so "+g_ref_symbol+
            " is added to Market Watch once. It is the only symbol this product ever "
            "adds, and the proximity readout adds none at all.";
     }
   else if(manual)
     {
      clr = C'128,128,128';
      txt = "clock: "+off+" manual, not measured";
      tip = "Broker server time is "+off+", taken from the two manual inputs because "
            "the offset mode is set to manual. Nothing is being measured. If the "
            "session levels or the New York midnight open look shifted, this is the "
            "number to check first - or switch the offset mode back to automatic.";
     }
   else
     {
      clr = InpColOffsetWarn;
      //--- g_ref_symbol is EMPTY when nothing was ever resolved, which
      //--- is exactly the case this line describes - it printed
      //--- "NOT MEASURED,  unavailable" with a hole where the name
      //--- should be. It names what it LOOKED for instead.
      const string want = (StringLen(g_ref_symbol)>0) ? g_ref_symbol : InpRefSymbolCore;
      txt = "clock: "+off+" NOT MEASURED - "+want+" unavailable";
      tip = "The broker UTC offset could NOT be measured: the reference symbol "+
            g_ref_symbol+" is not available in this terminal, so the manual winter and "
            "summer inputs are being used instead. The New York midnight open, the six "
            "session levels and the daylight saving switches are all built on this "
            "number. If it is wrong they will sit on the wrong prices and the chart "
            "will still look perfectly reasonable. Add the reference symbol to Market "
            "Watch, or set the manual offset to match your broker.";

      if(MQLInfoInteger(MQL_TESTER))
        {
         txt += "  (tester)";
         tip += "\n\nIn the Strategy Tester only the tested symbol is loaded, so the "
                "reference symbol is usually missing and this fallback is expected. "
                "It is not a fault of the tester run, but the session and midnight "
                "levels in it are only as right as the manual offset above.";
        }
     }

   if(ObjectFind(0,nm)<0)
      ObjectCreate(0,nm,OBJ_LABEL,0,0,0);

   //--- The bottom left of a MetaTrader chart is the TIME SCALE. The
   //--- tag was sitting on top of the date labels, which is why a true
   //--- statement read as a stray string wedged into the axis. The
   //--- default is the top left now, below the terminal's own two-line
   //--- header, and the corner is an input for anyone whose template
   //--- puts something else there.
   //---
   //--- Standard 11 still holds: every object anchors CORNER_LEFT_UPPER
   //--- and the corner choice only decides the ORIGIN, computed from
   //--- the chart size.
   const int fs = (int)MathMax(7,InpLabelFontSize-1);
   const int cw = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   const int ch = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   const int tw = (int)(StringLen(txt)*(fs*0.62))+12;
   const int hdr = fs*2+26;                    // clear of the symbol and OHLC line
   const int axis = BottomGap(fs)+fs+8;        // the tag's own line, then the shared gap

   int ox = 8, oy = hdr;
   if(InpOffsetCorner==QKL_CORNER_TR) { ox = cw-tw-8; oy = hdr; }
   if(InpOffsetCorner==QKL_CORNER_BL) { ox = 8;       oy = ch-axis; }
   if(InpOffsetCorner==QKL_CORNER_BR) { ox = cw-tw-8; oy = ch-axis; }
   if(ox<0) ox = 0;
   if(oy<0) oy = 0;

   ObjectSetInteger(0,nm,OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE, ox);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE, oy);
   string tail = "";
   ObjectSetString (0,nm,OBJPROP_TEXT,      TextHead(txt,tail));
   ObjectSetString (0,nm,OBJPROP_FONT,      "Tahoma");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,  fs);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,     clr);
   ObjectSetInteger(0,nm,OBJPROP_BACK,      false);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,    true);
   ObjectSetString (0,nm,OBJPROP_TOOLTIP,   tip);

   //--- whatever did not fit goes on a second line rather than nowhere
   const string nm2 = nm+"2";
   if(StringLen(tail)==0)
     {
      ObjectDelete(0,nm2);
     }
   else
     {
      if(ObjectFind(0,nm2)<0) ObjectCreate(0,nm2,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,nm2,OBJPROP_CORNER,    CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm2,OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0,nm2,OBJPROP_XDISTANCE, ox);
      ObjectSetInteger(0,nm2,OBJPROP_YDISTANCE, oy+fs+6);
      ObjectSetString (0,nm2,OBJPROP_TEXT,      tail);
      ObjectSetString (0,nm2,OBJPROP_FONT,      "Tahoma");
      ObjectSetInteger(0,nm2,OBJPROP_FONTSIZE,  fs);
      ObjectSetInteger(0,nm2,OBJPROP_COLOR,     clr);
      ObjectSetInteger(0,nm2,OBJPROP_BACK,      false);
      ObjectSetInteger(0,nm2,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm2,OBJPROP_HIDDEN,    true);
      ObjectSetString (0,nm2,OBJPROP_TOOLTIP,   tip);
     }
  }

//+------------------------------------------------------------------+
//| SESSION BOUNDARIES - THE REAL EXCHANGE HOURS, TO THE MINUTE       |
//|                                                                   |
//| These are not the retail "08:00 to 17:00 local" session blocks.   |
//| They are the published trading hours of the three exchanges that  |
//| actually set the tone of each session, and they are entered as    |
//| that exchange's OWN LOCAL TIME. The code converts to UTC and      |
//| applies the right summer time rule, so nothing has to be re-typed |
//| twice a year and there is no UTC arithmetic to get wrong.         |
//|                                                                   |
//|   Tokyo, TSE      09:00 - 15:30 JST                               |
//|        Morning 09:00-11:30, lunch, afternoon 12:30-15:30, with a  |
//|        closing auction 15:25-15:30 that sets the official close.  |
//|        The 15:30 close has been in force since November 2024.     |
//|        JAPAN HAS NO DAYLIGHT SAVING: JST is UTC+9 all year, so    |
//|        Tokyo is 00:00-06:30 UTC every single day of the year.     |
//|                                                                   |
//|   London, LSE     08:00 - 16:30 London                            |
//|        Opening auction 07:50-08:00, continuous trading to 16:30,  |
//|        closing auction 16:30-16:35.                               |
//|        BST (UTC+1) -> 07:00-15:30 UTC                             |
//|        GMT (UTC+0) -> 08:00-16:30 UTC                             |
//|                                                                   |
//|   New York, NYSE  09:30 - 16:00 ET                                |
//|        Core open auction 09:30, closing auction 16:00. The core   |
//|        session is 09:30, NOT 09:00 - that half hour is the whole  |
//|        reason this module was rewritten.                          |
//|        EDT (UTC-4) -> 13:30-20:00 UTC                             |
//|        EST (UTC-5) -> 14:30-21:00 UTC                             |
//|                                                                   |
//| London and New York do not change over on the same weekend. In    |
//| late October the UK has already gone back while the US has not,   |
//| and for that week the two shift on different days. Each centre is |
//| resolved against its OWN calendar here, so that week is right     |
//| rather than smoothed over with one shared offset.                 |
//|                                                                   |
//| The summer time state is read at midday UTC of the day in         |
//| question. Both changeovers happen in the early hours UTC - 01:00  |
//| for the UK, 06:00 or 07:00 for the US - so midday is safely on    |
//| the far side of either, and every session boundary here falls     |
//| after it too.                                                     |
//+------------------------------------------------------------------+
void SessionTimesUtc(const int type,const datetime utcDay,datetime &openT,datetime &closeT)
  {
   int oMin=0, cMin=0;
   if(type==0)      { oMin=InpTseOpenH *60+InpTseOpenM ; cMin=InpTseCloseH *60+InpTseCloseM ; }
   else if(type==1) { oMin=InpLseOpenH *60+InpLseOpenM ; cMin=InpLseCloseH *60+InpLseCloseM ; }
   else             { oMin=InpNyseOpenH*60+InpNyseOpenM; cMin=InpNyseCloseH*60+InpNyseCloseM; }

   //--- local = UTC + offset. Read the summer time state at midday UTC.
   datetime ref = (datetime)(((long)utcDay) + 12*3600);
   int offMin;
   if(type==0)      offMin =  9*60;                            // JST, no DST, ever
   else if(type==1) offMin =  (IsUKDST(ref) ?  60 :     0);    // BST : GMT
   else             offMin =  (IsUSDST(ref) ? -4*60 : -5*60);  // EDT : EST

   openT  = (datetime)(((long)utcDay) + (long)(oMin-offMin)*60);
   closeT = (datetime)(((long)utcDay) + (long)(cMin-offMin)*60);
   if(closeT<=openT)
      closeT = (datetime)(((long)closeT) + 86400);
  }

//--- the exchange's own clock label, for the tooltip
string SessionZone(const int type,const datetime utcDay)
  {
   datetime ref = (datetime)(((long)utcDay) + 12*3600);
   if(type==0) return("JST");
   if(type==1) return(IsUKDST(ref) ? "BST" : "GMT");
   return(IsUSDST(ref) ? "EDT" : "EST");
  }

//--- "09:30 EDT at the exchange", for the tooltip
string SessionLocalStr(const int type,const datetime utcDay,const bool isOpen)
  {
   int h=0,m=0;
   if(type==0)      { h=(isOpen?InpTseOpenH :InpTseCloseH ); m=(isOpen?InpTseOpenM :InpTseCloseM ); }
   else if(type==1) { h=(isOpen?InpLseOpenH :InpLseCloseH ); m=(isOpen?InpLseOpenM :InpLseCloseM ); }
   else             { h=(isOpen?InpNyseOpenH:InpNyseCloseH); m=(isOpen?InpNyseOpenM:InpNyseCloseM); }
   return(StringFormat("%02d:%02d %s at the exchange",h,m,SessionZone(type,utcDay)));
  }

string SessionName(const int type)
  {
   //--- Tokyo, not Asia. The hours in the inputs are the TSE\'s, the
   //--- level is the TSE\'s open, and the manual documented it as Tokyo
   //--- while the switch said Asia - somebody searching the properties
   //--- dialog for "Tokyo" found the hours and not the switch.
   if(type==0) return("TOKYO");
   if(type==1) return("LONDON");
   return("NEW YORK");
  }

color SessionColour(const int type)
  {
   if(type==0) return(InpColSessAsia);
   if(type==1) return(InpColSessLondon);
   return(InpColSessNY);
  }

bool SessionEnabled(const int type)
  {
   if(type==0) return(InpSessAsia);
   if(type==1) return(InpSessLondon);
   return(InpSessNY);
  }

//+------------------------------------------------------------------+
//| Object helpers                                                   |
//+------------------------------------------------------------------+
datetime RightEdge()
  {
   datetime t0 = iTime(_Symbol,_Period,0);
   if(t0<=0)
      t0 = TimeCurrent();
   return((datetime)(((long)t0) + (long)InpRightPadBars*PeriodSeconds(_Period)));
  }

void ObjLine(const string name,const datetime t1,const double p1,const datetime t2,const double p2,
             const color c,const int style,const int width,const string tip)
  {
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_TREND,0,t1,p1,t2,p2);
   else
     {
      ObjectMove(0,name,0,t1,p1);
      ObjectMove(0,name,1,t2,p2);
     }
   ObjectSetInteger(0,name,OBJPROP_COLOR,c);
   ObjectSetInteger(0,name,OBJPROP_STYLE,style);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,width);
   ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,name,OBJPROP_RAY_LEFT,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTED,false);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
   ObjectSetString(0,name,OBJPROP_TOOLTIP,tip);
  }

//--- Filled background block. MQL5 has no alpha channel for chart objects, so
//--- "semi transparent" is achieved the way every terminal does it: a muted
//--- fill drawn BEHIND the candles (OBJPROP_BACK true) with a thin dotted
//--- border in the same hue.
void ObjRect(const string name,const datetime t1,const double p1,const datetime t2,const double p2,
             const color c,const string tip)
  {
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_RECTANGLE,0,t1,p1,t2,p2);
   else
     {
      ObjectMove(0,name,0,t1,p1);
      ObjectMove(0,name,1,t2,p2);
     }
   ObjectSetInteger(0,name,OBJPROP_COLOR,c);
   ObjectSetInteger(0,name,OBJPROP_STYLE,STYLE_DOT);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,name,OBJPROP_FILL,true);
   ObjectSetInteger(0,name,OBJPROP_BACK,true);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTED,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
   ObjectSetString(0,name,OBJPROP_TOOLTIP,tip);
  }

void ObjText(const string name,const datetime t,const double p,const string txt,
             const color c,const string tip,const int fontSize)
  {
   //--- type guard: an object of this name may survive from an older build as a
   //--- different type, and ObjectMove on the wrong type silently does nothing
   if(ObjectFind(0,name)>=0 && ObjectGetInteger(0,name,OBJPROP_TYPE)!=OBJ_TEXT)
      ObjectDelete(0,name);
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_TEXT,0,t,p);
   else
      ObjectMove(0,name,0,t,p);
   ObjectSetString(0,name,OBJPROP_TEXT,txt);
   ObjectSetString(0,name,OBJPROP_TOOLTIP,tip);
   ObjectSetString(0,name,OBJPROP_FONT,"Consolas");
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
   ObjectSetInteger(0,name,OBJPROP_COLOR,c);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTED,false);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
  }

//+------------------------------------------------------------------+
//| RIGHT EDGE LABEL COLUMN                                           |
//|                                                                   |
//| EVERY line drawn on the chart carries a label at its right end,   |
//| and the label is written in the LINE'S OWN COLOUR. That is the    |
//| whole contract: if you can see a line, you can read what it is    |
//| and the colour tells you which line you are reading.              |
//|                                                                   |
//| Levels do not respect that contract on their own - several of     |
//| them land on the same few pixels and their labels would print on  |
//| top of each other. So the labels are not drawn where they are     |
//| produced. Each family QUEUES its label and one FlushLabels()      |
//| pass lays out the whole column at the end of the refresh:         |
//|                                                                   |
//|   1. MEASURE IN PIXELS. Crowding is a pixel problem, not a price  |
//|      problem: two levels two points apart collide zoomed out and  |
//|      do not zoomed in. Prices are converted to screen Y, so the   |
//|      layout is recomputed whenever the chart is zoomed or scaled. |
//|                                                                   |
//|   2. GROUP BY ROW. Labels that land within one text height of     |
//|      each other belong to one row. Grouping runs in priority      |
//|      order, so a new row can only start from a label that was     |
//|      NOT close to any earlier one - which means rows come out at  |
//|      least one text height apart on their own, with nothing       |
//|      nudged and nothing dropped.                                  |
//|                                                                   |
//|   3. WRITE A SHARED ROW SIDE BY SIDE. Two levels on the same row  |
//|      are NOT merged into one label. Each keeps its own text and   |
//|      its own colour, and they are laid out left to right along    |
//|      the row, measured with the real font metrics rather than a   |
//|      character count. A shared row is set 25 percent smaller than |
//|      a label that has its row to itself, which is what buys the   |
//|      horizontal space back.                                       |
//|                                                                   |
//| A row is capped at InpLabelRowMax labels. Past that the last one  |
//| written carries a "+N" so the count is still honest rather than   |
//| the overflow disappearing silently.                               |
//+------------------------------------------------------------------+
#define QKL_LABEL_PAD_PX 6         // gap between two labels sharing a row

//--- pixel width of a string at a given point size, measured with the real
//--- font metrics; falls back to a character estimate if the terminal will
//--- not measure it
int LabelWidthPx(const string txt,const int fontSize)
  {
   TextSetFont("Consolas",-fontSize*10,0,0);
   uint w=0,h=0;
   if(TextGetSize(txt,w,h) && w>0)
      return((int)w);
   return((int)(StringLen(txt)*fontSize*0.62)+4);
  }

//--- how many pixels one bar occupies right now, used only as a fallback when
//--- the terminal will not convert a pixel back into a time
double BarWidthPx()
  {
   datetime t0 = iTime(_Symbol,_Period,0);
   datetime t1 = iTime(_Symbol,_Period,1);
   if(t0<=0 || t1<=0)
      return(0.0);
   int x0=0,y0=0,x1=0,y1=0;
   if(!ChartTimePriceToXY(0,0,t0,0.0,x0,y0))
      return(0.0);
   if(!ChartTimePriceToXY(0,0,t1,0.0,x1,y1))
      return(0.0);
   double d = (double)(x0-x1);
   return(d>0.5 ? d : 0.0);
  }

//--- the time that sits `px` pixels to the right of `baseTime`
datetime TimeAtOffsetPx(const datetime baseTime,const int baseX,const int y,const int px)
  {
   if(px<=0)
      return(baseTime);
   int      sw = 0;
   datetime t  = 0;
   double   p  = 0.0;
   if(ChartXYToTimePrice(0,baseX+px,y,sw,t,p) && t>0)
      return(t);
   double bw = BarWidthPx();
   if(bw<=0.0)
      return(baseTime);
   return((datetime)(((long)baseTime) + (long)((px/bw)*PeriodSeconds(_Period))));
  }

void ResetLabels()
  {
   g_lb_n = 0;
  }

void QueueLabel(const string objName,const datetime t,const double price,
                const string tag,const color c,const string tip,const int prio)
  {
   if(!InpShowLabels || tag=="")
     {
      ObjectDelete(0,objName);
      return;
     }
   //--- Only the shared right edge column is laid out. A label anchored
   //--- anywhere else sits on its own x position and cannot collide with it,
   //--- so it is drawn straight away, still in its own line's colour.
   if(t!=RightEdge() || !InpLabelDeclutter || g_lb_n>=QKL_MAX_LABELS)
     {
      ObjText(objName,t,price," "+tag+" "+DoubleToString(price,_Digits),c,tip,
              InpLabelFontSize);
      return;
     }
   g_lb_name [g_lb_n]=objName;
   g_lb_tag  [g_lb_n]=tag;
   g_lb_tip  [g_lb_n]=tip;
   g_lb_price[g_lb_n]=price;
   g_lb_clr  [g_lb_n]=c;
   g_lb_time [g_lb_n]=t;
   g_lb_prio [g_lb_n]=prio;
   g_lb_n++;
  }

void FlushLabels()
  {
   int n = g_lb_n;
   if(n<=0)
      return;

   //--- 1. screen Y for every queued label
   int  xx[QKL_MAX_LABELS], yy[QKL_MAX_LABELS];
   bool ok = true;
   for(int k=0;k<n && ok;k++)
     {
      int x=0,y=0;
      if(!ChartTimePriceToXY(0,0,g_lb_time[k],g_lb_price[k],x,y))
         ok = false;
      else
        { xx[k]=x; yy[k]=y; }
     }

   //--- fail open: if the chart cannot be measured, print every label on its
   //--- own price at full size. A crowded column beats a missing one.
   if(!ok)
     {
      for(int k=0;k<n;k++)
         ObjText(g_lb_name[k],g_lb_time[k],g_lb_price[k],
                 " "+g_lb_tag[k]+" "+DoubleToString(g_lb_price[k],_Digits),
                 g_lb_clr[k],g_lb_tip[k],InpLabelFontSize);
      return;
     }

   //--- 2. most important first, then the higher price
   int order[QKL_MAX_LABELS];
   for(int k=0;k<n;k++)
      order[k]=k;
   for(int a=0;a<n-1;a++)
      for(int b=a+1;b<n;b++)
        {
         int ia=order[a], ib=order[b];
         if(g_lb_prio[ib]<g_lb_prio[ia] ||
            (g_lb_prio[ib]==g_lb_prio[ia] && g_lb_price[ib]>g_lb_price[ia]))
           { order[a]=ib; order[b]=ia; }
        }

   //--- a row is one text height tall, which is what side by side buys us:
   //--- labels only share a row when they would truly overlap
   int gap = (InpLabelMinGapPx>0) ? InpLabelMinGapPx : (InpLabelFontSize+3);
   if(gap<4)
      gap = 4;

   int small = (int)MathRound(InpLabelFontSize*0.75);
   if(small<5)
      small = 5;

   bool used[QKL_MAX_LABELS];
   for(int k=0;k<n;k++)
      used[k]=false;

   //--- 3. rows, seeded in priority order
   for(int s=0;s<n;s++)
     {
      int seed = order[s];
      if(used[seed])
         continue;
      used[seed]=true;

      int mem[QKL_MAX_LABELS];
      int mn = 0;
      mem[mn++] = seed;
      for(int t=0;t<n;t++)
        {
         int j = order[t];
         if(used[j])
            continue;
         if(MathAbs(yy[j]-yy[seed])>=gap)
            continue;
         used[j]=true;
         mem[mn++] = j;
        }

      //--- a row to itself: full size, its own colour, nothing else to do
      if(mn==1)
        {
         ObjText(g_lb_name[seed],g_lb_time[seed],g_lb_price[seed],
                 " "+g_lb_tag[seed]+" "+DoubleToString(g_lb_price[seed],_Digits),
                 g_lb_clr[seed],g_lb_tip[seed],InpLabelFontSize);
         continue;
        }

      //--- a shared row: every member keeps its own text and its own colour,
      //--- written left to right, 25 percent smaller
      int cum  = 0;
      int last = -1;
      int cap  = (mn<InpLabelRowMax) ? mn : InpLabelRowMax;

      for(int m=0;m<mn;m++)
        {
         int j = mem[m];
         if(m>=cap)
           {
            //--- no room left on this row. The overflow is not drawn, but the
            //--- count is added to the last label written so nothing vanishes
            //--- without saying so.
            ObjectDelete(0,g_lb_name[j]);
            continue;
           }
         string txt = " "+g_lb_tag[j]+" "+DoubleToString(g_lb_price[j],_Digits);
         datetime at = TimeAtOffsetPx(g_lb_time[seed],xx[seed],yy[seed],cum);
         ObjText(g_lb_name[j],at,g_lb_price[seed],txt,g_lb_clr[j],g_lb_tip[j],small);
         cum += LabelWidthPx(txt,small) + QKL_LABEL_PAD_PX;
         last = j;
        }

      if(mn>cap && last>=0)
        {
         string txt = " "+g_lb_tag[last]+" "+DoubleToString(g_lb_price[last],_Digits)+
                      " +"+IntegerToString(mn-cap);
         ObjectSetString(0,g_lb_name[last],OBJPROP_TEXT,txt);
        }
     }
  }

//--- a horizontal segment from t1 to the right edge, plus its right side label
//--- The label a level WEARS and the name it IS are two things.
//---
//--- The CPR top line wears "TC  0.31 ATR wide", because the width is
//--- the reading and it belongs beside the line. But that whole string
//--- was becoming the level's identity, so the read printed "Pinned to
//--- TC 0.31 ATR wide, the top of yesterday\'s central range, 4463.86,
//--- 0.04 ATR off it" - one sentence, two ATR figures, two meanings -
//--- and it ate seventeen of the thirty-four characters a confluence
//--- list is allowed.
//---
//--- The tell was already in the code: LvlWeight and DwWrite each
//--- special-cased the prefix. Two places knew the label carried a
//--- suffix and worked around it; the sentence did not. So identity is
//--- passed explicitly and the workarounds go.
//--- ONE REGISTRY, ONE RULE. Every drawn level reaches the alert list,
//--- the Data Window and the read through this and nothing else.
//---
//--- It exists because DrawLevel and DrawSeg used to carry the same five
//--- lines each, and twice in two rounds a rule went into one and not the
//--- other: regName arrived in DrawLevel only (so the older New York
//--- midnights registered as "NYM"), then the "-" rule arrived in DrawSeg
//--- only (so a DrawLevel(...,"-") would have registered a level called
//--- "-"). Two copies of five lines are a twin to forget; one copy is not.
//---
//--- regName ""  : register under the on-chart label
//--- regName "x" : register under x, keep the label for the chart
//--- regName "-" : draw it, label it, register it NOWHERE - the rule for
//---               a past day's copy of a level whose current one is
//---               already registered
void LevelRegister(const string regName,const string label,const datetime t1,
                   const double price,const int alertDir)
  {
   if(regName=="-")
      return;
   const string key = (StringLen(regName)>0) ? regName : label;
   AlertAdd(key,price,alertDir);
   DwWrite(key,t1,price);
   LvlAdd(key,price);
  }

void DrawLevel(const string id,const datetime t1,const double price,const color c,
               const int style,const int width,const string label,const string tip,
               const int prio,const int alertDir=0,const string regName="")
  {
   datetime re = RightEdge();
   datetime a  = (t1>0 && t1<re) ? t1 : re;
   ObjLine(QKL_PREFIX+id,a,price,re,price,c,style,width,tip);
   QueueLabel(QKL_PREFIX+id+"_T",re,price,label,c,tip,prio);
   LevelRegister(regName,label,t1,price,alertDir);
  }

//+------------------------------------------------------------------+
//| THE LEVEL ALERT ENGINE                                            |
//|                                                                   |
//| The Camarilla module already had the right discipline; this is the |
//| same discipline made available to every family that draws a level. |
//| Nothing here judges a forming bar, nothing fires for history that  |
//| was on the chart before the indicator loaded, each bar is judged   |
//| once, and each named level fires at most once a day.               |
//|                                                                   |
//| Registration happens inside the two drawing funnels, so a family   |
//| cannot draw a level and forget to register it - and a level that   |
//| is switched off is never drawn, so it can never alert either.      |
//+------------------------------------------------------------------+
void AlertsReset()
  {
   g_al_n = 0;
  }

void AlertAdd(const string name,const double price,const int dir)
  {
   if(dir==0 || g_al_n>=QKL_MAX_ALERTS)
      return;
   if(price<=0.0 || price==EMPTY_VALUE)
      return;
   if(StringLen(name)==0)                      // an unnamed level cannot be reported
      return;
   g_al_name [g_al_n] = name;
   g_al_price[g_al_n] = price;
   g_al_dir  [g_al_n] = dir;
   g_al_n++;
  }

bool AlertFiredToday(const string name)
  {
   for(int i=0;i<g_al_firedN;i++)
      if(g_al_fired[i]==name)
         return(true);
   return(false);
  }

void AlertMarkFired(const string name)
  {
   if(g_al_firedN<QKL_MAX_ALERTS)
      g_al_fired[g_al_firedN++] = name;
  }

void AlertsRun(const int rates_total,const datetime &time[],const double &close[])
  {
   if(g_al_n<=0)
      return;
   if(!InpAlertPopup && !InpAlertPush && !InpAlertEmail)
      return;
   if(rates_total<4)                           // a cross needs two closed bars
      return;

   int ic = rates_total-2;                     // LAST CLOSED bar, never the forming one
   if(time[ic]<=g_cam_alert_from)              // never fire on pre load history
      return;
   if(time[ic]==g_al_bar)                      // judge each bar once
      return;
   g_al_bar = time[ic];

   datetime d = CamDayOpen(time[ic]);
   if(d!=g_al_day)                             // new day, the latches reset
     {
      g_al_day     = d;
      g_al_firedN  = 0;
     }

   const double c = close[ic];
   const double p = close[ic-1];
   const string tf = StringSubstr(EnumToString(_Period),7);

   for(int i=0;i<g_al_n;i++)
     {
      const double lv = g_al_price[i];
      const int    dr = g_al_dir[i];

      bool hit = false;
      string what = "";
      if(dr>0)      { hit = (c>lv); what = "closed above "; }
      else if(dr<0) { hit = (c<lv); what = "closed below "; }
      else          { hit = ((p<lv && c>lv) || (p>lv && c<lv)); what = "crossed "; }

      if(!hit)
         continue;
      if(AlertFiredToday(g_al_name[i]))
         continue;
      AlertMarkFired(g_al_name[i]);

      AlertDeliver("Quant Key Levels "+_Symbol+" "+tf+": bar "+what+
                   g_al_name[i]+" "+DoubleToString(lv,_Digits)+
                   " at "+DoubleToString(c,_Digits));
     }
  }

//--- a horizontal segment between two explicit times, plus its right side label
//--- A segment between two times; otherwise DrawLevel, and it registers
//--- through the same LevelRegister - see the note above it.
void DrawSeg(const string id,const datetime t1,const datetime t2,const double price,const color c,
             const int style,const int width,const string label,const string tip,
             const int prio,const int alertDir=0,const string regName="")
  {
   ObjLine(QKL_PREFIX+id,t1,price,t2,price,c,style,width,tip);
   QueueLabel(QKL_PREFIX+id+"_T",t2,price,label,c,tip,prio);
   LevelRegister(regName,label,t1,price,alertDir);
  }

//--- THE GAP ABOVE THE BOTTOM EDGE, once. CHART_HEIGHT_IN_PIXELS is the
//--- height of the price area of a window; the time scale is drawn under
//--- the LAST window and is inside no window's number, so an object put
//--- at that height minus its own size ends on the last price row, above
//--- the dates. The gap is breathing room then, not a rescue: two text
//--- lines and a little. Three places carried two different numbers for
//--- this one edge (22 for the tag, 14 for the plates) and the manual
//--- promised "above the axis" on the strength of one of them. One
//--- number now; if it is ever wrong, it is wrong in one place.
int BottomGap(const int fs) { return fs*2+14; }

//--- Takes a level and its label off the chart. Its Data Window row is
//--- not touched here: the row clears itself at the end of the refresh
//--- because nobody wrote it (DwEnd).
void DropLevel(const string id)
  {
   ObjectDelete(0,QKL_PREFIX+id);
   ObjectDelete(0,QKL_PREFIX+id+"_T");
  }

//--- delete the surplus objects of one indexed family. The object budget is
//--- enforced here: a family can never grow beyond what it drew this pass.
void TrimIdx(const string base,const int keep,int &last)
  {
   for(int i=keep;i<last;i++)
     {
      ObjectDelete(0,base+IntegerToString(i));
      ObjectDelete(0,base+IntegerToString(i)+"_T");
     }
   last = keep;
  }

void DeleteGroup(const string base,int &last)
  {
   TrimIdx(base,0,last);
  }

//--- open price of the bar that starts exactly at bt (M1 up to H1 ladder)
bool OpenPriceAt(const datetime bt,double &px)
  {
   ENUM_TIMEFRAMES tfs[5];
   tfs[0]=PERIOD_M1; tfs[1]=PERIOD_M5; tfs[2]=PERIOD_M15; tfs[3]=PERIOD_M30; tfs[4]=PERIOD_H1;
   for(int k=0;k<5;k++)
     {
      int sh = iBarShift(_Symbol,tfs[k],bt,true);
      if(sh<0)
         continue;
      double o = iOpen(_Symbol,tfs[k],sh);
      if(o>0.0)
        {
         px = o;
         return(true);
        }
     }
   return(false);
  }

//--- close price of the last bar that ended at or before bt
bool ClosePriceBefore(const datetime bt,double &px)
  {
   ENUM_TIMEFRAMES tfs[5];
   tfs[0]=PERIOD_M1; tfs[1]=PERIOD_M5; tfs[2]=PERIOD_M15; tfs[3]=PERIOD_M30; tfs[4]=PERIOD_H1;
   for(int k=0;k<5;k++)
     {
      datetime probe = (datetime)(((long)bt) - (long)PeriodSeconds(tfs[k]));
      int sh = iBarShift(_Symbol,tfs[k],probe,true);
      if(sh<0)
         continue;
      double c = iClose(_Symbol,tfs[k],sh);
      if(c>0.0)
        {
         px = c;
         return(true);
        }
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| FAMILY 1 - CAMARILLA PIVOTS (the centerpiece)                     |
//|                                                                   |
//| BASELINE: the official "Camarilla Channel.mq5" that ships with    |
//| every MT5 install. THE FORMULA IS DELIBERATELY KEPT IDENTICAL, so |
//| the numbers here cross check bar for bar against the indicator    |
//| the trader already has in the terminal. What is added is not a    |
//| different formula, it is correctness and finish.                  |
//|                                                                   |
//|   R  = prevHigh - prevLow                                         |
//|   H1 = C + R*1.1/12      L1 = C - R*1.1/12                        |
//|   H2 = C + R*1.1/6       L2 = C - R*1.1/6                         |
//|   H3 = C + R*1.1/4       L3 = C - R*1.1/4   <- mean reversion      |
//|   H4 = C + R*1.1/2       L4 = C - R*1.1/2   <- volatility breakout |
//|   H5 = (prevHigh/prevLow)*C, L5 = H5 mirrored around C            |
//|                                                                   |
//| Fixes applied to the baseline, all of them real defects:          |
//|  1. Object prefix was derived from GetTickCount64() and therefore |
//|     changed on every restart, so OnDeinit could never find a      |
//|     previous session leftover label. Fixed prefix QKL_CAM_ plus an |
//|     OnInit sweep.                                                 |
//|  2. Permanent stall: when the previous daily bar could not be     |
//|     fetched the baseline returned prev_calculated and retried the |
//|     same bar forever. Here the loop never returns early, history  |
//|     is actively requested with backoff, and a one time chart      |
//|     comment tells the user what is happening.                     |
//|  3. No #property version.                                         |
//|  4. The (High/Low) division was unguarded.                        |
//|  5. H3/L3 were drawn heavy and H4/L4 thin. They are equally load  |
//|     bearing, so both pairs are width 2.                           |
//|  6. The TERMINAL_VPS label hiding special case is removed.        |
//|  7. Which H5/L5 convention is in use is stated in the tooltip.    |
//+------------------------------------------------------------------+

//--- opening time of the D1 bar the given instant belongs to (broker day)
datetime CamDayOpen(const datetime t)
  {
   return((datetime)(((long)t) - (((long)t) % (long)PeriodSeconds(PERIOD_D1))));
  }

//--- FIX 4: the (High/Low) division cannot be unguarded. Fail closed: if the
//--- value cannot be produced it is not invented, H5/L5 are marked invalid.
void CamCompute(const double H,const double L,const double C,KLCamSet &s)
  {
   double R = H - L;
   s.h4 = C + R*1.1/2.0;
   s.h3 = C + R*1.1/4.0;
   s.h2 = C + R*1.1/6.0;
   s.h1 = C + R*1.1/12.0;
   s.l1 = C - R*1.1/12.0;
   s.l2 = C - R*1.1/6.0;
   s.l3 = C - R*1.1/4.0;
   s.l4 = C - R*1.1/2.0;

   if(L>DBL_EPSILON)
     {
      s.h5   = (H/L)*C;
      s.l5   = C - (s.h5 - C);
      s.h5ok = true;
     }
   else
     {
      s.h5   = 0.0;
      s.l5   = 0.0;
      s.h5ok = false;
     }
  }

void CamClearBar(const int i)
  {
   B_CAM_H5[i]=EMPTY_VALUE; B_CAM_H4[i]=EMPTY_VALUE; B_CAM_H3[i]=EMPTY_VALUE;
   B_CAM_H2[i]=EMPTY_VALUE; B_CAM_H1[i]=EMPTY_VALUE;
   B_CAM_L1[i]=EMPTY_VALUE; B_CAM_L2[i]=EMPTY_VALUE; B_CAM_L3[i]=EMPTY_VALUE;
   B_CAM_L4[i]=EMPTY_VALUE; B_CAM_L5[i]=EMPTY_VALUE;
  }

void CamClearRange(const int from,const int to)
  {
   for(int i=from;i<to;i++)
      CamClearBar(i);
  }

void CamDeleteLabels()
  {
   ObjectsDeleteAll(0,QKL_CAM_PREFIX);
  }

//+------------------------------------------------------------------+
//| FIX 2 - THE PERMANENT STALL                                       |
//| The original returned prev_calculated when the previous daily bar |
//| was missing and then retried the same bar forever: the indicator  |
//| could get permanently stuck, not only for that bar but for the    |
//| whole rest of the chart.                                          |
//| Remedy: (1) never cut the loop short, blank the unresolved bar    |
//| and continue, (2) actively request history (a wide CopyRates      |
//| triggers the download), (3) backoff retry with a try ceiling,     |
//| (4) show the user ONE line of explanation, because seeing nothing |
//| and not knowing why is the worst outcome of all.                  |
//+------------------------------------------------------------------+
void CamRequestHistory(const bool showMsg)
  {
   if(g_cam_hist_tries>=QKL_CAM_HIST_MAX_TRIES)
     {
      //--- gave up. The on screen note MUST come down: a permanent
      //--- "loading..." banner is worse than no banner at all.
      if(g_cam_hist_msg)
        {
         g_cam_hist_msg = false;
         Comment("");
         Print("Quant Key Levels: daily history still incomplete after ",
               QKL_CAM_HIST_MAX_TRIES," attempts, Camarilla left blank on the affected bars.");
        }
      return;
     }
   //--- WALL CLOCK. TimeCurrent() is the time of the last tick, so on a
   //--- quiet symbol it barely advances and the backoff window never
   //--- elapses - the retry that is waiting for a download would sit
   //--- there waiting for the market instead.
   if(GetTickCount64()-g_cam_hist_last < (ulong)g_cam_hist_wait*1000)
      return;

   g_cam_hist_last = GetTickCount64();
   g_cam_hist_wait = (int)MathMin(g_cam_hist_wait*2,60);
   g_cam_hist_tries++;

   //--- bulk request: this is what makes MT5 download the daily history
   MqlRates tmp[];
   ArraySetAsSeries(tmp,false);
   CopyRates(_Symbol,PERIOD_D1,0,QKL_CAM_HIST_BARS,tmp);

   if(showMsg && !g_cam_hist_msg)
     {
      g_cam_hist_msg = true;
      Comment("Quant Key Levels: loading daily history for the Camarilla levels...");
      PrintFormat("Quant Key Levels: daily history incomplete, requesting more (attempt %d/%d)",
                  g_cam_hist_tries,QKL_CAM_HIST_MAX_TRIES);
     }

   g_cam_force_full = true;                    // full recalc once the history lands

   //--- AND A TIMER, which is the actual fix.
   //---
   //--- This function only ever ran from OnCalculate, and OnCalculate
   //--- only runs on a tick. What it is waiting for is a background
   //--- history download, which is not a tick. So on a quiet symbol the
   //--- first attempt fired, the banner went up, and nothing called
   //--- this again: the levels never resolved and the note never came
   //--- down. Changing the timeframe and coming back fixed it, because
   //--- that re-runs OnInit - which is a user doing by hand what the
   //--- indicator should have done for itself.
   if(!g_cam_hist_timer)
     {
      g_cam_hist_timer = true;
      TimerSync();
     }
  }

//+------------------------------------------------------------------+
//| Is the daily history there yet?                                  |
//+------------------------------------------------------------------+
bool CamHistoryReady()
  {
   MqlRates r[];
   ArraySetAsSeries(r,false);
   return(CopyRates(_Symbol,PERIOD_D1,0,3,r)>=2);
  }

//+------------------------------------------------------------------+
//| The retry, off the tick stream.                                  |
//|                                                                  |
//| When the history lands, ONE forced recalculation is needed to put |
//| the levels on the chart, because buffers are only ever filled by  |
//| OnCalculate and no tick is coming to trigger it. Re-applying the  |
//| chart's own symbol and period is exactly the switch the user was  |
//| doing by hand, and it is done once: the flag is cleared before    |
//| the call, and after it the history is present so this path is not |
//| entered again.                                                   |
//+------------------------------------------------------------------+
//--- MQL5 gives a program ONE timer, and two things here want it: the
//--- daily history retry, which needs seconds, and the typewriter,
//--- which needs tens of milliseconds. So there is one millisecond
//--- timer and it is switched on only while somebody needs it - the
//--- retry throttles itself on wall clock, so running it faster costs
//--- nothing and changes nothing.
void TimerSync()
  {
   static bool on = false;
   const bool want = (g_cam_hist_timer || g_rd_typing);
   if(want==on)
      return;
   on = want;
   if(want) EventSetMillisecondTimer((int)MathMax(10,MathMin(400,InpReadTypeMs)));
   else     EventKillTimer();
  }

void OnTimer()
  {
   //--- the typewriter first: it is the one anybody is looking at
   if(g_rd_typing)
     {
      if(ReadTypeStep())
        {
         ReadDraw();
         ChartRedraw(0);
        }
      else
        {
         ReadDraw();
         ChartRedraw(0);
         TimerSync();
        }
     }

   if(!g_cam_hist_timer)
      return;

   if(CamHistoryReady())
     {
      g_cam_hist_timer = false;
      TimerSync();

      if(g_cam_hist_msg)
        {
         g_cam_hist_msg = false;
         Comment("");
         Print("Quant Key Levels: daily history arrived, drawing the Camarilla levels.");
        }

      //--- ONE kick, and the guard has to survive OnInit because the
      //--- kick itself re-runs it and wipes every global. If the
      //--- history reads as present but the RANGE the compute needs
      //--- still is not, the sequence kick -> OnInit -> still short ->
      //--- request -> timer -> ready -> kick would spin forever, which
      //--- is a worse fault than the one being fixed. So the last kick
      //--- is written where a restart cannot forget it, and a second
      //--- one inside half a minute is refused.
      const string kickGV = "QKL_kick_"+_Symbol+"_"+IntegerToString((int)_Period);
      const double lastK  = (GlobalVariableCheck(kickGV) ? GlobalVariableGet(kickGV) : 0.0);
      const double nowK   = (double)TimeLocal();

      if(lastK>0.0 && nowK-lastK < 30.0)
        {
         //--- ONCE. A refusal that reprints every few seconds is not a
         //--- warning any more, it is noise burying the lines that
         //--- matter - and this one was doing it in the log the trader
         //--- sent me to diagnose something else.
         static bool saidShort = false;
         if(!saidShort)
           {
            saidShort = true;
            Print("Quant Key Levels: the daily history reads as present but the range "
                  "the Camarilla needs is still short. Not reloading the chart again - "
                  "change the timeframe once when the history has finished downloading.");
           }
         return;
        }

      GlobalVariableSet(kickGV,nowK);
      GlobalVariablesFlush();
      g_cam_force_full = true;
      ChartSetSymbolPeriod(0,_Symbol,_Period);
      return;
     }

   //--- not there yet: keep asking, on wall clock, until the ceiling.
   CamRequestHistory(true);

   if(g_cam_hist_tries>=QKL_CAM_HIST_MAX_TRIES)
     {
      g_cam_hist_timer = false;
      TimerSync();
     }
  }

void CamHistoryOk()
  {
   if(!g_cam_hist_msg)
      return;
   g_cam_hist_msg   = false;
   g_cam_hist_tries = 0;
   g_cam_hist_wait  = 2;
   Comment("");
   Print("Quant Key Levels: daily history complete, Camarilla levels resolved.");
  }

//--- All ten computed on every bar, exactly as the stock indicator computes
//--- them; which ones are DRAWN is the trader's choice. A pair that is off
//--- gets EMPTY_VALUE, which removes the line, its right edge label and its
//--- touch alert together and in one place - and leaves the plot definition
//--- alone, which is the part that must never be switched.
//--- One buffer's shelf break: blank the bar before a change in value.
void CamBreakOne(double &b[],const int from,const int rates_total)
  {
   for(int i=(from>1 ? from : 1);i<rates_total;i++)
     {
      if(b[i]==EMPTY_VALUE || b[i-1]==EMPTY_VALUE)
         continue;
      if(b[i]!=b[i-1] && i-1>=1 && b[i-2]!=EMPTY_VALUE && b[i-2]==b[i-1])
         b[i-1] = EMPTY_VALUE;
     }
  }

//--- Starts one bar early so a blank written on a previous pass is
//--- rebuilt rather than eating the shelf a bar at a time.
void CamBreakShelves(const int start,const int rates_total)
  {
   const int f = (start>2) ? start-2 : 0;
   CamBreakOne(B_CAM_H5,f,rates_total); CamBreakOne(B_CAM_H4,f,rates_total);
   CamBreakOne(B_CAM_H3,f,rates_total); CamBreakOne(B_CAM_H2,f,rates_total);
   CamBreakOne(B_CAM_H1,f,rates_total); CamBreakOne(B_CAM_L1,f,rates_total);
   CamBreakOne(B_CAM_L2,f,rates_total); CamBreakOne(B_CAM_L3,f,rates_total);
   CamBreakOne(B_CAM_L4,f,rates_total); CamBreakOne(B_CAM_L5,f,rates_total);
  }

void CamWriteBar(const int i,const KLCamSet &s)
  {
   B_CAM_H4[i]=(InpCamPairBreak ? s.h4 : EMPTY_VALUE);
   B_CAM_H3[i]=(InpCamPairMid   ? s.h3 : EMPTY_VALUE);
   B_CAM_H2[i]=(InpCamPairInner ? s.h2 : EMPTY_VALUE);
   B_CAM_H1[i]=(InpCamPairInner ? s.h1 : EMPTY_VALUE);
   B_CAM_L1[i]=(InpCamPairInner ? s.l1 : EMPTY_VALUE);
   B_CAM_L2[i]=(InpCamPairInner ? s.l2 : EMPTY_VALUE);
   B_CAM_L3[i]=(InpCamPairMid   ? s.l3 : EMPTY_VALUE);
   B_CAM_L4[i]=(InpCamPairBreak ? s.l4 : EMPTY_VALUE);

   //--- FIX 4 still applies: H5/L5 are left out rather than invented when the
   //--- prior Low is not usable as a divisor. The stock indicator divides blind.
   B_CAM_H5[i]=((InpCamPairExt && s.h5ok) ? s.h5 : EMPTY_VALUE);
   B_CAM_L5[i]=((InpCamPairExt && s.h5ok) ? s.l5 : EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
//| FAMILY 1b - touch alerts on H3 / H4 / L3 / L4                     |
//| The non repaint rule holds for alerts too: only the LAST CLOSED   |
//| bar is judged, never the forming one, no alert ever fires for the |
//| history that was already on the chart when the indicator loaded,  |
//| and each level fires at most once per day (the latch resets when  |
//| a new day starts, because a new day means a new level set).       |
//+------------------------------------------------------------------+
//--- Every channel in one place. Adding a fourth means touching this
//--- function and nothing else.
void AlertDeliver(const string msg)
  {
   if(InpAlertPopup)
      Alert(msg);
   if(InpAlertPush)
      SendNotification(msg);
   if(InpAlertEmail)
      SendMail("Quant Key Levels "+_Symbol,msg);
  }

bool CamAlertEnabled(const int slot)
  {
   if(slot==0) return(InpAlertH4);
   if(slot==1) return(InpAlertH3);
   if(slot==2) return(InpAlertL3);
   return(InpAlertL4);
  }

void CamAlertOne(const int slot,const string name,const double level,
                 const double c,const bool above)
  {
   if(!CamAlertEnabled(slot))
      return;
   if(g_cam_fired[slot])
      return;
   if(level==EMPTY_VALUE || level<=0.0)
      return;
   if(above ? (c<=level) : (c>=level))
      return;

   g_cam_fired[slot] = true;

   string tf  = StringSubstr(EnumToString(_Period),7);
   string msg = "Quant Key Levels " + _Symbol + " " + tf + ": bar closed at " +
                DoubleToString(c,_Digits) +
                (above ? ", above Camarilla " : ", below Camarilla ") + name + " " +
                DoubleToString(level,_Digits);

   AlertDeliver(msg);
  }

void CamAlerts(const int rates_total,const datetime &time[],const double &close[])
  {
   if(!InpAlertH4 && !InpAlertH3 && !InpAlertL3 && !InpAlertL4)
      return;
   //--- three deliveries, not two: email-only users lost every Camarilla
   //--- alert here while the other families' gate counted all three
   if(!InpAlertPopup && !InpAlertPush && !InpAlertEmail)
      return;
   if(rates_total<3)
      return;

   int ic = rates_total-2;                     // LAST CLOSED bar, not the forming one
   if(time[ic]<=g_cam_alert_from)              // never fire on pre load history
      return;
   if(time[ic]==g_cam_alert_bar)               // judge each bar once
      return;
   g_cam_alert_bar = time[ic];

   datetime d = CamDayOpen(time[ic]);
   if(d!=g_cam_alert_day)                      // new day = new level set = latches reset
     {
      g_cam_alert_day = d;
      for(int k=0;k<4;k++)
         g_cam_fired[k]=false;
     }

   double c = close[ic];
   CamAlertOne(0,"H4",B_CAM_H4[ic],c,true );
   CamAlertOne(1,"H3",B_CAM_H3[ic],c,true );
   CamAlertOne(2,"L3",B_CAM_L3[ic],c,false);
   CamAlertOne(3,"L4",B_CAM_L4[ic],c,false);
  }

//+------------------------------------------------------------------+
//| Camarilla main calculation                                        |
//+------------------------------------------------------------------+
void CalcCamarilla(const int rates_total,const int prev_calculated,
                   const datetime &time[],const double &close[])
  {
   if(g_cam_alert_from==0)
      g_cam_alert_from = time[rates_total-1];

   //--- Standard block 8: no INIT_FAILED gate on the timeframe. The original
   //--- MetaQuotes code alerted and refused to start above D1. That is not
   //--- copied here: this product is more than one feature, so refusing to
   //--- load would kill the other four families on a W1 chart. Camarilla
   //--- simply does not draw above D1, everything else keeps working.
   if(!InpShowCamarilla || PeriodSeconds(_Period)>PeriodSeconds(PERIOD_D1))
     {
      if(g_cam_cleared!=rates_total)
        {
         CamClearRange(0,rates_total);
         CamDeleteLabels();
         g_cam_cleared = rates_total;
         g_cam_now_ok  = false;
        }
      return;
     }
   g_cam_cleared = -1;

   datetime curDay = CamDayOpen(time[rates_total-1]);

   //--- full recalc: first call, day change (the trail shifts), history repair
   int start;
   if(prev_calculated==0 || g_cam_force_full || curDay!=g_cam_cur_day)
     {
      start            = 0;
      g_cam_force_full = false;
      g_cam_cur_day    = curDay;
     }
   else
      start = prev_calculated-1;
   if(start<0)
      start = 0;

   //--- the D1 block is fetched with ONE CopyRates, not once per bar as in the baseline
   MqlRates d1[];
   ArraySetAsSeries(d1,false);
   datetime from = (datetime)(((long)time[start]) - 15L*86400);
   int nd = CopyRates(_Symbol,PERIOD_D1,from,time[rates_total-1],d1);

   if(nd<2)
     {
      CamRequestHistory(true);                 // FIX 2: no stall, active request
      CamClearRange(start,rates_total);
      g_cam_now_ok = false;
      return;
     }

   int      di      = 0;
   bool     missing = false;

   for(int i=start;i<rates_total;i++)
     {
      datetime dayOpen = CamDayOpen(time[i]);

      //--- advance to the last D1 bar that closed STRICTLY before dayOpen.
      //--- Weekend and holiday gaps come out of the D1 series itself: the
      //--- "previous day" for a Monday is Friday, with no intraday scanning.
      while(di+1<nd && d1[di+1].time<dayOpen)
         di++;

      if(d1[di].time>=dayOpen)
        {
         CamClearBar(i);                       // no previous day available for this bar
         missing = true;
         continue;
        }

      KLCamSet s;
      CamCompute(d1[di].high,d1[di].low,d1[di].close,s);
      CamWriteBar(i,s);
     }

   //--- SHELVES, NOT A STAIRCASE.
   //---
   //--- A Camarilla level is flat for a day and jumps at the daily
   //--- boundary. Drawn as a continuous buffer, MetaTrader joins the
   //--- old value to the new one and paints a vertical through every
   //--- price between them - prices that were never a level. The stock
   //--- indicator does that and it is the single thing that makes it
   //--- look like a staircase instead of a set of levels.
   //---
   //--- The bar BEFORE a change is blanked, so the two shelves are two
   //--- separate flats. Exactly what the Murrey octave already does,
   //--- and the same reason the ARC pair is split into two plots.
   //---
   //--- It costs the appearance half of the parity with the stock
   //--- indicator, deliberately: the VALUES still match it bar for bar,
   //--- which is the half a buyer can check and the half that was ever
   //--- worth anything.
   //--- Alerts BEFORE the blanking. The bar before a day change is the
   //--- one the shelf break empties, and on the first tick of the new
   //--- day it is also the last closed bar. Judged after the blanking it
   //--- read EMPTY_VALUE, was skipped, and was marked as judged: no
   //--- day's final bar could ever fire. Found by an outside review.
   CamAlerts(rates_total,time,close);

   CamBreakShelves(start,rates_total);

   //--- todays set, used by the right edge labels
   int last = nd-1;
   while(last>=0 && d1[last].time>=curDay)
      last--;
   if(last>=0)
     {
      CamCompute(d1[last].high,d1[last].low,d1[last].close,g_cam_now);
      g_cam_now_time = time[rates_total-1];
      g_cam_now_src  = d1[last].time;
      g_cam_now_h    = d1[last].high;
      g_cam_now_l    = d1[last].low;
      g_cam_now_c    = d1[last].close;
      g_cam_now_ok   = true;
     }
   else
      g_cam_now_ok = false;

   //--- daily data is in hand, any waiting note comes down. "missing" only means
   //--- the oldest chart bars start before the daily history does, which is a
   //--- normal edge condition, so more history is requested silently.
   CamHistoryOk();
   if(missing)
      CamRequestHistory(false);
  }

//+------------------------------------------------------------------+
//| Right edge price labels. Object prefix QKL_CAM_ - FIXED.           |
//| FIX 1: the original derived the prefix from GetTickCount64(), so  |
//| it CHANGED on every restart. If OnDeinit did not run (crash,      |
//| force close, recompile race) that session labels were orphaned    |
//| FOREVER and no future session could ever find and delete them,    |
//| because the prefix was different every single time.               |
//| FIX 6: the TERMINAL_VPS special case is gone, the labels are      |
//| wherever InpCamShowLabel says they are, on every terminal.        |
//+------------------------------------------------------------------+
//--- The Camarilla label goes into the SAME right edge column as the other four
//--- families rather than being a separate OBJ_ARROW_RIGHT_PRICE tag. An arrow
//--- tag cannot take part in the de-collision - nudging it would make the arrow
//--- point at a price that is not its own - and it renders its own price box
//--- next to the last bar, right where the other labels live. One column, one
//--- spacing rule, and Camarilla holds the top priority inside it.
void CamLabelOne(const string id,const double price,const color clr,
                 const string tag,const string tip,const int prio)
  {
   string nm = QKL_CAM_PREFIX+id;
   if(price==EMPTY_VALUE || price<=0.0)
     {
      ObjectDelete(0,nm);
      return;
     }
   QueueLabel(nm,RightEdge(),price,tag,clr,tip,prio);
  }

void CamLabels()
  {
   if(!InpShowCamarilla || !InpCamShowLabel || !g_cam_now_ok ||
      PeriodSeconds(_Period)>PeriodSeconds(PERIOD_D1))
     {
      CamDeleteLabels();
      return;
     }

   string src = "Camarilla from the " + TimeToString(g_cam_now_src,TIME_DATE) +
                " daily bar  H " + DoubleToString(g_cam_now_h,_Digits) +
                "  L " + DoubleToString(g_cam_now_l,_Digits) +
                "  C " + DoubleToString(g_cam_now_c,_Digits) + "\n";

   //--- FIX 7: the H5/L5 convention in use is written on the label itself
   string h5tip = src +
     "H5 = (prior High / prior Low) x C, and L5 is H5 mirrored around C.\n"
     "This is the MetaQuotes published Camarilla extension, which is the baseline "
     "this module is built on. Several vendors publish different H5/L5 conventions, "
     "so a number that differs from another package is a convention difference, "
     "not an error.";

   //--- Ten levels, top to bottom, each labelled in its own line colour.
   CamLabelOne("H5",((InpCamPairExt && g_cam_now.h5ok) ? g_cam_now.h5 : EMPTY_VALUE),InpColCamHigh,
               "H5",h5tip,QKL_P_CAMEXT);
   CamLabelOne("H4",(InpCamPairBreak ? g_cam_now.h4 : EMPTY_VALUE),InpColCamHigh,"H4",
               src+"H4 = C + R x 1.1/2   volatility breakout level",QKL_P_CAM);
   CamLabelOne("H3",(InpCamPairMid ? g_cam_now.h3 : EMPTY_VALUE),InpColCamHigh,"H3",
               src+"H3 = C + R x 1.1/4   mean reversion level",QKL_P_CAM);
   CamLabelOne("H2",(InpCamPairInner ? g_cam_now.h2 : EMPTY_VALUE),InpColCamHigh,"H2",src+"H2 = C + R x 1.1/6",QKL_P_CAMEXT);
   CamLabelOne("H1",(InpCamPairInner ? g_cam_now.h1 : EMPTY_VALUE),InpColCamHigh,"H1",src+"H1 = C + R x 1.1/12",QKL_P_CAMEXT);
   CamLabelOne("L1",(InpCamPairInner ? g_cam_now.l1 : EMPTY_VALUE),InpColCamLow ,"L1",src+"L1 = C - R x 1.1/12",QKL_P_CAMEXT);
   CamLabelOne("L2",(InpCamPairInner ? g_cam_now.l2 : EMPTY_VALUE),InpColCamLow ,"L2",src+"L2 = C - R x 1.1/6",QKL_P_CAMEXT);
   CamLabelOne("L3",(InpCamPairMid ? g_cam_now.l3 : EMPTY_VALUE),InpColCamLow ,"L3",
               src+"L3 = C - R x 1.1/4   mean reversion level",QKL_P_CAM);
   CamLabelOne("L4",(InpCamPairBreak ? g_cam_now.l4 : EMPTY_VALUE),InpColCamLow ,"L4",
               src+"L4 = C - R x 1.1/2   volatility breakout level",QKL_P_CAM);
   CamLabelOne("L5",((InpCamPairExt && g_cam_now.h5ok) ? g_cam_now.l5 : EMPTY_VALUE),InpColCamLow,
               "L5",h5tip,QKL_P_CAMEXT);
  }

//+------------------------------------------------------------------+
//| FAMILY 6 - ARC TREND PAIR (Tenkensen and Kijunsen)                |
//|                                                                   |
//| ARC is Average Range times Constant, from Welles Wilder Jr, New   |
//| Concepts in Technical Trading Systems, 1978. A constant times the |
//| Average True Range is measured off price to give a level that     |
//| trails the market.                                                |
//|                                                                   |
//| THE RULE, and it is short:                                        |
//|                                                                   |
//|     sup = close - factor x ATR                                    |
//|     res = close + factor x ATR                                    |
//|     if sup > level        level = sup                             |
//|     else if res < level   level = res                             |
//|     else                  level does not move                     |
//|                                                                   |
//| The level is dragged along only when price gets further than one  |
//| ARC away from it. Inside that band nothing happens, which is why  |
//| the line sits on long flat shelves and can be crossed by price    |
//| without moving at all. There is no trend flag and no significant  |
//| close: the two tests cannot both fire, so the whole state is one  |
//| number.                                                           |
//|                                                                   |
//| ATR here is the PLAIN AVERAGE of true range over the period, NOT  |
//| the Wilder RMA smoothing.                                         |
//|                                                                   |
//| The value shown on a bar is the level after the PREVIOUS bar was  |
//| processed. Nothing about the current bar can change it, so this   |
//| is non repaint in the strongest sense: it is already fixed when   |
//| the bar opens.                                                    |
//|                                                                   |
//| Tenkensen is ATR 9 with factor 1.0, Kijunsen ATR 26 with 2.9.     |
//|                                                                   |
//| THIS WAS NOT GUESSED. An earlier build had a modern Super Trend   |
//| here - Wilder RMA smoothing, the (H+L)/2 midpoint as the base,    |
//| and a band recomputed every bar - and it was wrong in all three   |
//| of those places. The construction above was recovered by          |
//| MEASURING the reference indicator: Scripts/ARC_Probe.mq5 reads    |
//| its buffers through iCustom and prints them beside the raw bars.  |
//| Over 400 GOLD M15 bars the rule above reproduces the Tenkensen on |
//| 280 of 280 comparable bars, mean absolute error 0.00000, worst    |
//| case 0.000, and a factor sweep from 0.50 to 4.00 puts one sharp   |
//| peak on 1.00. Do not simplify this back into a Super Trend.       |
//+------------------------------------------------------------------+
double ArcTR(const int i,const double &h[],const double &l[],const double &c[])
  {
   if(i<=0)
      return(h[0]-l[0]);
   return(MathMax(h[i]-l[i],MathMax(MathAbs(h[i]-c[i-1]),MathAbs(l[i]-c[i-1]))));
  }

void ArcClearOne(double &up[],double &dn[],double &atr[],
                 double &lvl[],double &dir[],const int i)
  {
   up[i]=EMPTY_VALUE; dn[i]=EMPTY_VALUE;
   atr[i]=0.0; lvl[i]=0.0; dir[i]=0.0;
  }

void CalcArcOne(double &up[],double &dn[],double &atr[],double &lvl[],double &dir[],
                int &clearedFlag,bool &lastOk,double &lastVal,int &lastDir,
                const int period,const double factor,const bool on,
                const int rates_total,const int prev_calculated,
                const double &high[],const double &low[],const double &close[])
  {
   if(!on || rates_total<period+3)
     {
      if(clearedFlag!=rates_total)
        {
         for(int i=0;i<rates_total;i++)
            ArcClearOne(up,dn,atr,lvl,dir,i);
         clearedFlag = rates_total;
         lastOk      = false;
        }
      return;
     }
   clearedFlag = -1;

   //--- ATR exists from bar `period`, so does the level; the DRAWN value only
   //--- from `period+1`, because it always comes from the bar before.
   int begin = period;
   int start;
   if(prev_calculated<=0 || prev_calculated-1<=begin+1)
      start = 0;
   else
      start = prev_calculated-1;

   for(int i=start;i<rates_total;i++)
     {
      if(i<begin)
        {
         ArcClearOne(up,dn,atr,lvl,dir,i);
         continue;
        }

      //--- plain average of true range, seeded once then rolled
      if(i==begin)
        {
         double sum=0.0;
         for(int k=1;k<=period;k++)
            sum += ArcTR(k,high,low,close);
         atr[i] = sum/(double)period;
        }
      else
         atr[i] = atr[i-1] +
                  (ArcTR(i,high,low,close)-ArcTR(i-period,high,low,close))/(double)period;

      if(atr[i]<=0.0)
        {
         //--- degenerate volatility: carry the level, add nothing new
         lvl[i] = (i>begin) ? lvl[i-1] : close[i];
         up[i]=EMPTY_VALUE; dn[i]=EMPTY_VALUE; dir[i]=0.0;
         continue;
        }

      double sup = close[i] - factor*atr[i];
      double res = close[i] + factor*atr[i];

      if(i==begin)
         lvl[i] = sup;                       // seed
      else
        {
         double prev = lvl[i-1];
         if(sup>prev)
            lvl[i] = sup;                    // price pulled it up
         else
            if(res<prev)
               lvl[i] = res;                 // price pulled it down
            else
               lvl[i] = prev;                // inside the band, nothing moves
        }

      if(i<=begin)
        {
         up[i]=EMPTY_VALUE; dn[i]=EMPTY_VALUE; dir[i]=0.0;
         continue;
        }

      //--- drawn value comes from the bar before, and so does the side it is
      //--- coloured by, so the current bar cannot change either
      double shown = lvl[i-1];
      int    side  = (shown<=close[i-1]) ? 1 : -1;
      dir[i] = (double)side;
      up[i]  = (side>0) ? shown : EMPTY_VALUE;
      dn[i]  = (side<0) ? shown : EMPTY_VALUE;
     }

   //--- Split pass. Runs one bar early so a handover written on an earlier
   //--- pass is always rebuilt rather than left behind.
   int dstart = (start>begin+1) ? start-1 : begin+1;
   for(int i=dstart;i<rates_total;i++)
     {
      if(dir[i]==0.0)
         continue;
      double shown = lvl[i-1];
      up[i] = (dir[i]>0.0) ? shown : EMPTY_VALUE;
      dn[i] = (dir[i]<0.0) ? shown : EMPTY_VALUE;
      //--- HANDOVER STUB, and the condition on it is the whole point.
      //--- A side change USUALLY happens on a level that did not move, and the
      //--- stub then makes a one bar run visible while keeping the handover
      //--- flat. That is not always true: a hard enough gap ratchets the level
      //--- AND crosses it on the same bar. Measured 2026-09-01 on EURUSD M15
      //--- over 2000 bars while extracting this engine into TKpro: 427 side
      //--- changes, the level moved on 21 of them, worst case 3.385 ATR - byte
      //--- for byte the same artefact this split exists to remove. So the stub
      //--- is written ONLY when the level really did not move; on the rest the
      //--- line breaks, which is a far smaller lie than a 3.4 ATR segment that
      //--- was never a level.
      if(i>begin+1 && dir[i-1]!=0.0 && dir[i]!=dir[i-1] && lvl[i-1]==lvl[i-2])
        {
         if(dir[i]>0.0)
            up[i-1] = lvl[i-2];
         else
            dn[i-1] = lvl[i-2];
        }
     }

   int lastIdx = rates_total-1;
   lastOk  = (dir[lastIdx]!=0.0);
   lastDir = (int)dir[lastIdx];
   lastVal = (lastIdx>begin) ? lvl[lastIdx-1] : 0.0;
  }

void CalcArc(const int rates_total,const int prev_calculated,
             const double &high[],const double &low[],const double &close[])
  {
   CalcArcOne(B_TEN_UP,B_TEN_DN,A_TEN_ATR,A_TEN_LVL,A_TEN_DIR,
              g_arc_ten_cleared,g_arc_ten_ok,g_arc_ten_val,g_arc_ten_dir,
              InpArcTenPeriod,InpArcTenFactor,InpShowArc && InpArcTen,
              rates_total,prev_calculated,high,low,close);

   CalcArcOne(B_KIJ_UP,B_KIJ_DN,A_KIJ_ATR,A_KIJ_LVL,A_KIJ_DIR,
              g_arc_kij_cleared,g_arc_kij_ok,g_arc_kij_val,g_arc_kij_dir,
              InpArcKijPeriod,InpArcKijFactor,InpShowArc && InpArcKij,
              rates_total,prev_calculated,high,low,close);
  }

//--- right edge labels for the two ARC lines
void ArcLabels()
  {
   string tenName = QKL_PREFIX+"ARC_TEN_T";
   string kijName = QKL_PREFIX+"ARC_KIJ_T";

   if(InpShowArc && InpArcTen && g_arc_ten_ok)
     {
      color c = (g_arc_ten_dir>0) ? InpColArcTenUp : InpColArcTenDn;
      string tip = "ARC Tenkensen, ATR " + IntegerToString(InpArcTenPeriod) +
                   " x " + DoubleToString(InpArcTenFactor,2) + "\n" +
                   "Moves only when price gets further than one ARC away from it.";
      QueueLabel(tenName,RightEdge(),g_arc_ten_val,"TENKAN",c,tip,QKL_P_ARC);
     }
   else
      ObjectDelete(0,tenName);

   if(InpShowArc && InpArcKij && g_arc_kij_ok)
     {
      color c = (g_arc_kij_dir>0) ? InpColArcKijUp : InpColArcKijDn;
      string tip = "ARC Kijunsen, ATR " + IntegerToString(InpArcKijPeriod) +
                   " x " + DoubleToString(InpArcKijFactor,2) + "\n" +
                   "Moves only when price gets further than one ARC away from it.";
      QueueLabel(kijName,RightEdge(),g_arc_kij_val,"KIJUN",c,tip,QKL_P_ARC);
     }
   else
      ObjectDelete(0,kijName);
  }

//+------------------------------------------------------------------+
//| FAMILY 7 - MURREY MATH 4/8 OCTAVE                                 |
//|                                                                   |
//| Murrey Math takes the range of the last N bars, snaps it onto a   |
//| base eight "octave" grid, and cuts that octave into eight equal   |
//| eighths. The 4/8 line is the middle one, the main pivot: price is |
//| taken to be in balance there and to be stretched away from it     |
//| anywhere else.                                                    |
//|                                                                   |
//|   fractal  = the octave size the price magnitude belongs to       |
//|   octave   = fractal x 0.5 ^ floor( log2( fractal / range ) )     |
//|   mn, mx   = the octave the range falls inside                    |
//|   then a fixed chain of tests picks which frame the range sits in |
//|   and yields its support and resistance, and                      |
//|   4/8 = support + 4 x (resistance - support) / 8                  |
//|                                                                   |
//| This is a LINE FOR LINE port of MurreyMathTMA, which is already   |
//| in the terminal, quirks included - DetermineFractal returning     |
//| 12.5 for two neighbouring brackets is copied exactly rather than  |
//| tidied, because the point of the port is that the two indicators  |
//| agree to the last digit and can be cross checked against each     |
//| other on any chart.                                               |
//|                                                                   |
//| Non repaint by construction: the window is the N bars BEFORE the  |
//| current one, so a level never moves once its bar has formed.      |
//+------------------------------------------------------------------+
double MmFractal(const double value)
  {
   if(value<=0.0)
      return(100.0);

   if(value>25.0)
     {
      double base = MathPow(10,MathFloor(MathLog10(value)));
      if(value > base*2.5)
         return(base*10.0);
      return(base);
     }

   if(value<=25.0     && value>12.5)     return(12.5);
   if(value<=12.5     && value>6.25)     return(12.5);
   if(value<=6.25     && value>3.125)    return(6.25);
   if(value<=3.125    && value>1.5625)   return(3.125);
   if(value<=1.5625   && value>0.390625) return(1.5625);

   double small = 0.1953125;
   while(value<=small && small>0.000000001)
      small /= 2.0;
   return(small>0.0 ? small : 0.1953125);
  }

//--- the 4/8 level for bar i, from the InpMMPeriod bars that closed before it
bool MmCompute(const int i,const int period,
               const double &high[],const double &low[],double &out)
  {
   if(i<period)
      return(false);

   int minIdx = ArrayMinimum(low ,i-period,period);
   int maxIdx = ArrayMaximum(high,i-period,period);
   if(minIdx<0 || maxIdx<0)
      return(false);

   double mmin = low[minIdx];
   double mmax = high[maxIdx];
   double range = mmax - mmin;
   double fractal = MmFractal(mmax);
   if(range<=0.0)
      range = _Point;
   if(fractal<=0.0)
      fractal = 100.0;

   double sum    = MathFloor(MathLog(fractal/range)/MathLog(2.0));
   double octave = fractal*MathPow(0.5,sum);
   if(octave<=0.0)
      return(false);

   double mn = MathFloor(mmin/octave)*octave;
   double mx = mn + 2.0*octave;
   if((mn+octave)>=mmax)
      mx = mn + octave;

   double span = mx - mn;
   if(span<=0.0)
      return(false);

   //--- which frame the range sits in. Strict priority chain, order matters.
   double x1=0,x2=0,x3=0,x4=0,x5=0,x6=0;
   if((mmin>=(3*span/16+mn)) && (mmax<=(9*span/16+mn)))
      x2 = mn + span/2;
   if((mmin>=(mn-span/8)) && (mmax<=(5*span/8+mn)) && (x2==0))
      x1 = mn + span/2;
   if((mmin>=(mn+7*span/16)) && (mmax<=(13*span/16+mn)) && (x1==0) && (x2==0))
      x4 = mn + 3*span/4;
   if((mmin>=(mn+3*span/8)) && (mmax<=(9*span/8+mn)) && (x1==0) && (x2==0) && (x4==0))
      x5 = mx;
   if((mmin>=(mn+span/8)) && (mmax<=(7*span/8+mn)) && (x1==0) && (x2==0) && (x4==0) && (x5==0))
      x3 = mn + 3*span/4;
   if((x1+x2+x3+x4+x5)==0)
      x6 = mx;
   double resistance = x1+x2+x3+x4+x5+x6;

   double y1=0,y2=0,y3=0,y4=0,y5=0,y6=0;
   if(x1>0) y1 = mn;
   if(x2>0) y2 = mn + span/4;
   if(x3>0) y3 = mn + span/4;
   if(x4>0) y4 = mn + span/2;
   if(x5>0) y5 = mn + span/2;
   if((resistance>0) && ((y1+y2+y3+y4+y5)==0))
      y6 = mn;
   double support = y1+y2+y3+y4+y5+y6;

   //--- 4/8 is four eighths up from support, i.e. the midpoint of the frame
   out = support + 4.0*(resistance-support)/8.0;
   return(true);
  }

void CalcMurrey(const int rates_total,const int prev_calculated,
                const double &high[],const double &low[])
  {
   int period = InpMMPeriod;

   if(!InpShowMM48 || rates_total<period+2)
     {
      if(g_mm_cleared!=rates_total)
        {
         for(int i=0;i<rates_total;i++)
           { B_MM48[i]=EMPTY_VALUE; A_MM48[i]=0.0; }
         g_mm_cleared = rates_total;
         g_mm_ok      = false;
        }
      return;
     }
   g_mm_cleared = -1;

   int start = (prev_calculated<=0 || prev_calculated-1<=period) ? 0 : prev_calculated-1;

   for(int i=start;i<rates_total;i++)
     {
      double v;
      A_MM48[i] = MmCompute(i,period,high,low,v) ? v : 0.0;
     }

   //--- Display pass. A Murrey level is a flat shelf that jumps to the next
   //--- one; the bar where it jumps is blanked so the two shelves are drawn
   //--- as separate flats instead of being joined by a diagonal through a
   //--- price that was never a level. Same reason the ARC pair is split.
   //--- Starts one bar early so a blank written on a previous pass is rebuilt.
   int dstart = (start>period) ? start-1 : period;
   for(int i=dstart;i<rates_total;i++)
      B_MM48[i] = (A_MM48[i]>0.0) ? A_MM48[i] : EMPTY_VALUE;
   for(int i=dstart;i<rates_total;i++)
     {
      if(i<=period)
         continue;
      if(A_MM48[i]>0.0 && A_MM48[i-1]>0.0 && A_MM48[i]!=A_MM48[i-1])
         B_MM48[i-1] = EMPTY_VALUE;
     }

   g_mm_ok  = (A_MM48[rates_total-1]>0.0);
   g_mm_val = A_MM48[rates_total-1];
  }

void MurreyLabel()
  {
   string nm = QKL_PREFIX+"MM48_T";
   if(InpShowMM48 && g_mm_ok)
     {
      string tip = "Murrey Math 4/8 pivot, octave from the " +
                   IntegerToString(InpMMPeriod) + " bars before this one.\n"
                   "The middle of the eight, where price is taken to be in balance.";
      QueueLabel(nm,RightEdge(),g_mm_val,"MM 4/8",InpColMM48,tip,QKL_P_MM);
     }
   else
      ObjectDelete(0,nm);
  }

//+------------------------------------------------------------------+
//| FAMILY 2 - FAIR VALUE GAPS                                        |
//| Classic three candle imbalance:                                   |
//|   bullish  candle1.high < candle3.low  -> gap [c1.high , c3.low]  |
//|   bearish  candle1.low  > candle3.high -> gap [c3.high , c1.low]  |
//| The third candle must be CLOSED before the gap is recognised, and |
//| the fill test only reads closed bars, so a gap never appears or   |
//| disappears while the current candle is still moving.              |
//|                                                                   |
//| Filled means price TRADED THROUGH the far edge of the gap - the   |
//| bottom for a bullish gap, the top for a bearish one. Reaching the |
//| far edge means the whole imbalance has been traded back through,  |
//| which is what a trader reads off the chart as a filled gap. The   |
//| box is cut at that bar and is never drawn past it.                |
//|                                                                   |
//| An earlier build required a CLOSE past the far edge. Measured on  |
//| live data that left boxes painted as open long after price had    |
//| gone straight through them - on XAUUSD M15, 6 of 9 open boxes,    |
//| one of them still drawn 33 bars past its fill, and 121 bars on    |
//| EURUSD M15. A wick through the far edge fills the gap.            |
//|                                                                   |
//| A filled gap is not deleted, it is dimmed and its right edge is   |
//| frozen at the bar that filled it, so the record of where the      |
//| imbalance was resolved stays on the chart.                        |
//|                                                                   |
//| Cap: at most InpFvgMaxObjects boxes. Unfilled gaps claim the      |
//| slots first, newest first; filled gaps take whatever is left, so  |
//| the oldest filled gap is the first thing dropped.                 |
//+------------------------------------------------------------------+
void BuildFvg()
  {
   if(!InpShowFvg)
     {
      DeleteGroup(QKL_PREFIX+"FVG",g_n_fvg);
      return;
     }

   int need = InpFvgLookback + 8;
   MqlRates r[];
   ArraySetAsSeries(r,true);
   int n = CopyRates(_Symbol,_Period,0,need,r);
   if(n<10)
      return;

   int look = MathMin(InpFvgLookback,n-3);

   //--- collection order is already newest to oldest (small i = recent)
   int      fIdx[], fDir[];
   double   fTop[], fBot[];
   bool     fFill[];
   datetime fEnd[];
   int      fN = 0;

   for(int i=1;(i+2)<=look;i++)
     {
      double c1h = r[i+2].high, c1l = r[i+2].low;
      double c3h = r[i].high,   c3l = r[i].low;

      int    dir = 0;
      double top = 0.0, bot = 0.0;

      if(c3l>c1h)      { dir =  1; bot = c1h; top = c3l; }
      else if(c3h<c1l) { dir = -1; bot = c3h; top = c1l; }
      else
         continue;

      if(top<=bot)
         continue;

      //--- Did price trade through the FAR edge of the gap on any later closed
      //--- bar. The far edge is the bottom of a bullish gap and the top of a
      //--- bearish one, so reaching it means the whole imbalance has been
      //--- traded back through: the gap is filled.
      bool     filled = false;
      datetime endT   = 0;
      for(int j=i-1;j>=1;j--)
        {
         if(dir>0 && r[j].low <=bot) { filled=true; endT=r[j].time; break; }
         if(dir<0 && r[j].high>=top) { filled=true; endT=r[j].time; break; }
        }

      if(filled && !InpFvgKeepFilled)
         continue;

      ArrayResize(fIdx,fN+1,1000); ArrayResize(fDir,fN+1,1000);
      ArrayResize(fTop,fN+1,1000); ArrayResize(fBot,fN+1,1000);
      ArrayResize(fFill,fN+1,1000); ArrayResize(fEnd,fN+1,1000);
      fIdx[fN]=i; fDir[fN]=dir; fTop[fN]=top; fBot[fN]=bot;
      fFill[fN]=filled; fEnd[fN]=endT;
      fN++;
     }

   datetime re  = RightEdge();
   int      idx = 0;

   //--- pass 0 = unfilled (they own the cap), pass 1 = filled leftovers
   for(int pass=0;pass<2 && idx<InpFvgMaxObjects;pass++)
     {
      for(int k=0;k<fN && idx<InpFvgMaxObjects;k++)
        {
         if((pass==0)==fFill[k])
            continue;

         int      i  = fIdx[k];
         datetime t1 = r[i+2].time;
         datetime t2 = fFill[k] ? fEnd[k] : re;     // extend right until filled
         if(t2<=t1)
            t2 = r[i].time;

         color col;
         if(fFill[k])
            col = (fDir[k]>0 ? InpColFvgBullDim : InpColFvgBearDim);
         else
            col = (fDir[k]>0 ? InpColFvgBull    : InpColFvgBear);

         string tip = (fDir[k]>0 ? "Bullish fair value gap  " : "Bearish fair value gap  ") +
                      DoubleToString(fBot[k],_Digits) + " - " + DoubleToString(fTop[k],_Digits) +
                      (fFill[k] ? "  [filled " + TimeToString(fEnd[k],TIME_DATE|TIME_MINUTES) + "]"
                                : "  [open]");

         ObjRect(QKL_PREFIX+"FVG"+IntegerToString(idx),t1,fTop[k],t2,fBot[k],col,tip);
         idx++;
        }
     }

   TrimIdx(QKL_PREFIX+"FVG",idx,g_n_fvg);
  }

//+------------------------------------------------------------------+
//| FAMILY 3 - TRUE NEW YORK MIDNIGHT OPEN                            |
//| 00:00 New York is 05:00 UTC under EST and 04:00 UTC under EDT.    |
//| This is the real US daylight saving calendar, NOT a fixed broker  |
//| server offset. The broker to UTC offset itself is measured from   |
//| the reference market weekly open, see DeriveOffsetFromRef.        |
//| Non repaint: the open of a day is the open of one specific bar,   |
//| fixed the moment that day starts.                                 |
//+------------------------------------------------------------------+
void BuildNyMidnight()
  {
   if(!InpShowNyMid)
     {
      DeleteGroup(QKL_PREFIX+"NYM",g_n_nymid);
      return;
     }

   datetime nowUtc = BrokerToUtc(TimeCurrent());
   datetime day0   = DayStart(nowUtc);

   int      cnt       = 0;
   datetime prevStart = 0;

   for(int back=0; back<InpNyMidDays*3 && cnt<InpNyMidDays; back++)
     {
      datetime utcDay = (datetime)(((long)day0) - (long)back*86400);

      //--- same calendar day: 04:00 UTC when EDT, 05:00 UTC when EST
      datetime candEdt = (datetime)(((long)utcDay) + 4*3600);
      bool     edt     = IsUSDST(candEdt);
      datetime mid     = edt ? candEdt : (datetime)(((long)utcDay) + 5*3600);
      if(mid>nowUtc)
         continue;

      datetime bm = UtcToBroker(mid);
      double px;
      if(!OpenPriceAt(bm,px))
         continue;

      datetime rEnd = (cnt==0 ? RightEdge() : prevStart);
      if(rEnd<=bm)
         rEnd = RightEdge();

      string tip = "True New York midnight open  " + TimeToString(mid,TIME_DATE) +
                   "  00:00 New York = " + TimeToString(mid,TIME_DATE|TIME_MINUTES) + " UTC (" +
                   (edt ? "EDT, UTC-4" : "EST, UTC-5") + ")";

      DrawSeg("NYM"+IntegerToString(cnt),bm,rEnd,px,InpColNyMid,STYLE_DASH,2,
              (cnt==0 ? "NY MIDNIGHT" : "NYM"),tip,QKL_P_NYMID,
              ((cnt==0 && InpAlertNyMid) ? 2 : 0),
              (cnt==0 ? "NY MIDNIGHT" : "-"));

      prevStart = bm;
      cnt++;
     }

   TrimIdx(QKL_PREFIX+"NYM",cnt,g_n_nymid);
  }

//+------------------------------------------------------------------+
//| FAMILY 4 - MULTI PERIOD HIGH / LOW                                |
//| Every value is read from a COMPLETED D1 / W1 / MN1 bar. No        |
//| intraday scanning across period boundaries, which is what makes   |
//| weekend and holiday gaps a non issue: on a Monday the "previous   |
//| day" is simply the previous D1 bar, that is Friday.               |
//| The only live element in the whole product is today high/low,     |
//| which is a running range by definition and is labelled as such.   |
//| Style encodes recency: solid, solid, dashed, dotted, getting more |
//| muted as the period gets older.                                   |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| FAMILY 11 - THE READ                                              |
//|                                                                   |
//| Every sentence below is a statement about something that has       |
//| already happened, phrased the way a desk would phrase it. None of  |
//| them predicts, because nothing here can.                          |
//|                                                                   |
//| The classifier, in order of what a trader would notice first:      |
//|                                                                   |
//|   PINNED      inside 0.10 ATR and no close through it              |
//|   FAILED      traded through the level and closed back             |
//|   RECLAIMED   closed through and has held it since                 |
//|   PRESSING    inside 0.35 ATR, coming from one side                |
//|   CONFLUENCE  two or more levels inside 0.15 ATR of each other     |
//|   OPEN AIR    nothing within 0.60 ATR either way                   |
//|                                                                   |
//| Distance is in DAILY ATR for the same reason the proximity panel   |
//| uses it: it is the only unit that means the same thing on gold and |
//| on EURUSD, and a sentence that says "12 points away" says nothing  |
//| at all without knowing the symbol.                                 |
//+------------------------------------------------------------------+
//--- Eight, not six. A read is at most two sentences, but a confluence
//--- list names its levels and a failed break carries its bar count, so
//--- the two together can run past six lines of 46 characters. When even
//--- eight are not enough ReadWrapPush marks the last one instead of
//--- dropping the rest, because a sentence that stops without saying it
//--- stopped is the one thing this panel must never do.
#define QKL_RD_LINES 8
#define QKL_RD_WIDTH 46      // well under QKL_TEXT_MAX

string g_rd_wrap[QKL_RD_LINES];
int    g_rd_wrapN = 0;

#define QKL_R_NONE       0
#define QKL_R_PINNED     1
#define QKL_R_FAILED     2
#define QKL_R_RECLAIMED  3
#define QKL_R_PRESSING   4
#define QKL_R_CONFLUENCE 5
#define QKL_R_OPENAIR    6
#define QKL_R_BETWEEN    7

//--- The typewriter.
//---
//--- It is not decoration for its own sake: a line that appears all at
//--- once reads as a caption, and a line that arrives a character at a
//--- time reads as something being worked out now. The content is
//--- identical either way and the switch turns it off.
//---
//--- What is typed is the CURRENT text. When the situation changes the
//--- target changes and it retypes from nothing, which is exactly when
//--- a trader should be looking at it.
string   g_rd_t1 = "", g_rd_t2 = "";     // what is being typed toward
int      g_rd_shown = 0;                 // characters revealed
bool     g_rd_typing = false;
ulong    g_rd_lastStep = 0;

//--- and the panel's own position, remembered like the other one
int  g_rd_x = 0, g_rd_y = 0, g_rd_w = 0, g_rd_h = 0;
bool g_rd_dragging = false, g_rd_placed = false;
int  g_rd_grabX = 0, g_rd_grabY = 0;

//--- Confluence is something that is ALSO true, not the situation
//--- itself. Letting it overwrite the state produced a panel headed
//--- CONFLUENCE above a sentence reading "Failed at LONDON CLOSE",
//--- which is a label disagreeing with the thing it labels. The
//--- headline stays the situation; the stack is a suffix.
bool     g_rd_conf = false;

int      g_rd_state = QKL_R_NONE;
int      g_rd_prev  = QKL_R_NONE;
datetime g_rd_since = 0;
int      g_rd_bars  = 0;
string   g_rd_line1 = "";
string   g_rd_line2 = "";
string   g_rd_key   = "";

//--- The daily ATR of THIS symbol, the same plain average of true range
//--- the proximity panel uses, so the two never disagree.
double ReadDailyAtr()
  {
   MqlRates d[];
   ArraySetAsSeries(d,true);
   const int have = CopyRates(_Symbol,PERIOD_D1,0,20,d);
   if(have<5) return(0.0);
   return(DailyAtrSeries(d,have));
  }

//--- Was the level traded through in the recent window, and did price
//--- close back on the original side? Only CLOSED bars are judged.
void ReadInteraction(const double lvl,const int look,const double &high[],
                     const double &low[],const double &close[],const int rt,
                     int &touches,bool &through,bool &backInside,int &sinceCross)
  {
   touches = 0; through = false; backInside = false; sinceCross = -1;

   const int last = rt-2;                      // last CLOSED bar
   const int first = (int)MathMax(1,last-look+1);
   if(last<1) return;

   const bool aboveNow = (close[last]>lvl);

   for(int i=first;i<=last;i++)
     {
      if(low[i]<=lvl && high[i]>=lvl)
         touches++;
      if(i>first)
        {
         const bool a0 = (close[i-1]>lvl), a1 = (close[i]>lvl);
         if(a0!=a1)
           {
            through    = true;
            sinceCross = last-i;
            backInside = (a1!=aboveNow) ? false : backInside;
           }
        }
     }

   //--- "failed" means it crossed and then crossed BACK: the side price
   //--- closed on now is the side it started the window on.
   if(through && sinceCross>=0)
     {
      const bool startAbove = (close[first]>lvl);
      backInside = (startAbove == aboveNow);
     }
  }

string ReadSide(const double px,const double lvl) { return(px>lvl ? "above" : "below"); }

void ReadBuild(const int rates_total,const datetime &time[],const double &high[],
               const double &low[],const double &close[])
  {
   //--- the incumbent is remembered BEFORE the reset. For a round the
   //--- reset came first and the hysteresis below compared against an
   //--- empty name - it never once held a level.
   const string prevKey = g_rd_key;
   g_rd_line1 = ""; g_rd_line2 = ""; g_rd_key = "";
   g_rd_state = QKL_R_NONE;

   //--- When the read is ASKED for and cannot be produced, say why once.
   //---
   //--- This is not a diagnostic left behind. It is the fault this
   //--- product spent ten rounds removing from everything else and then
   //--- shipped inside its newest family: a panel that shows nothing and
   //--- explains nothing. Three rounds went into "the read is invisible"
   //--- and the answer was that its own switch was off - which the
   //--- product could have said from the first second.
   //---
   //--- Silent when the switch is simply off. That is a choice, not a
   //--- fault, and software that argues with a switch is worse than
   //--- software that says nothing.
   //--- ABOVE D1 THE READ IS SILENT, and says so once.
   //---
   //--- Its levels are daily constructions and its distances are in
   //--- daily ATR. On a weekly chart "yesterday\'s high, closed back
   //--- below two bars ago" means two WEEKS ago for a level called
   //--- yesterday, and the thirty-bar window is thirty months on a
   //--- monthly chart. The sentences are not wrong on those charts;
   //--- they are impossible. The Camarilla family already stops there
   //--- for the same reason, and this borrows its rule.
   if(InpShowRead && PeriodSeconds(_Period)>PeriodSeconds(PERIOD_D1))
     {
      static bool saidTf = false;
      if(!saidTf)
        {
         saidTf = true;
         Print("Quant Key Levels: the read is off above D1 - its levels are daily and "
               "its distances are in daily ATR, so on a weekly or monthly chart its "
               "sentences would not mean anything. It comes back on D1 and below.");
        }
      return;
     }

   if(InpShowRead)
     {
      string why = "";
      if(g_lv_n<=0)          why = "no levels are switched on for it to read";
      else if(rates_total<6) why = "not enough bars on this chart yet";
      else if(ReadDailyAtr()<=0.0)
         why = "the daily history for this symbol has not arrived yet";
      else if(SymbolInfoDouble(_Symbol,SYMBOL_BID)<=0.0)
         why = "no price for this symbol yet";

      static string saidWhy = "";
      if(why!=saidWhy)
        {
         saidWhy = why;
         if(StringLen(why)>0)
            Print("Quant Key Levels: the read has nothing to show - ",why,".");
        }
     }

   if(!InpShowRead || g_lv_n<=0 || rates_total<6)
      return;

   const double atr = ReadDailyAtr();
   if(atr<=0.0)
      return;

   const double px = SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(px<=0.0)
      return;

   const int dg = (int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);

   //--- The level that matters: nearest, with family weight breaking ties
   //--- AND HYSTERESIS, which is not a refinement - it is the fix for a
   //--- live fault.
   //---
   //--- With several levels stacked inside a fifth of an ATR, and the
   //--- panel reporting exactly that, the nearest one flips to a
   //--- different member of the stack on almost every refresh. Two
   //--- things followed. The read changed its reference every three
   //--- seconds, which no desk does. And because a changed reference
   //--- counts as a new situation, the typewriter restarted every three
   //--- seconds and NEVER REACHED THE END OF THE SENTENCE - which is
   //--- what "half the panel is blank" was.
   //---
   //--- So the incumbent keeps the job unless a challenger is clearly
   //--- better: 15 percent closer, or a heavier family at the same
   //--- distance. Ties stop being decided by the third decimal of a
   //--- price that is still moving.
   int    best = -1;
   double bestScore = 0.0, bestD = 0.0;
   for(int i=0;i<g_lv_n;i++)
     {
      const double d = MathAbs(px-g_lv_price[i])/atr;
      const double score = d - (g_lv_w[i]*0.012);
      if(best<0 || score<bestScore) { best=i; bestScore=score; bestD=d; }
     }
   if(best<0) return;

   if(StringLen(prevKey)>0)
     {
      for(int i=0;i<g_lv_n;i++)
        {
         if(g_lv_name[i]!=prevKey)
            continue;
         const double dHold = MathAbs(px-g_lv_price[i])/atr;
         //--- the incumbent stays unless it is beaten by a clear margin
         if(bestD > dHold*0.85)
           {
            best  = i;
            bestD = dHold;
           }
         break;
        }
     }

   const string nm = g_lv_name[best];
   const double lv = g_lv_price[best];
   g_rd_key = nm;

   //--- how many other levels sit right on top of it
   //--- Names are listed WHOLE or not at all. The first version appended
   //--- while the string was under 24 characters, which let the last name
   //--- start inside the budget and finish outside it - the panel printed
   //--- "LONDON CLOSE P TC NEW Y". A level called NEW Y does not exist,
   //--- and a readout that invents one is worse than one that says how
   //--- many it left out.
   int cluster = 0, listed = 0;
   string clusterNames = "";
   for(int i=0;i<g_lv_n;i++)
     {
      if(i==best) continue;
      if(MathAbs(g_lv_price[i]-lv)/atr <= 0.15)
        {
         cluster++;
         const string add = (StringLen(clusterNames)>0 ? " " : "") + g_lv_name[i];
         if(StringLen(clusterNames)+StringLen(add) <= 34)
           {
            clusterNames += add;
            listed++;
           }
        }
     }
   if(cluster>listed)
      clusterNames += " +"+IntegerToString(cluster-listed)+" more";

   int touches=0, sinceCross=-1; bool through=false, backInside=false;
   ReadInteraction(lv,(int)MathMax(5,InpReadBars),high,low,close,rates_total,
                   touches,through,backInside,sinceCross);

   //--- the level's own description, used by every sentence below
   //--- THE SECOND LINE IS NOT A MEASUREMENT.
   //---
   //--- The first line is what happened, with its number. The second is
   //--- how a desk reads it - "that level is supply on the way back up"
   //--- is a convention, widespread and sensible, and still a claim
   //--- about behaviour rather than an observation. This product labels
   //--- every other inference it makes: an R it had to estimate says
   //--- ATR estimate, an offset it could not measure says NOT MEASURED,
   //--- a manual one says manual. Dimming the colour is not a label -
   //--- grey text does not say "this is a reading convention".
   //---
   //--- So it says so, in a word, every time.
   const string CONV = "Convention: ";

   const string mean = LvlMeaning(nm);
   const string what = (StringLen(mean)>0) ? (nm+", "+mean+",") : nm;
   const string note = LvlNote(nm);

   const string sd = ReadSide(px,lv);
   const string lp = DoubleToString(lv,dg);
   const string dd = DoubleToString(bestD,2);

   //--- classify, most notable first
   if(through && backInside && sinceCross<=(int)MathMax(5,InpReadBars/3))
     {
      g_rd_state = QKL_R_FAILED;
      g_rd_line1 = "Failed at "+what+" "+lp+". Traded through it and closed back "+sd+
                   ", "+IntegerToString(sinceCross+1)+" bars ago.";
      g_rd_line2 = CONV + ((sd=="below")
                 ? "the break did not hold - a level broken and reclaimed is read as "
                   "demand on the way back down, not a ceiling. "+note
                 : "the break did not hold - a level broken and reclaimed is read as "
                   "supply on the way back up, not a floor. "+note);
     }
   else if(bestD<=0.10)
     {
      g_rd_state = QKL_R_PINNED;
      g_rd_line1 = "Pinned to "+what+" "+lp+", "+dd+" ATR off it.";
      g_rd_line2 = (touches>1)
                 ? IntegerToString(touches)+" touches in the last "+
                   IntegerToString((int)MathMax(5,InpReadBars))+" bars and no close through. "
                   "Price is being worked against it, not away from it. "+CONV+note
                 : "First test in the window, no close through it yet. "+CONV+note;
     }
   else if(through && !backInside)
     {
      g_rd_state = QKL_R_RECLAIMED;
      g_rd_line1 = "Through "+what+" "+lp+", holding "+sd+" it for "+
                   IntegerToString(sinceCross+1)+" bars.";
      g_rd_line2 = CONV+"a level taken and held is read as the reference on this side "
                   "until price closes back through it. "+note;
     }
   else if(bestD<=0.35)
     {
      g_rd_state = QKL_R_PRESSING;
      g_rd_line1 = "Pressing "+what+" "+lp+" from "+sd+", "+dd+" ATR away.";
      g_rd_line2 = "Inside a third of a daily range of it. "+CONV+
                   "this distance is where a level starts to matter. "+note;
     }
   else if(bestD>=0.60)
     {
      g_rd_state = QKL_R_OPENAIR;
      g_rd_line1 = "Open air. Nearest is "+what+" "+lp+", "+dd+" ATR "+
                   (px>lv ? "below" : "above")+".";
      g_rd_line2 = "No reference within 0.60 ATR either way. Nothing here is "
                   "defending a price.";
     }
   else
     {
      //--- The band between PRESSING and OPEN AIR had its own sentences
      //--- and no name, so a buyer met a line the manual never mentions.
      g_rd_state = QKL_R_BETWEEN;
      g_rd_line1 = "Between references. Nearest is "+what+" "+lp+", "+dd+" ATR "+
                   (px>lv ? "below" : "above")+".";
      g_rd_line2 = "Mid range against the level set. The edges are where the work is. "+note;
     }

   //--- confluence outranks the second line: several levels in one place
   //--- is the thing a desk would actually say out loud
   g_rd_conf = (cluster>0 && bestD<=0.40);
   if(g_rd_conf)
     {
      //--- the state word keeps the situation; only the second line and
      //--- a suffix on the header carry the stack
      if(g_rd_state==QKL_R_PRESSING)
         g_rd_state = QKL_R_CONFLUENCE;        // nothing better to say
      g_rd_line2 = IntegerToString(cluster+1)+" levels stacked inside 0.15 ATR here - "+
                   nm+" "+clusterNames+". One price doing several jobs.";
     }

   //--- how long this has been true, which is what makes it a read
   //--- rather than a snapshot
   if(g_rd_state!=g_rd_prev)
     {
      g_rd_prev  = g_rd_state;
      g_rd_since = (rates_total>2) ? time[rates_total-2] : 0;
      g_rd_bars  = 0;
     }
   else if(rates_total>2 && time[rates_total-2]>g_rd_since)
     {
      g_rd_bars++;
      g_rd_since = time[rates_total-2];
     }
  }

//+------------------------------------------------------------------+
//| FAMILY 10 - MULTI SYMBOL PROXIMITY                                |
//|                                                                   |
//| For each symbol: the previous daily bar gives the Camarilla pair   |
//| that is actually traded, the previous day high and low, and the    |
//| central pivot range. The nearest of those to the current price is  |
//| reported, and the distance is divided by the symbol's own daily    |
//| ATR so that two rows can be compared.                             |
//|                                                                   |
//| What it will NOT do:                                              |
//|                                                                   |
//| It does not add anything to Market Watch. A symbol that is not     |
//| selected is skipped and said to be skipped, because quietly        |
//| changing the trader's Market Watch to make a readout look complete |
//| is not this product's business.                                    |
//|                                                                   |
//| It does not invent a row. A symbol whose daily history has not     |
//| arrived yet shows as waiting and is retried, the same way the      |
//| Camarilla history is - a number that is not there is not a zero.   |
//+------------------------------------------------------------------+
#define QKL_SCAN_MAX 32

string   g_sc_sym  [QKL_SCAN_MAX];
string   g_sc_lvl  [QKL_SCAN_MAX];
double   g_sc_dist [QKL_SCAN_MAX];   // in daily ATR
double   g_sc_price[QKL_SCAN_MAX];
int      g_sc_n    = 0;
int      g_sc_skip = 0;              // not selected in Market Watch
int      g_sc_wait = 0;              // history not here yet
datetime g_sc_last = 0;

//--- The symbols to look at: the input list if there is one, the trader's
//--- own Market Watch if there is not.
int ScanSymbolList(string &out[])
  {
   int cap = (int)MathMax(1,MathMin(QKL_SCAN_MAX,InpScanMax));
   int n   = 0;
   ArrayResize(out,cap);

   if(StringLen(InpScanSymbols)>0)
     {
      string parts[];
      int k = StringSplit(InpScanSymbols,',',parts);
      for(int i=0;i<k && n<cap;i++)
        {
         string s = parts[i];
         StringTrimLeft(s); StringTrimRight(s);
         if(StringLen(s)>0)
            out[n++] = s;
        }
     }
   else
     {
      int total = SymbolsTotal(true);           // true = Market Watch only
      for(int i=0;i<total && n<cap;i++)
         out[n++] = SymbolName(i,true);
     }
   ArrayResize(out,n);
   return(n);
  }

//--- Wilder-free plain ATR over completed daily bars. Plain is right
//--- here: this is a scale to divide by, not a signal, and a scale that
//--- matches what the eye calls "a day's range" is the useful one.
//--- FOURTEEN DAYS OF TRUE RANGE on a series array, d[0] = today's
//--- running bar. The previous close of bar i is d[i+1].close. For a
//--- round every copy of this loop read d[i-1] - the NEXT day - and at
//--- i=1 that is today's live bar: the "daily" ATR moved on every tick,
//--- and each day was measured against the day after it. Three copies
//--- carried the same mistake (scanner, read, CPR); one function now,
//--- and it never touches d[0]. Needs have >= n+2, so five bars for the
//--- three-day minimum.
double DailyAtrSeries(const MqlRates &d[],const int have)
  {
   const int n = (int)MathMin(14,have-2);
   if(n<3) return(0.0);
   double sum = 0.0;
   for(int i=1;i<=n;i++)
      sum += MathMax(d[i].high,d[i+1].close) - MathMin(d[i].low,d[i+1].close);
   return(sum/n);
  }

void ScanRun()
  {
   if(!InpShowScan)
     {
      g_sc_n = 0;
      return;
     }
   if(g_sc_last>0 && TimeCurrent()-g_sc_last < (int)MathMax(5,InpScanSecs))
      return;
   g_sc_last = TimeCurrent();

   string syms[];
   int ns = ScanSymbolList(syms);

   g_sc_n = 0; g_sc_skip = 0; g_sc_wait = 0;

   for(int i=0;i<ns && g_sc_n<QKL_SCAN_MAX;i++)
     {
      const string s = syms[i];

      //--- never touched: SymbolSelect is not called anywhere here
      if(!SymbolInfoInteger(s,SYMBOL_SELECT))
        { g_sc_skip++; continue; }

      MqlRates d[];
      ArraySetAsSeries(d,true);
      int have = CopyRates(s,PERIOD_D1,0,20,d);
      if(have<5)
        { g_sc_wait++; continue; }

      const double atr = DailyAtrSeries(d,have);
      if(atr<=0.0)
        { g_sc_wait++; continue; }

      //--- No quote yet - the market is closed, or the terminal has just
      //--- started and this symbol has not ticked - is not "waiting for
      //--- history": the history is here. The last daily close stands in
      //--- for the bid; it is the price the symbol will reopen near.
      double bid = SymbolInfoDouble(s,SYMBOL_BID);
      if(bid<=0.0)
         bid = d[0].close;
      if(bid<=0.0)
        { g_sc_wait++; continue; }

      const double H = d[1].high, L = d[1].low, C = d[1].close;
      if(H<=0.0 || L<=0.0 || H<L)
        { g_sc_wait++; continue; }

      KLCamSet cs;
      CamCompute(H,L,C,cs);

      const double Pv = (H+L+C)/3.0;
      const double BC = (H+L)/2.0;
      const double TC = Pv + (Pv-BC);

      string names[9];  double vals[9];
      names[0]="H4";  vals[0]=cs.h4;
      names[1]="H3";  vals[1]=cs.h3;
      names[2]="L3";  vals[2]=cs.l3;
      names[3]="L4";  vals[3]=cs.l4;
      names[4]="PDH"; vals[4]=H;
      names[5]="PDL"; vals[5]=L;
      names[6]="P";   vals[6]=Pv;
      names[7]="TC";  vals[7]=TC;
      names[8]="BC";  vals[8]=BC;

      int    best = -1;
      double bd   = 0.0;
      for(int k=0;k<9;k++)
        {
         if(vals[k]<=0.0) continue;
         double dd = MathAbs(bid-vals[k])/atr;
         if(best<0 || dd<bd) { best=k; bd=dd; }
        }
      if(best<0)
        { g_sc_wait++; continue; }

      g_sc_sym  [g_sc_n] = s;
      g_sc_lvl  [g_sc_n] = names[best];
      g_sc_dist [g_sc_n] = bd;
      g_sc_price[g_sc_n] = vals[best];
      g_sc_n++;
     }

   //--- nearest first, which is the only order this list can be read in
   for(int a=0;a<g_sc_n-1;a++)
      for(int b=a+1;b<g_sc_n;b++)
         if(g_sc_dist[b]<g_sc_dist[a])
           {
            double td=g_sc_dist[a]; g_sc_dist[a]=g_sc_dist[b]; g_sc_dist[b]=td;
            double tp=g_sc_price[a]; g_sc_price[a]=g_sc_price[b]; g_sc_price[b]=tp;
            string ts=g_sc_sym[a]; g_sc_sym[a]=g_sc_sym[b]; g_sc_sym[b]=ts;
            string tl=g_sc_lvl[a]; g_sc_lvl[a]=g_sc_lvl[b]; g_sc_lvl[b]=tl;
           }
  }

//+------------------------------------------------------------------+
//| THE PROXIMITY PANEL                                               |
//|                                                                   |
//| It began as eight lines of monospaced text and read as eight lines |
//| of monospaced text: the heading floated above nothing in           |
//| particular, and one nine-character symbol pushed its own row out   |
//| of step with the rest. Padding strings is not a column - it is a   |
//| column that works until the widest thing changes.                  |
//|                                                                   |
//| So the widths are MEASURED off the content, every cell is its own  |
//| object at its own x, and the heading sits at the same x as the     |
//| column it names. A plate behind it separates the panel from the    |
//| candles, blended toward the chart's own background rather than     |
//| painted over it, because MetaTrader has no alpha channel and a     |
//| solid block on a chart is worse than no block at all.              |
//|                                                                   |
//| Standard 11 throughout: every object anchors CORNER_LEFT_UPPER and |
//| the corner input decides only the origin.                          |
//+------------------------------------------------------------------+
int g_sc_x = 0, g_sc_y = 0, g_sc_w = 0, g_sc_h = 0;   // where the panel is
bool g_sc_dragging = false;
int  g_sc_grabX = 0, g_sc_grabY = 0;
bool g_sc_placed = false;                              // dragged, so remembered

string ScanPosGV(const string tag)
  {
   //--- Keyed on the SYMBOL only, not on symbol and timeframe.
   //---
   //--- Per symbol is the right grain: it is the same instrument and the
   //--- same chart, and a panel that jumps because the timeframe changed
   //--- is a panel that has to be put back every time. Two charts of one
   //--- symbol sharing a spot is not a loss - they are the same market.
   return("QKL_scan_"+tag+"_"+_Symbol);
  }

void ScanPosSave()
  {
   GlobalVariableSet(ScanPosGV("x"),g_sc_x);
   GlobalVariableSet(ScanPosGV("y"),g_sc_y);
   GlobalVariableSet(ScanPosGV("on"),1.0);

   static ulong lastFlushS = 0;                // see ReadPosSave
   const ulong nowS = GetTickCount64();
   if(lastFlushS==0 || nowS-lastFlushS>800)
     {
      lastFlushS = nowS;
      GlobalVariablesFlush();
     }
   g_sc_placed = true;
  }

void ScanPosLoad()
  {
   g_sc_placed = (GlobalVariableCheck(ScanPosGV("on")) &&
                  GlobalVariableGet(ScanPosGV("on"))>0.5);
   if(!g_sc_placed)
      return;
   g_sc_x = (int)GlobalVariableGet(ScanPosGV("x"));
   g_sc_y = (int)GlobalVariableGet(ScanPosGV("y"));
  }

//--- No alpha channel on chart objects, so "translucent" is a colour
//--- mixed toward the ground it sits on. 82 percent reads as a plate
//--- that is clearly there without hiding the candles under it.
color ScanBlend(const color c,const color ground,const int pct)
  {
   const int p = (int)MathMax(0,MathMin(100,pct));
   const int r = (((int)c        & 0xFF)*p + ((int)ground        & 0xFF)*(100-p))/100;
   const int g = ((((int)c >> 8) & 0xFF)*p + (((int)ground >> 8) & 0xFF)*(100-p))/100;
   const int b = ((((int)c >>16) & 0xFF)*p + (((int)ground >>16) & 0xFF)*(100-p))/100;
   return((color)(r | (g<<8) | (b<<16)));
  }

//+------------------------------------------------------------------+
//| THE 63 CHARACTER WALL                                             |
//|                                                                   |
//| A chart object's text field holds 63 characters. Past that the    |
//| terminal keeps the first 63 and drops the rest, silently, with no  |
//| error and no clue that anything was lost.                         |
//|                                                                   |
//| It took three rounds to see because it does not look like a limit. |
//| It looks like a bug in whatever produced the string: a sentence    |
//| cut mid-word, a level called "NEW Y", a warning that stops before  |
//| it says what is at risk. Three different strings from three        |
//| different code paths all ended at exactly 63 characters, and that  |
//| is the only reason it was ever identified.                        |
//|                                                                   |
//| So no panel text is ever set directly again. Everything goes       |
//| through a splitter, and the checker below refuses to build if a    |
//| literal anywhere could reach the wall.                            |
//+------------------------------------------------------------------+
#define QKL_TEXT_MAX 63

//--- Split on a word boundary at or before the wall. Returns the head
//--- and leaves the tail in the second argument.
string TextHead(const string s,string &tail)
  {
   tail = "";
   if(StringLen(s)<=QKL_TEXT_MAX)
      return(s);

   //--- The split point is a space when there is one, and the space itself
   //--- is consumed. When there is NONE in the second half - one long
   //--- unbroken symbol name, say - the cut is hard, and then nothing may
   //--- be consumed: cut+1 would swallow the character sitting exactly on
   //--- the boundary and the two halves would no longer rebuild the whole.
   int  cut     = QKL_TEXT_MAX;
   bool onSpace = false;
   for(int i=QKL_TEXT_MAX;i>QKL_TEXT_MAX/2;i--)
     {
      if(StringGetCharacter(s,i)==' ')
        {
         cut = i; onSpace = true;
         break;
        }
     }
   tail = StringSubstr(s,onSpace ? cut+1 : cut);
   return(StringSubstr(s,0,cut));
  }

int ScanTextW(const string s,const int fs)
  {
   uint w = 0, h = 0;                          // TextGetSize takes uint&
   TextSetFont("Consolas",-fs*10,FW_NORMAL,0);
   TextGetSize(s,w,h);
   return((int)w);
  }

void ScanCell(const string id,const int x,const int y,const string txt,
              const color clr,const int fs,const bool rightAlign,const string tip)
  {
   const string nm = QKL_PREFIX+"SC_"+id;
   if(ObjectFind(0,nm)<0)
      ObjectCreate(0,nm,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,nm,OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,    rightAlign ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE, y);
   ObjectSetString (0,nm,OBJPROP_TEXT,      txt);
   ObjectSetString (0,nm,OBJPROP_FONT,      "Consolas");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,  fs);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,     clr);
   ObjectSetInteger(0,nm,OBJPROP_BACK,      false);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,    true);
   ObjectSetString (0,nm,OBJPROP_TOOLTIP,   tip);
  }

void ReadCell(const string id,const int x,const int y,const string txt,
              const color clr,const int fs,const string tip)
  {
   const string nm = QKL_PREFIX+"RD_"+id;

   //--- Nothing to say means NO OBJECT, not an object holding "".
   //--- Before the typing starts every body line is empty, and empty
   //--- labels left sitting there show their previous contents until
   //--- the first character lands - a stack of stale lines that vanish
   //--- the moment the read begins, which is exactly backwards.
   if(StringLen(txt)==0)
     {
      ObjectDelete(0,nm);
      return;
     }

   if(ObjectFind(0,nm)<0) ObjectCreate(0,nm,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,nm,OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE, y);
   ObjectSetString (0,nm,OBJPROP_TEXT,      txt);
   ObjectSetString (0,nm,OBJPROP_FONT,      "Consolas");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,  fs);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,     clr);
   ObjectSetInteger(0,nm,OBJPROP_BACK,      false);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,    true);
   ObjectSetString (0,nm,OBJPROP_TOOLTIP,   tip);
  }

void ScanWipe()
  {
   ObjectsDeleteAll(0,QKL_PREFIX+"SC_");
   ObjectDelete(0,QKL_PREFIX+"SCBG");
   ObjectDelete(0,QKL_PREFIX+"SCBAR");
  }

void ScanDraw()
  {
   if(!InpShowScan || g_sc_n<=0)
     {
      ScanWipe();
      g_sc_w = 0; g_sc_h = 0;
      return;
     }

   const int rows = (int)MathMax(1,MathMin(InpScanRows,g_sc_n));
   const int fs   = (int)MathMax(7,InpLabelFontSize);
   const int lh   = fs+8;
   const int pad  = 10;

   //--- In the Strategy Tester only the tested symbol is loaded, so a
   //--- readout sold as "sixteen symbols" shows one row. That is the
   //--- tester, not the product, and the plate says so itself - the same
   //--- sentence the offset tag carries. In the tester it is the ONLY
   //--- note: the skip and wait counts would be explaining the same
   //--- thing a second time, and the two together pass the 63-character
   //--- wall of a chart object.
   const bool tester = (MQLInfoInteger(MQL_TESTER)!=0);
   const bool note = (tester || g_sc_skip>0 || g_sc_wait>0);
   string noteTxt = "";
   if(tester)
      noteTxt = "tester: only the tested symbol is loaded";
   else
     {
      if(g_sc_skip>0) noteTxt += IntegerToString(g_sc_skip)+" not in Market Watch";
      if(g_sc_skip>0 && g_sc_wait>0) noteTxt += "   ";
      if(g_sc_wait>0) noteTxt += IntegerToString(g_sc_wait)+" waiting for history";
     }

   //--- MEASURED, not padded. The widest symbol decides the column, so a
   //--- nine character name cannot push its own row out of step.
   int wSym = ScanTextW("SYMBOL",fs), wLvl = ScanTextW("LEVEL",fs), wVal = ScanTextW("ATR",fs);
   for(int i=0;i<rows;i++)
     {
      wSym = (int)MathMax(wSym,ScanTextW(g_sc_sym[i],fs));
      wLvl = (int)MathMax(wLvl,ScanTextW(g_sc_lvl[i],fs));
      wVal = (int)MathMax(wVal,ScanTextW(DoubleToString(g_sc_dist[i],2),fs));
     }
   const int gap  = ScanTextW("nn",fs);
   const int wMk  = ScanTextW("<<",fs);
   const int body = wSym+gap+wLvl+gap+wVal+gap+wMk;
   const int wNote = note ? ScanTextW(noteTxt,fs) : 0;
   const int W = (int)MathMax(body,wNote) + pad*2;
   const int H = lh*(rows+2) + (note ? lh : 0) + pad*2;

   const int cw = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   const int ch = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);

   //--- a dragged position wins; otherwise the corner input places it
   int ox, oy;
   if(g_sc_placed)
     {
      ox = g_sc_x; oy = g_sc_y;
     }
   else
     {
      //--- THE RIGHT MARGIN BELONGS TO THE LABEL COLUMN. Every level's
      //--- label is written at the right edge, at that level's price -
      //--- so at any height of the right margin there can be a label,
      //--- and a plate parked there sits on some of them whenever price
      //--- is in its band. This shipped at bottom right for as long as
      //--- the readout was off by default; the day it went on by default
      //--- it acquired that neighbour. Bottom left by default: the only
      //--- corner with nothing of this product's in it (top left holds
      //--- the offset tag and the read), and the plate stops one text
      //--- line above the time scale. The right corners remain a choice,
      //--- and are the user's to make.
      ox = 8; oy = fs*2+26;
      if(InpScanCorner==QKL_CORNER_TR) { ox = cw-W-8; }
      if(InpScanCorner==QKL_CORNER_BL) { oy = ch-H-BottomGap(fs); }
      if(InpScanCorner==QKL_CORNER_BR) { ox = cw-W-8; oy = ch-H-BottomGap(fs); }
     }
   if(ox<0) ox = 0;
   if(oy<0) oy = 0;
   if(ox>cw-40) ox = (int)MathMax(0,cw-40);      // never dragged fully off
   if(oy>ch-24) oy = (int)MathMax(0,ch-24);

   g_sc_x = ox; g_sc_y = oy; g_sc_w = W; g_sc_h = H;

   const color ground = (color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   const color plate  = ScanBlend(InpColScanPlate,ground,InpScanOpacity);
   const color bar    = ScanBlend(InpColScanPlate,InpColScanHead,88);

   const string tip =
      "How far each symbol is from its nearest key level, in that symbol's OWN "
      "daily ATR - so a gold row and a EURUSD row can be read against each other. "
      "0.05 means price is on the level, 1.00 a full average day away.\n"
      "Nine levels per symbol, all from its previous completed daily bar: the four "
      "traded Camarilla levels, the previous day high and low, and the three "
      "central pivot range lines.\n"
      "Symbols come from the input list, or from Market Watch when the list is "
      "empty. Nothing is ever added to Market Watch to fill this out.\n"
      "Drag the title bar to move the panel. Where you put it is remembered per "
      "symbol and timeframe.";

   //--- plate, then title bar, then the cells
   const string bg = QKL_PREFIX+"SCBG";
   if(ObjectFind(0,bg)<0) ObjectCreate(0,bg,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,bg,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,bg,OBJPROP_XDISTANCE,ox);
   ObjectSetInteger(0,bg,OBJPROP_YDISTANCE,oy);
   ObjectSetInteger(0,bg,OBJPROP_XSIZE,W);
   ObjectSetInteger(0,bg,OBJPROP_YSIZE,H);
   ObjectSetInteger(0,bg,OBJPROP_BGCOLOR,plate);
   ObjectSetInteger(0,bg,OBJPROP_COLOR,ScanBlend(InpColScanHead,ground,45));
   ObjectSetInteger(0,bg,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,bg,OBJPROP_BACK,false);
   ObjectSetInteger(0,bg,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,bg,OBJPROP_HIDDEN,true);
   ObjectSetString (0,bg,OBJPROP_TOOLTIP,tip);

   const string tb = QKL_PREFIX+"SCBAR";
   if(ObjectFind(0,tb)<0) ObjectCreate(0,tb,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,tb,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,tb,OBJPROP_XDISTANCE,ox);
   ObjectSetInteger(0,tb,OBJPROP_YDISTANCE,oy);
   ObjectSetInteger(0,tb,OBJPROP_XSIZE,W);
   ObjectSetInteger(0,tb,OBJPROP_YSIZE,lh+pad);
   ObjectSetInteger(0,tb,OBJPROP_BGCOLOR,bar);
   ObjectSetInteger(0,tb,OBJPROP_COLOR,bar);
   ObjectSetInteger(0,tb,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,tb,OBJPROP_BACK,false);
   ObjectSetInteger(0,tb,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,tb,OBJPROP_HIDDEN,true);
   ObjectSetString (0,tb,OBJPROP_TOOLTIP,
                    InpScanDrag ? "Drag to move. The position is remembered."
                                : tip);

   //--- column x positions, shared by the heads and every row
   const int xSym = ox+pad;
   const int xLvl = xSym+wSym+gap;
   const int xVal = xLvl+wLvl+gap+wVal;          // right aligned
   const int xMk  = xVal+gap;

   int y = oy+pad;
   ScanCell("title",xSym,y,"NEAREST LEVEL",InpColScanHead,fs,false,tip);
   ScanCell("unit",ox+W-pad,y,"in daily ATR",InpColScanFar,fs,true,tip);
   y += lh+pad/2;

   ScanCell("hSym",xSym,y,"SYMBOL",InpColScanFar,fs,false,tip);
   ScanCell("hLvl",xLvl,y,"LEVEL", InpColScanFar,fs,false,tip);
   ScanCell("hVal",xVal,y,"ATR",   InpColScanFar,fs,true, tip);
   y += lh;

   for(int i=0;i<rows;i++)
     {
      const bool  on = (g_sc_dist[i]<=0.25);
      const color c  = on ? InpColScanNear : InpColScanFar;
      const string s = IntegerToString(i);
      const string rt = g_sc_sym[i]+" nearest level "+g_sc_lvl[i]+" at "+
             DoubleToString(g_sc_price[i],(int)SymbolInfoInteger(g_sc_sym[i],SYMBOL_DIGITS))+
             ", "+DoubleToString(g_sc_dist[i],2)+" daily ATR away.";

      ScanCell("s"+s,xSym,y,g_sc_sym[i],c,fs,false,rt);
      ScanCell("l"+s,xLvl,y,g_sc_lvl[i],c,fs,false,rt);
      ScanCell("v"+s,xVal,y,DoubleToString(g_sc_dist[i],2),c,fs,true,rt);
      ScanCell("m"+s,xMk ,y,(on ? "<<" : " "),c,fs,false,rt);
      y += lh;
     }

   if(note)
      ScanCell("note",xSym,y,noteTxt,InpColScanFar,fs,false,
               tester ?
               "In the Strategy Tester only the tested symbol is loaded, so the "
               "readout has one symbol to read and this is expected. On a live "
               "chart it reads every symbol in your list, or in Market Watch." :
               "These symbols are not in the list above. One that is not selected in "
               "Market Watch has no history to read and this product will not select "
               "it for you; one still downloading is retried on the next scan.");

   //--- rows that are no longer needed
   for(int i=rows;i<QKL_SCAN_MAX;i++)
     {
      const string s = IntegerToString(i);
      ObjectDelete(0,QKL_PREFIX+"SC_s"+s); ObjectDelete(0,QKL_PREFIX+"SC_l"+s);
      ObjectDelete(0,QKL_PREFIX+"SC_v"+s); ObjectDelete(0,QKL_PREFIX+"SC_m"+s);
     }
   if(!note)
      ObjectDelete(0,QKL_PREFIX+"SC_note");
  }

//+------------------------------------------------------------------+
//| The read, on the chart.                                           |
//|                                                                   |
//| Two lines and a state word, on the same plate machinery the        |
//| proximity panel uses. It sits under that panel when both are on.   |
//+------------------------------------------------------------------+
//--- One step of typing. Returns true while there is more to reveal.
bool ReadTypeStep()
  {
   if(!InpReadType)
     {
      g_rd_shown = 32767;
      g_rd_typing = false;
      return(false);
     }

   int total = 0;
   for(int i=0;i<g_rd_wrapN;i++)
      total += StringLen(g_rd_wrap[i]);
   if(total<=0)
      total = StringLen(g_rd_t1)+StringLen(g_rd_t2);
   if(g_rd_shown>=total)
     {
      g_rd_typing = false;
      return(false);
     }

   const ulong now = GetTickCount64();
   const ulong gap = (ulong)MathMax(10,MathMin(400,InpReadTypeMs));
   if(g_rd_lastStep>0 && now-g_rd_lastStep<gap)
      return(true);
   g_rd_lastStep = now;

   g_rd_shown += (int)MathMax(1,MathMin(12,InpReadTypeChars));
   if(g_rd_shown>=total)
     {
      g_rd_shown = total;
      g_rd_typing = false;
     }
   return(g_rd_typing);
  }

//--- The visible slice of a line, given how much has been revealed.
string ReadSlice(const string s,const int before,const int shown,bool &caretHere)
  {
   caretHere = false;
   if(!InpReadType) return(s);
   const int avail = shown-before;
   if(avail<=0) return("");
   if(avail>=StringLen(s)) return(s);
   caretHere = true;
   return(StringSubstr(s,0,avail));
  }

//--- Retarget when the sentence changes, which is the only time the
//--- typing should start over.
//--- Retype when the SITUATION changes. Not when the text changes.
//---
//--- That distinction is the whole fix. The sentences carry live
//--- numbers - "0.04 ATR off it" - so the text differs on almost every
//--- refresh, and restarting the reveal whenever the text differed
//--- meant it started over every three seconds and NEVER FINISHED. The
//--- panel showed half a sentence forever, which is exactly how it was
//--- reported from the chart.
//---
//--- A new situation is worth retyping, because that is the moment a
//--- trader should look up. A third decimal moving is not: the numbers
//--- update in place, whole, the way a live readout should.
int    g_rd_typedState = -1;
string g_rd_typedKey   = "";

void ReadRetarget()
  {
   //--- The STATE is the trigger. The key is held steady by hysteresis
   //--- now, but making the trigger depend on it at all was the second
   //--- half of the same fault: a tie-break is not a situation.
   const bool newSituation = (g_rd_state!=g_rd_typedState);

   if(newSituation)
     {
      g_rd_typedState = g_rd_state;
      g_rd_typedKey   = g_rd_key;
      g_rd_t1 = g_rd_line1;
      g_rd_t2 = g_rd_line2;
      g_rd_shown  = InpReadType ? 0 : 32767;
      g_rd_typing = InpReadType;
      g_rd_lastStep = 0;

      //--- the previous read goes NOW, not when the first character of
      //--- the next one happens to overwrite it
      for(int i=0;i<QKL_RD_LINES;i++)
         ObjectDelete(0,QKL_PREFIX+"RD_l"+IntegerToString(i));
      return;
     }

   //--- same situation: adopt the refreshed numbers without restarting.
   //--- If it is still typing, keep typing toward the new text; if it
   //--- had finished, stay finished.
   const bool wasDone = (!g_rd_typing);
   g_rd_t1 = g_rd_line1;
   g_rd_t2 = g_rd_line2;
   if(wasDone)
      g_rd_shown = 32767;
  }

string ReadPosGV(const string tag)
  {
   //--- Keyed on the SYMBOL only, not on symbol and timeframe.
   //---
   //--- Per symbol is the right grain: it is the same instrument and the
   //--- same chart, and a panel that jumps because the timeframe changed
   //--- is a panel that has to be put back every time. Two charts of one
   //--- symbol sharing a spot is not a loss - they are the same market.
   return("QKL_read_"+tag+"_"+_Symbol);
  }

void ReadPosSave()
  {
   GlobalVariableSet(ReadPosGV("x"),g_rd_x);
   GlobalVariableSet(ReadPosGV("y"),g_rd_y);
   GlobalVariableSet(ReadPosGV("on"),1.0);

   //--- MetaTrader keeps global variables in MEMORY and writes them out
   //--- on a clean shutdown. Without a flush the panel remembers where
   //--- it was put for exactly as long as the terminal happens to stay
   //--- open, which is not remembering.
   //---
   //--- Throttled, because this is called on every mouse move of a drag
   //--- and a disk write per pixel is not a feature. The VALUE is
   //--- always current; only the write to disk waits.
   static ulong lastFlush = 0;
   const ulong now = GetTickCount64();
   if(lastFlush==0 || now-lastFlush>800)
     {
      lastFlush = now;
      GlobalVariablesFlush();
     }
   g_rd_placed = true;
  }

void ReadPosLoad()
  {
   g_rd_placed = (GlobalVariableCheck(ReadPosGV("on")) &&
                  GlobalVariableGet(ReadPosGV("on"))>0.5);
   if(!g_rd_placed) return;
   g_rd_x = (int)GlobalVariableGet(ReadPosGV("x"));
   g_rd_y = (int)GlobalVariableGet(ReadPosGV("y"));
  }

//--- Wrapping.
//---
//--- Two reasons, and the second is the one that forced it. A hundred
//--- character strip is not a panel, it is a ticker taped across the
//--- chart. And both sentences were arriving cut at exactly 63
//--- characters each - two independent strings truncated at the same
//--- count, which no shared typing budget can produce. Rather than
//--- chase that through the terminal, the text is broken into short
//--- lines that never approach any such limit, which is what the panel
//--- should have been doing anyway.

//--- Whole words only. A read that hyphenates itself looks broken.
//--- One place that adds a line, so the ceiling is handled once. It was
//--- written twice - inside the word loop and again after it - and both
//--- copies dropped the overflow in silence.
void ReadWrapPush(const string line)
  {
   if(StringLen(line)==0)
      return;
   if(g_rd_wrapN<QKL_RD_LINES)
     {
      g_rd_wrap[g_rd_wrapN++] = line;
      return;
     }
   if(g_rd_wrapN<=0)
      return;
   string last = g_rd_wrap[g_rd_wrapN-1];
   if(StringLen(last)>=4 && StringSubstr(last,StringLen(last)-4)==" ...")
      return;                                  // already marked
   if(StringLen(last)>QKL_RD_WIDTH-4)
      last = StringSubstr(last,0,QKL_RD_WIDTH-4);
   g_rd_wrap[g_rd_wrapN-1] = last+" ...";
  }

void ReadWrap(const string a,const string b)
  {
   g_rd_wrapN = 0;
   for(int part=0;part<2;part++)
     {
      const string s = (part==0 ? a : b);
      if(StringLen(s)==0)
         continue;

      string words[];
      const int wn = StringSplit(s,' ',words);
      string line = "";

      for(int i=0;i<wn;i++)
        {
         if(StringLen(words[i])==0)
            continue;
         const string cand = (StringLen(line)==0) ? words[i] : line+" "+words[i];
         if(StringLen(cand)<=QKL_RD_WIDTH)
           {
            line = cand;
            continue;
           }
         ReadWrapPush(line);
         line = words[i];
        }
      ReadWrapPush(line);
     }
  }

string ReadStateWord()
  {
   if(g_rd_state==QKL_R_PINNED)     return("PINNED");
   if(g_rd_state==QKL_R_FAILED)     return("FAILED BREAK");
   if(g_rd_state==QKL_R_RECLAIMED)  return("HOLDING");
   if(g_rd_state==QKL_R_PRESSING)   return("PRESSING");
   if(g_rd_state==QKL_R_CONFLUENCE) return("CONFLUENCE");
   if(g_rd_state==QKL_R_OPENAIR)    return("OPEN AIR");
   if(g_rd_state==QKL_R_BETWEEN)    return("BETWEEN");
   return("");
  }

void ReadDraw()
  {
   const string bg = QKL_PREFIX+"RDBG";
   const string tb = QKL_PREFIX+"RDBAR";

   if(!InpShowRead || g_rd_state==QKL_R_NONE)
     {
      ObjectsDeleteAll(0,QKL_PREFIX+"RD_");
      ObjectDelete(0,bg); ObjectDelete(0,tb);
      g_rd_w = 0; g_rd_h = 0;
      return;
     }

   ReadRetarget();
   ReadWrap(g_rd_t1,g_rd_t2);

   const int fs  = (int)MathMax(7,InpLabelFontSize);
   const int lh  = fs+7;
   const int pad = 10;
   const int rows = (int)MathMax(1,g_rd_wrapN);

   const string head = "THE READ   "+_Symbol+"   "+ReadStateWord()+
                       ((g_rd_conf && g_rd_state!=QKL_R_CONFLUENCE) ? "  +CONFLUENCE" : "");

   //--- sized for the FULL wrapped text, so the frame never moves while
   //--- the typing runs
   int wide = ScanTextW(head,fs);
   for(int i=0;i<rows;i++)
      wide = (int)MathMax(wide,ScanTextW(g_rd_wrap[i],fs));

   const int W = wide + pad*2 + fs;
   const int H = lh*(rows+1) + pad*2 + 6;

   const int cw = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   const int ch = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);

   //--- Its OWN corner, top LEFT by default, below the offset tag's line.
   //---
   //--- It used to start directly under the proximity panel, which
   //--- sounded tidy and was not: that panel starts bottom right, so
   //--- the read landed below the bottom of the chart with only its
   //--- title bar showing. A first-time user meets a product whose
   //--- newest feature is a strip of header hanging off the edge, and
   //--- has no reason to guess there is a panel under it.
   //---
   //--- Standard 11 as everywhere else: the corner decides the ORIGIN,
   //--- every object still anchors CORNER_LEFT_UPPER. A dragged
   //--- position outranks the corner.
   int ox, oy;
   if(g_rd_placed)
     {
      ox = g_rd_x; oy = g_rd_y;
     }
   else
     {
      //--- Top left is shared with the offset tag, and the tag's
      //--- unmeasured state is the one object in this product that
      //--- cannot be switched off. Last round moved the read here and
      //--- left the tag here too, two pixels apart at the same x: a
      //--- panel that is a filled rectangle sat on the warning that
      //--- says "these levels may be on the wrong prices". So at top
      //--- left the read starts one tag line lower, whether or not the
      //--- tag is showing - a fixed gap is cheaper than a collision.
      const int tagLine = (int)MathMax(7,InpLabelFontSize-1)*2 + 10;
      ox = 8; oy = fs*2+26+tagLine;
      if(InpReadCorner==QKL_CORNER_TR) { ox = cw-W-8; oy = fs*2+26; }
      if(InpReadCorner==QKL_CORNER_BL) { oy = ch-H-BottomGap(fs); }
      if(InpReadCorner==QKL_CORNER_BR) { ox = cw-W-8; oy = ch-H-BottomGap(fs); }
     }
   if(ox<0) ox = 0;
   if(oy<0) oy = 0;
   if(ox>cw-40) ox = (int)MathMax(0,cw-40);
   if(oy>ch-24) oy = (int)MathMax(0,ch-24);
   g_rd_x = ox; g_rd_y = oy; g_rd_w = W; g_rd_h = H;

   const color ground = (color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   const color plate  = ScanBlend(InpColScanPlate,ground,InpScanOpacity);
   const color bar    = ScanBlend(InpColScanPlate,InpColReadKey,86);

   const string tip =
      "A running read of where price is against the levels on this chart, in daily ATR. "
      "It is a classifier, not a forecast: it measures the distance to every level, "
      "decides which of six situations that is, and prints the sentence for it with the "
      "real numbers in. Same inputs, same sentence, every time. "
      "There is no model, no prediction and no network here - nothing on this panel says "
      "where price is going, because nothing on a chart can. "
      "Drag the title bar to move it; where you put it is remembered.";

   if(ObjectFind(0,bg)<0) ObjectCreate(0,bg,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,bg,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,bg,OBJPROP_XDISTANCE,ox);
   ObjectSetInteger(0,bg,OBJPROP_YDISTANCE,oy);
   ObjectSetInteger(0,bg,OBJPROP_XSIZE,W);
   ObjectSetInteger(0,bg,OBJPROP_YSIZE,H);
   ObjectSetInteger(0,bg,OBJPROP_BGCOLOR,plate);
   ObjectSetInteger(0,bg,OBJPROP_COLOR,ScanBlend(InpColReadKey,ground,50));
   ObjectSetInteger(0,bg,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,bg,OBJPROP_BACK,false);
   ObjectSetInteger(0,bg,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,bg,OBJPROP_HIDDEN,true);
   ObjectSetString (0,bg,OBJPROP_TOOLTIP,tip);

   if(ObjectFind(0,tb)<0) ObjectCreate(0,tb,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,tb,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,tb,OBJPROP_XDISTANCE,ox);
   ObjectSetInteger(0,tb,OBJPROP_YDISTANCE,oy);
   ObjectSetInteger(0,tb,OBJPROP_XSIZE,W);
   ObjectSetInteger(0,tb,OBJPROP_YSIZE,lh+pad);
   ObjectSetInteger(0,tb,OBJPROP_BGCOLOR,bar);
   ObjectSetInteger(0,tb,OBJPROP_COLOR,bar);
   ObjectSetInteger(0,tb,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,tb,OBJPROP_BACK,false);
   ObjectSetInteger(0,tb,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,tb,OBJPROP_HIDDEN,true);
   ObjectSetString (0,tb,OBJPROP_TOOLTIP,
                    InpReadDrag ? "Drag to move. The position is remembered." : tip);

   int y = oy+pad;
   ReadCell("h",ox+pad,y,head,InpColReadKey,fs,tip);
   y += lh+5;

   //--- the typewriter runs across the wrapped lines: each line knows
   //--- how many characters came before it, so the caret walks the
   //--- paragraph rather than restarting on every line
   int before = 0;
   for(int i=0;i<rows;i++)
     {
      bool caret = false;
      const string vis = ReadSlice(g_rd_wrap[i],before,g_rd_shown,caret);
      before += StringLen(g_rd_wrap[i]);

      ReadCell("l"+IntegerToString(i),ox+pad,y,vis+(caret ? "_" : ""),
               (i==0 ? InpColReadText : InpColReadHead),fs,tip);
      y += lh;
     }

   //--- lines the previous, longer read needed and this one does not
   for(int i=rows;i<QKL_RD_LINES;i++)
      ObjectDelete(0,QKL_PREFIX+"RD_l"+IntegerToString(i));
   ObjectDelete(0,QKL_PREFIX+"RD_a");
   ObjectDelete(0,QKL_PREFIX+"RD_b");
  }

//+------------------------------------------------------------------+
//| Dragging the panel.                                               |
//|                                                                   |
//| The mouse is claimed on HOVER, not on the press, and that is the   |
//| whole of it. MetaTrader owns the left button by default: pressing  |
//| it anywhere starts a chart scroll and captures the mouse, so a     |
//| drag armed on the press is armed with an event the terminal has    |
//| already taken. A sister product spent five rounds on exactly that. |
//+------------------------------------------------------------------+
bool ScanOnBar(const int mx,const int my)
  {
   if(!InpShowScan || g_sc_w<=0)
      return(false);
   const int fs = (int)MathMax(7,InpLabelFontSize);
   return(mx>=g_sc_x && mx<=g_sc_x+g_sc_w &&
          my>=g_sc_y && my<=g_sc_y+fs+18);
  }

bool ReadOnBar(const int mx,const int my)
  {
   if(!InpShowRead || g_rd_w<=0)
      return(false);
   const int fs = (int)MathMax(7,InpLabelFontSize);
   return(mx>=g_rd_x && mx<=g_rd_x+g_rd_w &&
          my>=g_rd_y && my<=g_rd_y+fs+18);
  }

void ScanOnMouse(const int mx,const int my,const string state)
  {
   const bool scanDrag = (InpShowScan && InpScanDrag);
   const bool readDrag = (InpShowRead && InpReadDrag);
   if(!scanDrag && !readDrag)
      return;

   const bool down = ((int)StringToInteger(state) & 1)!=0;

   //--- claimed while the cursor is on EITHER bar, released on the way
   //--- out of both
   static int held = -1;
   const int want = (g_sc_dragging || g_rd_dragging ||
                     (scanDrag && ScanOnBar(mx,my)) ||
                     (readDrag && ReadOnBar(mx,my))) ? 1 : 0;
   if(held!=want)
     {
      held = want;
      ChartSetInteger(0,CHART_MOUSE_SCROLL,want==0);
     }

   static bool prevDown = false;
   static bool prevOnS  = false;
   static bool prevOnR  = false;
   const bool  onBar    = scanDrag && ScanOnBar(mx,my);
   const bool  onRead   = readDrag && ReadOnBar(mx,my);
   const bool  justDown = down && !prevDown;
   const bool  cameFrom = (justDown || prevOnS);
   const bool  cameFromR= (justDown || prevOnR);
   prevDown = down; prevOnS = onBar; prevOnR = onRead;

   //--- the read panel, same rules
   if(down && !g_rd_dragging && !g_sc_dragging && onRead && cameFromR)
     {
      g_rd_dragging = true;
      g_rd_grabX = mx-g_rd_x;
      g_rd_grabY = my-g_rd_y;
     }
   if(g_rd_dragging && down)
     {
      g_rd_x = (int)MathMax(0,mx-g_rd_grabX);
      g_rd_y = (int)MathMax(0,my-g_rd_grabY);
      g_rd_placed = true;
      //--- Saved WHILE dragging, not only on release. The release is
      //--- seen on the next mouse MOVE, and letting go without moving
      //--- generates no move event at all - so a panel dropped and left
      //--- alone was never written down. Same class of miss as arming a
      //--- drag on the press.
      ReadPosSave();
      ReadDraw();
      ChartRedraw(0);
     }
   if(g_rd_dragging && !down)
     {
      g_rd_dragging = false;
      ReadPosSave();
      ChartRedraw(0);
     }

   if(down && !g_sc_dragging && !g_rd_dragging && onBar && cameFrom)
     {
      g_sc_dragging = true;
      g_sc_grabX = mx-g_sc_x;
      g_sc_grabY = my-g_sc_y;
     }

   if(g_sc_dragging && down)
     {
      g_sc_x = mx-g_sc_grabX;
      g_sc_y = my-g_sc_grabY;
      if(g_sc_x<0) g_sc_x = 0;
      if(g_sc_y<0) g_sc_y = 0;
      g_sc_placed = true;
      ScanPosSave();                            // see ReadPosSave
      ScanDraw();
      ChartRedraw(0);
     }

   if(g_sc_dragging && !down)
     {
      g_sc_dragging = false;
      ScanPosSave();
      ChartRedraw(0);
     }
  }

//+------------------------------------------------------------------+
//| FAMILY 9 - THE CENTRAL PIVOT RANGE                                |
//|                                                                   |
//|   P  = (H + L + C) / 3        the floor pivot                     |
//|   BC = (H + L) / 2            the other end of the range          |
//|   TC = P + (P - BC)           P mirrored across BC                |
//|                                                                   |
//| TC is NOT always above BC and that is not a defect: when          |
//| yesterday closed below its own midpoint the pair inverts. Both    |
//| are drawn where they fall and the labels say which is which, so   |
//| the inversion stays readable instead of being hidden by sorting   |
//| them - the direction of the flip is information.                  |
//|                                                                   |
//| The classic R1 S1 R2 S2 ride on the same pivot and are off by     |
//| default: this family exists for the RANGE, and four more lines    |
//| would bury the three that carry it.                               |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Data Window fill                                                  |
//|                                                                   |
//| A level is only true from the bar that defined it onward, so the   |
//| buffer is EMPTY_VALUE before that and the level afterwards -       |
//| hovering last month must not report today's previous day high.     |
//|                                                                   |
//| Rewriting eighteen buffers across the whole history on every       |
//| refresh would be the most expensive thing in the product, so each  |
//| one remembers the price and origin it was last filled with and     |
//| does nothing while they hold. In practice that is one pass per     |
//| family per day.                                                    |
//+------------------------------------------------------------------+
#define QKL_DW_N 18
double   g_dw_price[QKL_DW_N];
datetime g_dw_from [QKL_DW_N];
bool     g_dw_seen [QKL_DW_N];          // written during the refresh in progress

//--- THE ONE LIST of Data Window rows. DwWrite finds a label here, DwEnd
//--- walks it, DwWipe walks it; nothing else in the file names a row.
const string QKL_DW_NAME[QKL_DW_N] = {
   "PDH","PDL","PWH","PWL","PMH","PML","TDH~","TDL~",
   "NY MIDNIGHT","P","TC","BC",
   "TOKYO OPEN","TOKYO CLOSE","LONDON OPEN","LONDON CLOSE",
   "NEW YORK OPEN","NEW YORK CLOSE"};

int DwSlot(const string label)
  {
   for(int i=0;i<QKL_DW_N;i++)
      if(QKL_DW_NAME[i]==label)
         return i;
   return -1;
  }

void DwReset()
  {
   for(int i=0;i<QKL_DW_N;i++) { g_dw_price[i]=0.0; g_dw_from[i]=0; g_dw_seen[i]=false; }
  }

void DwFill(const int slot,double &buf[],const int rates_total,
            const datetime from,const double price,const bool on)
  {
   if(slot<0 || slot>=QKL_DW_N || rates_total<=0)
      return;

   const double p = (on && price>0.0) ? price : 0.0;
   const datetime f = on ? from : 0;

   //--- seen BEFORE the cache short-cut: a level that has not moved is
   //--- still a level that is on, and the sweep must not take it
   if(p>0.0)
      g_dw_seen[slot] = true;

   //--- the forming bar is written on every call, cache or no cache:
   //--- when a bar opens the buffer grows by one cell that the terminal
   //--- fills, not this code, and "nothing moved" would leave that cell
   //--- to the terminal for the rest of the day
   if(p>0.0)
      buf[rates_total-1] = p;

   if(g_dw_price[slot]==p && g_dw_from[slot]==f)
      return;                                  // nothing moved
   g_dw_price[slot] = p;
   g_dw_from [slot] = f;

   ArrayInitialize(buf,EMPTY_VALUE);
   if(p<=0.0)
      return;

   int shift = (f>0) ? iBarShift(_Symbol,_Period,f,false) : rates_total-1;
   if(shift<0)
      shift = rates_total-1;
   int start = rates_total-1-shift;
   if(start<0)
      start = 0;

   for(int i=start;i<rates_total;i++)
      buf[i] = p;
  }

//--- Which Data Window row a drawn level belongs to.
//---
//--- Keyed on the LABEL rather than the object id, because the session
//--- ids are positional ("SES0", "SES4") and shift the moment a session
//--- is switched off, while the label is the same string the trader
//--- reads on the chart. It lives in the drawing funnels for the same
//--- reason the alert registry does: a family cannot draw a level and
//--- forget to make it readable.
void DwWrite(const string label,const datetime from,const double price)
  {
   if(g_rt<=0 || StringLen(label)==0)
      return;
   DwFillSlot(DwSlot(label),from,price);
  }

//--- slot -> buffer, the one switch. The buffers are indicator buffers
//--- and cannot sit in a table, so this is the only place that pairs a
//--- row number with its array; DwWrite, DwEnd and DwWipe all go through
//--- it.
void DwFillSlot(const int slot,const datetime from,const double price)
  {
   switch(slot)
     {
      case  0: DwFill( 0,D_PDH,g_rt,from,price,true); break;
      case  1: DwFill( 1,D_PDL,g_rt,from,price,true); break;
      case  2: DwFill( 2,D_PWH,g_rt,from,price,true); break;
      case  3: DwFill( 3,D_PWL,g_rt,from,price,true); break;
      case  4: DwFill( 4,D_PMH,g_rt,from,price,true); break;
      case  5: DwFill( 5,D_PML,g_rt,from,price,true); break;
      case  6: DwFill( 6,D_TDH,g_rt,from,price,true); break;
      case  7: DwFill( 7,D_TDL,g_rt,from,price,true); break;
      case  8: DwFill( 8,D_NYM,g_rt,from,price,true); break;
      case  9: DwFill( 9,D_CPP,g_rt,from,price,true); break;
      case 10: DwFill(10,D_CPT,g_rt,from,price,true); break;
      case 11: DwFill(11,D_CPB,g_rt,from,price,true); break;
      case 12: DwFill(12,D_SAO,g_rt,from,price,true); break;
      case 13: DwFill(13,D_SAC,g_rt,from,price,true); break;
      case 14: DwFill(14,D_SLO,g_rt,from,price,true); break;
      case 15: DwFill(15,D_SLC,g_rt,from,price,true); break;
      case 16: DwFill(16,D_SNO,g_rt,from,price,true); break;
      case 17: DwFill(17,D_SNC,g_rt,from,price,true); break;
     }
  }

//--- MARK AND SWEEP. Every refresh starts by forgetting which rows were
//--- written, every DwFill with a price marks its row, and the end of
//--- the refresh clears every row nobody marked. A family switched off,
//--- an exchange disabled on its own, a level that exists for part of
//--- the day only: none of them has to remember to clear anything,
//--- because not writing IS clearing.
//---
//--- This replaced an id-to-row map that DropLevel consulted. Its
//--- comment said "same funnel, same guarantee"; the map had eighteen
//--- slots and twelve entries, the six session rows and the New York
//--- midnight row were never in it, and those two families never called
//--- DropLevel at all - they delete by group. A guarantee that depends
//--- on every family remembering a call is a comment, not a guarantee.
//--- The verify script now checks the mechanism, not the sentence.
void DwBegin()
  {
   for(int i=0;i<QKL_DW_N;i++)
      g_dw_seen[i] = false;
  }
void DwEnd()
  {
   if(g_rt<=0)
      return;
   for(int i=0;i<QKL_DW_N;i++)
      if(!g_dw_seen[i] && g_dw_price[i]>0.0)
         DwFillSlot(i,0,0.0);
  }

//--- On a fresh load the buffers hold whatever the terminal handed out
//--- and the cache says "empty", which would let DwFill skip the clear.
//--- Poison the cache, then clear through the same path as everything
//--- else. Called from OnCalculate on the first pass, once the buffers
//--- have their size - in OnInit they have none.
void DwWipe()
  {
   for(int i=0;i<QKL_DW_N;i++)
     {
      g_dw_price[i] = -1.0; g_dw_from[i] = 0; g_dw_seen[i] = false;
      DwFillSlot(i,0,0.0);
     }
  }

void BuildCpr()
  {
   if(!InpShowCpr)
     {
      DropLevel("CPRP"); DropLevel("CPRT"); DropLevel("CPRB");
      DropLevel("CPRR1"); DropLevel("CPRS1"); DropLevel("CPRR2"); DropLevel("CPRS2");
      return;
     }

   //--- Twenty bars, not three: the width tag below needs fourteen days
   //--- of range, and with three bars requested the ATR block could
   //--- never reach its own three-day minimum - "TC  0.42 ATR wide", the
   //--- one number this family exists to print, was dead code from the
   //--- day it was written. Found by an outside review.
   MqlRates d[];
   ArraySetAsSeries(d,true);
   const int have = CopyRates(_Symbol,PERIOD_D1,0,20,d);
   if(have<2)
      return;

   const double H = d[1].high, L = d[1].low, C = d[1].close;
   if(H<=0.0 || L<=0.0 || H<L)
      return;

   const double P  = (H+L+C)/3.0;
   const double BC = (H+L)/2.0;
   const double TC = P + (P-BC);

   const double width = MathAbs(TC-BC);
   const double range = H-L;
   const string shape = (range>0.0 && width/range < 0.12)
                        ? "NARROW - yesterday closed near its own midpoint, the day did not decide"
                        : "WIDE - yesterday closed far from its midpoint, the day trended";

   const string src = "Central Pivot Range from the daily bar of " +
                      TimeToString(d[1].time,TIME_DATE) + ".\n" +
                      "P = (H+L+C)/3, BC = (H+L)/2, TC = P + (P-BC).\n" +
                      "Range width " + DoubleToString(width,_Digits) + ", " + shape + ".\n" +
                      "TC is not always the higher of the two: when yesterday closed below "
                      "its own midpoint the pair inverts, and the flip is information rather "
                      "than an error, so they are drawn where they fall.\n";

   //--- THE WIDTH IS THE READING, so the width goes on the chart.
   //---
   //--- This module's own comment says the range width is the point, and
   //--- then the width appeared nowhere: three lines drawn, and the one
   //--- number that interprets them left in a tooltip. In daily ATR,
   //--- which is the unit the proximity panel and the read already
   //--- speak, so a tight range on gold and a tight range on EURUSD
   //--- mean the same thing. Drawing a band is easy; saying how tight it
   //--- is, in a number that compares, is the part nobody else does.
   const double cprAtr = DailyAtrSeries(d,have);
   const string wTag = (cprAtr>0.0)
                     ? StringFormat("TC  %.2f ATR wide",width/cprAtr)
                     : "TC";

   DrawLevel("CPRP",d[1].time,P ,InpColCprPivot,STYLE_SOLID,2,"P" ,src,QKL_P_DAY);
   DrawLevel("CPRT",d[1].time,TC,InpColCprEdge ,STYLE_DOT  ,1,wTag,src,QKL_P_DAY,0,"TC");
   DrawLevel("CPRB",d[1].time,BC,InpColCprEdge ,STYLE_DOT  ,1,"BC",src,QKL_P_DAY);

   g_cpr_p = P; g_cpr_tc = TC; g_cpr_bc = BC; g_cpr_ok = true;

   if(InpCprShowSR)
     {
      const double R1 = 2.0*P - L, S1 = 2.0*P - H;
      const double R2 = P + range, S2 = P - range;
      const string s2 = src + "Classic floor pivots on the same P.";
      DrawLevel("CPRR1",d[1].time,R1,InpColCprSR,STYLE_DASH,1,"R1",s2,QKL_P_LONG);
      DrawLevel("CPRS1",d[1].time,S1,InpColCprSR,STYLE_DASH,1,"S1",s2,QKL_P_LONG);
      DrawLevel("CPRR2",d[1].time,R2,InpColCprSR,STYLE_DASH,1,"R2",s2,QKL_P_LONG);
      DrawLevel("CPRS2",d[1].time,S2,InpColCprSR,STYLE_DASH,1,"S2",s2,QKL_P_LONG);
     }
   else
     {
      DropLevel("CPRR1"); DropLevel("CPRS1"); DropLevel("CPRR2"); DropLevel("CPRS2");
     }
  }

void BuildPeriodHighLow()
  {
   //--- today, running
   if(InpShowToday)
     {
      MqlRates d[];
      ArraySetAsSeries(d,true);
      if(CopyRates(_Symbol,PERIOD_D1,0,3,d)>=1)
        {
         //--- The tilde is the label, not decoration. Every other level in
         //--- this product is fixed once the period that defines it has
         //--- closed, and a running level written like the fixed ones
         //--- reads like a fixed one - the trader finds out it moves by
         //--- watching it move. One character says it on the chart,
         //--- instead of only in a tooltip nobody hovers.
         string tip = "TODAY, STILL RUNNING. This is the only level in the product "
                      "that moves during the day; the tilde on the label means exactly "
                      "that. Daily bar " + TimeToString(d[0].time,TIME_DATE) +
                      "\nThis is the only level in the product that moves during the day.";
         DrawLevel("TDH",d[0].time,d[0].high,InpColToday,STYLE_SOLID,1,"TDH~",tip,QKL_P_DAY);
         DrawLevel("TDL",d[0].time,d[0].low ,InpColToday,STYLE_SOLID,1,"TDL~",tip,QKL_P_DAY);
        }
     }
   else
     {
      DropLevel("TDH");
      DropLevel("TDL");
     }

   //--- yesterday
   if(InpShowPD)
     {
      MqlRates d[];
      ArraySetAsSeries(d,true);
      if(CopyRates(_Symbol,PERIOD_D1,0,3,d)>=2)
        {
         string tip = "Previous day range, daily bar " + TimeToString(d[1].time,TIME_DATE);
         DrawLevel("PDH",d[1].time,d[1].high,InpColPD,STYLE_SOLID,1,"PDH",tip,QKL_P_DAY,(InpAlertPeriodHL ? 1 : 0));
         DrawLevel("PDL",d[1].time,d[1].low ,InpColPD,STYLE_SOLID,1,"PDL",tip,QKL_P_DAY,(InpAlertPeriodHL ? -1 : 0));
        }
     }
   else
     {
      DropLevel("PDH");
      DropLevel("PDL");
     }

   //--- last week
   if(InpShowPW)
     {
      MqlRates w[];
      ArraySetAsSeries(w,true);
      if(CopyRates(_Symbol,PERIOD_W1,0,3,w)>=2)
        {
         string tip = "Previous week range, week of " + TimeToString(w[1].time,TIME_DATE);
         DrawLevel("PWH",w[1].time,w[1].high,InpColPW,STYLE_DASH,1,"PWH",tip,QKL_P_LONG,(InpAlertPeriodHL ? 1 : 0));
         DrawLevel("PWL",w[1].time,w[1].low ,InpColPW,STYLE_DASH,1,"PWL",tip,QKL_P_LONG,(InpAlertPeriodHL ? -1 : 0));
        }
     }
   else
     {
      DropLevel("PWH");
      DropLevel("PWL");
     }

   //--- last month
   if(InpShowPM)
     {
      MqlRates m[];
      ArraySetAsSeries(m,true);
      if(CopyRates(_Symbol,PERIOD_MN1,0,3,m)>=2)
        {
         string tip = "Previous month range, month of " + TimeToString(m[1].time,TIME_DATE);
         DrawLevel("PMH",m[1].time,m[1].high,InpColPM,STYLE_DOT,1,"PMH",tip,QKL_P_LONG,(InpAlertPeriodHL ? 1 : 0));
         DrawLevel("PML",m[1].time,m[1].low ,InpColPM,STYLE_DOT,1,"PML",tip,QKL_P_LONG,(InpAlertPeriodHL ? -1 : 0));
        }
     }
   else
     {
      DropLevel("PMH");
      DropLevel("PML");
     }
  }

//+------------------------------------------------------------------+
//| FAMILY 5 - SESSION OPEN / CLOSE                                   |
//| Six price levels, not ranges. The open level is the open price of |
//| the bar that starts at the session boundary; the close level is   |
//| the close of the last bar that ended at the boundary.             |
//| Non repaint by construction: a boundary that has not happened yet |
//| draws NOTHING. Nothing is ever drawn from a still moving price    |
//| and then corrected later.                                        |
//| The DST handling is the same measured method as family 3: session |
//| hours are held in UTC, London follows UK summer time and New York |
//| follows US summer time, while Asia is fixed all year.             |
//+------------------------------------------------------------------+
void BuildSessionLevels()
  {
   if(!InpShowSessions)
     {
      DeleteGroup(QKL_PREFIX+"SES",g_n_sess);
      return;
     }

   datetime nowUtc = BrokerToUtc(TimeCurrent());
   datetime day0   = DayStart(nowUtc);
   datetime re     = RightEdge();
   int      idx    = 0;

   for(int back=0; back<InpSessionDays; back++)
     {
      datetime utcDay = (datetime)(((long)day0) - (long)back*86400);

      for(int type=0; type<3; type++)
        {
         if(!SessionEnabled(type))
            continue;

         datetime oUtc, cUtc;
         SessionTimesUtc(type,utcDay,oUtc,cUtc);

         string nm  = SessionName(type);
         color  col = SessionColour(type);
         //--- every session line gets its own label; a shared row is written
         //--- side by side rather than collapsed, so older days no longer have
         //--- to be left unlabelled. Only TODAY's line registers - alerts,
         //--- Data Window, the read. With three days on, the older two used
         //--- to register under the same names, the oldest one last, and a
         //--- close through Monday's Tokyo open on Thursday rang "TOKYO OPEN".
         //--- (A flag stood here, always true, deciding registration: the
         //--- "-" it was meant to pass never once passed.)

         //--- OPEN, solid
         if(oUtc<=nowUtc)
           {
            double px;
            if(OpenPriceAt(UtcToBroker(oUtc),px))
              {
               string tip = nm + " open   " + TimeToString(oUtc,TIME_DATE|TIME_MINUTES) + " UTC"
                            + "\n" + SessionLocalStr(type,utcDay,true)
                            + "\nThe exchange's own published opening time.";
               DrawSeg("SES"+IntegerToString(idx),UtcToBroker(oUtc),re,px,col,STYLE_SOLID,1,
                       nm+" OPEN",tip,QKL_P_SESSION,
                       ((back==0 && InpAlertSessions) ? 2 : 0),
                       (back==0 ? "" : "-"));
               idx++;
              }
           }

         //--- CLOSE, dash-dot. Drawn only once the session has actually closed.
         if(cUtc<=nowUtc)
           {
            double px;
            if(ClosePriceBefore(UtcToBroker(cUtc),px))
              {
               string tip = nm + " close  " + TimeToString(cUtc,TIME_DATE|TIME_MINUTES) + " UTC"
                            + "\n" + SessionLocalStr(type,utcDay,false)
                            + "\nThe exchange's own published closing time.";
               DrawSeg("SES"+IntegerToString(idx),UtcToBroker(cUtc),re,px,col,STYLE_DASHDOT,1,
                       nm+" CLOSE",tip,QKL_P_SESSION,
                       ((back==0 && InpAlertSessions) ? 2 : 0),
                       (back==0 ? "" : "-"));
               idx++;
              }
           }
        }
     }

   TrimIdx(QKL_PREFIX+"SES",idx,g_n_sess);
  }

//+------------------------------------------------------------------+
//| Full refresh of every object drawn family                         |
//+------------------------------------------------------------------+
void RefreshAll(const bool newBar)
  {
   EnsureOffset();

   //--- every family QUEUES its right edge label instead of drawing it, so the
   //--- whole column can be laid out once, at the end, knowing what is in it
   ResetLabels();
   AlertsReset();
   LvlReset();
   DwBegin();

   CamLabels();

   //--- Camarilla draws from buffers rather than through DrawLevel, so
   //--- it registers itself. Only the pairs that are actually on.
   if(InpShowCamarilla && g_cam_now_ok)
     {
      if(InpCamPairMid)   { LvlAdd("H3",g_cam_now.h3); LvlAdd("L3",g_cam_now.l3); }
      if(InpCamPairBreak) { LvlAdd("H4",g_cam_now.h4); LvlAdd("L4",g_cam_now.l4); }
      if(InpCamPairInner)
        {
         LvlAdd("H1",g_cam_now.h1); LvlAdd("H2",g_cam_now.h2);
         LvlAdd("L1",g_cam_now.l1); LvlAdd("L2",g_cam_now.l2);
        }
      if(InpCamPairExt && g_cam_now.h5ok)
        { LvlAdd("H5",g_cam_now.h5); LvlAdd("L5",g_cam_now.l5); }
     }

   //--- ARC, Murrey and the VWAP draw from buffers too, and were left
   //--- out of the registry when it was written - which is why the read
   //--- never had a word to say about the Kijun line sitting under
   //--- price. A family that is on the chart is a family the read can
   //--- see.
   if(InpShowArc)
     {
      if(InpArcTen && g_arc_ten_ok) LvlAdd("TENKAN",g_arc_ten_val);
      if(InpArcKij && g_arc_kij_ok) LvlAdd("KIJUN", g_arc_kij_val);
     }
   if(InpShowMM48 && g_mm_ok)
      LvlAdd("MM 4/8",g_mm_val);
   if(InpShowVwap && g_vw_val>0.0)
      LvlAdd("VWAP",g_vw_val);
   ArcLabels();
   MurreyLabel();
   VwapLabels();
   BuildCpr();
   BuildPeriodHighLow();
   BuildNyMidnight();
   BuildSessionLevels();
   DwEnd();          // every Data Window row nobody wrote this pass is cleared

   //--- FVG depends only on closed bar data, so it is rebuilt on a new bar
   if(newBar)
      BuildFvg();

   ScanRun();

   FlushLabels();
   OffsetTagDraw();
   ScanDraw();

   //--- The read is NOT drawn here. This function runs before
   //--- ReadBuild, so drawing it here shows the previous cycle's
   //--- reading and, on the first cycle, deletes the panel a moment
   //--- before it is told to show one. It is drawn in OnCalculate,
   //--- immediately after the build that produces it.
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Plot setup                                                       |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Plot setup                                                        |
//|                                                                   |
//| ⛔ THE DRAW TYPE IS FIXED AND NEVER SWITCHED ON AN INPUT.          |
//|                                                                   |
//| In MQL5 the number of buffers a plot consumes depends on its draw |
//| type: DRAW_LINE and DRAW_NONE take one, DRAW_COLOR_LINE takes two.|
//| Buffers are handed to the plots in order, so the moment a plot is |
//| switched from DRAW_COLOR_LINE to DRAW_NONE it releases a buffer   |
//| and EVERY plot after it slides down by one.                       |
//|                                                                   |
//| That is a real defect this product shipped with. The four         |
//| Camarilla plots are DRAW_COLOR_LINE and come first. Turning the   |
//| Camarilla family off made them DRAW_NONE, freed four buffers, and |
//| the ARC pair - the last two plots - ended up bound to buffers 10  |
//| to 13 instead of 14 to 17: the empty extended Camarilla buffers.  |
//| The right edge labels stayed correct, because they read the real  |
//| buffer, so the only symptom was two lines that would not draw     |
//| whenever the Camarilla family happened to be switched off.        |
//|                                                                   |
//| A family is hidden by filling its buffer with EMPTY_VALUE, which  |
//| every family already does, and by dropping it out of the Data     |
//| Window with PLOT_SHOW_DATA. Neither of those touches the buffer   |
//| count, so the mapping is now identical for every combination of   |
//| inputs.                                                           |
//+------------------------------------------------------------------+
void SetupPlot(const int p,const string label,const color c,const int style,const int width,const bool on)
  {
   PlotIndexSetString (p,PLOT_LABEL,label);
   PlotIndexSetInteger(p,PLOT_DRAW_TYPE ,DRAW_LINE);      // FIXED, see above
   PlotIndexSetInteger(p,PLOT_LINE_COLOR,c);
   PlotIndexSetInteger(p,PLOT_LINE_STYLE,style);
   PlotIndexSetInteger(p,PLOT_LINE_WIDTH,width);
   PlotIndexSetInteger(p,PLOT_SHOW_DATA ,on);
   PlotIndexSetDouble (p,PLOT_EMPTY_VALUE,EMPTY_VALUE);
  }


//+------------------------------------------------------------------+
//| FAMILY 8 - SESSION ANCHORED VWAP                                  |
//|                                                                   |
//| VWAP = sum(w * typical price) / sum(w), accumulated from the start |
//| of the session. The bands are the VOLUME WEIGHTED standard         |
//| deviation of price around that VWAP, same weights:                 |
//|                                                                   |
//|   var = sum(w*tp*tp)/sum(w) - vwap*vwap                            |
//|                                                                   |
//| WHAT "VOLUME" MEANS HERE, MEASURED RATHER THAN ASSUMED             |
//| No retail FX or CFD feed carries real volume - real_volume is zero |
//| on every symbol of both terminals on this machine - so w is the    |
//| TICK COUNT, and tick count correlates 0.74 with the bar's range.   |
//| It tracks activity and volatility, not traded size. The hourly     |
//| profile does match the real FX liquidity curve, so it is a sane    |
//| proxy, but the line is honestly a volatility weighted mean price   |
//| rather than a volume weighted one. Where a feed does supply real   |
//| volume it is used instead, automatically.                          |
//|                                                                   |
//| THIS DOES NOT REPAINT. Measured: the value on an already closed    |
//| bar never changes afterwards, to the last digit, over every        |
//| session tested. The forming bar advances as the session fills in,  |
//| which is what price itself does and what every platform shows.     |
//|                                                                   |
//| IT IS TIMEFRAME DEPENDENT, and so is everyone else's. Each bar     |
//| contributes one typical price, so a coarser chart collapses more   |
//| of the intrabar distribution into a single point. Measured on one  |
//| EURUSD session: M1 1.16194, M5 1.16193, M15 1.16196, M30 1.16202,  |
//| H1 1.16218 - a 2.4 pip spread between M1 and H1 on the same day    |
//| with the same anchor. TradingView behaves the same way. Read the   |
//| VWAP on the timeframe you trade.                                   |
//+------------------------------------------------------------------+
double VwapAnchorStart(const datetime brokerTime)
  {
   //--- returns the broker time at which the current VWAP session started
   if(InpVwapAnchor==QKL_VWAP_NY_MIDNIGHT)
     {
      //--- same rule as family 3: 04:00 UTC on EDT, 05:00 UTC on EST
      datetime utc = BrokerToUtc(brokerTime);
      datetime d   = DayStart(utc);
      datetime mid = (datetime)(((long)d) + (IsUSDST((datetime)(((long)d)+4*3600)) ? 4 : 5)*3600);
      if(mid>utc)
        {
         d   = (datetime)(((long)d) - 86400);
         mid = (datetime)(((long)d) + (IsUSDST((datetime)(((long)d)+4*3600)) ? 4 : 5)*3600);
        }
      return((double)UtcToBroker(mid));
     }
   return((double)(((long)brokerTime) - (((long)brokerTime) % (long)PeriodSeconds(PERIOD_D1))));
  }

void VwapClearBar(const int i)
  {
   B_VWAP[i]=EMPTY_VALUE;
   B_VWU1[i]=EMPTY_VALUE; B_VWD1[i]=EMPTY_VALUE;
   B_VWU2[i]=EMPTY_VALUE; B_VWD2[i]=EMPTY_VALUE;
   B_VWU3[i]=EMPTY_VALUE; B_VWD3[i]=EMPTY_VALUE;
   A_VW_W[i]=0.0; A_VW_WP[i]=0.0; A_VW_WP2[i]=0.0;
  }

void CalcVwap(const int rates_total,const int prev_calculated,
              const datetime &time[],const double &high[],const double &low[],
              const double &close[],const long &tick_volume[],const long &volume[])
  {
   if(!InpShowVwap)
     {
      if(g_vw_cleared!=rates_total)
        {
         for(int i=0;i<rates_total;i++)
            VwapClearBar(i);
         g_vw_cleared = rates_total;
         g_vw_ok      = false;
        }
      return;
     }
   g_vw_cleared = -1;

   int start = (prev_calculated>1 ? prev_calculated-1 : 0);
   if(g_vw_force_full || prev_calculated==0)
     {
      start = 0;
      g_vw_force_full = false;
     }

   for(int i=start;i<rates_total;i++)
     {
      //--- real volume when the feed has it, tick count otherwise
      double w = (double)volume[i];
      if(w<=0.0)
         w = (double)tick_volume[i];
      if(w<=0.0)
         w = 1.0;                                  // a bar with no activity still exists

      double tp = (high[i]+low[i]+close[i])/3.0;

      //--- new session? start the sums again
      bool fresh = (i==0);
      if(!fresh)
         fresh = (VwapAnchorStart(time[i]) > VwapAnchorStart(time[i-1]));

      if(fresh)
        {
         A_VW_W  [i] = w;
         A_VW_WP [i] = w*tp;
         A_VW_WP2[i] = w*tp*tp;
        }
      else
        {
         A_VW_W  [i] = A_VW_W  [i-1] + w;
         A_VW_WP [i] = A_VW_WP [i-1] + w*tp;
         A_VW_WP2[i] = A_VW_WP2[i-1] + w*tp*tp;
        }

      if(A_VW_W[i]<=0.0)
        {
         VwapClearBar(i);
         continue;
        }

      double vw = A_VW_WP[i]/A_VW_W[i];
      B_VWAP[i] = vw;

      double var = A_VW_WP2[i]/A_VW_W[i] - vw*vw;
      if(var<0.0)
         var = 0.0;                                // rounding only
      double sd = MathSqrt(var);

      B_VWU1[i] = (InpVwapBand1 ? vw + InpVwapMult1*sd : EMPTY_VALUE);
      B_VWD1[i] = (InpVwapBand1 ? vw - InpVwapMult1*sd : EMPTY_VALUE);
      B_VWU2[i] = (InpVwapBand2 ? vw + InpVwapMult2*sd : EMPTY_VALUE);
      B_VWD2[i] = (InpVwapBand2 ? vw - InpVwapMult2*sd : EMPTY_VALUE);
      B_VWU3[i] = (InpVwapBand3 ? vw + InpVwapMult3*sd : EMPTY_VALUE);
      B_VWD3[i] = (InpVwapBand3 ? vw - InpVwapMult3*sd : EMPTY_VALUE);

      if(i==rates_total-1)
        {
         g_vw_val  = vw;
         g_vw_sd   = sd;
         g_vw_from = (datetime)VwapAnchorStart(time[i]);
         g_vw_ok   = true;
        }
     }
  }

void VwapLabels()
  {
   string base = QKL_PREFIX+"VW_";
   if(!InpShowVwap || !g_vw_ok)
     {
      ObjectsDeleteAll(0,base);
      return;
     }

   string src = (InpVwapAnchor==QKL_VWAP_NY_MIDNIGHT ? "true 00:00 New York" : "the broker daily bar");
   string tip = "Session VWAP, anchored to " + src + ", session started " +
                TimeToString(g_vw_from,TIME_DATE|TIME_MINUTES) + ".\n"
                "Weighted by real volume where the feed supplies it, by tick count otherwise.\n"
                "Already closed bars never change. The forming bar advances as the session fills in.\n"
                "Computed from THIS chart's bars, so a coarser timeframe gives a slightly different line.";
   QueueLabel(base+"MAIN",RightEdge(),g_vw_val,"VWAP",InpColVwap,tip,QKL_P_VWAP);

   double mult[3]; mult[0]=InpVwapMult1; mult[1]=InpVwapMult2; mult[2]=InpVwapMult3;
   bool   on[3];   on[0]=InpVwapBand1;   on[1]=InpVwapBand2;   on[2]=InpVwapBand3;
   for(int b=0;b<3;b++)
     {
      string up = base+"U"+IntegerToString(b+1);
      string dn = base+"D"+IntegerToString(b+1);
      if(!on[b])
        {
         ObjectDelete(0,up); ObjectDelete(0,dn);
         continue;
        }
      string btip = "VWAP plus/minus " + DoubleToString(mult[b],2) +
                    " weighted standard deviations, same weights as the VWAP itself.";
      QueueLabel(up,RightEdge(),g_vw_val+mult[b]*g_vw_sd,
                 "VWAP +"+DoubleToString(mult[b],1),InpColVwapBand,btip,QKL_P_VWAP);
      QueueLabel(dn,RightEdge(),g_vw_val-mult[b]*g_vw_sd,
                 "VWAP -"+DoubleToString(mult[b],1),InpColVwapBand,btip,QKL_P_VWAP);
     }
  }

//+------------------------------------------------------------------+
//| THE CHART OVERWRITES WHAT OnInit SETS                             |
//|                                                                   |
//| A chart stores every plot of every attached indicator: draw type, |
//| line style, width and colour, in its own <graph> blocks, and it   |
//| applies them BY PLOT INDEX after the indicator initialises. A     |
//| chart that carried an earlier version of this indicator therefore |
//| forces that version's plot definition onto this one.              |
//|                                                                   |
//| That is not cosmetic. It cost a full round trip: a chart still    |
//| holding draw=10 (DRAW_COLOR_LINE) from an older build pushed it   |
//| onto plots that now bind ONE buffer each, so those plots had no   |
//| colour buffer to read and drew NOTHING AT ALL, while the plots    |
//| the old build had stored as draw=1 kept working. Ten invisible    |
//| lines, five visible ones, and a source that was entirely correct. |
//|                                                                   |
//| So the plot definition is applied twice: in OnInit, and again on  |
//| the first OnCalculate, which runs after the chart has finished    |
//| imposing its stored state. The second call is the one that holds. |
//|                                                                   |
//| Consequence, and it is deliberate: the Colors tab does not stick. |
//| Colour belongs to the Inputs tab, which is the single source of   |
//| truth. Trading a settings tab nobody uses for lines that always   |
//| draw is not a close call, and for this product the Camarilla      |
//| geometry is a promise anyway - it has to match the stock          |
//| MetaTrader 5 indicator line for line.                             |
//+------------------------------------------------------------------+
void ApplyPlotStyles()
  {
   //--- The Camarilla family IS the stock MetaTrader 5 "Camarilla Channel"
   //--- indicator and is drawn exactly the way it draws: ten solid lines, green
   //--- above the close and red below it, H3 and L3 heavy and the other eight
   //--- thin, on every bar of the chart. No trail window, no extended switch,
   //--- no fade. Everything this module adds to it is correctness, never a
   //--- different picture: a customer can put the stock indicator on the same
   //--- chart and the two must sit on top of each other.
   bool camOn = InpShowCamarilla;
   SetupPlot(0,"Camarilla H5",InpColCamHigh,STYLE_SOLID,1,camOn);
   SetupPlot(1,"Camarilla H4",InpColCamHigh,STYLE_SOLID,1,camOn);
   SetupPlot(2,"Camarilla H3",InpColCamHigh,STYLE_SOLID,2,camOn);
   SetupPlot(3,"Camarilla H2",InpColCamHigh,STYLE_SOLID,1,camOn);
   SetupPlot(4,"Camarilla H1",InpColCamHigh,STYLE_SOLID,1,camOn);
   SetupPlot(5,"Camarilla L1",InpColCamLow ,STYLE_SOLID,1,camOn);
   SetupPlot(6,"Camarilla L2",InpColCamLow ,STYLE_SOLID,1,camOn);
   SetupPlot(7,"Camarilla L3",InpColCamLow ,STYLE_SOLID,2,camOn);
   SetupPlot(8,"Camarilla L4",InpColCamLow ,STYLE_SOLID,1,camOn);
   SetupPlot(9,"Camarilla L5",InpColCamLow ,STYLE_SOLID,1,camOn);

   //--- ARC: one plot per SIDE, never one plot in two colours. See the note on
   //--- the buffers. Tenkensen is the fast line and drawn thin, Kijunsen carries
   //--- the structure and is drawn heavy.
   bool arcTen = InpShowArc && InpArcTen;
   bool arcKij = InpShowArc && InpArcKij;
   SetupPlot(10,"ARC Tenkensen support"   ,InpColArcTenUp,STYLE_SOLID,1,arcTen);
   SetupPlot(11,"ARC Tenkensen resistance",InpColArcTenDn,STYLE_SOLID,1,arcTen);
   SetupPlot(12,"ARC Kijunsen support"    ,InpColArcKijUp,STYLE_SOLID,2,arcKij);
   SetupPlot(13,"ARC Kijunsen resistance" ,InpColArcKijDn,STYLE_SOLID,2,arcKij);
   SetupPlot(14,"Murrey Math 4/8"          ,InpColMM48    ,STYLE_SOLID,2,InpShowMM48);

   //--- VWAP: the line is the point of the family and ships ON. The three band
   //--- pairs are six more lines on a chart that already carries twenty three,
   //--- so they ship OFF and are there when they are wanted.
   bool vw = InpShowVwap;
   SetupPlot(15,"VWAP"        ,InpColVwap    ,STYLE_SOLID ,2,vw);
   SetupPlot(16,"VWAP band 1 up"  ,InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand1);
   SetupPlot(17,"VWAP band 1 down",InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand1);
   SetupPlot(18,"VWAP band 2 up"  ,InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand2);
   SetupPlot(19,"VWAP band 2 down",InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand2);
   SetupPlot(20,"VWAP band 3 up"  ,InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand3);
   SetupPlot(21,"VWAP band 3 down",InpColVwapBand,STYLE_DOT,1,vw && InpVwapBand3);

   //--- Data Window only. DRAW_NONE here is a CONSTANT, never an input:
   //--- SetupPlot's last argument decides colour and nothing else for
   //--- these, and the draw type is forced below.
   SetupPlot(22,"Prev day high",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(23,"Prev day low",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(24,"Prev week high",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(25,"Prev week low",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(26,"Prev month high",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(27,"Prev month low",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(28,"Today high",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(29,"Today low",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(30,"NY midnight open",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(31,"CPR pivot",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(32,"CPR top central",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(33,"CPR bottom central",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(34,"Tokyo open",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(35,"Tokyo close",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(36,"London open",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(37,"London close",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(38,"New York open",clrNONE,STYLE_SOLID,1,false);
   SetupPlot(39,"New York close",clrNONE,STYLE_SOLID,1,false);
   for(int dp=22;dp<40;dp++)
      PlotIndexSetInteger(dp,PLOT_DRAW_TYPE,DRAW_NONE);
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- input validation (standard block 11)
   if(InpLabelFontSize<6   || InpLabelFontSize>20)      return(INIT_PARAMETERS_INCORRECT);
   if(InpLabelMinGapPx<0   || InpLabelMinGapPx>200)     return(INIT_PARAMETERS_INCORRECT);
   if(InpLabelRowMax<1     || InpLabelRowMax>12)        return(INIT_PARAMETERS_INCORRECT);
   if(InpArcTenPeriod<2    || InpArcTenPeriod>500)      return(INIT_PARAMETERS_INCORRECT);
   if(InpArcKijPeriod<2    || InpArcKijPeriod>500)      return(INIT_PARAMETERS_INCORRECT);
   if(InpArcTenFactor<=0.0 || InpArcTenFactor>50.0)     return(INIT_PARAMETERS_INCORRECT);
   if(InpArcKijFactor<=0.0 || InpArcKijFactor>50.0)     return(INIT_PARAMETERS_INCORRECT);
   if(InpMMPeriod<8        || InpMMPeriod>5000)         return(INIT_PARAMETERS_INCORRECT);
   if(InpVwapMult1<=0.0    || InpVwapMult1>10.0)        return(INIT_PARAMETERS_INCORRECT);
   if(InpVwapMult2<=0.0    || InpVwapMult2>10.0)        return(INIT_PARAMETERS_INCORRECT);
   if(InpVwapMult3<=0.0    || InpVwapMult3>10.0)        return(INIT_PARAMETERS_INCORRECT);
   if(InpRightPadBars<0    || InpRightPadBars>200)      return(INIT_PARAMETERS_INCORRECT);
   //--- these were clamped where they are used, which is safe and was
   //--- silent; every other input is refused at the door, so are they
   if(InpScanMax<1         || InpScanMax>QKL_SCAN_MAX)  return(INIT_PARAMETERS_INCORRECT);
   if(InpScanRows<1        || InpScanRows>QKL_SCAN_MAX) return(INIT_PARAMETERS_INCORRECT);
   if(InpScanSecs<5        || InpScanSecs>3600)         return(INIT_PARAMETERS_INCORRECT);
   if(InpScanOpacity<0     || InpScanOpacity>100)       return(INIT_PARAMETERS_INCORRECT);
   if(InpReadBars<5        || InpReadBars>500)          return(INIT_PARAMETERS_INCORRECT);
   if(InpReadTypeMs<10     || InpReadTypeMs>400)        return(INIT_PARAMETERS_INCORRECT);
   if(InpReadTypeChars<1   || InpReadTypeChars>12)      return(INIT_PARAMETERS_INCORRECT);
   if(InpFvgLookback<20    || InpFvgLookback>5000)      return(INIT_PARAMETERS_INCORRECT);
   if(InpFvgMaxObjects<1   || InpFvgMaxObjects>200)     return(INIT_PARAMETERS_INCORRECT);
   if(InpNyMidDays<1       || InpNyMidDays>20)          return(INIT_PARAMETERS_INCORRECT);
   if(InpSessionDays<1     || InpSessionDays>10)        return(INIT_PARAMETERS_INCORRECT);
   if(InpTseOpenH<0        || InpTseOpenH>23)           return(INIT_PARAMETERS_INCORRECT);
   if(InpTseCloseH<0       || InpTseCloseH>23)          return(INIT_PARAMETERS_INCORRECT);
   if(InpLseOpenH<0        || InpLseOpenH>23)           return(INIT_PARAMETERS_INCORRECT);
   if(InpLseCloseH<0       || InpLseCloseH>23)          return(INIT_PARAMETERS_INCORRECT);
   if(InpNyseOpenH<0       || InpNyseOpenH>23)          return(INIT_PARAMETERS_INCORRECT);
   if(InpNyseCloseH<0      || InpNyseCloseH>23)         return(INIT_PARAMETERS_INCORRECT);
   if(InpTseOpenM<0        || InpTseOpenM>59)           return(INIT_PARAMETERS_INCORRECT);
   if(InpTseCloseM<0       || InpTseCloseM>59)          return(INIT_PARAMETERS_INCORRECT);
   if(InpLseOpenM<0        || InpLseOpenM>59)           return(INIT_PARAMETERS_INCORRECT);
   if(InpLseCloseM<0       || InpLseCloseM>59)          return(INIT_PARAMETERS_INCORRECT);
   if(InpNyseOpenM<0       || InpNyseOpenM>59)          return(INIT_PARAMETERS_INCORRECT);
   if(InpNyseCloseM<0      || InpNyseCloseM>59)         return(INIT_PARAMETERS_INCORRECT);
   if(StringLen(InpRefSymbolCore)<3)                    return(INIT_PARAMETERS_INCORRECT);
   if(InpManualWinterH<-12 || InpManualWinterH>14)      return(INIT_PARAMETERS_INCORRECT);
   if(InpManualSummerH<-12 || InpManualSummerH>14)      return(INIT_PARAMETERS_INCORRECT);

   //--- Standard block 2: orphan object sweep. Bare product prefix, no
   //--- ChartID(), and it runs BEFORE a single new object is created.
   ObjectsDeleteAll(0,QKL_PREFIX);
   //--- FIX 1: EXPLICIT sweep for the Camarilla labels. QKL_PREFIX already
   //--- covers them; it is written out anyway because this is exactly the
   //--- after-a-crash cleanup that the original MetaQuotes code made
   //--- IMPOSSIBLE with its per-session changing prefix.
   ObjectsDeleteAll(0,QKL_CAM_PREFIX);

   //--- LEGACY SWEEP - one version only, then this line goes.
   //---
   //--- No sweep of any prefix but this product's own. A one-version
   //--- sweep of KL_ - its development-time prefix - stood here; it had
   //--- done its work on the developer's charts before the product ever
   //--- shipped, and a sweep of a prefix this product does not own would
   //--- delete a stranger's objects on every init.

   g_n_fvg=0; g_n_nymid=0; g_n_sess=0;
   g_lb_n=0;
   g_arc_ten_cleared=-1; g_arc_kij_cleared=-1;
   g_arc_ten_ok=false;   g_arc_kij_ok=false;
   g_arc_ten_val=0.0;    g_arc_kij_val=0.0;
   g_arc_ten_dir=0;      g_arc_kij_dir=0;
   g_mm_cleared=-1;      g_mm_ok=false;        g_mm_val=0.0;
   g_last_bar=0; g_last_refresh=0;
   g_off_auto_ok=false; g_off_stamp=0; g_off_try=0; g_off_reported=999999;
   g_ref_symbol=""; g_ref_agree=0;

   g_plots_applied=false;
   g_vw_cleared=-1; g_vw_ok=false; g_vw_force_full=true; g_vw_from=0;
   g_cam_cur_day=0; g_cam_force_full=true; g_cam_cleared=-1;
   g_cam_hist_tries=0; g_cam_hist_last=0; g_cam_hist_wait=2; g_cam_hist_msg=false;
   g_cam_hist_timer=false; g_cam_hist_kick=false;
   g_cam_alert_from=0; g_cam_alert_bar=0; g_cam_alert_day=0;
   g_cam_now_ok=false; g_cam_now_time=0; g_cam_now_src=0;
   for(int k=0;k<4;k++) g_cam_fired[k]=false;

   //--- Comment() is ONE shared line per chart, not ours. Clearing it
   //--- unconditionally at start-up wipes whatever an expert advisor or
   //--- another indicator on the same chart put there, which is how a
   //--- product earns "this thing deletes my EA's panel" on its page.
   //--- Nothing of ours is on it yet at init, so there is nothing to
   //--- clear; the loading note clears itself where it is raised.

   //--- Camarilla: ten plain data buffers, in the stock indicator's own order
   SetIndexBuffer( 0,B_CAM_H5,INDICATOR_DATA);
   SetIndexBuffer( 1,B_CAM_H4,INDICATOR_DATA);
   SetIndexBuffer( 2,B_CAM_H3,INDICATOR_DATA);
   SetIndexBuffer( 3,B_CAM_H2,INDICATOR_DATA);
   SetIndexBuffer( 4,B_CAM_H1,INDICATOR_DATA);
   SetIndexBuffer( 5,B_CAM_L1,INDICATOR_DATA);
   SetIndexBuffer( 6,B_CAM_L2,INDICATOR_DATA);
   SetIndexBuffer( 7,B_CAM_L3,INDICATOR_DATA);
   SetIndexBuffer( 8,B_CAM_L4,INDICATOR_DATA);
   SetIndexBuffer( 9,B_CAM_L5,INDICATOR_DATA);

   //--- ARC trend pair, Murrey, then the VWAP line and its band pairs.
   //--- EVERY data buffer comes first and every calculation buffer last:
   //--- MQL5 hands buffers to plots in order, so one calculation buffer
   //--- sitting in the middle slides every plot after it. The static guard
   //--- caught exactly that when the VWAP family was first wired in.
   SetIndexBuffer(10,B_TEN_UP,INDICATOR_DATA);
   SetIndexBuffer(11,B_TEN_DN,INDICATOR_DATA);
   SetIndexBuffer(12,B_KIJ_UP,INDICATOR_DATA);
   SetIndexBuffer(13,B_KIJ_DN,INDICATOR_DATA);
   SetIndexBuffer(14,B_MM48  ,INDICATOR_DATA);
   SetIndexBuffer(15,B_VWAP  ,INDICATOR_DATA);
   SetIndexBuffer(16,B_VWU1  ,INDICATOR_DATA);
   SetIndexBuffer(17,B_VWD1  ,INDICATOR_DATA);
   SetIndexBuffer(18,B_VWU2  ,INDICATOR_DATA);
   SetIndexBuffer(19,B_VWD2  ,INDICATOR_DATA);
   SetIndexBuffer(20,B_VWU3  ,INDICATOR_DATA);
   SetIndexBuffer(21,B_VWD3  ,INDICATOR_DATA);

   SetIndexBuffer(22,D_PDH   ,INDICATOR_DATA);
   SetIndexBuffer(23,D_PDL   ,INDICATOR_DATA);
   SetIndexBuffer(24,D_PWH   ,INDICATOR_DATA);
   SetIndexBuffer(25,D_PWL   ,INDICATOR_DATA);
   SetIndexBuffer(26,D_PMH   ,INDICATOR_DATA);
   SetIndexBuffer(27,D_PML   ,INDICATOR_DATA);
   SetIndexBuffer(28,D_TDH   ,INDICATOR_DATA);
   SetIndexBuffer(29,D_TDL   ,INDICATOR_DATA);
   SetIndexBuffer(30,D_NYM   ,INDICATOR_DATA);
   SetIndexBuffer(31,D_CPP   ,INDICATOR_DATA);
   SetIndexBuffer(32,D_CPT   ,INDICATOR_DATA);
   SetIndexBuffer(33,D_CPB   ,INDICATOR_DATA);
   SetIndexBuffer(34,D_SAO   ,INDICATOR_DATA);
   SetIndexBuffer(35,D_SAC   ,INDICATOR_DATA);
   SetIndexBuffer(36,D_SLO   ,INDICATOR_DATA);
   SetIndexBuffer(37,D_SLC   ,INDICATOR_DATA);
   SetIndexBuffer(38,D_SNO   ,INDICATOR_DATA);
   SetIndexBuffer(39,D_SNC   ,INDICATOR_DATA);

   SetIndexBuffer(40,A_TEN_ATR,INDICATOR_CALCULATIONS);
   SetIndexBuffer(41,A_TEN_LVL,INDICATOR_CALCULATIONS);
   SetIndexBuffer(42,A_TEN_DIR,INDICATOR_CALCULATIONS);
   SetIndexBuffer(43,A_KIJ_ATR,INDICATOR_CALCULATIONS);
   SetIndexBuffer(44,A_KIJ_LVL,INDICATOR_CALCULATIONS);
   SetIndexBuffer(45,A_KIJ_DIR,INDICATOR_CALCULATIONS);
   SetIndexBuffer(46,A_MM48   ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(47,A_VW_W   ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(48,A_VW_WP  ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(49,A_VW_WP2 ,INDICATOR_CALCULATIONS);

   DwReset();
   ScanPosLoad();
   ReadPosLoad();
   ChartSetInteger(0,CHART_EVENT_MOUSE_MOVE,true);
   ApplyPlotStyles();

   //--- WHAT IS ON. One line, at start-up.
   //---
   //--- Eleven families and a hundred inputs, and until now nothing
   //--- anywhere said which of them were switched on. Three rounds went
   //--- into a panel that was simply off, and every one of them would
   //--- have ended at a glance if this line had existed. It is a
   //--- statement of state, not a prompt: it never suggests turning
   //--- anything on.
   {
      string on = "";
      if(InpShowCamarilla)  on += "Camarilla ";
      if(InpShowFvg)        on += "FVG ";
      if(InpShowNyMid)      on += "NYmidnight ";
      if(InpShowPD || InpShowPW || InpShowPM || InpShowToday) on += "periodHL ";
      if(InpShowSessions)   on += "sessions ";
      if(InpShowArc)        on += "ARC ";
      if(InpShowMM48)       on += "Murrey ";
      if(InpShowVwap)       on += "VWAP ";
      if(InpShowCpr)        on += "CPR ";
      if(InpShowScan)       on += "scanner ";
      if(InpShowRead)       on += "read ";

      string off = "";
      if(!InpShowFvg)   off += "FVG ";
      if(!InpShowVwap)  off += "VWAP ";
      if(!InpShowScan)  off += "scanner ";
      if(!InpShowRead)  off += "read ";

      PrintFormat("Quant Key Levels %s: families ON - %s|  the optional ones still OFF - %s",
                  QKL_VERSION,(StringLen(on)>0?on:"none "),
                  (StringLen(off)>0?off:"none"));
   }

   IndicatorSetInteger(INDICATOR_DIGITS,_Digits);
   IndicatorSetString(INDICATOR_SHORTNAME,"Quant Key Levels "+QKL_VERSION);

   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(g_cam_hist_timer)
     {
      g_cam_hist_timer = false;
      EventKillTimer();
     }

   ObjectsDeleteAll(0,QKL_PREFIX);

   //--- Only if the line is OURS. See the note in OnInit.
   if(g_cam_hist_msg)
     {
      g_cam_hist_msg = false;
      Comment("");
     }

   //--- the last drop, whether or not its release was ever seen
   if(g_rd_placed || g_sc_placed)
      GlobalVariablesFlush();

   //--- whatever the drag borrowed, give back
   ChartSetInteger(0,CHART_MOUSE_SCROLL,true);

   ChartRedraw(0);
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
   //--- the chart has now applied its stored plot state over OnInit, so put
   //--- the real definition back. See ApplyPlotStyles.
   if(!g_plots_applied)
     {
      g_plots_applied = true;
      ApplyPlotStyles();
     }

   if(rates_total<10)
      return(0);

   ArraySetAsSeries(time,false);
   ArraySetAsSeries(open,false);
   ArraySetAsSeries(high,false);
   ArraySetAsSeries(low,false);
   ArraySetAsSeries(close,false);

   g_rt = rates_total;
   if(prev_calculated==0)
      DwWipe();
   EnsureOffset();

   CalcCamarilla(rates_total,prev_calculated,time,close);
   CalcArc(rates_total,prev_calculated,high,low,close);
   CalcMurrey(rates_total,prev_calculated,high,low);
   CalcVwap(rates_total,prev_calculated,time,high,low,close,tick_volume,volume);

   datetime t0 = time[rates_total-1];
   bool newBar = (t0!=g_last_bar);
   if(newBar)
      g_last_bar = t0;

   if(newBar || (TimeCurrent()-g_last_refresh)>=QKL_REFRESH_SEC)
     {
      g_last_refresh = TimeCurrent();
      RefreshAll(newBar);

      //--- after the refresh, because the registry is filled by the
      //--- families as they draw. A new bar always forces a refresh, so
      //--- the registry is never stale on the bar being judged.
      AlertsRun(rates_total,time,close);

      //--- BUILD then DRAW, in that order and in the same cycle. The
      //--- draw used to happen inside RefreshAll, which runs before
      //--- this - so the panel was always showing the PREVIOUS cycle's
      //--- reading, and on the first cycle it showed nothing at all.
      ReadBuild(rates_total,time,high,low,close);
      ReadDraw();
      TimerSync();
      ChartRedraw(0);
     }

   return(rates_total);
  }

//+------------------------------------------------------------------+
//| OnChartEvent - on scroll or scale change refresh the right edge   |
//| extensions and the label positions. NO PRICE CHANGES, drawing only.|
//|                                                                   |
//| The label layout is measured in PIXELS, so a zoom or a scale       |
//| change invalidates it. That relayout is cheap - it reuses the      |
//| queue the last refresh built and touches no market data - so it    |
//| runs on EVERY chart change and is deliberately not throttled;      |
//| otherwise labels would sit visibly wrong for up to three seconds   |
//| after every zoom. The full rebuild stays throttled.                |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_MOUSE_MOVE)
     {
      ScanOnMouse((int)lparam,(int)dparam,sparam);
      return;
     }

   if(id!=CHARTEVENT_CHART_CHANGE)
      return;

   FlushLabels();

   //--- the tag's origin is measured off the chart height, so a resize
   //--- moves it. Recomputed here rather than waiting for the next
   //--- refresh, which is up to three seconds away.
   OffsetTagDraw();
   ScanDraw();
   ReadDraw();       // every panel, not two of three

   ChartRedraw(0);

   if((TimeCurrent()-g_last_refresh)<QKL_REFRESH_SEC)
      return;
   g_last_refresh = TimeCurrent();
   RefreshAll(false);
  }
//+------------------------------------------------------------------+
