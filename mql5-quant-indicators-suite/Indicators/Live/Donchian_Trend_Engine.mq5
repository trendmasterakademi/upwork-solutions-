//+------------------------------------------------------------------+
//|                                        Donchian Trend Engine.mq5 |
//|                                                       algoteknik |
//|                         https://www.mql5.com/en/users/bugraky123 |
//+------------------------------------------------------------------+
//| STITCH 8 - the reading screen. Every line keeps an identity - the |
//| slow channel blue and heavy, the fast one yellow, system 1's exit |
//| magenta and dashed - and what the followed system acts on now is  |
//| lit, the rest dimmed toward the background: its two entry gates   |
//| while it is flat, its exit while it holds a trade. A dim line     |
//| lying on a lit one is not drawn there. The system's entries and   |
//| exits are marked on the level that made them. At the lines' right |
//| ends a tag says in words what a lit line does and where the       |
//| forming bar is tested - pinned to the chart's edge with an arrow  |
//| when that level is off the chart; the dim ones carry their        |
//| period. A panel,                                                  |
//| top left and draggable, reads the state, every line's job, the    |
//| level that matters and how far it is, and what the calendar does  |
//| next. Views: focus (default), story - only what the system acts   |
//| on - every line lit, and stitch 3's trend colours (classic). An   |
//| optional glow lies under the lit line, and the price is drawn     |
//| again over it.                                                    |
//|                                                                  |
//| STITCH 7 - the cloud: the band between the fast middle and the    |
//| slow middle, green where the fast middle is above, red where it   |
//| is below, toned toward the background; and right of the last bar  |
//| the cloud the calendar schedules, from the middles ahead, as far  |
//| as the fast window reaches. One fill, shifted fast-1 bars like    |
//| Ichimoku's, holds both, so no two fills ever meet: MT5 draws      |
//| fills with XOR where they overlap (MQLPASS 4 Ek). A fill also     |
//| hides what lies under it, and plots are drawn in index order, so  |
//| the cloud and the price redrawn on it are the first plots: every  |
//| bar the cloud reaches is drawn again in the chart's own colours   |
//| and mode - candles, bars or line - and every line and mark stands |
//| on both. Measured before it was drawn (dc_cloud.py,               |
//| ledger/clouds_GOLD): on XM GOLD the cloud is a picture of the     |
//| structure, not a predictor.                                       |
//|                                                                  |
//| STITCH 6 - volatility, as options; every default is the classic   |
//| system, and with them the indicator is stitch 5 to the last value.|
//|   A dead zone, in ATR (the Turtles' N) or in the standard         |
//|   deviation of 20 closes: a breakout must clear its band by it,   |
//|   and the fast middle takes a new side of the slow middle only    |
//|   beyond it - the width set on the bar it last changed side, so   |
//|   every crossing is still carried by price or the calendar and    |
//|   the calendar ahead stays exact. The fast bands keep the classic |
//|   rule.                                                           |
//|   The Turtles' stop, k x N from the fill; and their system 1      |
//|   filter: skip a breakout when the last one would have won (a     |
//|   shadow system 1 with the 2N stop decides).                      |
//| Measured before it was built (dc_vol.py, ledger/volatility_GOLD): |
//| on XM GOLD the dead zone gives fewer signals, not better ones.    |
//|                                                                  |
//| STITCH 5 - the calendar ahead. Stitches 1-3 run unchanged beneath;|
//| stitch 4 is the ruler (dc_ledger.py) and lives outside the chart. |
//|                                                                  |
//| THE CALENDAR AHEAD. The calendar's share of a band's path is      |
//| known in advance: while no bar prints beyond it, the band on bar  |
//| t+k is the extreme of the bars t+k-n+1 .. t it already holds. So  |
//| the indicator draws, right of the last bar, where the two middles |
//| and both systems' exits go if price prints no new extreme, and    |
//| marks the crossing of the middles that the calendar alone has     |
//| scheduled. It is a floor for an upper band and a ceiling for a    |
//| lower one - price can only push them further out - and exact      |
//| while the coming bars stay inside the fast channel ahead. Per bar |
//| it also publishes when that crossing comes and where and when     |
//| each exit takes its next step.                                    |
//|                                                                  |
//| STITCH 3 - the Turtles' two systems as states, and the lines take |
//| the colour of the trend. Stitches 1 and 2 run unchanged beneath.  |
//|                                                                  |
//| THE TWO CLOCKS. A Donchian band moves outward only on price and   |
//| inward only on the calendar: the upper band rises only when a bar |
//| prints above it and falls only when the bar holding the high      |
//| leaves the window. The lower band mirrors it.                     |
//|                                                                  |
//| THE SYSTEMS. Three channels: exit (10), fast (20), slow (55).     |
//|   System 1: in on a fast breakout, out on an exit breakout.       |
//|   System 2: in on a slow breakout, out on a fast breakout.        |
//| A breakout is a bar printing beyond the band of the bar before -  |
//| exactly a price step of that band - so both systems enter AND     |
//| leave on the price clock only. The calendar never changes a       |
//| system's state; it only carries the exit level along behind the   |
//| trade (the ratchet). On a bar that does both, the way out is      |
//| taken first, then the way in; a bar breaking both entry bands     |
//| enters nothing. States advance on closed bars only.               |
//| System 1's exit is drawn (dotted) as it stands during each bar -  |
//| the level that bar is held to, set by the bar before; the entry   |
//| bar starts the line at the level the next bar is held to. System  |
//| 2's exit is the fast band already on the chart and is published   |
//| only. The first system's filter (skip a breakout after a winning  |
//| one) needs the 2N stop - a volatility stitch.                     |
//|                                                                  |
//| COLOURS. The hue of the six lines follows one trend, chosen in    |
//| the inputs: system 2 (default), system 1, or the ladder of the    |
//| fast channel against the slow middle (+2 / +1 / -1 / -2). The     |
//| brightness keeps the clock: a line last moved by price is drawn   |
//| full, a line last moved by the calendar fades toward the          |
//| background. A crossing of the slow middle is marked on the closed |
//| bar that made it - circle: the fast middle, diamond: a fast band -|
//| in the colour of its new side, faded when the calendar alone      |
//| carried it across.                                                |
//|                                                                  |
//| dc_port.compute_all is the executable specification. The gate     |
//| runs both on the same bars and requires them to be identical;     |
//| where they disagree, the port is the spec.                        |
//+------------------------------------------------------------------+
#define ATDC_VERSION "1.0"

#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   ATDC_VERSION
#property description "Donchian Trend Engine with the Turtles' two systems: in on the 20 or 55-bar breakout, out on the 10 or 20-bar breakout. Both enter and leave on price only; the calendar only carries the exit along behind the trade."
#property description "Every line keeps its own colour; what the chosen system acts on now is lit, the rest dimmed. Its entries and exits are marked, tags and a panel say in words what each line does, and the cloud shows what the calendar does next. Every value is published for iCustom."
#property indicator_chart_window
#property indicator_buffers 127
#include <Generic\HashMap.mqh>
#property indicator_plots   78

//--- plots 0-7: the layers under everything - the cloud, the glow under the lit lines, and the price
//--- redrawn on both. A fill and
//--- a candle plot get their colour slots only from here: an instance built with no stored layout
//--- (added by code, or a first attach) left the cloud's second colour undefined without them -
//--- the falling cloud came out (48,0,48) in one instance and (194,167,217) in the next (harness
//--- 2026-09-26, GOLD H1). ApplyPlotStyles gives the real colours.
#property indicator_label1  "Cloud"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  clrNONE, clrNONE
#property indicator_label2  "Glow under the lit upper line"
#property indicator_type2   DRAW_COLOR_LINE
#property indicator_label3  "Glow under the lit lower line"
#property indicator_type3   DRAW_COLOR_LINE
#property indicator_label4  "Rising candles on the cloud"
#property indicator_type4   DRAW_CANDLES
#property indicator_color4  clrNONE, clrNONE, clrNONE
#property indicator_label5  "Falling candles on the cloud"
#property indicator_type5   DRAW_CANDLES
#property indicator_color5  clrNONE, clrNONE, clrNONE
#property indicator_label6  "Doji candles on the cloud"
#property indicator_type6   DRAW_CANDLES
#property indicator_color6  clrNONE, clrNONE, clrNONE
#property indicator_label7  "Bars on the cloud"
#property indicator_type7   DRAW_COLOR_BARS
#property indicator_color7  clrNONE, clrNONE, clrNONE
#property indicator_label8  "Line on the cloud"
#property indicator_type8   DRAW_LINE
#property indicator_color8  clrNONE
//--- plots 8-13: the six lines - hue = the trend, brightness = the clock of the latest move
#property indicator_label9  "Slow upper"
#property indicator_type9   DRAW_COLOR_LINE
#property indicator_width9  2
#property indicator_label10  "Slow middle"
#property indicator_type10   DRAW_COLOR_LINE
#property indicator_width10  2
#property indicator_label11  "Slow lower"
#property indicator_type11   DRAW_COLOR_LINE
#property indicator_width11  2
#property indicator_label12  "Fast upper"
#property indicator_type12   DRAW_COLOR_LINE
#property indicator_width12  1
#property indicator_label13  "Fast middle"
#property indicator_type13   DRAW_COLOR_LINE
#property indicator_width13  1
#property indicator_label14  "Fast lower"
#property indicator_type14   DRAW_COLOR_LINE
#property indicator_width14  1
//--- plots 14-15: the crossings of the slow middle
#property indicator_label15  "Slow middle crossed by the fast middle"
#property indicator_type15   DRAW_COLOR_ARROW
#property indicator_label16  "Slow middle crossed by a fast band"
#property indicator_type16   DRAW_COLOR_ARROW
//--- plots 16-21: the structure, for the Data Window and iCustom
#property indicator_label17  "Step: +2, +1, -1, -2"
#property indicator_type17   DRAW_NONE
#property indicator_label18 "Middle cross: 1 price, 2 calendar, 3 both"
#property indicator_type18  DRAW_NONE
#property indicator_label19 "Fast lower cross: 1 price, 2 calendar, 3 both"
#property indicator_type19  DRAW_NONE
#property indicator_label20 "Fast upper cross: 1 price, 2 calendar, 3 both"
#property indicator_type20  DRAW_NONE
#property indicator_label21 "Upper bands merged"
#property indicator_type21  DRAW_NONE
#property indicator_label22 "Lower bands merged"
#property indicator_type22  DRAW_NONE
//--- plots 22-23: system 1's exit, drawn - a colour line: lit, dim or not drawn
#property indicator_label23 "System 1 long exit"
#property indicator_type23  DRAW_COLOR_LINE
#property indicator_style23 STYLE_DOT
#property indicator_label24 "System 1 short exit"
#property indicator_type24  DRAW_COLOR_LINE
#property indicator_style24 STYLE_DOT
//--- plots 24-27: the systems, for the Data Window and iCustom
#property indicator_label25 "System 1: 1 long, -1 short, 0 flat"
#property indicator_type25  DRAW_NONE
#property indicator_label26 "System 2: 1 long, -1 short, 0 flat"
#property indicator_type26  DRAW_NONE
#property indicator_label27 "System 2 long exit"
#property indicator_type27  DRAW_NONE
#property indicator_label28 "System 2 short exit"
#property indicator_type28  DRAW_NONE
//--- plots 28-32: the calendar ahead, drawn right of the last bar (shifted plots)
#property indicator_label29 "Slow middle ahead"
#property indicator_type29  DRAW_COLOR_LINE
#property indicator_style29 STYLE_DOT
#property indicator_label30 "Fast middle ahead"
#property indicator_type30  DRAW_COLOR_LINE
#property indicator_style30 STYLE_DOT
#property indicator_label31 "System 1 exit ahead"
#property indicator_type31  DRAW_COLOR_LINE
#property indicator_style31 STYLE_DOT
#property indicator_label32 "System 2 exit ahead"
#property indicator_type32  DRAW_COLOR_LINE
#property indicator_style32 STYLE_DOT
#property indicator_label33 "Crossing the calendar has scheduled"
#property indicator_type33  DRAW_COLOR_ARROW
//--- plots 33-37: the calendar ahead, per bar, for the Data Window and iCustom
#property indicator_label34 "Calendar crossing of the middles in, bars: + up, - down"
#property indicator_type34  DRAW_NONE
#property indicator_label35 "System 1 exit next step"
#property indicator_type35  DRAW_NONE
#property indicator_label36 "System 1 exit next step in, bars"
#property indicator_type36  DRAW_NONE
#property indicator_label37 "System 2 exit next step"
#property indicator_type37  DRAW_NONE
#property indicator_label38 "System 2 exit next step in, bars"
#property indicator_type38  DRAW_NONE
//--- plots 38-67: every other published value, for iCustom only (hidden from the Data Window).
//--- An INDICATOR_DATA buffer without a plot cannot be read through iCustom: CopyBuffer fails
//--- with 4806 (measured 2026-09-25, buffers 43-72 of the stitch 5 build) - so each has a plot.
#property indicator_label39 "Slow upper move: +1 price, -2 calendar"
#property indicator_type39  DRAW_NONE
#property indicator_label40 "Slow middle move: direction x cause"
#property indicator_type40  DRAW_NONE
#property indicator_label41 "Slow lower move: -1 price, +2 calendar"
#property indicator_type41  DRAW_NONE
#property indicator_label42 "Slow high age, bars"
#property indicator_type42  DRAW_NONE
#property indicator_label43 "Slow high leaves in, bars"
#property indicator_type43  DRAW_NONE
#property indicator_label44 "Slow low age, bars"
#property indicator_type44  DRAW_NONE
#property indicator_label45 "Slow low leaves in, bars"
#property indicator_type45  DRAW_NONE
#property indicator_label46 "Fast upper move: +1 price, -2 calendar"
#property indicator_type46  DRAW_NONE
#property indicator_label47 "Fast middle move: direction x cause"
#property indicator_type47  DRAW_NONE
#property indicator_label48 "Fast lower move: -1 price, +2 calendar"
#property indicator_type48  DRAW_NONE
#property indicator_label49 "Fast high age, bars"
#property indicator_type49  DRAW_NONE
#property indicator_label50 "Fast high leaves in, bars"
#property indicator_type50  DRAW_NONE
#property indicator_label51 "Fast low age, bars"
#property indicator_type51  DRAW_NONE
#property indicator_label52 "Fast low leaves in, bars"
#property indicator_type52  DRAW_NONE
#property indicator_label53 "Exit upper"
#property indicator_type53  DRAW_NONE
#property indicator_label54 "Exit middle"
#property indicator_type54  DRAW_NONE
#property indicator_label55 "Exit lower"
#property indicator_type55  DRAW_NONE
#property indicator_label56 "Exit upper move: +1 price, -2 calendar"
#property indicator_type56  DRAW_NONE
#property indicator_label57 "Exit middle move: direction x cause"
#property indicator_type57  DRAW_NONE
#property indicator_label58 "Exit lower move: -1 price, +2 calendar"
#property indicator_type58  DRAW_NONE
#property indicator_label59 "Exit high age, bars"
#property indicator_type59  DRAW_NONE
#property indicator_label60 "Exit high leaves in, bars"
#property indicator_type60  DRAW_NONE
#property indicator_label61 "Exit low age, bars"
#property indicator_type61  DRAW_NONE
#property indicator_label62 "Exit low leaves in, bars"
#property indicator_type62  DRAW_NONE
#property indicator_label63 "Slow upper cause: 1 price, 2 calendar, 3 both"
#property indicator_type63  DRAW_NONE
#property indicator_label64 "Slow middle cause: 1 price, 2 calendar, 3 both"
#property indicator_type64  DRAW_NONE
#property indicator_label65 "Slow lower cause: 1 price, 2 calendar, 3 both"
#property indicator_type65  DRAW_NONE
#property indicator_label66 "Fast upper cause: 1 price, 2 calendar, 3 both"
#property indicator_type66  DRAW_NONE
#property indicator_label67 "Fast middle cause: 1 price, 2 calendar, 3 both"
#property indicator_type67  DRAW_NONE
#property indicator_label68 "Fast lower cause: 1 price, 2 calendar, 3 both"
#property indicator_type68  DRAW_NONE
//--- plots 68-71: the Turtle stops, drawn, one plot per side (MQLPASS 7.3)
#property indicator_label69 "System 1 long stop"
#property indicator_type69  DRAW_LINE
#property indicator_style69 STYLE_DASHDOT
#property indicator_label70 "System 1 short stop"
#property indicator_type70  DRAW_LINE
#property indicator_style70 STYLE_DASHDOT
#property indicator_label71 "System 2 long stop"
#property indicator_type71  DRAW_LINE
#property indicator_style71 STYLE_DASHDOT
#property indicator_label72 "System 2 short stop"
#property indicator_type72  DRAW_LINE
#property indicator_style72 STYLE_DASHDOT
//--- plots 72-74: volatility, for the Data Window and iCustom
#property indicator_label73 "N, the Turtles' ATR 20"
#property indicator_type73  DRAW_NONE
#property indicator_label74 "Dead zone, price"
#property indicator_type74  DRAW_NONE
#property indicator_label75 "System 1 filter: the last breakout won 1, lost 0"
#property indicator_type75  DRAW_NONE
//--- plots 75-77: the followed system's entries and exits, on the level that made them
#property indicator_label76 "The system entered long"
#property indicator_type76  DRAW_ARROW
#property indicator_label77 "The system entered short"
#property indicator_type77  DRAW_ARROW
#property indicator_label78 "The system left its trade"
#property indicator_type78  DRAW_ARROW

#define ATDC_PREFIX      "ATDC_"
#define ATDC_MIN_PERIOD  2
#define ATDC_MAX_PERIOD  500
#define ATDC_PLOTS       78
#define ATDC_BUFFERS     127
#define ATDC_N_PERIOD    20               // the Turtles' N: Wilder's average true range
#define ATDC_SD_PERIOD   20               // the standard deviation of the last closes
#define ATDC_SHADOW_N    2.0              // the Turtles' losing breakout: 2N against the fill
#define ATDC_FONT        "Trebuchet MS"   // MQLPASS 11.5: a family name, no style suffix
#define ATDC_FONT_NUM    "Consolas"       // MQLPASS 11.3: levels and distances in a monospace face
#define ATDC_FONT_SPARE  "Arial"          // where a face does not resolve (MQLPASS 11.5)
#define ATDC_STORE       "ATDC#panel"     // the panel's dragged place, kept with the chart: outside the sweep
#define ATDC_PROBE_TICKS 40               // the timer's tries at finding this instance on its chart: 10 s
#define ATDC_STYLE_A     "ATDC#style"     // the chart's own colours before the product's, 1-7: outside the sweep
#define ATDC_STYLE_B     "ATDC#style2"    // ... and 8-13: a label holds 63 characters (MQLPASS 10.4)

//--- causes; a move code or a crossing code is plus or minus one of these.
//--- As bits: price = 1, calendar = 2, both = 1|2 = 3.
#define ATDC_PRICE       1
#define ATDC_CALENDAR    2
#define ATDC_BOTH        3
//--- hues of the six lines; colour index = hue * 2 + (faded ? 1 : 0)
#define ATDC_HUE_FLAT      0
#define ATDC_HUE_UP        1
#define ATDC_HUE_DOWN      2
#define ATDC_HUE_UP_WEAK   3
#define ATDC_HUE_DOWN_WEAK 4
#define ATDC_HUES          5
#define ATDC_LINE_COLOURS  10
//--- colours of a crossing mark: 0 unused, 1 up, 2 up faded, 3 down, 4 down faded
#define ATDC_MARK_COLOURS  5
//--- Wingdings marks
#define ATDC_ARROW_MID   108   // solid circle: the fast middle crossed
#define ATDC_ARROW_HALF  117   // solid diamond: a fast band crossed
#define ATDC_ARROW_AHEAD 161   // hollow circle: a crossing the calendar has scheduled
#define ATDC_ARROW_LONG  233   // the followed system entered long
#define ATDC_ARROW_SHORT 234   // ... entered short
#define ATDC_ARROW_EXIT  251   // ... left its trade
#define ATDC_EVENT_SHIFT 12    // pixels an entry arrow stands off the level it broke
//--- the reading views (stitch 8): a line's colour index is lit, dim, or not drawn
#define ATDC_LIT         0
#define ATDC_DIM         1
#define ATDC_HIDE        2
#define ATDC_VIEW_SLOTS  3
#define ATDC_GLOW_WIDTH  9     // pixels
#define ATDC_GLOW_FADE   74    // the glow: its line's colour this far toward the background
#define ATDC_AHEAD_FADE  30    // a lit line ahead of the last bar: the calendar's tone of its colour
#define ATDC_NAME_FADE   35    // a dim line's period at its right end
#define ATDC_PANEL_ROWS  9
#define ATDC_TAGS        10
#define ATDC_RECTS       14               // the tags' layout: the tags, the zone's two lines, the calendar's mark and words

enum ENUM_ATDC_TREND
  {
   ATDC_TREND_S2     = 0,  // System 2: in on the slow breakout, out on the fast
   ATDC_TREND_S1     = 1,  // System 1: in on the fast breakout, out on the exit
   ATDC_TREND_LADDER = 2   // The ladder: the fast channel against the slow middle
  };

enum ENUM_ATDC_VIEW
  {
   ATDC_VIEW_FOCUS   = 0,  // Focus: every line, what the system acts on now lit
   ATDC_VIEW_STORY   = 1,  // Story: only what the system acts on now
   ATDC_VIEW_ALL     = 2,  // Every line lit
   ATDC_VIEW_CLASSIC = 3   // Classic: the trend's colour, faded by the calendar
  };

input group "1. Channels"
input int             InpFastPeriod  = 20;                 // Fast channel, bars: system 1 in, system 2 out
input int             InpSlowPeriod  = 55;                 // Slow channel, bars: system 2 in
input int             InpExitPeriod  = 10;                 // Exit channel, bars: system 1 out
input group "2. View"
input ENUM_ATDC_VIEW  InpView        = ATDC_VIEW_FOCUS;    // View
input ENUM_ATDC_TREND InpFollow      = ATDC_TREND_S1;      // The view follows (the ladder colours the classic view only)
input color           InpColSlow     = C'70,150,255';      // Slow channel: the big breakout
input color           InpColFast     = C'255,215,0';       // Fast channel: the small breakout
input color           InpColExit     = C'255,60,220';      // Exit channel: system 1's exit
input int             InpDimPct      = 62;                 // Dim lines: fade toward the background, percent
input bool            InpGlow        = false;              // Glow under the lit line
input group "3. Trend colors"
input color           InpColUp       = C'38,166,91';       // Up: long entries, the rising cloud, the classic long
input color           InpColDown     = C'214,69,65';       // Down: short entries, the falling cloud, the classic short
input color           InpColFlat     = C'140,140,140';     // Flat: a trade left, the classic flat
input color           InpColUpWeak   = C'86,156,214';      // Classic ladder: only the fast middle above the slow middle
input color           InpColDownWeak = C'222,150,78';      // Classic ladder: only the fast middle below the slow middle
input int             InpFadePct     = 55;                 // Classic: fade of a line last moved by the calendar, percent
enum ENUM_ATDC_CHART
  {
   ATDC_CHART_OWN    = 0,  // The product's: black, green up, red down
   ATDC_CHART_KEEP   = 1   // Keep the chart's own colours
  };

enum ENUM_ATDC_UNIT
  {
   ATDC_UNIT_OFF = 0,      // Off: the classic system
   ATDC_UNIT_ATR = 1,      // ATR: the Turtles' N (20 bars)
   ATDC_UNIT_STD = 2       // Standard deviation of the last 20 closes
  };

enum ENUM_ATDC_ZONE_AT
  {
   ATDC_ZONE_BOTH      = 0,   // Breakouts and the middles' crossing
   ATDC_ZONE_BREAKOUTS = 1,   // Breakouts only
   ATDC_ZONE_CROSSINGS = 2    // The middles' crossing only
  };

input group "4. The calendar ahead"
input bool            InpShowAhead   = true;               // Draw where the lines go if price prints no new extreme
input group "5. Volatility"
input ENUM_ATDC_UNIT  InpVolUnit     = ATDC_UNIT_OFF;      // Dead zone measured in
input double          InpVolZone     = 0.5;                // Dead zone, in units: how far beyond counts
input ENUM_ATDC_ZONE_AT InpVolAt     = ATDC_ZONE_BOTH;     // Dead zone applies to
input group "6. Turtle rules"
input double          InpStopN          = 0.0;                // Stop, in N from the fill (0 = off; the Turtles used 2)
input bool            InpS1Filter       = false;              // System 1 skips a breakout when the last one would have won
input double          InpTrailTriggerN  = 0.0;                // Profit lock trigger in N (0 = off; e.g. 1.5 locks profit)
input double          InpTrailDistanceN = 1.5;                // Trailing distance in N after trigger
input group "7. Cloud"
input int             InpCloudPct       = 28;                 // Cloud strength, percent of the colour over the background (0 = off)
input group "8. Panel and tags"
input bool            InpPanel          = true;               // Reading panel (drag it where you like)
input int             InpPanelX         = 12;                 // Panel: pixels from the left edge
input int             InpPanelY         = 28;                 // Panel: pixels from the top edge
input int             InpPanelFont      = 9;                  // Panel: font size
input bool            InpShowMTF        = false;              // Show MTF Ladder Matrix on panel
input bool            InpShowStats      = false;              // Show Win-Rate Performance on panel
input bool            InpTags           = true;               // Tags at the lines' right ends, the calendar's words
input int             InpTagFont        = 8;                  // Tags: font size
input group "9. Chart"
input ENUM_ATDC_CHART InpChart          = ATDC_CHART_OWN;     // Chart colours when the indicator is attached
input group "10. Alerts"
input bool            InpAlertBreakout  = false;              // Alert on system entry breakout
input bool            InpAlertExit      = false;              // Alert on trade exit
input bool            InpAlertCalendar  = false;              // Alert on calendar scheduled crossing
input bool            InpAlertPopup     = true;               // Terminal popup alert
input bool            InpAlertPush      = false;              // Mobile push notification
input bool            InpAlertSound     = false;              // Play sound

#ifdef ATDC_DEV
input group "DEV"
input string InpDevTag     = "";               // Dump file name suffix
input int    InpDevBars    = 5000;             // Bars written to the dump
#endif

//--- buffers, in iCustom order
double C_Fast[], C_Slow[];                                               // 0-1   the cloud, shifted fast-1 bars (plot 0)
double G_Up[], G_CUp[], G_Dn[], G_CDn[];                                 // 2-5   the glow under the lit lines + colour (plots 1-2)
double K_UpO[], K_UpH[], K_UpL[], K_UpC[];                               // 6-9   rising candles on the cloud (plot 3)
double K_DnO[], K_DnH[], K_DnL[], K_DnC[];                               // 10-13 falling candles (plot 4)
double K_DjO[], K_DjH[], K_DjL[], K_DjC[];                               // 14-17 doji candles (plot 5)
double B_O[], B_H[], B_L[], B_C[], B_Col[];                              // 18-22 bars + colour (plot 6)
double L_Close[];                                                        // 23    the line (plot 7)
double S_Upper[], S_CU[], S_Mid[], S_CM[], S_Lower[], S_CL[];            // 24-29 slow lines + colour
double F_Upper[], F_CU[], F_Mid[], F_CM[], F_Lower[], F_CL[];            // 30-35 fast lines + colour
double X_MarkMid[], X_CMarkMid[], X_MarkHalf[], X_CMarkHalf[];           // 36-39 crossing marks + colour
double X_Step[], X_CrossM[], X_CrossL[], X_CrossU[];                     // 40-43 step, crossing codes
double X_MergedU[], X_MergedL[];                                         // 44-45 1 = bands merged
double T_Exit1Long[], T_CExit1Long[], T_Exit1Short[], T_CExit1Short[];   // 46-49 system 1 exit + colour, drawn
double T_Pos1[], T_Pos2[];                                               // 50-51 system states
double T_Exit2Long[], T_Exit2Short[];                                    // 52-53 system 2 exit
double P_SlowMid[], P_CSlowMid[], P_FastMid[], P_CFastMid[];             // 54-57 the middles ahead + colour
double P_Exit1[], P_CExit1[], P_Exit2[], P_CExit2[];                     // 58-61 the exits ahead + colour
double P_Cross[], P_CCross[];                                            // 62-63 the scheduled crossing + colour
double X_CalCross[];                                                     // 64    calendar crossing in, bars
double T_Exit1Next[], T_Exit1NextIn[], T_Exit2Next[], T_Exit2NextIn[];   // 65-68 each exit's next step
double S_MoveU[], S_MoveM[], S_MoveL[], S_AgeH[], S_LeftH[], S_AgeL[], S_LeftL[];   // 69-75 hidden plots 38-44
double F_MoveU[], F_MoveM[], F_MoveL[], F_AgeH[], F_LeftH[], F_AgeL[], F_LeftL[];   // 76-82 hidden plots 45-51
double E_Upper[], E_Mid[], E_Lower[];                                    // 83-85 exit channel, 52-54
double E_MoveU[], E_MoveM[], E_MoveL[], E_AgeH[], E_LeftH[], E_AgeL[], E_LeftL[];   // 86-92 hidden plots 55-61
double S_KU[], S_KM[], S_KL[];                                           // 93-95 latest cause, slow lines, 62-64
double F_KU[], F_KM[], F_KL[];                                           // 96-98 latest cause, fast lines, 65-67
double T_Stop1L[], T_Stop1S[], T_Stop2L[], T_Stop2S[];                   // 99-102 the stops, drawn (plots 68-71)
double V_N[], V_Zone[], T_S1Won[];                                       // 103-105 N, dead zone, S1 filter (72-74)
double EV_Long[], EV_Short[], EV_Exit[];                                 // 106-108 the followed system's entries and exits (75-77)
double W_SideU[], W_SideM[], W_SideL[];                                  // 109-111 working state
double E_KU[], E_KM[], E_KL[];                                           // 112-114 working state
double W_Th[];                                                           // 115   dead zone set at the last side change
double V_Unit[];                                                         // 116   the dead zone's unit per bar
double T_Fill1[], T_Age1[], T_Lvl1[];                                    // 117-119 system 1 trade: fill, bars held, stop
double T_Fill2[], T_Age2[], T_Lvl2[];                                    // 120-122 system 2 trade
double SH_Pos[], SH_Fill[], SH_Age[], SH_Lvl[];                          // 123-126 the shadow system 1 (the filter)

//--- the calendar ahead of one bar: su[k] / sl[k] = the band on bar t+k if no bar after t
//--- prints beyond it, k = 0 .. n-1 (k = 0 is the band on bar t itself)
double g_sUs[ATDC_MAX_PERIOD], g_sLs[ATDC_MAX_PERIOD];
double g_sUf[ATDC_MAX_PERIOD], g_sLf[ATDC_MAX_PERIOD];
double g_sUe[ATDC_MAX_PERIOD], g_sLe[ATDC_MAX_PERIOD];
int    g_aheadT = -1;             // the bar the drawn projection belongs to, -1 none

bool   g_stylesApplied = false;   // re-applied once on the first OnCalculate (MQLPASS 7.1)
color  g_bg = clrBlack;           // the background the faded colours are mixed toward
color  g_hue[ATDC_HUES];
//--- the chart's own price colours and mode: the price redrawn on the cloud copies them
color  g_cUp = clrNONE, g_cDown = clrNONE, g_cBull = clrNONE, g_cBear = clrNONE, g_cLine = clrNONE;
long   g_mode = -1;
int    g_plotsAvail = ATDC_PLOTS; // plots this instance really has (MQLPASS 7.4)
string g_inst = ATDC_PREFIX;      // this instance's object prefix: product prefix + token, never ChartID

#ifdef ATDC_DEV
bool g_dumped = false;
#endif

//+------------------------------------------------------------------+
//| A colour moved pct percent of the way to the chart background.    |
//+------------------------------------------------------------------+
color ATDC_Fade(const color c, const int pct)
  {
   int ci = (int)c;
   int bi = (int)g_bg;
   int r  = ci & 0xFF;
   int g  = (ci >> 8) & 0xFF;
   int b  = (ci >> 16) & 0xFF;
   int br = bi & 0xFF;
   int bg = (bi >> 8) & 0xFF;
   int bb = (bi >> 16) & 0xFF;
   r += (br - r) * pct / 100;
   g += (bg - g) * pct / 100;
   b += (bb - b) * pct / 100;
   return((color)(r | (g << 8) | (b << 16)));
  }

//+------------------------------------------------------------------+
//| Plot styles. The chart stores every plot's type, style, width and |
//| colour and imposes them again AFTER the indicator has started, by |
//| plot index, so this runs in OnInit and once more on the first     |
//| OnCalculate (MQLPASS 7.1), and again when the background changes, |
//| because the faded colours are mixed toward it. Colours come from  |
//| the Inputs tab only. The draw type of a plot is a constant, never |
//| an input (MQLPASS 3 Blok 10). A plot's width and dash hold for    |
//| all its bars; only its colour changes from bar to bar - so the    |
//| reading views light a line or dim it by colour, never by width.   |
//+------------------------------------------------------------------+
//--- the reading views' three colour slots of a line: lit, dim, not drawn. litFade tones the lit
//--- colour toward the background (0 for a line on the chart, more for the calendar ahead)
void ATDC_ViewSlots(const int p, const color identity, const int litFade)
  {
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, ATDC_VIEW_SLOTS);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, ATDC_LIT, ATDC_Fade(identity, litFade));
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, ATDC_DIM, ATDC_Fade(identity, InpDimPct));
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, ATDC_HIDE, clrNONE);
  }

//--- one of the six lines: the classic view gives it the trend's ten colours and stitch 3's
//--- width; the reading views its identity colour, lit or dim, and a width by its weight
void ATDC_LinePlot(const int p, const string label, const color identity, const int classicWidth,
                   const int viewWidth)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, true);
   if(InpView != ATDC_VIEW_CLASSIC)
     {
      PlotIndexSetInteger(p, PLOT_LINE_WIDTH, viewWidth);
      ATDC_ViewSlots(p, identity, 0);
      return;
     }
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, classicWidth);
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, ATDC_LINE_COLOURS);
   for(int h = 0; h < ATDC_HUES; h++)
     {
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2 * h,     g_hue[h]);
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2 * h + 1, ATDC_Fade(g_hue[h], InpFadePct));
     }
  }

//--- a crossing mark. The two on the slow middle belong to the classic view: in the reading
//--- views the cloud changes colour on the same bars (stitch 7, measured), so they are not
//--- drawn; the calendar's scheduled crossing (always) is drawn in every view
void ATDC_MarkPlot(const int p, const string label, const int arrow, const bool always)
  {
   bool on = (always || InpView == ATDC_VIEW_CLASSIC);
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_ARROW);
   PlotIndexSetInteger(p, PLOT_ARROW, arrow);
   PlotIndexSetInteger(p, PLOT_ARROW_SHIFT, 0);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, true);
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, ATDC_MARK_COLOURS);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, on ? InpColFlat : clrNONE);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, on ? InpColUp : clrNONE);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2, on ? ATDC_Fade(InpColUp, InpFadePct) : clrNONE);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 3, on ? InpColDown : clrNONE);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 4, on ? ATDC_Fade(InpColDown, InpFadePct) : clrNONE);
  }

//--- system 1's exit: a colour line, so that in the reading views it can be lit, dim, or not
//--- drawn where it lies on a lit line; the classic view keeps its one dotted colour. Width 1:
//--- a dash draws at width 1 only
void ATDC_ExitPlot(const int p, const string label, const color classic)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, true);
   if(InpView != ATDC_VIEW_CLASSIC)
     {
      PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_DASH);
      ATDC_ViewSlots(p, InpColExit, 0);
      return;
     }
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_DOT);
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, 1);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, classic);
  }

//--- the glow under a lit line (stitch 8, off by default): wide, in its line's colour toned toward
//--- the background; slot 0 the slow channel, 1 the fast, 2 system 1's exit. Drawn before the
//--- price, so every bar it passes is drawn again over it
void ATDC_GlowPlot(const int p, const string label)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, ATDC_GLOW_WIDTH);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);        // the lit line's own value, already shown
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, 3);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, ATDC_Fade(InpColSlow, ATDC_GLOW_FADE));
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, ATDC_Fade(InpColFast, ATDC_GLOW_FADE));
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2, ATDC_Fade(InpColExit, ATDC_GLOW_FADE));
  }

//--- the followed system entered or left: an arrow on the level it broke, an entry shifted off
//--- the level by shift pixels (+ down, - up); not drawn in the classic view
void ATDC_EventPlot(const int p, const string label, const int arrow, const color colour, const int shift)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_ARROW);
   PlotIndexSetInteger(p, PLOT_ARROW, arrow);
   PlotIndexSetInteger(p, PLOT_ARROW_SHIFT, shift);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 2);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, (InpView == ATDC_VIEW_CLASSIC) ? clrNONE : colour);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);        // sparse: a value on a handful of bars
  }

void ATDC_ValuePlot(const int p, const string label)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, true);
  }

//--- a Turtle stop: a fixed level from the fill until the trade ends, dash-dot in the side's colour.
//--- In the reading views the followed system's stops are lit, the other's dimmed (focus), not
//--- drawn (story) or lit (every line)
void ATDC_StopPlot(const int p, const string label, const color colour, const bool followed)
  {
   color c = colour;
   if(InpView != ATDC_VIEW_CLASSIC && !followed && InpView != ATDC_VIEW_ALL)
      c = (InpView == ATDC_VIEW_STORY) ? clrNONE : ATDC_Fade(colour, InpDimPct);
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_DASHDOT);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, c);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, true);
  }

//--- a value for iCustom only: a plot of its own, because CopyBuffer cannot read an
//--- INDICATOR_DATA buffer that has none (4806), hidden from the Data Window
void ATDC_HiddenPlot(const int p, const string label)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_NONE);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);
  }

//--- a line of the calendar ahead: dotted, the six lines' palette; drawn in the faded
//--- tone, because everything ahead is the calendar's - in the reading views its line's
//--- identity, toned (lit), dim, or not drawn
void ATDC_AheadPlot(const int p, const string label, const color identity)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_DOT);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);        // ahead of the last bar: no bar to show it on
   if(InpView != ATDC_VIEW_CLASSIC)
     {
      ATDC_ViewSlots(p, identity, ATDC_AHEAD_FADE);
      return;
     }
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, ATDC_LINE_COLOURS);
   for(int h = 0; h < ATDC_HUES; h++)
     {
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2 * h,     g_hue[h]);
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2 * h + 1, ATDC_Fade(g_hue[h], InpFadePct));
     }
  }

//--- the cloud: one fill, the first colour where the fast middle is above the slow one, the
//--- second where below; InpCloudPct percent of the colour over the background, because a fill
//--- has no transparency (MQLPASS 4 Ek). Its two middles are already in the Data Window.
void ATDC_CloudPlot(const int p, const string label)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_FILLING);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, 2);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, ATDC_Fade(InpColUp, 100 - InpCloudPct));
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, ATDC_Fade(InpColDown, 100 - InpCloudPct));
  }

//--- the chart's candles drawn again on the cloud: outline, bullish body, bearish body. The
//--- outline is one colour per plot, so rising, falling and doji bars have a plot each.
void ATDC_CandlePlot(const int p, const string label, const color edge, const color bull, const color bear)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_CANDLES);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);        // the bar's own prices
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, 3);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, edge);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, bull);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2, bear);
  }

//--- the chart's bars drawn again on the cloud: colour 0 rising, 1 falling, 2 doji
void ATDC_BarsPlot(const int p, const string label, const color up, const color down, const color doji)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_COLOR_BARS);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(p, PLOT_COLOR_INDEXES, 3);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, up);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, down);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2, doji);
  }

//--- the chart's close line drawn again on the cloud
void ATDC_PriceLinePlot(const int p, const string label, const color colour)
  {
   PlotIndexSetString (p, PLOT_LABEL, label);
   PlotIndexSetInteger(p, PLOT_DRAW_TYPE, DRAW_LINE);
   PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 1);
   PlotIndexSetInteger(p, PLOT_LINE_COLOR, colour);
   PlotIndexSetInteger(p, PLOT_SHOW_DATA, false);
  }

//+------------------------------------------------------------------+
//| The chart's background, price colours and mode - read where the   |
//| styles are set (OnInit, the first OnCalculate, a chart change),   |
//| never on a tick (MQLPASS 11.7). True when any of them changed.    |
//+------------------------------------------------------------------+
bool ATDC_ReadChart()
  {
   color bg   = (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   color up   = (color)ChartGetInteger(0, CHART_COLOR_CHART_UP);
   color down = (color)ChartGetInteger(0, CHART_COLOR_CHART_DOWN);
   color bull = (color)ChartGetInteger(0, CHART_COLOR_CANDLE_BULL);
   color bear = (color)ChartGetInteger(0, CHART_COLOR_CANDLE_BEAR);
   color line = (color)ChartGetInteger(0, CHART_COLOR_CHART_LINE);
   long  mode = ChartGetInteger(0, CHART_MODE);
   bool  changed = (bg != g_bg || up != g_cUp || down != g_cDown || bull != g_cBull || bear != g_cBear ||
                    line != g_cLine || mode != g_mode);
   g_bg    = bg;
   g_cUp   = up;
   g_cDown = down;
   g_cBull = bull;
   g_cBear = bear;
   g_cLine = line;
   g_mode  = mode;
   return(changed);
  }

void ATDC_ApplyPlotStyles()
  {
   ATDC_ReadChart();
   g_hue[ATDC_HUE_FLAT]      = InpColFlat;
   g_hue[ATDC_HUE_UP]        = InpColUp;
   g_hue[ATDC_HUE_DOWN]      = InpColDown;
   g_hue[ATDC_HUE_UP_WEAK]   = InpColUpWeak;
   g_hue[ATDC_HUE_DOWN_WEAK] = InpColDownWeak;

   //--- plots 0-7: the cloud, the glow, then the price drawn again on both as the chart draws it.
   //--- The buffers hold every layer whatever the mode; only the chart's own mode gets colours.
   //--- A doji candle is drawn in the chart's line colour (CHART_COLOR_CHART_LINE).
   bool candles = (g_mode == CHART_CANDLES);
   bool bars    = (g_mode == CHART_BARS);
   bool line    = (g_mode == CHART_LINE);
   bool s1      = (ATDC_Followed() == 1);
   ATDC_CloudPlot(0, "Cloud");
   ATDC_GlowPlot(1, "Glow under the lit upper line");
   ATDC_GlowPlot(2, "Glow under the lit lower line");
   ATDC_CandlePlot(3, "Rising candles on the cloud", candles ? g_cUp : clrNONE,
                   candles ? g_cBull : clrNONE, candles ? g_cBear : clrNONE);
   ATDC_CandlePlot(4, "Falling candles on the cloud", candles ? g_cDown : clrNONE,
                   candles ? g_cBull : clrNONE, candles ? g_cBear : clrNONE);
   ATDC_CandlePlot(5, "Doji candles on the cloud", candles ? g_cLine : clrNONE,
                   candles ? g_cLine : clrNONE, candles ? g_cLine : clrNONE);
   ATDC_BarsPlot(6, "Bars on the cloud", bars ? g_cUp : clrNONE, bars ? g_cDown : clrNONE,
                 bars ? g_cLine : clrNONE);
   ATDC_PriceLinePlot(7, "Line on the cloud", line ? g_cLine : clrNONE);

   ATDC_LinePlot(8, "Slow upper",  InpColSlow, 2, 3);
   ATDC_LinePlot(9, "Slow middle", InpColSlow, 2, 1);
   ATDC_LinePlot(10, "Slow lower",  InpColSlow, 2, 3);
   ATDC_LinePlot(11, "Fast upper",  InpColFast, 1, 2);
   ATDC_LinePlot(12, "Fast middle", InpColFast, 1, 1);
   ATDC_LinePlot(13, "Fast lower",  InpColFast, 1, 2);
   ATDC_MarkPlot(14, "Slow middle crossed by the fast middle", ATDC_ARROW_MID, false);
   ATDC_MarkPlot(15, "Slow middle crossed by a fast band",     ATDC_ARROW_HALF, false);
   ATDC_ValuePlot(16,  "Step: +2, +1, -1, -2");
   ATDC_ValuePlot(17,  "Middle cross: 1 price, 2 calendar, 3 both");
   ATDC_ValuePlot(18, "Fast lower cross: 1 price, 2 calendar, 3 both");
   ATDC_ValuePlot(19, "Fast upper cross: 1 price, 2 calendar, 3 both");
   ATDC_ValuePlot(20, "Upper bands merged");
   ATDC_ValuePlot(21, "Lower bands merged");
   ATDC_ExitPlot(22, StringFormat("System 1 long exit: %d-bar low", InpExitPeriod), InpColUp);
   ATDC_ExitPlot(23, StringFormat("System 1 short exit: %d-bar high", InpExitPeriod), InpColDown);
   ATDC_ValuePlot(24, StringFormat("System 1 (%d in, %d out): 1 long, -1 short, 0 flat", InpFastPeriod, InpExitPeriod));
   ATDC_ValuePlot(25, StringFormat("System 2 (%d in, %d out): 1 long, -1 short, 0 flat", InpSlowPeriod, InpFastPeriod));
   ATDC_ValuePlot(26, StringFormat("System 2 long exit: %d-bar low", InpFastPeriod));
   ATDC_ValuePlot(27, StringFormat("System 2 short exit: %d-bar high", InpFastPeriod));
   ATDC_AheadPlot(28, "Slow middle ahead", InpColSlow);
   ATDC_AheadPlot(29, "Fast middle ahead", InpColFast);
   ATDC_AheadPlot(30, "System 1 exit ahead", InpColExit);
   ATDC_AheadPlot(31, "System 2 exit ahead", InpColFast);
   ATDC_MarkPlot(32, "Crossing the calendar has scheduled", ATDC_ARROW_AHEAD, true);
   PlotIndexSetInteger(32, PLOT_SHOW_DATA, false);
   ATDC_ValuePlot(33, "Calendar crossing of the middles in, bars: + up, - down");
   ATDC_ValuePlot(34, "System 1 exit next step");
   ATDC_ValuePlot(35, "System 1 exit next step in, bars");
   ATDC_ValuePlot(36, "System 2 exit next step");
   ATDC_ValuePlot(37, "System 2 exit next step in, bars");
   ATDC_HiddenPlot(38, "Slow upper move: +1 price, -2 calendar");
   ATDC_HiddenPlot(39, "Slow middle move: direction x cause");
   ATDC_HiddenPlot(40, "Slow lower move: -1 price, +2 calendar");
   ATDC_HiddenPlot(41, "Slow high age, bars");
   ATDC_HiddenPlot(42, "Slow high leaves in, bars");
   ATDC_HiddenPlot(43, "Slow low age, bars");
   ATDC_HiddenPlot(44, "Slow low leaves in, bars");
   ATDC_HiddenPlot(45, "Fast upper move: +1 price, -2 calendar");
   ATDC_HiddenPlot(46, "Fast middle move: direction x cause");
   ATDC_HiddenPlot(47, "Fast lower move: -1 price, +2 calendar");
   ATDC_HiddenPlot(48, "Fast high age, bars");
   ATDC_HiddenPlot(49, "Fast high leaves in, bars");
   ATDC_HiddenPlot(50, "Fast low age, bars");
   ATDC_HiddenPlot(51, "Fast low leaves in, bars");
   ATDC_HiddenPlot(52, "Exit upper");
   ATDC_HiddenPlot(53, "Exit middle");
   ATDC_HiddenPlot(54, "Exit lower");
   ATDC_HiddenPlot(55, "Exit upper move: +1 price, -2 calendar");
   ATDC_HiddenPlot(56, "Exit middle move: direction x cause");
   ATDC_HiddenPlot(57, "Exit lower move: -1 price, +2 calendar");
   ATDC_HiddenPlot(58, "Exit high age, bars");
   ATDC_HiddenPlot(59, "Exit high leaves in, bars");
   ATDC_HiddenPlot(60, "Exit low age, bars");
   ATDC_HiddenPlot(61, "Exit low leaves in, bars");
   ATDC_HiddenPlot(62, "Slow upper cause: 1 price, 2 calendar, 3 both");
   ATDC_HiddenPlot(63, "Slow middle cause: 1 price, 2 calendar, 3 both");
   ATDC_HiddenPlot(64, "Slow lower cause: 1 price, 2 calendar, 3 both");
   ATDC_HiddenPlot(65, "Fast upper cause: 1 price, 2 calendar, 3 both");
   ATDC_HiddenPlot(66, "Fast middle cause: 1 price, 2 calendar, 3 both");
   ATDC_HiddenPlot(67, "Fast lower cause: 1 price, 2 calendar, 3 both");
   ATDC_StopPlot(68, StringFormat("System 1 long stop: %.2g N from the fill", InpStopN), InpColUp, s1);
   ATDC_StopPlot(69, StringFormat("System 1 short stop: %.2g N from the fill", InpStopN), InpColDown, s1);
   ATDC_StopPlot(70, StringFormat("System 2 long stop: %.2g N from the fill", InpStopN), InpColUp, !s1);
   ATDC_StopPlot(71, StringFormat("System 2 short stop: %.2g N from the fill", InpStopN), InpColDown, !s1);
   ATDC_ValuePlot(72, StringFormat("N, the Turtles' ATR %d", ATDC_N_PERIOD));
   ATDC_ValuePlot(73, "Dead zone, price");
   ATDC_ValuePlot(74, "System 1 filter: the last breakout won 1, lost 0");
   ATDC_EventPlot(75, "The system entered long",   ATDC_ARROW_LONG,  InpColUp,   ATDC_EVENT_SHIFT);
   ATDC_EventPlot(76, "The system entered short",  ATDC_ARROW_SHORT, InpColDown, -ATDC_EVENT_SHIFT);
   ATDC_EventPlot(77, "The system left its trade", ATDC_ARROW_EXIT,  InpColFlat, 0);
   for(int p = 0; p < ATDC_PLOTS; p++)
     {
      PlotIndexSetInteger(p, PLOT_SHIFT, ATDC_AheadShift(p));
      PlotIndexSetDouble (p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
      int begin = InpSlowPeriod - 1;                        // the slow lines and the structure
      if((p >= 11 && p <= 13) || p == 1 || p == 2)
         begin = InpFastPeriod - 1;                         // the fast lines, the glow
      else if(p >= 75)
         begin = InpFastPeriod;                             // the events, system 1's earliest
      else if(p >= 22 && p <= 24)
         begin = InpFastPeriod;                             // system 1
      else if(p >= 25 && p <= 27)
         begin = InpSlowPeriod;                             // system 2
      else if(p == 68 || p == 69)
         begin = InpFastPeriod;                             // system 1's stops
      else if(p == 70 || p == 71)
         begin = InpSlowPeriod;                             // system 2's stops
      else if(p == 0)
         begin = InpSlowPeriod - InpFastPeriod;             // the cloud: bar slow-1 sits in slot slow-fast
      PlotIndexSetInteger(p, PLOT_DRAW_BEGIN, begin);
     }
  }

//--- how far right a plot is drawn: a line of the calendar ahead holds its bars t .. t+P in
//--- its last P+1 slots and is shifted P bars; every other plot sits on its own bar. A middle
//--- is known n-1 bars ahead, an exit - held to the band of the bar before - n bars ahead.
//--- The cloud is shifted like the fast middle ahead: bar b in slot b-(fast-1), its history and
//--- the cloud ahead in one fill.
int ATDC_AheadShift(const int p)
  {
   if(p == 0)
      return(InpFastPeriod - 1);
   if(p == 28)
      return(InpSlowPeriod - 1);
   if(p == 29 || p == 32)
      return(InpFastPeriod - 1);
   if(p == 30)
      return(InpExitPeriod);
   if(p == 31)
      return(InpFastPeriod);
   return(0);
  }

//+------------------------------------------------------------------+
//| OnInit                                                            |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- the windows must nest strictly: exit inside fast inside slow. Nesting
   //--- is what makes every crossing a crossing of the slow middle, and what
   //--- makes an entry breakout also break the opposite exit
   if(InpExitPeriod < ATDC_MIN_PERIOD || InpSlowPeriod > ATDC_MAX_PERIOD ||
      InpExitPeriod >= InpFastPeriod || InpFastPeriod >= InpSlowPeriod)
     {
      PrintFormat("Donchian Trend Engine: the periods must satisfy %d <= exit < fast < slow <= %d.",
                  ATDC_MIN_PERIOD, ATDC_MAX_PERIOD);
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpFadePct < 0 || InpFadePct > 90)
     {
      Print("Donchian Trend Engine: the fade is a percentage, 0 to 90.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpVolZone < 0.0 || InpVolZone > 10.0 || InpStopN < 0.0 || InpStopN > 10.0)
     {
      Print("Donchian Trend Engine: the dead zone and the stop are counted in units, 0 to 10.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpCloudPct < 0 || InpCloudPct > 100)
     {
      Print("Donchian Trend Engine: the cloud strength is a percentage, 0 to 100.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpDimPct < 0 || InpDimPct > 90)
     {
      Print("Donchian Trend Engine: the dim lines' fade is a percentage, 0 to 90.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpPanelFont < 6 || InpPanelFont > 20 || InpTagFont < 6 || InpTagFont > 20 ||
      InpPanelX < 0 || InpPanelX > 4000 || InpPanelY < 0 || InpPanelY > 4000)
     {
      Print("Donchian Trend Engine: the fonts are 6 to 20 points, the panel's place 0 to 4000 pixels.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpTrailTriggerN < 0.0 || InpTrailTriggerN > 20.0 || InpTrailDistanceN < 0.1 || InpTrailDistanceN > 20.0)
     {
      Print("Donchian Trend Engine: the trailing trigger and distance are counted in units of N, 0 to 20.");
      return(INIT_PARAMETERS_INCORRECT);
     }

   //--- MQLPASS 3 Blok 2: a bare-prefix sweep first, for what a crashed or killed
   //--- instance left behind, then this instance's own prefix. A prefix carrying
   //--- ChartID() misses its objects after a restart: the id changes, the objects
   //--- come back from the chart profile.
   ObjectsDeleteAll(0, ATDC_PREFIX);
   string token = IntegerToString((long)(GetMicrosecondCount() % 1000000));
   g_inst = ATDC_PREFIX + token + "_";
   g_plotsAvail = ATDC_PLOTS;
   g_aheadT = -1;

   //--- stitch 8: the reading layer - in the reading views, with the panel or the tags on, on a
   //--- chart that is drawn (no drawing in a test without visualisation, MQLPASS 11.8)
   g_up  = ShortToString(0x25B2);
   g_dn  = ShortToString(0x25BC);
   g_x   = ShortToString(0x00D7);
   g_dot = ShortToString(0x00B7);
   g_arrUp = ShortToString(0x2191);          // a box pinned to an edge points toward its level
   g_arrDn = ShortToString(0x2193);
   g_sent.Clear();
   g_modelSig = "";
   g_timeT    = 0;
   g_drag     = false;
   g_prevLeft = false;
   bool quiet = (MQLInfoInteger(MQL_TESTER) != 0 && MQLInfoInteger(MQL_VISUAL_MODE) == 0);
   g_wantReading = (InpView != ATDC_VIEW_CLASSIC && (InpPanel || InpTags) && !quiet);
   g_readingOn   = false;                // until the chart is found to hold this instance (ATDC_Probe)
   g_held        = false;
   g_fontText = ATDC_Face(ATDC_FONT);
   g_fontNum  = ATDC_Face(ATDC_FONT_NUM);
   if(!ATDC_LoadPlace())
     {
      g_px = InpPanelX;
      g_py = InpPanelY;
     }
   if(!quiet)
      EventSetMillisecondTimer(250);

   int b = 0;
   SetIndexBuffer(b++, C_Fast,       INDICATOR_DATA);
   SetIndexBuffer(b++, C_Slow,       INDICATOR_DATA);
   SetIndexBuffer(b++, G_Up,         INDICATOR_DATA);
   SetIndexBuffer(b++, G_CUp,        INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, G_Dn,         INDICATOR_DATA);
   SetIndexBuffer(b++, G_CDn,        INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, K_UpO,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpH,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpL,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_UpC,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnO,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnH,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnL,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DnC,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjO,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjH,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjL,        INDICATOR_DATA);
   SetIndexBuffer(b++, K_DjC,        INDICATOR_DATA);
   SetIndexBuffer(b++, B_O,          INDICATOR_DATA);
   SetIndexBuffer(b++, B_H,          INDICATOR_DATA);
   SetIndexBuffer(b++, B_L,          INDICATOR_DATA);
   SetIndexBuffer(b++, B_C,          INDICATOR_DATA);
   SetIndexBuffer(b++, B_Col,        INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, L_Close,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_Upper,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_CU,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, S_Mid,        INDICATOR_DATA);
   SetIndexBuffer(b++, S_CM,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, S_Lower,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_CL,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, F_Upper,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_CU,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, F_Mid,        INDICATOR_DATA);
   SetIndexBuffer(b++, F_CM,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, F_Lower,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_CL,         INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, X_MarkMid,    INDICATOR_DATA);
   SetIndexBuffer(b++, X_CMarkMid,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, X_MarkHalf,   INDICATOR_DATA);
   SetIndexBuffer(b++, X_CMarkHalf,  INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, X_Step,       INDICATOR_DATA);
   SetIndexBuffer(b++, X_CrossM,     INDICATOR_DATA);
   SetIndexBuffer(b++, X_CrossL,     INDICATOR_DATA);
   SetIndexBuffer(b++, X_CrossU,     INDICATOR_DATA);
   SetIndexBuffer(b++, X_MergedU,    INDICATOR_DATA);
   SetIndexBuffer(b++, X_MergedL,    INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit1Long,  INDICATOR_DATA);
   SetIndexBuffer(b++, T_CExit1Long, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, T_Exit1Short, INDICATOR_DATA);
   SetIndexBuffer(b++, T_CExit1Short,INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, T_Pos1,       INDICATOR_DATA);
   SetIndexBuffer(b++, T_Pos2,       INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit2Long,  INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit2Short, INDICATOR_DATA);
   SetIndexBuffer(b++, P_SlowMid,    INDICATOR_DATA);
   SetIndexBuffer(b++, P_CSlowMid,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, P_FastMid,    INDICATOR_DATA);
   SetIndexBuffer(b++, P_CFastMid,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, P_Exit1,      INDICATOR_DATA);
   SetIndexBuffer(b++, P_CExit1,     INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, P_Exit2,      INDICATOR_DATA);
   SetIndexBuffer(b++, P_CExit2,     INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, P_Cross,      INDICATOR_DATA);
   SetIndexBuffer(b++, P_CCross,     INDICATOR_COLOR_INDEX);
   SetIndexBuffer(b++, X_CalCross,   INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit1Next,  INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit1NextIn,INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit2Next,  INDICATOR_DATA);
   SetIndexBuffer(b++, T_Exit2NextIn,INDICATOR_DATA);
   SetIndexBuffer(b++, S_MoveU,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_MoveM,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_MoveL,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_AgeH,       INDICATOR_DATA);
   SetIndexBuffer(b++, S_LeftH,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_AgeL,       INDICATOR_DATA);
   SetIndexBuffer(b++, S_LeftL,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_MoveU,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_MoveM,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_MoveL,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_AgeH,       INDICATOR_DATA);
   SetIndexBuffer(b++, F_LeftH,      INDICATOR_DATA);
   SetIndexBuffer(b++, F_AgeL,       INDICATOR_DATA);
   SetIndexBuffer(b++, F_LeftL,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_Upper,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_Mid,        INDICATOR_DATA);
   SetIndexBuffer(b++, E_Lower,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_MoveU,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_MoveM,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_MoveL,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_AgeH,       INDICATOR_DATA);
   SetIndexBuffer(b++, E_LeftH,      INDICATOR_DATA);
   SetIndexBuffer(b++, E_AgeL,       INDICATOR_DATA);
   SetIndexBuffer(b++, E_LeftL,      INDICATOR_DATA);
   SetIndexBuffer(b++, S_KU,         INDICATOR_DATA);
   SetIndexBuffer(b++, S_KM,         INDICATOR_DATA);
   SetIndexBuffer(b++, S_KL,         INDICATOR_DATA);
   SetIndexBuffer(b++, F_KU,         INDICATOR_DATA);
   SetIndexBuffer(b++, F_KM,         INDICATOR_DATA);
   SetIndexBuffer(b++, F_KL,         INDICATOR_DATA);
   SetIndexBuffer(b++, T_Stop1L,     INDICATOR_DATA);
   SetIndexBuffer(b++, T_Stop1S,     INDICATOR_DATA);
   SetIndexBuffer(b++, T_Stop2L,     INDICATOR_DATA);
   SetIndexBuffer(b++, T_Stop2S,     INDICATOR_DATA);
   SetIndexBuffer(b++, V_N,          INDICATOR_DATA);
   SetIndexBuffer(b++, V_Zone,       INDICATOR_DATA);
   SetIndexBuffer(b++, T_S1Won,      INDICATOR_DATA);
   SetIndexBuffer(b++, EV_Long,      INDICATOR_DATA);
   SetIndexBuffer(b++, EV_Short,     INDICATOR_DATA);
   SetIndexBuffer(b++, EV_Exit,      INDICATOR_DATA);
   //--- MQLPASS 7.2: the working buffers last
   SetIndexBuffer(b++, W_SideU,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_SideM,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_SideL,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, E_KU,         INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, E_KM,         INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, E_KL,         INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, W_Th,         INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, V_Unit,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Fill1,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Age1,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Lvl1,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Fill2,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Age2,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, T_Lvl2,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, SH_Pos,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, SH_Fill,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, SH_Age,       INDICATOR_CALCULATIONS);
   SetIndexBuffer(b++, SH_Lvl,       INDICATOR_CALCULATIONS);

   //--- the first of the two applications; the one that holds against a
   //--- chart's stored plot definitions is the first OnCalculate
   g_stylesApplied = false;
   ATDC_ApplyPlotStyles();

   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);
#ifdef ATDC_DEV
   g_dumped = false;
   g_shortName = StringFormat("Donchian Trend Engine DEV %s (%d/%d, exit %d)", ATDC_VERSION, InpFastPeriod, InpSlowPeriod,
                              InpExitPeriod);
#else
   g_shortName = StringFormat("Donchian Trend Engine %s (%d/%d, exit %d)", ATDC_VERSION, InpFastPeriod, InpSlowPeriod,
                              InpExitPeriod);
#endif
   //--- every instance asks the chart for itself - the reading layer and the chart's colours are for one
   //--- a chart holds - under a name no other carries: the product's own and its token (ATDC_Probe); the
   //--- product's name is back once it is answered
   g_probeName = g_shortName + " #" + token;
   g_probeLeft = quiet ? 0 : ATDC_PROBE_TICKS;
   IndicatorSetString(INDICATOR_SHORTNAME, quiet ? g_shortName : g_probeName);
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Only this instance's objects: when an input changes, the terminal |
//| loads the new instance BEFORE it removes the old one, and a bare  |
//| sweep here would delete what the new one just drew (MQLPASS 3     |
//| Blok 2).                                                          |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(g_drag)
      ChartSetInteger(0, CHART_MOUSE_SCROLL, g_scrollWas);
   ObjectsDeleteAll(0, g_inst);
   //--- the indicator taken off the chart: its panel's dragged place goes with it, and the chart gets its own
   //--- colours back. Only an instance a chart held - one an EA builds with iCustom shares the EA's chart
   if(reason == REASON_REMOVE && g_held)
     {
      ObjectDelete(0, ATDC_STORE);
      ATDC_ChartRestore();
     }
  }

//+------------------------------------------------------------------+
//| A chart or template that stored this indicator with fewer plots   |
//| restores only those: every PlotIndexGet/Set on the others fails   |
//| with 4603 and they draw nothing, and code cannot add them back    |
//| (MQLPASS 7.4). The harness templates of 2026-09-25 stored none:   |
//| the DEV computed every value and drew nothing.                    |
//+------------------------------------------------------------------+
int ATDC_PlotsAvailable()
  {
   int want[ATDC_PLOTS] = {DRAW_FILLING, DRAW_COLOR_LINE, DRAW_COLOR_LINE,
                           DRAW_CANDLES, DRAW_CANDLES, DRAW_CANDLES, DRAW_COLOR_BARS, DRAW_LINE,
                           DRAW_COLOR_LINE, DRAW_COLOR_LINE, DRAW_COLOR_LINE,
                           DRAW_COLOR_LINE, DRAW_COLOR_LINE, DRAW_COLOR_LINE,
                           DRAW_COLOR_ARROW, DRAW_COLOR_ARROW,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_COLOR_LINE, DRAW_COLOR_LINE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_COLOR_LINE, DRAW_COLOR_LINE, DRAW_COLOR_LINE, DRAW_COLOR_LINE,
                           DRAW_COLOR_ARROW,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_LINE, DRAW_LINE, DRAW_LINE, DRAW_LINE,
                           DRAW_NONE, DRAW_NONE, DRAW_NONE,
                           DRAW_ARROW, DRAW_ARROW, DRAW_ARROW};
   for(int p = 0; p < ATDC_PLOTS; p++)
     {
      ResetLastError();
      long t = PlotIndexGetInteger(p, PLOT_DRAW_TYPE);
      if(GetLastError() != 0 || t != want[p])
         return(p);
     }
   return(ATDC_PLOTS);
  }

void ATDC_NoticeLabel(const string name, const string text, const int y)
  {
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, 8);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrOrange);
   ObjectSetString (0, name, OBJPROP_FONT, ATDC_FONT);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
   ObjectSetString (0, name, OBJPROP_TEXT, text);
   ObjectSetString (0, name, OBJPROP_TOOLTIP, "\n");   // the notice is its own text
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
  }

//--- said on the chart, not only in the journal: nobody reads the journal to
//--- find out why an indicator draws nothing. A label shows at most 63
//--- characters (MQLPASS 10.4), so the notice is four short lines.
void ATDC_CheckLayout()
  {
   g_plotsAvail = ATDC_PlotsAvailable();
   if(g_plotsAvail >= ATDC_PLOTS)
      return;
   PrintFormat("Donchian Trend Engine: this chart restored the indicator with %d of its %d plots, the layout of another "
               "version. Remove it from the chart and add it again, then save your templates again.",
               g_plotsAvail, ATDC_PLOTS);
   int line = (int)MathCeil(9 * 4.0 / 3.0) + 4;       // 9 pt at 96 dpi plus spacing (MQLPASS 11.5)
   string note[4] = {"This chart kept the layout of another version:",
                     "some lines and marks cannot be drawn.",
                     "Remove the indicator from the chart and add it again,",
                     "then save your templates again."};
   for(int k = 0; k < 4; k++)
      ATDC_NoticeLabel(g_inst + "NOTE" + IntegerToString(k + 1), note[k], 20 + k * line);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| The faded colours and the cloud are mixed toward the background,  |
//| and the price on the cloud copies the chart's own colours and     |
//| mode: when any of them changes, the styles are set again. The     |
//| buffers do not depend on them.                                    |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_CHART_CHANGE && ATDC_ReadChart())
     {
      ATDC_ApplyPlotStyles();
      ChartRedraw(0);
     }
   //--- stitch 8: a scroll, a zoom, a resize or a new background moves the tags and may clamp the
   //--- panel; a mouse move may drag it
   if(!g_readingOn)
      return;
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      static int dte_lastW = 0, dte_lastH = 0, dte_lastScale = 0, dte_lastFirstBar = 0;
      int w  = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      int h  = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
      int s  = (int)ChartGetInteger(0, CHART_SCALE);
      int fb = (int)ChartGetInteger(0, CHART_FIRST_VISIBLE_BAR);

      if(w == dte_lastW && h == dte_lastH && s == dte_lastScale && fb == dte_lastFirstBar)
         return;

      dte_lastW = w; dte_lastH = h; dte_lastScale = s; dte_lastFirstBar = fb;

      ATDC_ReadSize();
      ATDC_DrawPanel();
      ATDC_DrawTags();
      if(g_redraw)
        {
         ChartRedraw(0);
         g_redraw = false;
        }
     }
   else if(id == CHARTEVENT_MOUSE_MOVE && InpPanel)
      ATDC_Mouse((int)lparam, (int)dparam, (int)StringToInteger(sparam));
  }

//+------------------------------------------------------------------+
//| Every buffer to its empty value, before a full recalculation.     |
//+------------------------------------------------------------------+
void ATDC_ClearAll()
  {
   ArrayInitialize(C_Fast, EMPTY_VALUE);  ArrayInitialize(C_Slow, EMPTY_VALUE);
   ArrayInitialize(G_Up, EMPTY_VALUE);  ArrayInitialize(G_CUp, 0.0);
   ArrayInitialize(G_Dn, EMPTY_VALUE);  ArrayInitialize(G_CDn, 0.0);
   ArrayInitialize(K_UpO, EMPTY_VALUE);  ArrayInitialize(K_UpH, EMPTY_VALUE);
   ArrayInitialize(K_UpL, EMPTY_VALUE);  ArrayInitialize(K_UpC, EMPTY_VALUE);
   ArrayInitialize(K_DnO, EMPTY_VALUE);  ArrayInitialize(K_DnH, EMPTY_VALUE);
   ArrayInitialize(K_DnL, EMPTY_VALUE);  ArrayInitialize(K_DnC, EMPTY_VALUE);
   ArrayInitialize(K_DjO, EMPTY_VALUE);  ArrayInitialize(K_DjH, EMPTY_VALUE);
   ArrayInitialize(K_DjL, EMPTY_VALUE);  ArrayInitialize(K_DjC, EMPTY_VALUE);
   ArrayInitialize(B_O, EMPTY_VALUE);  ArrayInitialize(B_H, EMPTY_VALUE);
   ArrayInitialize(B_L, EMPTY_VALUE);  ArrayInitialize(B_C, EMPTY_VALUE);  ArrayInitialize(B_Col, 0.0);
   ArrayInitialize(L_Close, EMPTY_VALUE);
   ArrayInitialize(S_Upper, EMPTY_VALUE);  ArrayInitialize(S_CU, 0.0);
   ArrayInitialize(S_Mid,   EMPTY_VALUE);  ArrayInitialize(S_CM, 0.0);
   ArrayInitialize(S_Lower, EMPTY_VALUE);  ArrayInitialize(S_CL, 0.0);
   ArrayInitialize(F_Upper, EMPTY_VALUE);  ArrayInitialize(F_CU, 0.0);
   ArrayInitialize(F_Mid,   EMPTY_VALUE);  ArrayInitialize(F_CM, 0.0);
   ArrayInitialize(F_Lower, EMPTY_VALUE);  ArrayInitialize(F_CL, 0.0);
   ArrayInitialize(X_MarkMid,  EMPTY_VALUE);  ArrayInitialize(X_CMarkMid,  0.0);
   ArrayInitialize(X_MarkHalf, EMPTY_VALUE);  ArrayInitialize(X_CMarkHalf, 0.0);
   ArrayInitialize(X_Step,    EMPTY_VALUE);
   ArrayInitialize(X_CrossM,  EMPTY_VALUE);
   ArrayInitialize(X_CrossL,  EMPTY_VALUE);
   ArrayInitialize(X_CrossU,  EMPTY_VALUE);
   ArrayInitialize(X_MergedU, EMPTY_VALUE);
   ArrayInitialize(X_MergedL, EMPTY_VALUE);
   ArrayInitialize(T_Exit1Long,  EMPTY_VALUE);  ArrayInitialize(T_CExit1Long,  0.0);
   ArrayInitialize(T_Exit1Short, EMPTY_VALUE);  ArrayInitialize(T_CExit1Short, 0.0);
   ArrayInitialize(T_Pos1,       EMPTY_VALUE);
   ArrayInitialize(T_Pos2,       EMPTY_VALUE);
   ArrayInitialize(T_Exit2Long,  EMPTY_VALUE);
   ArrayInitialize(T_Exit2Short, EMPTY_VALUE);
   ArrayInitialize(P_SlowMid, EMPTY_VALUE);  ArrayInitialize(P_CSlowMid, 0.0);
   ArrayInitialize(P_FastMid, EMPTY_VALUE);  ArrayInitialize(P_CFastMid, 0.0);
   ArrayInitialize(P_Exit1,   EMPTY_VALUE);  ArrayInitialize(P_CExit1,   0.0);
   ArrayInitialize(P_Exit2,   EMPTY_VALUE);  ArrayInitialize(P_CExit2,   0.0);
   ArrayInitialize(P_Cross,   EMPTY_VALUE);  ArrayInitialize(P_CCross,   0.0);
   ArrayInitialize(X_CalCross,    EMPTY_VALUE);
   ArrayInitialize(T_Exit1Next,   EMPTY_VALUE);
   ArrayInitialize(T_Exit1NextIn, EMPTY_VALUE);
   ArrayInitialize(T_Exit2Next,   EMPTY_VALUE);
   ArrayInitialize(T_Exit2NextIn, EMPTY_VALUE);
   g_aheadT = -1;
   ArrayInitialize(S_MoveU, EMPTY_VALUE);  ArrayInitialize(S_MoveM, EMPTY_VALUE);  ArrayInitialize(S_MoveL, EMPTY_VALUE);
   ArrayInitialize(S_AgeH,  EMPTY_VALUE);  ArrayInitialize(S_LeftH, EMPTY_VALUE);
   ArrayInitialize(S_AgeL,  EMPTY_VALUE);  ArrayInitialize(S_LeftL, EMPTY_VALUE);
   ArrayInitialize(F_MoveU, EMPTY_VALUE);  ArrayInitialize(F_MoveM, EMPTY_VALUE);  ArrayInitialize(F_MoveL, EMPTY_VALUE);
   ArrayInitialize(F_AgeH,  EMPTY_VALUE);  ArrayInitialize(F_LeftH, EMPTY_VALUE);
   ArrayInitialize(F_AgeL,  EMPTY_VALUE);  ArrayInitialize(F_LeftL, EMPTY_VALUE);
   ArrayInitialize(E_Upper, EMPTY_VALUE);  ArrayInitialize(E_Mid,   EMPTY_VALUE);  ArrayInitialize(E_Lower, EMPTY_VALUE);
   ArrayInitialize(E_MoveU, EMPTY_VALUE);  ArrayInitialize(E_MoveM, EMPTY_VALUE);  ArrayInitialize(E_MoveL, EMPTY_VALUE);
   ArrayInitialize(E_AgeH,  EMPTY_VALUE);  ArrayInitialize(E_LeftH, EMPTY_VALUE);
   ArrayInitialize(E_AgeL,  EMPTY_VALUE);  ArrayInitialize(E_LeftL, EMPTY_VALUE);
   ArrayInitialize(S_KU, 0.0);  ArrayInitialize(S_KM, 0.0);  ArrayInitialize(S_KL, 0.0);
   ArrayInitialize(F_KU, 0.0);  ArrayInitialize(F_KM, 0.0);  ArrayInitialize(F_KL, 0.0);
   ArrayInitialize(T_Stop1L, EMPTY_VALUE);  ArrayInitialize(T_Stop1S, EMPTY_VALUE);
   ArrayInitialize(T_Stop2L, EMPTY_VALUE);  ArrayInitialize(T_Stop2S, EMPTY_VALUE);
   ArrayInitialize(V_N, EMPTY_VALUE);  ArrayInitialize(V_Zone, EMPTY_VALUE);  ArrayInitialize(T_S1Won, EMPTY_VALUE);
   ArrayInitialize(EV_Long, EMPTY_VALUE);  ArrayInitialize(EV_Short, EMPTY_VALUE);  ArrayInitialize(EV_Exit, EMPTY_VALUE);
   ArrayInitialize(W_SideU, 0.0);
   ArrayInitialize(W_SideM, 0.0);
   ArrayInitialize(W_SideL, 0.0);
   ArrayInitialize(E_KU, 0.0);  ArrayInitialize(E_KM, 0.0);  ArrayInitialize(E_KL, 0.0);
   ArrayInitialize(W_Th, 0.0);
   ArrayInitialize(V_Unit, EMPTY_VALUE);
   ArrayInitialize(T_Fill1, EMPTY_VALUE);  ArrayInitialize(T_Age1, 0.0);  ArrayInitialize(T_Lvl1, EMPTY_VALUE);
   ArrayInitialize(T_Fill2, EMPTY_VALUE);  ArrayInitialize(T_Age2, 0.0);  ArrayInitialize(T_Lvl2, EMPTY_VALUE);
   ArrayInitialize(SH_Pos, EMPTY_VALUE);  ArrayInitialize(SH_Fill, EMPTY_VALUE);
   ArrayInitialize(SH_Age, 0.0);  ArrayInitialize(SH_Lvl, EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
//| A cause code as bits: price 1, calendar 2, both 3; 0 for none.    |
//+------------------------------------------------------------------+
int CauseBits(const int code)
  {
   int c = (code < 0) ? -code : code;
   if(c == ATDC_PRICE || c == ATDC_CALENDAR || c == ATDC_BOTH)
      return(c);
   return(0);
  }

//+------------------------------------------------------------------+
//| One channel on one bar, i >= n - 1 - the stitch 1 engine. Reads   |
//| bars i - n + 1 .. i and the previous bar's values, nothing else,  |
//| so re-running the forming bar on every tick, or any closed bar    |
//| again, gives the same values. K holds the cause of each line's    |
//| latest move: 0 none yet, 1 price, 2 calendar, 3 both.             |
//| Transcribed from dc_port.compute.                                 |
//+------------------------------------------------------------------+
void CalcChannel(const int i, const int n, const double &high[], const double &low[],
                 double &U[], double &M[], double &L[], double &KU[], double &KM[], double &KL[],
                 double &MU[], double &MM[], double &ML[],
                 double &AH[], double &LH[], double &AL[], double &LL[])
  {
   int    from = i - n + 1;
   double hi   = high[from];
   double lo   = low[from];
   int    hiAt = from;
   int    loAt = from;
   for(int k = from + 1; k <= i; k++)
     {
      //--- ">=" and "<=": a tie moves the anchor to the NEWER bar, because
      //--- the band keeps its level until the last bar printing it has left
      if(high[k] >= hi)
        {
         hi   = high[k];
         hiAt = k;
        }
      if(low[k] <= lo)
        {
         lo   = low[k];
         loAt = k;
        }
     }
   double mid = (hi + lo) / 2.0;

   U[i]  = hi;
   M[i]  = mid;
   L[i]  = lo;
   AH[i] = i - hiAt;
   LH[i] = n - (i - hiAt);
   AL[i] = i - loAt;
   LL[i] = n - (i - loAt);

   if(i == n - 1)
     {
      //--- the first full window has nothing to be compared with
      MU[i] = EMPTY_VALUE;
      MM[i] = EMPTY_VALUE;
      ML[i] = EMPTY_VALUE;
      KU[i] = 0;
      KM[i] = 0;
      KL[i] = 0;
      return;
     }

   double pu = U[i - 1];
   double pm = M[i - 1];
   double pl = L[i - 1];

   //--- the two clocks: outward is price, inward is the calendar
   int mu = (hi > pu) ? ATDC_PRICE : ((hi < pu) ? -ATDC_CALENDAR : 0);
   int ml = (lo < pl) ? -ATDC_PRICE : ((lo > pl) ? ATDC_CALENDAR : 0);
   int mm = 0;
   if(mid != pm)
     {
      bool byPrice = (mu == ATDC_PRICE || ml == -ATDC_PRICE);
      bool byCal   = (mu == -ATDC_CALENDAR || ml == ATDC_CALENDAR);
      int  cause   = (byPrice && byCal) ? ATDC_BOTH : (byPrice ? ATDC_PRICE : ATDC_CALENDAR);
      mm = (mid > pm) ? cause : -cause;
     }
   MU[i] = mu;
   MM[i] = mm;
   ML[i] = ml;

   //--- each line keeps the cause of its latest move until its next move
   KU[i] = (mu == 0) ? KU[i - 1] : CauseBits(mu);
   KM[i] = (mm == 0) ? KM[i - 1] : CauseBits(mm);
   KL[i] = (ml == 0) ? KL[i - 1] : CauseBits(ml);
  }

//+------------------------------------------------------------------+
//| Which side of the slow middle a fast line is on: above it by more |
//| than the dead zone th, or below it by more; anything nearer keeps |
//| the side it had. With no dead zone (th = 0) a tie keeps the side. |
//+------------------------------------------------------------------+
int SideZ(const double d, const int prev, const double th)
  {
   if(d > th)
      return(1);
   if(d < -th)
      return(-1);
   return(prev);
  }

//+------------------------------------------------------------------+
//| Volatility on bar i: the Turtles' N - Wilder's average true range |
//| of 20 bars, seeded with the plain average of the first 20 true    |
//| ranges - the standard deviation of the last 20 closes, and the    |
//| dead zone's unit and width. Every sum runs in bar order, as       |
//| dc_port.volatility does. Transcribed from dc_port.volatility.     |
//+------------------------------------------------------------------+
double TrueRange(const int i, const double &high[], const double &low[], const double &close[])
  {
   if(i == 0)
      return(high[0] - low[0]);
   return(MathMax(high[i], close[i - 1]) - MathMin(low[i], close[i - 1]));
  }

void CalcVol(const int i, const double &high[], const double &low[], const double &close[])
  {
   V_N[i] = EMPTY_VALUE;
   if(i == ATDC_N_PERIOD - 1)
     {
      double s = 0.0;
      for(int k = 0; k <= i; k++)
         s += TrueRange(k, high, low, close);
      V_N[i] = s / ATDC_N_PERIOD;
     }
   else if(i >= ATDC_N_PERIOD)
      V_N[i] = ((ATDC_N_PERIOD - 1) * V_N[i - 1] + TrueRange(i, high, low, close)) / ATDC_N_PERIOD;
   double u = EMPTY_VALUE;
   if(InpVolUnit == ATDC_UNIT_ATR)
      u = V_N[i];
   else if(InpVolUnit == ATDC_UNIT_STD && i >= ATDC_SD_PERIOD - 1)
     {
      double s = 0.0;
      for(int k = i - ATDC_SD_PERIOD + 1; k <= i; k++)
         s += close[k];
      double mean = s / ATDC_SD_PERIOD;
      double v = 0.0;
      for(int k = i - ATDC_SD_PERIOD + 1; k <= i; k++)
         v += (close[k] - mean) * (close[k] - mean);
      u = MathSqrt(v / ATDC_SD_PERIOD);
     }
   V_Unit[i] = u;
   V_Zone[i] = (u == EMPTY_VALUE) ? EMPTY_VALUE : InpVolZone * u;
  }

//--- the dead zone of the crossings on bar i: the zone x the unit of the bar, 0 where it does not
//--- apply; false while the unit is not known yet - no line changes side then
bool CrossZone(const int i, double &zone)
  {
   zone = 0.0;
   if(InpVolUnit == ATDC_UNIT_OFF || InpVolAt == ATDC_ZONE_BREAKOUTS || InpVolZone <= 0.0)
      return(true);
   if(V_Unit[i] == EMPTY_VALUE)
      return(false);
   zone = InpVolZone * V_Unit[i];
   return(true);
  }

//--- the dead zone of the breakouts on bar i: the zone x the unit of the bar BEFORE, 0 where it
//--- does not apply; false while that unit is not known yet - no breakout counts then
bool EntryZone(const int i, double &zone)
  {
   zone = 0.0;
   if(InpVolUnit == ATDC_UNIT_OFF || InpVolAt == ATDC_ZONE_CROSSINGS || InpVolZone <= 0.0)
      return(true);
   if(i < 1 || V_Unit[i - 1] == EMPTY_VALUE)
      return(false);
   zone = InpVolZone * V_Unit[i - 1];
   return(true);
  }

//+------------------------------------------------------------------+
//| The crossing a fast line makes with the slow middle on one bar:   |
//| 0, or its new side times the cause of the moves that carried it   |
//| across - the fast line moving toward its new side, the slow       |
//| middle moving out of its way. A move against the crossing is not  |
//| its cause.                                                        |
//+------------------------------------------------------------------+
int CrossCode(const int prevSide, const int side, const double dFast, const int fastCode,
              const double dSlow, const int slowCode)
  {
   if(prevSide == 0 || side == prevSide)
      return(0);
   int bits = 0;
   if(dFast * side > 0.0)
      bits |= CauseBits(fastCode);
   if(dSlow * side < 0.0)
      bits |= CauseBits(slowCode);
   return(side * bits);
  }

//+------------------------------------------------------------------+
//| The colour of a crossing mark: its new side, faded when the       |
//| calendar alone carried it across.                                 |
//+------------------------------------------------------------------+
int MarkColour(const int code)
  {
   int base = (code > 0) ? 1 : 3;
   return(base + ((CauseBits(code) == ATDC_CALENDAR) ? 1 : 0));
  }

//+------------------------------------------------------------------+
//| The structure on bar i >= slow - 1. Reads both channels on bars i |
//| and i - 1 and the sides of bar i - 1, nothing else. On the        |
//| forming bar (live) the sides do not move and nothing is marked:   |
//| the structure advances on closed bars only.                       |
//| Transcribed from dc_port.structure.                               |
//+------------------------------------------------------------------+
void CalcStructure(const int i, const int ns, const bool live)
  {
   bool   first = (i == ns - 1);
   int    pU = first ? 0 : (int)W_SideU[i - 1];
   int    pM = first ? 0 : (int)W_SideM[i - 1];
   int    pL = first ? 0 : (int)W_SideL[i - 1];
   //--- the dead zone is the fast middle's alone: it takes a new side of the slow middle only
   //--- beyond the zone set on the bar it last changed side, so it changes side only when it or
   //--- the slow middle moves - never the zone alone - and the calendar ahead stays exact. The
   //--- fast bands keep the classic rule, a tie keeping the side.
   double th = first ? 0.0 : W_Th[i - 1];
   int    sU = pU;
   int    sM = pM;
   int    sL = pL;
   if(!live)
     {
      sU = SideZ(F_Upper[i] - S_Mid[i], pU, 0.0);
      sL = SideZ(F_Lower[i] - S_Mid[i], pL, 0.0);
      double zone;
      if(CrossZone(i, zone))
        {
         sM = SideZ(F_Mid[i] - S_Mid[i], pM, (pM == 0) ? zone : th);
         if(sM != pM)
            th = zone;
        }
     }
   W_SideU[i] = sU;
   W_SideM[i] = sM;
   W_SideL[i] = sL;
   W_Th[i]    = th;

   int cU = 0;
   int cM = 0;
   int cL = 0;
   if(!first && !live)
     {
      double dSlow    = S_Mid[i] - S_Mid[i - 1];
      int    slowCode = (int)S_MoveM[i];
      cU = CrossCode(pU, sU, F_Upper[i] - F_Upper[i - 1], (int)F_MoveU[i], dSlow, slowCode);
      cM = CrossCode(pM, sM, F_Mid[i]   - F_Mid[i - 1],   (int)F_MoveM[i], dSlow, slowCode);
      cL = CrossCode(pL, sL, F_Lower[i] - F_Lower[i - 1], (int)F_MoveL[i], dSlow, slowCode);
     }
   X_CrossU[i] = cU;
   X_CrossM[i] = cM;
   X_CrossL[i] = cL;

   //--- the ladder
   int step = 0;
   if(sM > 0)
      step = (sL > 0) ? 2 : 1;
   else if(sM < 0)
      step = (sU < 0) ? -2 : -1;
   X_Step[i] = (step == 0) ? EMPTY_VALUE : step;

   X_MergedU[i] = (F_Upper[i] == S_Upper[i]) ? 1.0 : 0.0;
   X_MergedL[i] = (F_Lower[i] == S_Lower[i]) ? 1.0 : 0.0;

   X_MarkMid[i]  = (cM != 0) ? S_Mid[i] : EMPTY_VALUE;
   X_CMarkMid[i] = (cM != 0) ? MarkColour(cM) : 0;
   //--- both fast bands cannot cross in opposite directions on one bar
   int half = CauseBits(cU) | CauseBits(cL);
   int dir  = (cU != 0) ? cU : cL;
   X_MarkHalf[i]  = (half != 0) ? S_Mid[i] : EMPTY_VALUE;
   X_CMarkHalf[i] = (half != 0) ? MarkColour((dir > 0) ? half : -half) : 0;
  }

//+------------------------------------------------------------------+
//| One Turtle system across bar i, from its state on bar i-1: the    |
//| position, the trade's fill, the bars it has been held and its     |
//| stop. The way out first: the stop - a resting order live from the |
//| fill bar, filled at the stop or at an open beyond it - then the   |
//| exit band. Then the way in: a breakout of one side only, beyond   |
//| the dead zone of the breakouts, unless the filter skips that side.|
//| A channel exit and a new breakout the same way on one bar keep    |
//| the trade: the state never leaves its side. A breakout is a price |
//| step of a band, so the calendar never moves a state. The forming  |
//| bar moves nothing. Returns how a held trade left on the bar - 0   |
//| it did not, 1 the exit band, 2 the stop - and in `won` whether it |
//| closed beyond its fill. Transcribed from dc_port.system_bar.      |
//+------------------------------------------------------------------+
int StepSystem(const int i, const int start, const bool live, const bool known, const double zone,
               const double stopN, const bool skipUp, const bool skipDn,
               const double &eu[], const double &el[], const double &xu[], const double &xl[],
               const double &open[], const double &high[], const double &low[],
               double &P[], double &F[], double &A[], double &S[], bool &won)
  {
   won = false;
   bool   first = (i == start);
   int    p     = first ? 0 : (int)P[i - 1];
   double fill  = first ? EMPTY_VALUE : F[i - 1];
   int    age   = (first || p == 0) ? 0 : (int)A[i - 1] + 1;
   double stop  = first ? EMPTY_VALUE : S[i - 1];
   int    how   = 0;
   if(!live)
     {
      int    was = p;
      double out = EMPTY_VALUE;
      if(p != 0 && (stopN > 0.0 || InpTrailTriggerN > 0.0) && age >= 1 && stop != EMPTY_VALUE)
        {
         if(p > 0 && low[i] <= stop)
           {
            how = 2;
            out = MathMin(open[i], stop);
           }
         else if(p < 0 && high[i] >= stop)
           {
            how = 2;
            out = MathMax(open[i], stop);
           }
        }
      if(p != 0 && how == 0 && ((p > 0 && low[i] < xl[i - 1]) || (p < 0 && high[i] > xu[i - 1])))
        {
         how = 1;
         out = open[i + 1];
        }
      if(how != 0)
        {
         won = (was * (out - fill) > 0.0);
         p = 0;
        }
      if(p == 0)
        {
         int d = 0;
         if(known)
           {
            bool up = (high[i] > eu[i - 1] + zone);
            bool dn = (low[i] < el[i - 1] - zone);
            d = (up && !dn) ? 1 : ((dn && !up) ? -1 : 0);
           }
         if(how == 1 && d == was)
           {
            p   = was;                   // a channel exit and a new breakout the same way: the trade goes on
            how = 0;
            won = false;
           }
         else
           {
            if((d > 0 && skipUp) || (d < 0 && skipDn))
               d = 0;
            if(d != 0)
              {
               p    = d;
               fill = open[i + 1];
               age  = 0;
               stop = (stopN > 0.0 && V_N[i] != EMPTY_VALUE) ? fill - d * stopN * V_N[i] : EMPTY_VALUE;
              }
           }
        }
      if(p != 0 && age >= 1 && InpTrailTriggerN > 0.0 && V_N[i] != EMPTY_VALUE && V_N[i] > 0.0)
        {
         if(p > 0)
           {
            double runN = (high[i] - fill) / V_N[i];
            if(runN >= InpTrailTriggerN)
              {
               double lockStop   = fill + 0.1 * V_N[i];
               double trailStop  = high[i] - InpTrailDistanceN * V_N[i];
               double targetStop = MathMax(lockStop, trailStop);
               stop = (stop == EMPTY_VALUE) ? targetStop : MathMax(stop, targetStop);
              }
           }
         else if(p < 0)
           {
            double runN = (fill - low[i]) / V_N[i];
            if(runN >= InpTrailTriggerN)
              {
               double lockStop   = fill - 0.1 * V_N[i];
               double trailStop  = low[i] + InpTrailDistanceN * V_N[i];
               double targetStop = MathMin(lockStop, trailStop);
               stop = (stop == EMPTY_VALUE) ? targetStop : MathMin(stop, targetStop);
              }
           }
        }
     }
   if(p == 0)
     {
      fill = EMPTY_VALUE;
      age  = 0;
      stop = EMPTY_VALUE;
     }
   P[i] = p;
   F[i] = fill;
   A[i] = age;
   S[i] = stop;
   return(how);
  }

//--- a stop as drawn on bar i: the one the trade was held to during the bar, else on the entry
//--- bar the one it is held to from the next bar on (MQLPASS 7.3, one plot per side)
double DrawnStop(const int side, const int was, const int now, const double before, const double after)
  {
   if(InpStopN <= 0.0 && InpTrailTriggerN <= 0.0)
      return(EMPTY_VALUE);
   if(was == side)
      return(before);
   if(now == side)
      return(after);
   return(EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
//| Both systems on bar i, their exits as they stand during the bar - |
//| set by the bar before, and on the entry bar the level the next    |
//| bar is held to (the same level, so a one-bar position still draws |
//| - MQLPASS 7.3) - and their stops. With the filter on, a shadow    |
//| system 1 takes every breakout with the Turtles' 2N stop; system 1 |
//| skips a breakout while that shadow is still in the move, or when  |
//| the shadow's last trade closed beyond its fill. On the forming    |
//| bar (live) no state moves. Transcribed from dc_port.systems.      |
//+------------------------------------------------------------------+
void CalcSystems(const int i, const int nf, const int ns, const bool live,
                 const double &open[], const double &high[], const double &low[])
  {
   double zone;
   bool   known = EntryZone(i, zone);
   bool   won;
   if(i >= nf)
     {
      bool skipUp = false;
      bool skipDn = false;
      if(InpS1Filter)
        {
         int how = StepSystem(i, nf, live, known, zone, ATDC_SHADOW_N, false, false,
                              F_Upper, F_Lower, E_Upper, E_Lower, open, high, low, SH_Pos, SH_Fill, SH_Age, SH_Lvl, won);
         double last = (i > nf) ? T_S1Won[i - 1] : -1.0;
         T_S1Won[i] = (how != 0) ? (won ? 1.0 : 0.0) : last;
         bool held = (i > nf && SH_Pos[i - 1] == SH_Pos[i]);
         skipUp = (held && SH_Pos[i] > 0.0) || T_S1Won[i] == 1.0;
         skipDn = (held && SH_Pos[i] < 0.0) || T_S1Won[i] == 1.0;
        }
      int    was    = (i > nf) ? (int)T_Pos1[i - 1] : 0;
      double before = (i > nf) ? T_Lvl1[i - 1] : EMPTY_VALUE;
      StepSystem(i, nf, live, known, zone, InpStopN, skipUp, skipDn,
                 F_Upper, F_Lower, E_Upper, E_Lower, open, high, low, T_Pos1, T_Fill1, T_Age1, T_Lvl1, won);
      int now = (int)T_Pos1[i];
      double xl = EMPTY_VALUE;
      double xs = EMPTY_VALUE;
      if(was > 0)
         xl = E_Lower[i - 1];
      if(was < 0)
         xs = E_Upper[i - 1];
      if(now > 0 && was <= 0)
         xl = E_Lower[i];
      if(now < 0 && was >= 0)
         xs = E_Upper[i];
      T_Exit1Long[i]  = xl;
      T_Exit1Short[i] = xs;
      T_Stop1L[i] = DrawnStop(1, was, now, before, T_Lvl1[i]);
      T_Stop1S[i] = DrawnStop(-1, was, now, before, T_Lvl1[i]);
     }
   if(i >= ns)
     {
      int    was    = (i > ns) ? (int)T_Pos2[i - 1] : 0;
      double before = (i > ns) ? T_Lvl2[i - 1] : EMPTY_VALUE;
      StepSystem(i, ns, live, known, zone, InpStopN, false, false,
                 S_Upper, S_Lower, F_Upper, F_Lower, open, high, low, T_Pos2, T_Fill2, T_Age2, T_Lvl2, won);
      int now = (int)T_Pos2[i];
      double xl = EMPTY_VALUE;
      double xs = EMPTY_VALUE;
      if(was > 0)
         xl = F_Lower[i - 1];
      if(was < 0)
         xs = F_Upper[i - 1];
      if(now > 0 && was <= 0)
         xl = F_Lower[i];
      if(now < 0 && was >= 0)
         xs = F_Upper[i];
      T_Exit2Long[i]  = xl;
      T_Exit2Short[i] = xs;
      T_Stop2L[i] = DrawnStop(1, was, now, before, T_Lvl2[i]);
      T_Stop2S[i] = DrawnStop(-1, was, now, before, T_Lvl2[i]);
     }
  }

//+------------------------------------------------------------------+
//| The hue the six lines take on bar i, from the chosen trend.       |
//+------------------------------------------------------------------+
int TrendHue(const int i)
  {
   if(InpFollow == ATDC_TREND_LADDER)
     {
      if(X_Step[i] == EMPTY_VALUE)
         return(ATDC_HUE_FLAT);
      int s = (int)X_Step[i];
      if(s == 2)
         return(ATDC_HUE_UP);
      if(s == 1)
         return(ATDC_HUE_UP_WEAK);
      if(s == -1)
         return(ATDC_HUE_DOWN_WEAK);
      if(s == -2)
         return(ATDC_HUE_DOWN);
      return(ATDC_HUE_FLAT);
     }
   double v = (InpFollow == ATDC_TREND_S1) ? T_Pos1[i] : T_Pos2[i];
   if(v == EMPTY_VALUE)
      return(ATDC_HUE_FLAT);
   if(v > 0)
      return(ATDC_HUE_UP);
   if(v < 0)
      return(ATDC_HUE_DOWN);
   return(ATDC_HUE_FLAT);
  }

//--- a line last moved by price, or by both clocks, is drawn full; one last
//--- moved by the calendar, or not yet moved, fades
int Faded(const double cause)
  {
   int c = (int)cause;
   return((c == ATDC_PRICE || c == ATDC_BOTH) ? 0 : 1);
  }

void CalcColors(const int i, const int nf, const int ns)
  {
   int base = 2 * TrendHue(i);
   if(i >= nf - 1)
     {
      F_CU[i] = base + Faded(F_KU[i]);
      F_CM[i] = base + Faded(F_KM[i]);
      F_CL[i] = base + Faded(F_KL[i]);
     }
   if(i >= ns - 1)
     {
      S_CU[i] = base + Faded(S_KU[i]);
      S_CM[i] = base + Faded(S_KM[i]);
      S_CL[i] = base + Faded(S_KL[i]);
     }
  }

//+------------------------------------------------------------------+
//| STITCH 8 - THE READING VIEWS. The followed system is system 1 or  |
//| 2; the ladder follows no trade, so it colours the classic view    |
//| only and every other view follows system 2.                       |
//+------------------------------------------------------------------+
int ATDC_Followed()
  {
   return((InpFollow == ATDC_TREND_S1) ? 1 : 2);
  }

//--- the glow is drawn in the reading views only, and only when asked for
bool ATDC_GlowOn()
  {
   return(InpGlow && InpView != ATDC_VIEW_CLASSIC);
  }

//--- the colour index of line k on a bar: lit; or, not lit, dim - not drawn in the story view, and
//--- not drawn in the focus view where it lies on a lit line, so the lit one shows. v and lit hold
//--- the six lines the views colour: slow upper, slow lower, fast upper, fast lower, system 1's
//--- long exit and short exit
int ATDC_ViewIndex(const int k, const double &v[], const bool &lit[])
  {
   if(InpView == ATDC_VIEW_ALL || lit[k])
      return(ATDC_LIT);
   if(InpView == ATDC_VIEW_STORY)
      return(ATDC_HIDE);
   for(int j = 0; j < 6; j++)
      if(j != k && lit[j] && v[j] != EMPTY_VALUE && v[j] == v[k])
         return(ATDC_HIDE);
   return(ATDC_DIM);
  }

//--- a middle is the cloud's edge: not drawn while the cloud is on; else dim (focus), not drawn
//--- (story) or lit (every line)
int ATDC_MiddleIndex()
  {
   if(InpCloudPct > 0 || InpView == ATDC_VIEW_STORY)
      return(ATDC_HIDE);
   return((InpView == ATDC_VIEW_ALL) ? ATDC_LIT : ATDC_DIM);
  }

//--- a line ahead of the last bar: lit when it is the followed system's exit, else dim (focus),
//--- not drawn (story) or lit (every line)
int ATDC_AheadIndex(const bool followed)
  {
   if(followed || InpView == ATDC_VIEW_ALL)
      return(ATDC_LIT);
   return((InpView == ATDC_VIEW_STORY) ? ATDC_HIDE : ATDC_DIM);
  }

//--- the followed system's entries and exits, on the bar that made them, at the level it broke: an
//--- entry at the entry band of the bar before; an exit at the stop when the bar reached it (the
//--- way out is tried first, the stop before the band), else at the exit as it stood during the
//--- bar. A bar that left and came back the same way - a stop, then a breakout - shows both. The
//--- forming bar never moves a state, so it never shows one. Transcribed from dc_port.view_layers.
void CalcEvents(const int i, const int nf, const int ns, const double &high[], const double &low[])
  {
   EV_Long[i]  = EMPTY_VALUE;
   EV_Short[i] = EMPTY_VALUE;
   EV_Exit[i]  = EMPTY_VALUE;
   bool s1    = (ATDC_Followed() == 1);
   int  start = s1 ? nf : ns;
   if(i < start)
      return;
   double pw    = s1 ? T_Pos1[i - 1] : T_Pos2[i - 1];
   double pn    = s1 ? T_Pos1[i] : T_Pos2[i];
   int    was   = (i == start || pw == EMPTY_VALUE) ? 0 : (int)pw;
   int    now   = (pn == EMPTY_VALUE) ? 0 : (int)pn;
   bool   again = (was != 0 && now == was && (s1 ? T_Age1[i] : T_Age2[i]) == 0.0);
   if(was == now && !again)
      return;
   if(was != 0)
     {
      double stop = (was > 0) ? (s1 ? T_Stop1L[i] : T_Stop2L[i]) : (s1 ? T_Stop1S[i] : T_Stop2S[i]);
      bool   hit  = ((InpStopN > 0.0 || InpTrailTriggerN > 0.0) && stop != EMPTY_VALUE &&
                     ((was > 0 && low[i] <= stop) || (was < 0 && high[i] >= stop)));
      if(hit)
         EV_Exit[i] = stop;
      else if(was > 0)
         EV_Exit[i] = s1 ? T_Exit1Long[i] : T_Exit2Long[i];
      else
         EV_Exit[i] = s1 ? T_Exit1Short[i] : T_Exit2Short[i];
     }
   if(now > 0)
      EV_Long[i] = s1 ? F_Upper[i - 1] : S_Upper[i - 1];
   if(now < 0)
      EV_Short[i] = s1 ? F_Lower[i - 1] : S_Lower[i - 1];
  }

//--- the reading views on bar i: stitch 3's six colour indices rewritten (the classic view keeps
//--- them), system 1's exit coloured, and the glow on the lit lines' values
void CalcView(const int i, const int nf, const int ns, const double &high[], const double &low[])
  {
   CalcEvents(i, nf, ns, high, low);
   G_Up[i]          = EMPTY_VALUE;
   G_CUp[i]         = 0;
   G_Dn[i]          = EMPTY_VALUE;
   G_CDn[i]         = 0;
   T_CExit1Long[i]  = 0;
   T_CExit1Short[i] = 0;
   if(InpView == ATDC_VIEW_CLASSIC)
      return;
   bool   s1 = (ATDC_Followed() == 1);
   double pv = s1 ? T_Pos1[i] : T_Pos2[i];
   int    p  = (pv == EMPTY_VALUE) ? 0 : (int)pv;
   //--- lit: what the followed system acts on while this bar's values stand - flat, its two entry
   //--- gates; long, its exit below; short, its exit above
   bool lit[6];
   lit[0] = (!s1 && p == 0);
   lit[1] = (!s1 && p == 0);
   lit[2] = s1 ? (p == 0) : (p < 0);
   lit[3] = s1 ? (p == 0) : (p > 0);
   lit[4] = (s1 && p > 0);
   lit[5] = (s1 && p < 0);
   double v[6];
   v[0] = S_Upper[i];
   v[1] = S_Lower[i];
   v[2] = F_Upper[i];
   v[3] = F_Lower[i];
   v[4] = T_Exit1Long[i];
   v[5] = T_Exit1Short[i];
   if(i >= ns - 1)
     {
      S_CU[i] = ATDC_ViewIndex(0, v, lit);
      S_CL[i] = ATDC_ViewIndex(1, v, lit);
      S_CM[i] = ATDC_MiddleIndex();
     }
   if(i >= nf - 1)
     {
      F_CU[i] = ATDC_ViewIndex(2, v, lit);
      F_CL[i] = ATDC_ViewIndex(3, v, lit);
      F_CM[i] = ATDC_MiddleIndex();
     }
   if(v[4] != EMPTY_VALUE)
      T_CExit1Long[i] = ATDC_ViewIndex(4, v, lit);
   if(v[5] != EMPTY_VALUE)
      T_CExit1Short[i] = ATDC_ViewIndex(5, v, lit);
   if(!InpGlow)
      return;
   //--- the glow: under the lit upper line - a gate, or the short's exit - and the lit lower one;
   //--- its colour 0 the slow channel, 1 the fast, 2 system 1's exit
   int ku = lit[0] ? 0 : (lit[2] ? 2 : (lit[5] ? 5 : -1));
   int kl = lit[1] ? 1 : (lit[3] ? 3 : (lit[4] ? 4 : -1));
   if(ku >= 0 && v[ku] != EMPTY_VALUE)
     {
      G_Up[i]  = v[ku];
      G_CUp[i] = ku / 2;
     }
   if(kl >= 0 && v[kl] != EMPTY_VALUE)
     {
      G_Dn[i]  = v[kl];
      G_CDn[i] = kl / 2;
     }
  }

//--- a glow on bar b, either line
bool GlowAt(const int b)
  {
   return(b >= 0 && (G_Up[b] != EMPTY_VALUE || G_Dn[b] != EMPTY_VALUE));
  }

//+------------------------------------------------------------------+
//| THE CALENDAR AHEAD of bar t for one channel: su[k] and sl[k] are  |
//| the band on bar t+k if no bar after t prints beyond it - the      |
//| extreme of the bars t+k-n+1 .. t already in the window - for      |
//| k = 0 .. n-1. A floor for the upper band, a ceiling for the lower:|
//| price can only push them further out. Transcribed from            |
//| dc_port.schedule.                                                 |
//+------------------------------------------------------------------+
void Schedule(const int t, const int n, const double &high[], const double &low[], double &su[], double &sl[])
  {
   int    first = t - n + 1;
   double hi    = high[t];
   double lo    = low[t];
   for(int j = t; j >= first; j--)
     {
      if(high[j] > hi)
         hi = high[j];
      if(low[j] < lo)
         lo = low[j];
      su[j - first] = hi;
      sl[j - first] = lo;
     }
  }

//--- the next step of an exit ahead. The exit on bar t+k is held to the band on bar t+k-1,
//--- so ahead of bar t it reads sched[k-1], k = 1 .. n; `shown` is its level on bar t
//--- itself. The first k whose level differs is the next step, if one comes within n bars.
void ExitNext(const int n, const double shown, const double &sched[], double &level, double &bars)
  {
   level = EMPTY_VALUE;
   bars  = EMPTY_VALUE;
   double prev = shown;
   for(int k = 1; k <= n; k++)
     {
      if(sched[k - 1] != prev)
        {
         level = sched[k - 1];
         bars  = k;
         return;
        }
      prev = sched[k - 1];
     }
  }

//--- the first bar ahead, 1 .. nf-1, on which the fast middle ahead stands on the other side
//--- of the slow middle ahead, beyond the structure's dead zone th - nearer keeps the side - or
//--- 0. Reads both schedules of the bar; beyond nf-1 bars the fast window holds no bar yet
//--- printed. With no dead zone it is exact while the coming bars stay inside the fast channel
//--- ahead; th, the middle's own dead zone, holds until the middle changes side.
int CalCrossIn(const int side, const int nf, const double th)
  {
   for(int k = 1; k <= nf - 1; k++)
     {
      double d = (g_sUf[k] + g_sLf[k]) / 2.0 - (g_sUs[k] + g_sLs[k]) / 2.0;
      if(d * side < -th)
         return(k);
     }
   return(0);
  }

//+------------------------------------------------------------------+
//| The calendar ahead, published on bar i: the crossing of the       |
//| middles it has scheduled, in bars, signed by its new side (0: none|
//| within the fast window) - and each system's next exit step: its   |
//| level and in how many bars. Reads bars i-slow+1 .. i and values   |
//| of bar i computed before it, nothing else.                        |
//| Transcribed from dc_port.ahead.                                   |
//+------------------------------------------------------------------+
void CalcAhead(const int i, const int ne, const int nf, const int ns, const double &high[], const double &low[])
  {
   X_CalCross[i]    = EMPTY_VALUE;
   T_Exit1Next[i]   = EMPTY_VALUE;
   T_Exit1NextIn[i] = EMPTY_VALUE;
   T_Exit2Next[i]   = EMPTY_VALUE;
   T_Exit2NextIn[i] = EMPTY_VALUE;
   double lvl, bars;
   if(i >= nf && T_Pos1[i] != EMPTY_VALUE && T_Pos1[i] != 0.0)
     {
      Schedule(i, ne, high, low, g_sUe, g_sLe);
      if(T_Pos1[i] > 0.0)
         ExitNext(ne, T_Exit1Long[i], g_sLe, lvl, bars);
      else
         ExitNext(ne, T_Exit1Short[i], g_sUe, lvl, bars);
      T_Exit1Next[i]   = lvl;
      T_Exit1NextIn[i] = bars;
     }
   if(i < ns - 1)
      return;
   Schedule(i, nf, high, low, g_sUf, g_sLf);
   Schedule(i, ns, high, low, g_sUs, g_sLs);
   int side = (int)W_SideM[i];
   X_CalCross[i] = (side == 0) ? 0 : -side * CalCrossIn(side, nf, W_Th[i]);
   if(i >= ns && T_Pos2[i] != EMPTY_VALUE && T_Pos2[i] != 0.0)
     {
      if(T_Pos2[i] > 0.0)
         ExitNext(nf, T_Exit2Long[i], g_sLf, lvl, bars);
      else
         ExitNext(nf, T_Exit2Short[i], g_sUf, lvl, bars);
      T_Exit2Next[i]   = lvl;
      T_Exit2NextIn[i] = bars;
     }
  }

//--- a projection drawn for bar t holds the slots t-P .. t of a plot shifted P bars
void ClearSlots(double &v[], double &c[], const int from, const int t, const int shift)
  {
   for(int s = MathMax(0, from - shift); s <= t; s++)
     {
      v[s] = EMPTY_VALUE;
      c[s] = 0;
     }
  }

//--- a middle ahead: bar t+k in slot t+k-P, k = 0 .. P = n-1; k = 0 is the line on bar t
void AheadMiddle(double &v[], double &c[], const int t, const int P, const double &su[], const double &sl[],
                 const int ci)
  {
   for(int k = 0; k <= P; k++)
     {
      v[t + k - P] = (su[k] + sl[k]) / 2.0;
      c[t + k - P] = ci;
     }
  }

//--- an exit ahead, shifted n bars: bar t shows `shown`, bar t+k is held to sched[k-1], k = 1 .. n
void AheadExit(double &v[], double &c[], const int t, const int n, const double shown, const double &sched[],
               const int ci)
  {
   v[t - n] = shown;
   c[t - n] = ci;
   for(int k = 1; k <= n; k++)
     {
      v[t + k - n] = sched[k - 1];
      c[t + k - n] = ci;
     }
  }

//+------------------------------------------------------------------+
//| THE CLOUD: the band between the fast and the slow middle, in one  |
//| fill shifted fast-1 bars - bar b sits in slot b-(fast-1), and the |
//| last fast-1 slots hold the cloud the calendar schedules ahead of  |
//| the last bar (ATDC_DrawAhead). Two fills never meet, so MT5 has   |
//| nothing to XOR (MQLPASS 4 Ek). A fill hides the price under it,   |
//| so every bar the cloud reaches is drawn again on it: candles by   |
//| the way the bar closed (rising, falling, doji), bars, and the     |
//| close line - all of them, whatever the chart's mode; the styles   |
//| show only the mode's own. Transcribed from dc_port.cloud_layers.  |
//+------------------------------------------------------------------+
//--- one bar's prices into one layer, or nothing
void SetBar(double &o[], double &h[], double &l[], double &c[], const int i, const bool on,
            const double &open[], const double &high[], const double &low[], const double &close[])
  {
   o[i] = on ? open[i]  : EMPTY_VALUE;
   h[i] = on ? high[i]  : EMPTY_VALUE;
   l[i] = on ? low[i]   : EMPTY_VALUE;
   c[i] = on ? close[i] : EMPTY_VALUE;
  }

//--- top and bottom widened into hi / lo; EMPTY_VALUE in hi or lo means none yet
void Widen(const double top, const double bottom, double &hi, double &lo)
  {
   if(hi == EMPTY_VALUE || top > hi)
      hi = top;
   if(lo == EMPTY_VALUE || bottom < lo)
      lo = bottom;
  }

//--- the cloud on bar b widened into hi / lo; nothing where there is no cloud
void CloudSpan(const int b, const int ns, double &hi, double &lo)
  {
   if(InpCloudPct <= 0 || b < ns - 1)
      return;
   Widen(MathMax(F_Mid[b], S_Mid[b]), MathMin(F_Mid[b], S_Mid[b]), hi, lo);
  }

//--- bar i drawn again when its range meets the cloud around it. A candle reaches half a bar
//--- each way and the fill runs straight from bar to bar, so hi / lo span the cloud on bars
//--- i-1 .. i+1; hi = EMPTY_VALUE draws nothing. A glow on those bars draws it again too: the
//--- glow is wide and lies under the price, wherever its line runs.
void Redraw(const int i, const double hi, const double lo, const bool glow,
            const double &open[], const double &high[], const double &low[], const double &close[])
  {
   bool on  = (glow || (hi != EMPTY_VALUE && low[i] <= hi && high[i] >= lo));
   int  way = (close[i] > open[i]) ? 1 : ((close[i] < open[i]) ? -1 : 0);
   SetBar(K_UpO, K_UpH, K_UpL, K_UpC, i, on && way > 0, open, high, low, close);
   SetBar(K_DnO, K_DnH, K_DnL, K_DnC, i, on && way < 0, open, high, low, close);
   SetBar(K_DjO, K_DjH, K_DjL, K_DjC, i, on && way == 0, open, high, low, close);
   SetBar(B_O, B_H, B_L, B_C, i, on, open, high, low, close);
   B_Col[i] = (on && way < 0) ? 1 : ((on && way == 0) ? 2 : 0);
  }

//--- the cloud on bar i, the close line under it, and bar i-1 drawn again: its right neighbour,
//--- bar i, is known now. The last bar's neighbour is the cloud ahead (ATDC_DrawAhead).
void CalcCloud(const int i, const int nf, const int ns,
               const double &open[], const double &high[], const double &low[], const double &close[])
  {
   int  s  = nf - 1;
   bool on = (InpCloudPct > 0 && i >= ns - 1);
   if(i - s >= 0)
     {
      C_Fast[i - s] = on ? F_Mid[i] : EMPTY_VALUE;
      C_Slow[i - s] = on ? S_Mid[i] : EMPTY_VALUE;
     }
   L_Close[i] = ((on || ATDC_GlowOn()) && i >= ns - 1) ? close[i] : EMPTY_VALUE;
   if(i - 1 >= ns - 1)
     {
      double hi = EMPTY_VALUE, lo = EMPTY_VALUE;
      CloudSpan(i - 2, ns, hi, lo);
      CloudSpan(i - 1, ns, hi, lo);
      CloudSpan(i, ns, hi, lo);
      Redraw(i - 1, hi, lo, GlowAt(i - 2) || GlowAt(i - 1) || GlowAt(i), open, high, low, close);
     }
  }

//+------------------------------------------------------------------+
//| The calendar ahead of the last bar, drawn right of it: the value  |
//| for bar t+k sits in slot t+k-P of a plot shifted P bars, and each |
//| line starts on bar t itself. What the previous projection drew is |
//| cleared first, together with the slots a new bar brings: the      |
//| terminal does not initialise them. Everything ahead is the        |
//| calendar's, so it is drawn in the faded tone. The cloud ahead     |
//| needs no clearing: every slot a projection used is either history |
//| now (CalcCloud rewrites it) or ahead again (rewritten here).      |
//+------------------------------------------------------------------+
void ATDC_DrawAhead(const int rates_total, const double &open[], const double &high[], const double &low[],
                    const double &close[])
  {
   int t    = rates_total - 1;
   int from = (g_aheadT >= 0) ? MathMin(g_aheadT, t) : t;
   ClearSlots(P_SlowMid, P_CSlowMid, from, t, ATDC_AheadShift(28));
   ClearSlots(P_FastMid, P_CFastMid, from, t, ATDC_AheadShift(29));
   ClearSlots(P_Exit1,   P_CExit1,   from, t, ATDC_AheadShift(30));
   ClearSlots(P_Exit2,   P_CExit2,   from, t, ATDC_AheadShift(31));
   ClearSlots(P_Cross,   P_CCross,   from, t, ATDC_AheadShift(32));
   g_aheadT = t;
   int ne = InpExitPeriod;
   int nf = InpFastPeriod;
   int ns = InpSlowPeriod;
   //--- the cloud ahead: bar t+k in slot t+k-(fast-1) of the cloud, k = 1 .. fast-1 - k = 0 is
   //--- bar t itself, already there - from the two middles the calendar schedules; then bar t
   //--- drawn again, its right neighbour the cloud ahead where there is one
   int  s     = nf - 1;
   bool cloud = (InpCloudPct > 0 && InpShowAhead && t >= ns - 1);
   if(cloud)
     {
      Schedule(t, nf, high, low, g_sUf, g_sLf);
      Schedule(t, ns, high, low, g_sUs, g_sLs);
     }
   for(int k = MathMax(1, s - t); k <= s; k++)
     {
      C_Fast[t + k - s] = cloud ? (g_sUf[k] + g_sLf[k]) / 2.0 : EMPTY_VALUE;
      C_Slow[t + k - s] = cloud ? (g_sUs[k] + g_sLs[k]) / 2.0 : EMPTY_VALUE;
     }
   if(t >= ns - 1)
     {
      double hi = EMPTY_VALUE, lo = EMPTY_VALUE;
      CloudSpan(t - 1, ns, hi, lo);
      CloudSpan(t, ns, hi, lo);
      if(cloud)
         Widen(MathMax(C_Fast[t + 1 - s], C_Slow[t + 1 - s]), MathMin(C_Fast[t + 1 - s], C_Slow[t + 1 - s]),
               hi, lo);
      Redraw(t, hi, lo, GlowAt(t - 1) || GlowAt(t), open, high, low, close);
     }
   if(!InpShowAhead || t < ns - 1)
      return;
   Schedule(t, nf, high, low, g_sUf, g_sLf);
   Schedule(t, ns, high, low, g_sUs, g_sLs);
   //--- the colours ahead: the classic view's faded trend, or the reading views' lit / dim / none -
   //--- the middles are the cloud's edges; an exit ahead is lit when it is the followed system's
   bool classic = (InpView == ATDC_VIEW_CLASSIC);
   bool s1      = (ATDC_Followed() == 1);
   int  ci      = classic ? 2 * TrendHue(t) + 1 : ATDC_MiddleIndex();
   int  c1l     = classic ? 2 * ATDC_HUE_UP + 1 : ATDC_AheadIndex(s1);
   int  c1s     = classic ? 2 * ATDC_HUE_DOWN + 1 : ATDC_AheadIndex(s1);
   int  c2l     = classic ? 2 * ATDC_HUE_UP + 1 : ATDC_AheadIndex(!s1);
   int  c2s     = classic ? 2 * ATDC_HUE_DOWN + 1 : ATDC_AheadIndex(!s1);
   AheadMiddle(P_SlowMid, P_CSlowMid, t, ns - 1, g_sUs, g_sLs, ci);
   AheadMiddle(P_FastMid, P_CFastMid, t, nf - 1, g_sUf, g_sLf, ci);
   if(T_Pos1[t] != EMPTY_VALUE && T_Pos1[t] != 0.0)
     {
      Schedule(t, ne, high, low, g_sUe, g_sLe);
      if(T_Pos1[t] > 0.0)
         AheadExit(P_Exit1, P_CExit1, t, ne, T_Exit1Long[t], g_sLe, c1l);
      else
         AheadExit(P_Exit1, P_CExit1, t, ne, T_Exit1Short[t], g_sUe, c1s);
     }
   if(T_Pos2[t] != EMPTY_VALUE && T_Pos2[t] != 0.0)
     {
      if(T_Pos2[t] > 0.0)
         AheadExit(P_Exit2, P_CExit2, t, nf, T_Exit2Long[t], g_sLf, c2l);
      else
         AheadExit(P_Exit2, P_CExit2, t, nf, T_Exit2Short[t], g_sUf, c2s);
     }
   if(X_CalCross[t] != EMPTY_VALUE && X_CalCross[t] != 0.0)
     {
      int k = (int)MathAbs(X_CalCross[t]);
      int P = nf - 1;
      P_Cross[t + k - P]  = (g_sUs[k] + g_sLs[k]) / 2.0;
      P_CCross[t + k - P] = (X_CalCross[t] > 0.0) ? 2 : 4;
     }
  }

//+------------------------------------------------------------------+
//| Everything on one bar, in dependency order.                       |
//+------------------------------------------------------------------+
void CalcAll(const int i, const int rates_total, const double &open[], const double &high[], const double &low[],
             const double &close[])
  {
   int  ne   = InpExitPeriod;
   int  nf   = InpFastPeriod;
   int  ns   = InpSlowPeriod;
   bool live = (i == rates_total - 1);
   CalcVol(i, high, low, close);
   CalcChannel(i, ne, high, low, E_Upper, E_Mid, E_Lower, E_KU, E_KM, E_KL,
               E_MoveU, E_MoveM, E_MoveL, E_AgeH, E_LeftH, E_AgeL, E_LeftL);
   if(i >= nf - 1)
      CalcChannel(i, nf, high, low, F_Upper, F_Mid, F_Lower, F_KU, F_KM, F_KL,
                  F_MoveU, F_MoveM, F_MoveL, F_AgeH, F_LeftH, F_AgeL, F_LeftL);
   if(i >= ns - 1)
     {
      CalcChannel(i, ns, high, low, S_Upper, S_Mid, S_Lower, S_KU, S_KM, S_KL,
                  S_MoveU, S_MoveM, S_MoveL, S_AgeH, S_LeftH, S_AgeL, S_LeftL);
      CalcStructure(i, ns, live);
     }
   CalcSystems(i, nf, ns, live, open, high, low);
   CalcAhead(i, ne, nf, ns, high, low);
   CalcColors(i, nf, ns);
   CalcView(i, nf, ns, high, low);
   CalcCloud(i, nf, ns, open, high, low, close);
  }

//+------------------------------------------------------------------+
//| THE READING LAYER (stitch 8): the panel and the tags. What they   |
//| say is built on each calculation from the last bar's buffers      |
//| (ATDC_BuildModel) - the same words dc_port.reading builds from    |
//| the same values. Where they go needs the chart's geometry: read   |
//| on a timer and on a chart change, never on a tick (MQLPASS 11.7). |
//| A property is sent only when it differs from what was sent last,  |
//| remembered here and never read back from the chart. The panel     |
//| stands where the inputs put it, top left, until it is dragged;    |
//| the dragged place is kept with the chart in one hidden object     |
//| outside the sweep's prefix, so it outlives a restart, and is      |
//| forgotten when the indicator is removed or the place inputs       |
//| change. If another instance's sweep takes the panel away, the     |
//| timer finds it gone and sends everything again from memory        |
//| (MQLPASS 3 Blok 2). The classic view has no reading layer.        |
//+------------------------------------------------------------------+
struct ATDC_Row
  {
   int               swatch;     // 0 none, 1 slow line, 2 fast line, 3 system 1's exit, 4 the cloud
   bool              lit;
   string            name;       // the channel's period, or ""
   string            role;
   string            roleKey;    // its colour, by role (ATDC_Colour)
   string            level;      // where it acts, or ""
   string            dist;       // how far price is from it, or ""
  };

struct ATDC_Tag
  {
   double            price;
   string            text;
   string            key;        // a box's colour, or a plain text's
   bool              boxed;
  };

CHashMap<string, string> g_sent;  // object property -> the value last sent
ATDC_Row g_rows[ATDC_PANEL_ROWS];
int      g_nRows = 0;
string   g_head = "", g_headKey = "text";
ATDC_Tag g_tags[ATDC_TAGS];
int      g_nTags = 0;
string   g_calText = "", g_calKey = "";
int      g_calK = 0;
double   g_calPrice = EMPTY_VALUE;
int      g_cloudNow = 0;         // the cloud on the last bar: 1 green, -1 red, 0 none
string   g_modelSig = "";
datetime g_timeT = 0, g_timeT1 = 0;
bool     g_wantReading = false;  // a reading view, the panel or the tags on, a chart that is drawn
bool     g_readingOn = false;    // ... and this instance on it (ATDC_Probe decides)
string   g_shortName = "";       // the product's short name
string   g_probeName = "";       // the name the chart is asked under until it answers
int      g_probeLeft = 0;        // the tries left; 0 once decided
bool     g_held = false;         // a chart holds this instance (ATDC_Probe decides)
bool     g_redraw = false;
int      g_px = 0, g_py = 0, g_pw = 0, g_ph = 0;   // the panel: origin and size, pixels
int      g_cw = 0, g_ch = 0;                       // the chart's size, read on the start and a change
bool     g_drag = false, g_prevLeft = false, g_scrollWas = true;
int      g_dragDX = 0, g_dragDY = 0, g_ticks = 0;
string   g_fontText = ATDC_FONT, g_fontNum = ATDC_FONT_NUM;
string   g_up = "", g_dn = "", g_x = "", g_dot = "", g_arrUp = "", g_arrDn = "";

#define ATDC_PANEL_BG     C'15,15,15'     // MQLPASS 11.2
#define ATDC_PANEL_BORDER C'200,120,0'
#define ATDC_TEXT         C'235,235,235'

//--- a colour moved pct percent of the way to another. Every channel is an int before it takes part
//--- in a sum: a hex mask is unsigned in MQL5, and "(ti & 0xFF) - r" wrapped - the dim names came
//--- out mint, the cloud's swatch cyan (measured on the chart, MQLPASS 11.11)
color ATDC_Mix(const color c, const color to, const int pct)
  {
   int ci = (int)c;
   int ti = (int)to;
   int r  = ci & 0xFF;
   int g  = (ci >> 8) & 0xFF;
   int b  = (ci >> 16) & 0xFF;
   int tr = ti & 0xFF;
   int tg = (ti >> 8) & 0xFF;
   int tb = (ti >> 16) & 0xFF;
   r += (tr - r) * pct / 100;
   g += (tg - g) * pct / 100;
   b += (tb - b) * pct / 100;
   return((color)(r | (g << 8) | (b << 16)));
  }

//--- the colour of a role; onPanel: dim toward the panel's plate, else toward the chart
color ATDC_Colour(const string key, const bool onPanel)
  {
   color to = onPanel ? ATDC_PANEL_BG : g_bg;
   if(key == "text" || key == "flat")
      return(ATDC_TEXT);
   if(key == "muted")
      return(C'118,118,118');
   if(key == "silver")
      return(C'160,160,160');
   if(key == "grey")
      return(C'150,150,150');
   if(key == "up")
      return(InpColUp);
   if(key == "down")
      return(InpColDown);
   color c = clrNONE;
   if(StringFind(key, "slow") == 0)
      c = InpColSlow;
   else if(StringFind(key, "fast") == 0)
      c = InpColFast;
   else if(StringFind(key, "exit") == 0)
      c = InpColExit;
   if(StringFind(key, "-dim") > 0)
      c = ATDC_Mix(c, to, ATDC_NAME_FADE);
   return(c);
  }

//--- black or white on a plate, whichever stands off it (MQLPASS 11.6). The default plates - blue
//--- (luma 138), yellow (202), magenta (136) - take black, as the approved picture shows them; the
//--- long and short colours (118, 111) take white
color ATDC_On(const color plate)
  {
   int ci = (int)plate;
   int r  = ci & 0xFF;
   int g  = (ci >> 8) & 0xFF;
   int b  = (ci >> 16) & 0xFF;
   double luma = 0.299 * r + 0.587 * g + 0.114 * b;
   return((luma > 125.0) ? C'10,10,10' : C'240,240,240');
  }

//--- a face that resolves: TextGetSize answers an unknown name with the fallback face's widths, so a
//--- name measuring like one that cannot exist did not resolve (MQLPASS 11.5)
string ATDC_Face(const string name)
  {
   uint w1, h1, w2, h2;
   TextSetFont(name, -100);
   TextGetSize("iiiiWWWW0123", w1, h1);
   TextSetFont("ATDC no such face", -100);
   TextGetSize("iiiiWWWW0123", w2, h2);
   return((w1 == w2 && h1 == h2) ? ATDC_FONT_SPARE : name);
  }

void ATDC_Measure(const string font, const int size, const string text, int &w, int &h)
  {
   uint uw, uh;
   TextSetFont(font, -size * 10);
   TextGetSize(text, uw, uh);
   w = (int)uw;
   h = (int)uh;
  }

string ATDC_Price(const double v)
  {
   return(DoubleToString(v, _Digits));
  }

//--- how far price is from a level, in price and in N
string ATDC_Away(const double level, const double price, const double n)
  {
   double d = MathAbs(level - price);
   string s = ATDC_Price(d) + " away";
   if(n != EMPTY_VALUE && n > 0.0)
      s += StringFormat("  (%.1f N)", d / n);
   return(s);
  }

string ATDC_Bars(const int k)
  {
   return(IntegerToString(k) + ((k == 1) ? " bar" : " bars"));
  }

void ATDC_AddRow(const int swatch, const bool lit, const string name, const string role, const string roleKey,
                 const string level, const string dist)
  {
   if(g_nRows >= ATDC_PANEL_ROWS)
      return;
   g_rows[g_nRows].swatch  = swatch;
   g_rows[g_nRows].lit     = lit;
   g_rows[g_nRows].name    = name;
   g_rows[g_nRows].role    = role;
   g_rows[g_nRows].roleKey = roleKey;
   g_rows[g_nRows].level   = level;
   g_rows[g_nRows].dist    = dist;
   g_nRows++;
  }

void ATDC_AddTag(const double price, const string text, const string key, const bool boxed)
  {
   if(g_nTags >= ATDC_TAGS || price == EMPTY_VALUE)
      return;
   //--- a plain name on a price another plain name holds is written into it: "20 . 10"
   if(!boxed)
      for(int j = 0; j < g_nTags; j++)
         if(!g_tags[j].boxed && g_tags[j].price == price)
           {
            string part[];
            int    np  = StringSplit(g_tags[j].text, ' ', part);
            bool   has = false;
            for(int q = 0; q < np; q++)
               if(part[q] == text)
                  has = true;
            if(!has)
               g_tags[j].text += " " + g_dot + " " + text;
            return;
           }
   g_tags[g_nTags].price = price;
   g_tags[g_nTags].text  = text;
   g_tags[g_nTags].key   = key;
   g_tags[g_nTags].boxed = boxed;
   g_nTags++;
  }

//--- the cloud's colour on the calendar ahead, k = 1 .. fast-1: 1 green, -1 red; a bar where the two
//--- middles meet keeps the colour before it. col holds ATDC_MAX_PERIOD slots: no allocation on a tick
void ATDC_CloudAhead(const int t, int &col[])
  {
   int s = InpFastPeriod - 1;
   col[0] = g_cloudNow;
   for(int k = 1; k <= s; k++)
     {
      col[k] = col[k - 1];
      double a = C_Fast[t + k - s], z = C_Slow[t + k - s];
      if(a != EMPTY_VALUE && z != EMPTY_VALUE && a != z)
         col[k] = (a > z) ? 1 : -1;
     }
  }

string ATDC_CloudName(const int c)
  {
   return((c > 0) ? "green" : ((c < 0) ? "red" : "flat"));
  }

//+------------------------------------------------------------------+
//| What the panel and the tags say about the last bar, from its      |
//| buffers. Transcribed into dc_port.reading. True when it changed.  |
//+------------------------------------------------------------------+
bool ATDC_BuildModel(const int rates_total, const datetime &time[], const double &close[])
  {
   int t = rates_total - 1;
   if(t < 1)
      return(false);
   g_timeT  = time[t];
   g_timeT1 = time[t - 1];
   g_nRows  = 0;
   g_nTags  = 0;
   g_calText = "";
   g_calKey  = "";
   g_calK    = 0;
   g_calPrice = EMPTY_VALUE;
   bool   s1  = (ATDC_Followed() == 1);
   int    sys = s1 ? 1 : 2;
   double pv  = s1 ? T_Pos1[t] : T_Pos2[t];
   int    p   = (pv == EMPTY_VALUE) ? 0 : (int)pv;
   int    age = (int)(s1 ? T_Age1[t] : T_Age2[t]);
   double c   = close[t];
   double n   = V_N[t];
   string ns_ = IntegerToString(InpSlowPeriod), nf_ = IntegerToString(InpFastPeriod), ne_ = IntegerToString(InpExitPeriod);
   //--- the head: the followed system and its state
   if(p == 0)
     {
      g_head    = StringFormat("SYSTEM %d  %s  FLAT - waiting for a breakout", sys, g_dot);
      g_headKey = "flat";
     }
   else
     {
      g_head    = StringFormat("SYSTEM %d  %s  %s for %s", sys, g_dot, (p > 0) ? "LONG" : "SHORT", ATDC_Bars(age));
      g_headKey = (p > 0) ? "up" : "down";
     }
   //--- the levels the forming bar is tested against: the entry bands of the bar before, the exit
   //--- as it stands, the stop as drawn
   double gateU = s1 ? F_Upper[t - 1] : S_Upper[t - 1];
   double gateL = s1 ? F_Lower[t - 1] : S_Lower[t - 1];
   double exitV = (p > 0) ? (s1 ? T_Exit1Long[t] : T_Exit2Long[t]) : ((p < 0) ? (s1 ? T_Exit1Short[t] : T_Exit2Short[t]) : EMPTY_VALUE);
   double nextV = s1 ? T_Exit1Next[t] : T_Exit2Next[t];
   double nextK = s1 ? T_Exit1NextIn[t] : T_Exit2NextIn[t];
   double stopV = EMPTY_VALUE;
   if((InpStopN > 0.0 || InpTrailTriggerN > 0.0) && p != 0)
      stopV = (p > 0) ? (s1 ? T_Stop1L[t] : T_Stop2L[t]) : (s1 ? T_Stop1S[t] : T_Stop2S[t]);
   string gateTxtU = g_up + " above " + ATDC_Price(gateU);
   string gateTxtL = g_dn + " below " + ATDC_Price(gateL);
   string exitTxt  = g_x + ((p > 0) ? " below " : " above ") + ((exitV == EMPTY_VALUE) ? "" : ATDC_Price(exitV));
   //--- the rows: every channel with its job, the lit one with its level and distance
   bool lit55 = (!s1 && p == 0);
   ATDC_AddRow(1, lit55, ns_, "the big breakout - system 2 enters here", lit55 ? "text" : "muted",
               lit55 ? gateTxtU : "", lit55 ? ATDC_Away(gateU, c, n) : "");
   if(lit55)
      ATDC_AddRow(0, true, "", "", "text", gateTxtL, ATDC_Away(gateL, c, n));
   bool lit20 = s1 ? (p == 0) : (p != 0);
   string role20 = s1 ? "the small breakout - system 1 enters here" : "the small breakout - system 2 exits here";
   string lvl20 = "", dst20 = "";
   if(lit20)
     {
      lvl20 = s1 ? gateTxtU : exitTxt;
      dst20 = ATDC_Away(s1 ? gateU : exitV, c, n);
     }
   ATDC_AddRow(2, lit20, nf_, role20, lit20 ? "text" : "muted", lvl20, dst20);
   if(lit20 && s1)
      ATDC_AddRow(0, true, "", "", "text", gateTxtL, ATDC_Away(gateL, c, n));
   //--- system 2's exit rides on the 20 row, system 1's on the 10 row: under the one that holds it,
   //--- in a trade, the calendar's next step of the exit and the stop
   bool lit10 = (s1 && p != 0);
   if(!s1 && p != 0)
     {
      if(nextV != EMPTY_VALUE && nextK != EMPTY_VALUE)
         ATDC_AddRow(0, true, "", StringFormat("calendar: the exit steps %s to %s in %s", (p > 0) ? "up" : "down",
                                                ATDC_Price(nextV), ATDC_Bars((int)nextK)), "fast", "", "");
      if(stopV != EMPTY_VALUE)
         ATDC_AddRow(0, true, "", (InpStopN > 0.0) ? StringFormat("stop: %.2g N from the fill", InpStopN) : "trailing stop", "text",
                     g_x + " at " + ATDC_Price(stopV), ATDC_Away(stopV, c, n));
     }
   ATDC_AddRow(3, lit10, ne_, s1 ? "the exit - system 1 leaves here" : "system 1's exit", lit10 ? "text" : "muted",
               lit10 ? exitTxt : "", lit10 ? ATDC_Away(exitV, c, n) : "");
   if(s1 && p != 0)
     {
      if(nextV != EMPTY_VALUE && nextK != EMPTY_VALUE)
         ATDC_AddRow(0, true, "", StringFormat("calendar: the exit steps %s to %s in %s", (p > 0) ? "up" : "down",
                                               ATDC_Price(nextV), ATDC_Bars((int)nextK)), "exit", "", "");
      if(stopV != EMPTY_VALUE)
         ATDC_AddRow(0, true, "", (InpStopN > 0.0) ? StringFormat("stop: %.2g N from the fill", InpStopN) : "trailing stop", "text",
                     g_x + " at " + ATDC_Price(stopV), ATDC_Away(stopV, c, n));
     }
   //--- the cloud, and what the calendar does to it next
   g_cloudNow = 0;
   if(InpCloudPct > 0 && F_Mid[t] != EMPTY_VALUE && S_Mid[t] != EMPTY_VALUE)
     {
      double d = F_Mid[t] - S_Mid[t];
      g_cloudNow = (d > 0.0) ? 1 : ((d < 0.0) ? -1 : 0);
      string role = (g_cloudNow == 0) ?
                    StringFormat("cloud flat - the %s-bar midpoint meets the %s-bar", nf_, ns_) :
                    StringFormat("cloud %s - the %s-bar midpoint %s the %s-bar", ATDC_CloudName(g_cloudNow), nf_,
                                 (g_cloudNow > 0) ? "above" : "below", ns_);
      ATDC_AddRow(4, true, "", role, (g_cloudNow > 0) ? "up" : ((g_cloudNow < 0) ? "down" : "grey"), "", "");
      if(InpShowAhead)
        {
         int col[ATDC_MAX_PERIOD];
         ATDC_CloudAhead(t, col);
         int s = InpFastPeriod - 1, k = 0, e = 0;
         for(int j = 1; j <= s && k == 0; j++)
            if(col[j] != col[0])
               k = j;
         string cal;
         if(k == 0)
            cal = StringFormat("calendar: no colour change in the next %s", ATDC_Bars(s));
         else
           {
            for(int j = k + 1; j <= s && e == 0; j++)
               if(col[j] != col[k])
                  e = j;
            if(e == 0)
               cal = StringFormat("calendar: turns it %s in %s", ATDC_CloudName(col[k]), ATDC_Bars(k));
            else
               cal = StringFormat("calendar: %s on %s, then %s%s", ATDC_CloudName(col[k]),
                                  (e - 1 == k) ? "bar " + IntegerToString(k) : StringFormat("bars %d-%d", k, e - 1),
                                  ATDC_CloudName(col[e]), (col[e] == col[0]) ? " again" : "");
           }
         ATDC_AddRow(0, true, "", cal, "grey", "", "");
        }
     }
   //--- the tags: a lit line says what it does, at the level the forming bar is tested against; the
   //--- others carry their period (focus and every line), and a line not drawn carries nothing
   string keyEntry = s1 ? "fast" : "slow";
   string keyExit  = s1 ? "exit" : "fast";
   if(p == 0)
     {
      ATDC_AddTag(gateU, g_up + " BUY above " + ATDC_Price(gateU), keyEntry, true);
      ATDC_AddTag(gateL, g_dn + " SELL below " + ATDC_Price(gateL), keyEntry, true);
     }
   else
      ATDC_AddTag(exitV, g_x + " EXIT" + ((p > 0) ? " below " : " above ") + ATDC_Price(exitV), keyExit, true);
   if(stopV != EMPTY_VALUE)
      ATDC_AddTag(stopV, g_x + " STOP " + ATDC_Price(stopV), (p > 0) ? "up" : "down", true);
   if(InpView != ATDC_VIEW_STORY)
     {
      string dim = (InpView == ATDC_VIEW_ALL) ? "" : "-dim";
      double v[6];
      double ci[6];
      string nm[6], key[6];
      v[0] = S_Upper[t];      ci[0] = S_CU[t];           nm[0] = ns_;  key[0] = "slow";
      v[1] = S_Lower[t];      ci[1] = S_CL[t];           nm[1] = ns_;  key[1] = "slow";
      v[2] = F_Upper[t];      ci[2] = F_CU[t];           nm[2] = nf_;  key[2] = "fast";
      v[3] = F_Lower[t];      ci[3] = F_CL[t];           nm[3] = nf_;  key[3] = "fast";
      v[4] = T_Exit1Long[t];  ci[4] = T_CExit1Long[t];   nm[4] = ne_;  key[4] = "exit";
      v[5] = T_Exit1Short[t]; ci[5] = T_CExit1Short[t];  nm[5] = ne_;  key[5] = "exit";
      bool litNow[6];
      litNow[0] = lit55;
      litNow[1] = lit55;
      litNow[2] = s1 ? (p == 0) : (p < 0);
      litNow[3] = s1 ? (p == 0) : (p > 0);
      litNow[4] = (s1 && p > 0);
      litNow[5] = (s1 && p < 0);
      for(int k = 0; k < 6; k++)
         if(!litNow[k] && v[k] != EMPTY_VALUE && (InpView == ATDC_VIEW_CLASSIC || (int)ci[k] != ATDC_HIDE))
            ATDC_AddTag(v[k], nm[k], key[k] + dim, false);
     }
   //--- the calendar's scheduled crossing of the middles, in words beside its mark
   if(InpShowAhead && X_CalCross[t] != EMPTY_VALUE && X_CalCross[t] != 0.0)
     {
      g_calK     = (int)MathAbs(X_CalCross[t]);
      g_calPrice = P_Cross[t + g_calK - (InpFastPeriod - 1)];
      g_calText  = StringFormat("%s in %s", (X_CalCross[t] > 0.0) ? "green" : "red", ATDC_Bars(g_calK));
      g_calKey   = (X_CalCross[t] > 0.0) ? "up" : "down";
     }
   //--- one string of all of it: the layer is drawn again only when it changes
   string sig = g_head + "|" + g_headKey + "|" + IntegerToString(g_cloudNow) + "|" + IntegerToString((long)g_bg);
   for(int r = 0; r < g_nRows; r++)
      sig += StringFormat("|%d%d%s;%s;%s;%s;%s", g_rows[r].swatch, g_rows[r].lit ? 1 : 0, g_rows[r].name,
                          g_rows[r].role, g_rows[r].roleKey, g_rows[r].level, g_rows[r].dist);
   for(int k = 0; k < g_nTags; k++)
      sig += StringFormat("|%s;%s;%s;%d", DoubleToString(g_tags[k].price, _Digits), g_tags[k].text, g_tags[k].key,
                          g_tags[k].boxed ? 1 : 0);
   sig += "|" + g_calText + ";" + g_calKey + ";" + IntegerToString(g_calK) + ";" + DoubleToString(g_calPrice, _Digits);
   if(sig == g_modelSig)
      return(false);
   g_modelSig = sig;
   return(true);
  }

//+------------------------------------------------------------------+
//| Objects: made once, then only what changed is sent.               |
//+------------------------------------------------------------------+
bool ATDC_Same(const string key, const string value)
  {
   string was;
   if(g_sent.TryGetValue(key, was))
     {
      if(was == value)
         return(true);
      g_sent.TrySetValue(key, value);
      return(false);
     }
   g_sent.Add(key, value);
   return(false);
  }

void ATDC_PurgeCache(const string name)
  {
   g_sent.Remove(name + "|made");
   g_sent.Remove(name + "|s" + IntegerToString((int)OBJPROP_TEXT));
   g_sent.Remove(name + "|s" + IntegerToString((int)OBJPROP_FONT));
   g_sent.Remove(name + "|s" + IntegerToString((int)OBJPROP_TOOLTIP));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_FONTSIZE));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_COLOR));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_BGCOLOR));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_BORDER_TYPE));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_ZORDER));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_XDISTANCE));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_YDISTANCE));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_XSIZE));
   g_sent.Remove(name + "|i" + IntegerToString((int)OBJPROP_YSIZE));
  }

void ATDC_Make(const string name, const ENUM_OBJECT type)
  {
   if(ATDC_Same(name + "|made", "1"))
     {
      if(ObjectFind(0, name) >= 0)
         return;
     }
   ATDC_PurgeCache(name);
   g_sent.TrySetValue(name + "|made", "1");
   //--- MT5 paints objects in creation order: when a tag box is created or recreated,
   //--- ensure any existing label paired with it is recreated after the box so text
   //--- stays in front of the opaque plate
   if(type == OBJ_RECTANGLE_LABEL)
     {
      string lbl = "";
      int len = StringLen(name);
      if(len > 1 && StringSubstr(name, len - 1) == "B" && StringFind(name, "T") >= 0)
         lbl = StringSubstr(name, 0, len - 1) + "L";
      else if(len >= 4 && StringSubstr(name, len - 4) == "CALB")
         lbl = StringSubstr(name, 0, len - 4) + "CAL";
      if(lbl != "" && ObjectFind(0, lbl) >= 0)
        {
         ObjectDelete(0, lbl);
         ATDC_PurgeCache(lbl);
        }
     }
   ObjectCreate(0, name, type, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);    // one coordinate system (MQLPASS 3 Blok 7)
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetString (0, name, OBJPROP_TOOLTIP, "\n");
   if(type == OBJ_RECTANGLE_LABEL)
     {
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 10);
     }
   if(type == OBJ_LABEL)
     {
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_LEFT);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 20);
     }
   g_redraw = true;
  }

void ATDC_Int(const string name, const ENUM_OBJECT_PROPERTY_INTEGER prop, const long value)
  {
   if(ATDC_Same(name + "|i" + IntegerToString((int)prop), IntegerToString(value)))
      return;
   ObjectSetInteger(0, name, prop, value);
   g_redraw = true;
  }

void ATDC_Str(const string name, const ENUM_OBJECT_PROPERTY_STRING prop, const string value)
  {
   if(ATDC_Same(name + "|s" + IntegerToString((int)prop), value))
      return;
   ObjectSetString(0, name, prop, value);
   g_redraw = true;
  }

//--- a rectangle label at x, y (pixels from the chart's top left)
void ATDC_Box(const string name, const int x, const int y, const int w, const int h, const color fill,
              const color edge)
  {
   ATDC_Make(name, OBJ_RECTANGLE_LABEL);
   ATDC_Int(name, OBJPROP_XDISTANCE, x);
   ATDC_Int(name, OBJPROP_YDISTANCE, y);
   ATDC_Int(name, OBJPROP_XSIZE, MathMax(w, 1));
   ATDC_Int(name, OBJPROP_YSIZE, MathMax(h, 1));
   ATDC_Int(name, OBJPROP_BGCOLOR, fill);
   ATDC_Int(name, OBJPROP_COLOR, edge);
   ATDC_Int(name, OBJPROP_ZORDER, 10);
  }

//--- a text label, its left edge at x and its middle at y. An unused one is parked off the chart,
//--- never emptied: an empty label shows "Label" (MQLPASS 11.10)
void ATDC_Text(const string name, const int x, const int y, const string text, const color colour,
               const string font, const int size)
  {
   ATDC_Make(name, OBJ_LABEL);
   ATDC_Str(name, OBJPROP_TEXT, (text == "") ? "-" : text);
   ATDC_Str(name, OBJPROP_FONT, font);
   ATDC_Int(name, OBJPROP_FONTSIZE, size);
   ATDC_Int(name, OBJPROP_COLOR, colour);
   ATDC_Int(name, OBJPROP_ZORDER, 20);
   ATDC_Int(name, OBJPROP_XDISTANCE, (text == "") ? 30000 : x);
   ATDC_Int(name, OBJPROP_YDISTANCE, y);
  }

void ATDC_Park(const string name)
  {
   if(!g_sent.ContainsKey(name + "|made"))
      return;
   ATDC_Int(name, OBJPROP_XDISTANCE, 30000);
  }

//+------------------------------------------------------------------+
//| STITCH 9: ALERTS & NOTIFICATIONS                                 |
//+------------------------------------------------------------------+
string   g_lastAlertSig = "";

void ATDC_Notify(const string title, const string message)
  {
   string text = StringFormat("[algoteknik] Donchian Trend Engine %s (%s): %s - %s",
                              _Symbol, EnumToString(_Period), title, message);
   if(InpAlertPopup)
      Alert(text);
   if(InpAlertPush)
      SendNotification(text);
   if(InpAlertSound)
      PlaySound("alert.wav");
  }

void ATDC_CheckAlerts(const int rates_total, const datetime &time[], const bool isRealtime)
  {
   if(!InpAlertBreakout && !InpAlertExit && !InpAlertCalendar)
      return;
   int last = rates_total - 1;
   int closed = rates_total - 2;
   if(closed < InpSlowPeriod)
      return;

   bool s1 = (ATDC_Followed() == 1);
   string sysName = s1 ? "System 1" : "System 2";

   //--- Breakout & Exit events are established on completed bars only
   if(InpAlertBreakout)
     {
      if(EV_Long[closed] != EMPTY_VALUE)
        {
         string sig = "BUY_" + IntegerToString((long)time[closed]);
         if(sig != g_lastAlertSig)
           {
            if(isRealtime)
               ATDC_Notify(StringFormat("%s BUY Breakout", sysName),
                           StringFormat("Price broke above %s", ATDC_Price(EV_Long[closed])));
            g_lastAlertSig = sig;
           }
        }
      else if(EV_Short[closed] != EMPTY_VALUE)
        {
         string sig = "SELL_" + IntegerToString((long)time[closed]);
         if(sig != g_lastAlertSig)
           {
            if(isRealtime)
               ATDC_Notify(StringFormat("%s SELL Breakout", sysName),
                           StringFormat("Price broke below %s", ATDC_Price(EV_Short[closed])));
            g_lastAlertSig = sig;
           }
        }
     }
   if(InpAlertExit && EV_Exit[closed] != EMPTY_VALUE)
     {
      string sig = "EXIT_" + IntegerToString((long)time[closed]);
      if(sig != g_lastAlertSig)
        {
         if(isRealtime)
            ATDC_Notify(StringFormat("%s Trade EXIT", sysName),
                        StringFormat("Trade exited at %s", ATDC_Price(EV_Exit[closed])));
         g_lastAlertSig = sig;
        }
     }
   //--- Calendar crossings ahead are published on the current forming bar
   if(InpAlertCalendar && X_CalCross[last] != EMPTY_VALUE && X_CalCross[last] != 0.0)
     {
      int k = (int)MathAbs(X_CalCross[last]);
      if(k == 1 || k == 3)
        {
         string sig = "CAL_" + IntegerToString((long)time[last]) + "_" + IntegerToString(k);
         if(sig != g_lastAlertSig)
           {
            if(isRealtime)
               ATDC_Notify("Calendar Crossing Scheduled",
                           StringFormat("Middles crossing scheduled %s in %d bar%s",
                                        (X_CalCross[last] > 0.0 ? "UP (green)" : "DOWN (red)"),
                                        k, k > 1 ? "s" : ""));
            g_lastAlertSig = sig;
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| STITCH 9: MTF LADDER MATRIX                                      |
//+------------------------------------------------------------------+
int ATDC_CalcTFStep(const ENUM_TIMEFRAMES tf)
  {
   if(tf == _Period)
     {
      int last = ArraySize(X_Step) - 1;
      if(last >= 0 && X_Step[last] != EMPTY_VALUE)
         return((int)X_Step[last]);
     }
   double hi_f[], lo_f[], hi_s[], lo_s[];
   ArraySetAsSeries(hi_f, true);
   ArraySetAsSeries(lo_f, true);
   ArraySetAsSeries(hi_s, true);
   ArraySetAsSeries(lo_s, true);
   if(CopyHigh(_Symbol, tf, 1, InpFastPeriod, hi_f) < InpFastPeriod ||
      CopyLow (_Symbol, tf, 1, InpFastPeriod, lo_f) < InpFastPeriod)
      return(0);
   if(CopyHigh(_Symbol, tf, 1, InpSlowPeriod, hi_s) < InpSlowPeriod ||
      CopyLow (_Symbol, tf, 1, InpSlowPeriod, lo_s) < InpSlowPeriod)
      return(0);
   int max_f = ArrayMaximum(hi_f), min_f = ArrayMinimum(lo_f);
   int max_s = ArrayMaximum(hi_s), min_s = ArrayMinimum(lo_s);
   if(max_f < 0 || min_f < 0 || max_s < 0 || min_s < 0)
      return(0);
   double hf = hi_f[max_f], lf = lo_f[min_f];
   double hs = hi_s[max_s], ls = lo_s[min_s];
   double mid_f = (hf + lf) / 2.0;
   double mid_s = (hs + ls) / 2.0;
   if(mid_f > mid_s)
      return((lf > mid_s) ? 2 : 1);
   if(mid_f < mid_s)
      return((hf < mid_s) ? -2 : -1);
   return(0);
  }

//+------------------------------------------------------------------+
//| STITCH 9: PERFORMANCE SUMMARY (WIN-RATE HUD)                     |
//+------------------------------------------------------------------+
void ATDC_CalcPerformance(const int sys, int &totalTrades, int &wins, double &winRate)
  {
   totalTrades = 0;
   wins = 0;
   winRate = 0.0;
   int sz = ArraySize(T_Pos1);
   if(sz < InpSlowPeriod)
      return;
   int lastP = 0;
   double fill = EMPTY_VALUE;
   int startBar = MathMax(InpSlowPeriod, sz - 2000);
   for(int k = startBar; k < sz - 1; k++)
     {
      double pv = (sys == 1) ? T_Pos1[k] : T_Pos2[k];
      int p = (pv == EMPTY_VALUE) ? 0 : (int)pv;
      double fl = (sys == 1) ? T_Fill1[k] : T_Fill2[k];
      if(lastP != 0 && (p == 0 || (lastP > 0 && p < 0) || (lastP < 0 && p > 0)))
        {
         totalTrades++;
         double outPrice = (sys == 1) ? ((lastP > 0) ? T_Exit1Long[k] : T_Exit1Short[k]) :
                                        ((lastP > 0) ? T_Exit2Long[k] : T_Exit2Short[k]);
         double stopPrice = (sys == 1) ? ((lastP > 0) ? T_Stop1L[k] : T_Stop1S[k]) :
                                         ((lastP > 0) ? T_Stop2L[k] : T_Stop2S[k]);
         if((InpStopN > 0.0 || InpTrailTriggerN > 0.0) && stopPrice != EMPTY_VALUE)
            outPrice = stopPrice;
         if(outPrice != EMPTY_VALUE && fill != EMPTY_VALUE)
           {
            if((lastP > 0 && outPrice > fill) || (lastP < 0 && outPrice < fill))
               wins++;
           }
        }
      if(p != 0 && (lastP == 0 || (lastP > 0 && p < 0) || (lastP < 0 && p > 0)))
         fill = fl;
      lastP = p;
     }
   if(totalTrades > 0)
      winRate = ((double)wins * 100.0) / totalTrades;
  }

//+------------------------------------------------------------------+
//| The panel: the head, then a row per line - a swatch of the line,  |
//| its period, its job, and for the lit one where it acts and how    |
//| far price is. Columns are measured in the faces that draw them    |
//| (MQLPASS 11.9) and the plate is sized to what they hold.          |
//+------------------------------------------------------------------+
void ATDC_DrawPanel()
  {
   if(!g_readingOn || !InpPanel || g_modelSig == "")      // nothing to say before the first calculation
      return;
   int fs = InpPanelFont, pad = 8, sw = 30;
   int rowH  = (int)MathCeil(fs * 4.0 / 3.0) + 6;
   int headH = rowH + 2;
   int w, h, wn = 0, wr = 0, wl = 0, wd = 0, wAll = 0, wHead = 0;
   ATDC_Measure(g_fontText, fs + 1, g_head, wHead, h);
   for(int r = 0; r < g_nRows; r++)
     {
      ATDC_Measure(g_fontText, fs, g_rows[r].name, w, h);
      wn = MathMax(wn, w);
      ATDC_Measure(g_fontText, fs, g_rows[r].role, w, h);
      wAll = MathMax(wAll, w);
      if(g_rows[r].name != "" || g_rows[r].level != "")
         wr = MathMax(wr, w);
      ATDC_Measure(g_fontNum, fs, g_rows[r].level, w, h);
      if(g_rows[r].level != "")
         wl = MathMax(wl, w);
      ATDC_Measure(g_fontNum, fs, g_rows[r].dist, w, h);
      if(g_rows[r].dist != "")
         wd = MathMax(wd, w);
     }
   int xs = pad, xn = xs + sw + 8, xr = xn + wn + 8;
   int xl = xr + wr + 18, xd = xl + wl + 12;
   int right = MathMax(xr + wAll, pad + wHead);
   if(wl > 0)
      right = MathMax(right, xd + wd);

   //--- cache MTF & performance text so dragging the panel never queries other timeframes or loops bars
   static string s_cachedMTF = "";
   static string s_cachedStat = "";
   static color  s_cachedStatCol = clrWhite;
   static int    s_lastCalcBar = -1;

   if(!g_drag && (s_lastCalcBar != (int)g_timeT || s_cachedMTF == "" || s_cachedStat == ""))
     {
      s_lastCalcBar = (int)g_timeT;
      if(InpShowMTF)
        {
         int stepM15 = ATDC_CalcTFStep(PERIOD_M15);
         int stepH1  = ATDC_CalcTFStep(PERIOD_H1);
         int stepH4  = ATDC_CalcTFStep(PERIOD_H4);
         int stepD1  = ATDC_CalcTFStep(PERIOD_D1);
         s_cachedMTF = StringFormat("MTF: M15[%s%d]  H1[%s%d]  H4[%s%d]  D1[%s%d]",
                                    stepM15 > 0 ? "+" : "", stepM15,
                                    stepH1  > 0 ? "+" : "", stepH1,
                                    stepH4  > 0 ? "+" : "", stepH4,
                                    stepD1  > 0 ? "+" : "", stepD1);
        }
      if(InpShowStats)
        {
         int totalTrades = 0, wins = 0;
         double winRate = 0.0;
         bool s1 = (ATDC_Followed() == 1);
         ATDC_CalcPerformance(s1 ? 1 : 2, totalTrades, wins, winRate);
         s_cachedStat = StringFormat("PERF: %d trades  %s  Win: %.1f%% (%dW / %dL)",
                                     totalTrades, g_dot, winRate, wins, totalTrades - wins);
         s_cachedStatCol = ATDC_Colour(winRate >= 50.0 ? "up" : "down", true);
        }
     }

   int extraH = 0;
   if(InpShowMTF)
     {
      int wMtf, hMtf;
      ATDC_Measure(g_fontNum, fs, s_cachedMTF, wMtf, hMtf);
      right = MathMax(right, pad + wMtf + 4);
      extraH += rowH;
     }
   if(InpShowStats)
     {
      int wStat, hStat;
      ATDC_Measure(g_fontNum, fs, s_cachedStat, wStat, hStat);
      right = MathMax(right, pad + wStat + 4);
      extraH += rowH;
     }

   g_pw = right + pad;
   g_ph = pad + headH + 6 + g_nRows * rowH + extraH + pad - 2;
   //--- the panel stays on the chart: a smaller chart, or a dragged place, is clamped (the chart's
   //--- size is read on the start and on a chart change, not here - MQLPASS 11.7)
   if(g_cw > 0 && g_ch > 0)
     {
      g_px = MathMax(0, MathMin(g_px, g_cw - g_pw));
      g_py = MathMax(0, MathMin(g_py, g_ch - g_ph));
     }
   string pre = g_inst + "P";
   ATDC_Box(pre + "BG", g_px, g_py, g_pw, g_ph, ATDC_PANEL_BG, ATDC_PANEL_BORDER);
   ATDC_Text(pre + "HEAD", g_px + pad, g_py + pad + headH / 2, g_head, ATDC_Colour(g_headKey, true), g_fontText, fs + 1);
   ATDC_Box(pre + "DIV", g_px + pad, g_py + pad + headH + 2, g_pw - 2 * pad, 1, C'55,55,55', C'55,55,55');
   for(int r = 0; r < ATDC_PANEL_ROWS; r++)
     {
      string rp = pre + "R" + IntegerToString(r);
      if(r >= g_nRows)
        {
         for(int q = 0; q < 4; q++)
            ATDC_Park(rp + "S" + IntegerToString(q));
         ATDC_Park(rp + "N");
         ATDC_Park(rp + "T");
         ATDC_Park(rp + "L");
         ATDC_Park(rp + "D");
         continue;
        }
      int  y   = g_py + pad + headH + 6 + r * rowH;
      int  mid = y + rowH / 2;
      bool lit = g_rows[r].lit;
      //--- the swatch: the line as drawn - weight, dash, lit or dim; the cloud's two colours
      int sws = g_rows[r].swatch;
      for(int q = 0; q < 4; q++)
        {
         string sn = rp + "S" + IntegerToString(q);
         if(sws == 1 && q == 0)
            ATDC_Box(sn, g_px + xs, mid - 1, sw, 3, ATDC_Colour(lit ? "slow" : "slow-dim", true),
                     ATDC_Colour(lit ? "slow" : "slow-dim", true));
         else if(sws == 2 && q == 0)
            ATDC_Box(sn, g_px + xs, mid - 1, sw, 2, ATDC_Colour(lit ? "fast" : "fast-dim", true),
                     ATDC_Colour(lit ? "fast" : "fast-dim", true));
         else if(sws == 3)
            ATDC_Box(sn, g_px + xs + q * 8, mid, 5, 1, ATDC_Colour(lit ? "exit" : "exit-dim", true),
                     ATDC_Colour(lit ? "exit" : "exit-dim", true));
         else if(sws == 4 && q < 2)
           {
            bool   green = (q == 0);
            color  cc    = green ? InpColUp : InpColDown;
            bool   now   = (green && g_cloudNow > 0) || (!green && g_cloudNow < 0);
            color  fill  = ATDC_Mix(cc, ATDC_PANEL_BG, now ? 25 : 65);
            ATDC_Box(sn, g_px + xs + q * (sw / 2), mid - 5, sw / 2, 10, fill, fill);
           }
         else
            ATDC_Park(sn);
        }
      ATDC_Text(rp + "N", g_px + xn, mid, g_rows[r].name,
                ATDC_Colour(g_rows[r].swatch == 1 ? (lit ? "slow" : "slow-dim") :
                            (g_rows[r].swatch == 2 ? (lit ? "fast" : "fast-dim") : (lit ? "exit" : "exit-dim")), true),
                g_fontText, fs);
      ATDC_Text(rp + "T", g_px + xr, mid, g_rows[r].role, ATDC_Colour(g_rows[r].roleKey, true), g_fontText, fs);
      ATDC_Text(rp + "L", g_px + xl, mid, g_rows[r].level, ATDC_TEXT, g_fontNum, fs);
      ATDC_Text(rp + "D", g_px + xd, mid, g_rows[r].dist, ATDC_Colour("silver", true), g_fontNum, fs);
     }
   int curY = g_py + pad + headH + 6 + g_nRows * rowH;
   if(InpShowMTF)
     {
      ATDC_Text(pre + "MTF", g_px + pad + 2, curY + rowH / 2, s_cachedMTF, ATDC_Colour("silver", true), g_fontNum, fs);
      curY += rowH;
     }
   else
      ATDC_Park(pre + "MTF");

   if(InpShowStats)
     {
      ATDC_Text(pre + "STAT", g_px + pad + 2, curY + rowH / 2, s_cachedStat, s_cachedStatCol, g_fontNum, fs);
      curY += rowH;
     }
   else
      ATDC_Park(pre + "STAT");
  }

//--- the tags' layout: every piece a rectangle, and what is placed is taken
int g_nr = 0;
int g_rx1[ATDC_RECTS], g_ry1[ATDC_RECTS], g_rx2[ATDC_RECTS], g_ry2[ATDC_RECTS];

//--- does a rectangle cover nothing taken so far? two pixels apart across, one down
bool ATDC_Free(const int x1, const int y1, const int x2, const int y2)
  {
   for(int r = 0; r < g_nr; r++)
      if(x1 < g_rx2[r] + 2 && x2 > g_rx1[r] - 2 && y1 < g_ry2[r] + 1 && y2 > g_ry1[r] - 1)
         return(false);
   return(true);
  }

void ATDC_Take(const int x1, const int y1, const int x2, const int y2)
  {
   if(g_nr >= ATDC_RECTS)
      return;
   g_rx1[g_nr] = x1;
   g_ry1[g_nr] = y1;
   g_rx2[g_nr] = x2;
   g_ry2[g_nr] = y2;
   g_nr++;
  }

//+------------------------------------------------------------------+
//| Eager creation of tag objects: boxes first, labels second, so    |
//| that in MT5's visual stacking order the text is always on top.   |
//+------------------------------------------------------------------+
void ATDC_InitTags()
  {
   if(!InpTags)
      return;
   for(int k = 0; k < ATDC_TAGS; k++)
      ATDC_Box(g_inst + "T" + IntegerToString(k) + "B", 30000, 0, 1, 1, clrNONE, clrNONE);
   ATDC_Box(g_inst + "CALB", 30000, 0, 1, 1, clrNONE, clrNONE);

   for(int k = 0; k < ATDC_TAGS; k++)
      ATDC_Text(g_inst + "T" + IntegerToString(k) + "L", 30000, 0, "-", clrNONE, g_fontText, 8);
   ATDC_Text(g_inst + "CAL", 30000, 0, "-", clrNONE, g_fontText, 8);
  }

//+------------------------------------------------------------------+
//| The tags, right of the last bar, laid out so that nothing covers  |
//| anything (2026-09-27: the calendar's words, a dim period and the  |
//| calendar's mark stood on one another). Every piece is a rectangle,|
//| placed by rank, each only where it covers nothing placed before:  |
//|  1. fixed - the calendar's mark;                                  |
//|  2. a lit line's role in a box of its colour at the level the     |
//|     forming bar is tested against, kept on its level (boxes only  |
//|     push each other apart) and in sight - a box whose level is off|
//|     the chart is pinned to that edge, an arrow toward the level;  |
//|  3. the calendar's words beside its mark, at the nearest free     |
//|     place within three rows, or past the tags beside it;          |
//|  4. a dim line's period at the nearest free place within two rows |
//|     of its level, or none.                                        |
//| Hidden while the last bar is off the chart.                       |
//+------------------------------------------------------------------+
void ATDC_DrawTags()
  {
   if(!g_readingOn || !InpTags || g_timeT == 0)
      return;
   int  fs = InpTagFont;
   int  cw = g_cw;
   int  x0, y0, x1, y1;
   double any = (g_nTags > 0) ? g_tags[0].price : 0.0;
   bool on = (ChartTimePriceToXY(0, 0, g_timeT, any, x0, y0) && ChartTimePriceToXY(0, 0, g_timeT1, any, x1, y1));
   int  step = MathMax(x0 - x1, 1);
   int  x = x0 + MathMax(step, 4) + 4;
   on = on && x0 >= 0 && x < cw - 20;
   int top[ATDC_TAGS], bot[ATDC_TAGS], ym[ATDC_TAGS], order[ATDC_TAGS], pin[ATDC_TAGS], wd[ATDC_TAGS];
   bool placed[ATDC_TAGS];
   string text[ATDC_TAGS];
   string calBadge = "";
   int calWd = 0;
   int w, h, rowH = (int)MathCeil(fs * 4.0 / 3.0) + 6;
   //--- a box stays in sight, between the chart's top and its foot; one whose level is off the chart is
   //--- pinned to the edge it lies beyond, an arrow toward the level
   int  yTop = 4;
   int  yBot = g_ch - 4;
   bool room = (yBot - yTop >= rowH);
   g_nr = 0;
   for(int k = 0; k < ATDC_TAGS; k++)
     {
      placed[k] = false;
      order[k]  = k;
      ym[k]     = 0;
      pin[k]    = 0;
      wd[k]     = 0;
      text[k]   = "";
      if(on && k < g_nTags)
        {
         int xx, yy;
         ChartTimePriceToXY(0, 0, g_timeT, g_tags[k].price, xx, yy);
         ym[k] = yy;
         if(g_tags[k].boxed && room)
           {
            if(yy < 0)
               pin[k] = 1;
            else if(yy >= g_ch)
               pin[k] = -1;
            ym[k] = MathMax(yTop + rowH / 2, MathMin(yBot - rowH / 2, yy));
           }
         text[k] = g_tags[k].text + (pin[k] > 0 ? " " + g_arrUp : (pin[k] < 0 ? " " + g_arrDn : ""));
         ATDC_Measure(g_fontText, fs, text[k], w, h);
         wd[k] = g_tags[k].boxed ? w + 10 : w + 2;
        }
     }
   //--- 1. what stands where it stands: the calendar's mark (the arrow the terminal draws ahead, a dozen
   //--- pixels across)
   int  xm = 0, ymk = 0;
   bool cal = false;
   if(on && g_calText != "" && g_calPrice != EMPTY_VALUE)
     {
      int xx;
      ChartTimePriceToXY(0, 0, g_timeT, g_calPrice, xx, ymk);
      xm  = x0 + g_calK * step;
      cal = (ymk >= 0 && ymk < g_ch);
      if(cal)
         ATDC_Take(xm - 6, ymk - 6, xm + 6, ymk + 6);
     }
   //--- 2. boxes, top to bottom, each kept on its level unless the one above covers it
   int last = -100000;
   int calX = 0, calY = 0;
   bool calOn = false;
   if(on)
     {
      for(int a = 0; a < g_nTags; a++)
         for(int b = a + 1; b < g_nTags; b++)
            if(ym[order[b]] < ym[order[a]])
              {
               int tmp = order[a];
               order[a] = order[b];
               order[b] = tmp;
              }
      for(int j = 0; j < g_nTags; j++)
        {
         int k = order[j];
         if(!g_tags[k].boxed)
            continue;
         int t0 = MathMax(ym[k] - rowH / 2, last + 2);
         top[k] = t0;
         bot[k] = t0 + rowH;
         last   = bot[k];
         placed[k] = true;
        }
      //--- ... and back up from the foot, bottom to top, where the boxes ran past it
      int limit = yBot;
      for(int j = g_nTags - 1; j >= 0 && room; j--)
        {
         int k = order[j];
         if(!g_tags[k].boxed)
            continue;
         if(bot[k] > limit)
           {
            bot[k] = limit;
            top[k] = limit - rowH;
           }
         limit = top[k] - 2;
        }
      for(int k = 0; k < g_nTags; k++)
         if(g_tags[k].boxed)
            ATDC_Take(x, top[k], x + wd[k], bot[k]);
      //--- 3. the calendar's compact smart badge (Alternatif A): ▲ 3b / ▼ 1b with adaptive flip
      if(cal)
        {
         calBadge = (g_calKey == "up" ? g_up : g_dn) + " " + IntegerToString(g_calK) + "b";
         int wcal;
         ATDC_Measure(g_fontText, fs, calBadge, wcal, h);
         calWd = wcal + 10;
         double co[9] = {0.0, -0.6, 0.6, -1.2, 1.2, -2.0, 2.0, -3.0, 3.0};

         // Adaptive flip candidates:
         int rightLimit = cw - calWd - 20; // safe distance before the price scale
         int cx[4];
         int nCandidates = 0;

         // Candidate 1: Right of mark if it fits cleanly before price scale
         if(xm + 8 <= rightLimit)
            cx[nCandidates++] = xm + 8;

         // Candidate 2: Left of mark (FLIP! - if right is near edge or crowded)
         if(xm - calWd - 8 >= 0)
            cx[nCandidates++] = xm - calWd - 8;

         // Candidate 3: Past other placed tags if within limit
         int past = xm + 8;
         for(int r = 0; r < g_nr; r++)
            if(g_ry1[r] < ymk + 3 * rowH && g_ry2[r] > ymk - 3 * rowH)
               past = MathMax(past, g_rx2[r] + 8);
         if(past <= rightLimit)
            cx[nCandidates++] = past;

         // Candidate 4: Safe clamped fallback inside right margin
         if(nCandidates == 0)
            cx[nCandidates++] = MathMax(4, rightLimit);

         for(int a = 0; a < nCandidates && !calOn; a++)
            for(int o = 0; o < 9 && !calOn; o++)
              {
               int c  = ymk + (int)MathRound(co[o] * rowH);
               int t0 = c - rowH / 2;
               if(t0 >= 0 && t0 + rowH <= g_ch && ATDC_Free(cx[a], t0, cx[a] + calWd, t0 + rowH))
                 {
                  calX  = cx[a];
                  calY  = c;
                  calOn = true;
                  ATDC_Take(cx[a], t0, cx[a] + calWd, t0 + rowH);
                 }
              }
        }
      //--- 4. a dim line's period: the nearest free place within two rows of its level, or none
      double offs[7] = {0.0, -0.6, 0.6, -1.2, 1.2, -2.0, 2.0};
      for(int j = 0; j < g_nTags; j++)
        {
         int k = order[j];
         if(g_tags[k].boxed)
            continue;
         for(int o = 0; o < 7 && !placed[k]; o++)
           {
            int t0 = ym[k] - rowH / 2 + (int)MathRound(offs[o] * rowH);
            if(t0 >= 0 && t0 + rowH <= g_ch && ATDC_Free(x, t0, x + wd[k], t0 + rowH))
              {
               top[k] = t0;
               bot[k] = t0 + rowH;
               placed[k] = true;
               ATDC_Take(x, t0, x + wd[k], t0 + rowH);
              }
           }
        }
     }
   //--- pass 1: draw or park all tag boxes first so they sit behind text in MT5's visual stacking order
   for(int k = 0; k < ATDC_TAGS; k++)
     {
      string tp = g_inst + "T" + IntegerToString(k);
      if(!(on && k < g_nTags && placed[k]) || !g_tags[k].boxed)
         ATDC_Park(tp + "B");
      else
        {
         color plate = ATDC_Colour(g_tags[k].key, false);
         ATDC_Box(tp + "B", x, top[k], wd[k], rowH, plate, plate);
        }
     }
   if(calOn)
     {
      color plate = ATDC_Colour(g_calKey, false);
      int t0 = calY - rowH / 2;
      ATDC_Box(g_inst + "CALB", calX, t0, calWd, rowH, plate, plate);
      string calTip = StringFormat("Calendar Ahead: Cloud turns %s in %s (at %s)",
                                   (g_calKey == "up") ? "Green" : "Red",
                                   ATDC_Bars(g_calK),
                                   ATDC_Price(g_calPrice));
      ObjectSetString(0, g_inst + "CALB", OBJPROP_TOOLTIP, calTip);
     }
   else
      ATDC_Park(g_inst + "CALB");

   //--- pass 2: draw or park all text labels second so text is rendered in front of boxes
   for(int k = 0; k < ATDC_TAGS; k++)
     {
      string tp = g_inst + "T" + IntegerToString(k);
      if(!(on && k < g_nTags && placed[k]))
        {
         ATDC_Park(tp + "L");
         continue;
        }
      int mid = top[k] + rowH / 2;
      if(g_tags[k].boxed)
        {
         color plate = ATDC_Colour(g_tags[k].key, false);
         ATDC_Text(tp + "L", x + 5, mid, text[k], ATDC_On(plate), g_fontText, fs);
        }
      else
        {
         ATDC_Text(tp + "L", x + 2, mid, text[k], ATDC_Colour(g_tags[k].key, false), g_fontText, fs);
        }
     }
   //--- the calendar's smart badge (Alternatif A) where the layout put it
   if(calOn)
     {
      color plate = ATDC_Colour(g_calKey, false);
      ATDC_Text(g_inst + "CAL", calX + 5, calY, calBadge, ATDC_On(plate), g_fontText, fs);
      string calTip = StringFormat("Calendar Ahead: Cloud turns %s in %s (at %s)",
                                   (g_calKey == "up") ? "Green" : "Red",
                                   ATDC_Bars(g_calK),
                                   ATDC_Price(g_calPrice));
      ObjectSetString(0, g_inst + "CAL", OBJPROP_TOOLTIP, calTip);
     }
   else
      ATDC_Park(g_inst + "CAL");
  }

//+------------------------------------------------------------------+
//| The chart's colours (2026-09-27, the owner's decision). On the    |
//| first attach the product's own - the owner's chart: black, green  |
//| up and grid, red down, teal bid, tomato ask - with the chart's own|
//| kept beside them in two hidden objects (a label holds 63          |
//| characters, MQLPASS 10.4). Once only: a timeframe change, a       |
//| restart or an input change finds them and leaves the chart as it  |
//| is, so a colour the user sets afterwards stays his. Taken off the |
//| chart, or told to keep the chart's own (input 9), the product     |
//| gives back every colour that is still its own; one the user       |
//| changed stays.                                                    |
//+------------------------------------------------------------------+
ENUM_CHART_PROPERTY_INTEGER g_styleProp[13] =
  {
   CHART_COLOR_BACKGROUND, CHART_COLOR_FOREGROUND, CHART_COLOR_GRID, CHART_COLOR_CHART_UP, CHART_COLOR_CHART_DOWN,
   CHART_COLOR_CANDLE_BULL, CHART_COLOR_CANDLE_BEAR, CHART_COLOR_CHART_LINE, CHART_COLOR_VOLUME, CHART_COLOR_BID,
   CHART_COLOR_ASK, CHART_COLOR_LAST, CHART_COLOR_STOP_LEVEL
  };
color g_styleOwn[13] =
  {
   clrBlack, clrWhite, clrGreen, clrGreen, clrRed, clrGreen, clrRed, clrGreen, clrGreen, clrTeal, clrTomato, clrGreen,
   clrWhite
  };

//--- the chart's own colours from..to-1, kept in a hidden object outside the sweep
void ATDC_StyleKeep(const string name, const int from, const int to)
  {
   string s = "";
   for(int p = from; p < to; p++)
      s += (p > from ? ";" : "") + IntegerToString((int)ChartGetInteger(0, g_styleProp[p]));
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);   // never drawn
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetString(0, name, OBJPROP_TEXT, s);
  }

void ATDC_ChartStyle()
  {
   if(ObjectFind(0, ATDC_STYLE_A) >= 0)                   // set before on this chart: its colours are the user's
      return;
   ATDC_StyleKeep(ATDC_STYLE_A, 0, 7);
   ATDC_StyleKeep(ATDC_STYLE_B, 7, 13);
   for(int p = 0; p < 13; p++)
      ChartSetInteger(0, g_styleProp[p], g_styleOwn[p]);
   ATDC_ApplyPlotStyles();                                // the price drawn again takes the chart's new colours
   g_redraw = true;
  }

void ATDC_ChartRestore()
  {
   if(ObjectFind(0, ATDC_STYLE_A) < 0)
      return;
   string a[], b[];
   if(StringSplit(ObjectGetString(0, ATDC_STYLE_A, OBJPROP_TEXT), ';', a) == 7 &&
      StringSplit(ObjectGetString(0, ATDC_STYLE_B, OBJPROP_TEXT), ';', b) == 6)
      for(int p = 0; p < 13; p++)
         if((color)ChartGetInteger(0, g_styleProp[p]) == g_styleOwn[p])
            ChartSetInteger(0, g_styleProp[p], (long)(color)(int)StringToInteger(p < 7 ? a[p] : b[p - 7]));
   ObjectDelete(0, ATDC_STYLE_A);
   ObjectDelete(0, ATDC_STYLE_B);
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| The panel's dragged place, kept with the chart. Read once, on the |
//| start; written when a drag ends; forgotten when the indicator is  |
//| removed, or when the inputs that place it change (MQLPASS 3 Blok  |
//| 7: the inputs' place, then the dragged one).                      |
//+------------------------------------------------------------------+
void ATDC_StorePlace()
  {
   if(ObjectFind(0, ATDC_STORE) < 0)
     {
      ObjectCreate(0, ATDC_STORE, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, ATDC_STORE, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);   // never drawn
      ObjectSetInteger(0, ATDC_STORE, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, ATDC_STORE, OBJPROP_SELECTABLE, false);
     }
   ObjectSetString(0, ATDC_STORE, OBJPROP_TEXT, StringFormat("%d;%d;%d;%d", g_px, g_py, InpPanelX, InpPanelY));
  }

bool ATDC_LoadPlace()
  {
   if(ObjectFind(0, ATDC_STORE) < 0)
      return(false);
   string part[];
   if(StringSplit(ObjectGetString(0, ATDC_STORE, OBJPROP_TEXT), ';', part) != 4)
      return(false);
   if((int)StringToInteger(part[2]) != InpPanelX || (int)StringToInteger(part[3]) != InpPanelY)
      return(false);
   g_px = (int)StringToInteger(part[0]);
   g_py = (int)StringToInteger(part[1]);
   return(true);
  }

//--- a drag: the left button pressed on the panel starts it, the chart's own scrolling paused
//--- meanwhile, and its release keeps the place (MQLPASS 3 Blok 7, the drag engine)
void ATDC_Mouse(const int x, const int y, const int state)
  {
   bool left  = ((state & 1) == 1);
   bool press = (left && !g_prevLeft);
   g_prevLeft = left;
   if(press && !g_drag && x >= g_px && x < g_px + g_pw && y >= g_py && y < g_py + g_ph)
     {
      g_drag      = true;
      g_dragDX    = x - g_px;
      g_dragDY    = y - g_py;
      g_scrollWas = (bool)ChartGetInteger(0, CHART_MOUSE_SCROLL);
      ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
      return;
     }
   if(!g_drag)
      return;
   if(left)
     {
      g_px = x - g_dragDX;
      g_py = y - g_dragDY;
      ATDC_DrawPanel();
      if(g_redraw)
        {
         ChartRedraw(0);
         g_redraw = false;
        }
      return;
     }
   g_drag = false;
   ChartSetInteger(0, CHART_MOUSE_SCROLL, g_scrollWas);
   ATDC_StorePlace();
  }

//--- the chart's size in pixels: on the start and on a chart change only (MQLPASS 11.7)
void ATDC_ReadSize()
  {
   g_cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
  }

//--- the panel gone - another instance's sweep - is sent again from memory (MQLPASS 3 Blok 2)
void ATDC_Repair()
  {
   if(!InpPanel || ObjectFind(0, g_inst + "PBG") >= 0)
      return;
   g_sent.Clear();
   ObjectsDeleteAll(0, g_inst);
   ATDC_DrawPanel();
   ATDC_InitTags();
   ATDC_DrawTags();
  }

//+------------------------------------------------------------------+
//| Is this instance on a chart? One an EA builds with iCustom is on  |
//| none, yet its chart 0 is the EA's, and its panel would land       |
//| there. ChartWindowFind() without a name answers for every main-   |
//| window instance, iCustom's too - measured: 35 objects on the      |
//| harness's chart (MQLPASS 11.12). So the chart's indicators are    |
//| read for a name no other instance carries - on the first          |
//| calculation, then on the timer's ticks, a few seconds at most.    |
//+------------------------------------------------------------------+
void ATDC_Probe()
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
   g_held = held;
   //--- the chart's colours, for an instance a chart holds: the product's on the first attach, or the
   //--- chart's own given back (input 9)
   if(held)
     {
      if(InpChart == ATDC_CHART_OWN)
         ATDC_ChartStyle();
      else
         ATDC_ChartRestore();
     }
   if(!held || !g_wantReading)
     {
      EventKillTimer();                                   // no reading layer to lay out
      return;
     }
   g_readingOn = true;
   ATDC_ReadSize();
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);      // the drag; left on for whoever else needs it
   ATDC_DrawPanel();                                      // on the first calculation: nothing yet to say
   ATDC_InitTags();
  }

//--- a quarter of a second: the tags follow the price scale; each second the panel is looked for
void OnTimer()
  {
   ATDC_Probe();
   if(!g_readingOn)
      return;
   g_ticks++;
   if(g_ticks % 4 == 0)
      ATDC_Repair();
   ATDC_DrawTags();
   if(g_redraw)
     {
      ChartRedraw(0);
      g_redraw = false;
     }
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
   //--- MQLPASS 7.1: the second application, after the chart has imposed
   //--- whatever plot definitions it stored for this indicator
   if(!g_stylesApplied)
     {
      ATDC_ApplyPlotStyles();
      g_stylesApplied = true;
      ATDC_CheckLayout();
      //--- the reading layer draws only for an instance a chart holds, not one an EA builds
      ATDC_Probe();
     }

   if(rates_total < InpSlowPeriod)
      return(0);
   int start;
   if(prev_calculated <= 0 || prev_calculated > rates_total)
     {
      ATDC_ClearAll();
      start = InpExitPeriod - 1;
      //--- N and the dead zone's unit run from the first bar; the channels start later
      for(int i = 0; i < start; i++)
         CalcVol(i, high, low, close);
     }
   else
      start = MathMax(prev_calculated - 1, InpExitPeriod - 1);

   for(int i = start; i < rates_total; i++)
      CalcAll(i, rates_total, open, high, low, close);
   ATDC_DrawAhead(rates_total, open, high, low, close);

   //--- stitch 8: what the panel and the tags say, from the buffers just written; drawn when it
   //--- changed - where the tags go waits for the timer, which reads the chart's geometry
   if(ATDC_BuildModel(rates_total, time, close) && g_readingOn)
      ATDC_DrawPanel();
   if(g_redraw)
     {
      ChartRedraw(0);
      g_redraw = false;
     }

   ATDC_CheckAlerts(rates_total, time, prev_calculated > 0);

#ifdef ATDC_DEV
   if(!g_dumped)
     {
      g_dumped = true;
      DevDump(rates_total, time, open, high, low, close);
     }
#endif
   return(rates_total);
  }

#ifdef ATDC_DEV
//+------------------------------------------------------------------+
//| DEVELOPMENT BUILD ONLY - compiled in by "Donchian Trend Engine DEV.mq5". |
//| The release build has no file I/O at all.                         |
//| Writes the last InpDevBars bars - the bars themselves and every   |
//| buffer, the working state included - and a replay test, to       |
//| MQL5\Files\ATDC\. The gate recomputes the port from the dumped    |
//| bars and compares every column.                                   |
//+------------------------------------------------------------------+
string g_devNames[ATDC_BUFFERS] =
  {
   "cloud_fast", "cloud_slow", "glow_up", "glow_cup", "glow_dn", "glow_cdn", "k_up_o", "k_up_h", "k_up_l",
   "k_up_c", "k_dn_o", "k_dn_h", "k_dn_l", "k_dn_c", "k_dj_o", "k_dj_h", "k_dj_l", "k_dj_c", "bar_o",
   "bar_h", "bar_l", "bar_c", "bar_col", "line_c", "s_upper", "s_cu", "s_mid", "s_cm", "s_lower", "s_cl",
   "f_upper", "f_cu", "f_mid", "f_cm", "f_lower", "f_cl", "mark_mid", "cmark_mid", "mark_half",
   "cmark_half", "step", "x_m", "x_l", "x_u", "merged_u", "merged_l", "exit1_long", "exit1_clong",
   "exit1_short", "exit1_cshort", "pos1", "pos2", "exit2_long", "exit2_short", "ahead_smid",
   "ahead_csmid", "ahead_fmid", "ahead_cfmid", "ahead_exit1", "ahead_cexit1", "ahead_exit2",
   "ahead_cexit2", "ahead_cross", "ahead_ccross", "cal_cross", "exit1_next", "exit1_next_in",
   "exit2_next", "exit2_next_in", "s_mu", "s_mm", "s_ml", "s_ageh", "s_lefth", "s_agel", "s_leftl",
   "f_mu", "f_mm", "f_ml", "f_ageh", "f_lefth", "f_agel", "f_leftl", "e_upper", "e_mid", "e_lower",
   "e_mu", "e_mm", "e_ml", "e_ageh", "e_lefth", "e_agel", "e_leftl", "s_ku", "s_km", "s_kl", "f_ku",
   "f_km", "f_kl", "stop1_long", "stop1_short", "stop2_long", "stop2_short", "turtle_n", "zone",
   "s1_last_won", "ev_long", "ev_short", "ev_exit", "side_u", "side_m", "side_l", "e_ku", "e_km", "e_kl",
   "zone_th", "unit", "fill1", "age1", "lvl1", "fill2", "age2", "lvl2", "sh_pos", "sh_fill", "sh_age",
   "sh_lvl"
  };

double DevGet(const int k, const int i)
  {
   switch(k)
     {
      case 0:   return(C_Fast[i]);
      case 1:   return(C_Slow[i]);
      case 2:   return(G_Up[i]);
      case 3:   return(G_CUp[i]);
      case 4:   return(G_Dn[i]);
      case 5:   return(G_CDn[i]);
      case 6:   return(K_UpO[i]);
      case 7:   return(K_UpH[i]);
      case 8:   return(K_UpL[i]);
      case 9:   return(K_UpC[i]);
      case 10:  return(K_DnO[i]);
      case 11:  return(K_DnH[i]);
      case 12:  return(K_DnL[i]);
      case 13:  return(K_DnC[i]);
      case 14:  return(K_DjO[i]);
      case 15:  return(K_DjH[i]);
      case 16:  return(K_DjL[i]);
      case 17:  return(K_DjC[i]);
      case 18:  return(B_O[i]);
      case 19:  return(B_H[i]);
      case 20:  return(B_L[i]);
      case 21:  return(B_C[i]);
      case 22:  return(B_Col[i]);
      case 23:  return(L_Close[i]);
      case 24:  return(S_Upper[i]);
      case 25:  return(S_CU[i]);
      case 26:  return(S_Mid[i]);
      case 27:  return(S_CM[i]);
      case 28:  return(S_Lower[i]);
      case 29:  return(S_CL[i]);
      case 30:  return(F_Upper[i]);
      case 31:  return(F_CU[i]);
      case 32:  return(F_Mid[i]);
      case 33:  return(F_CM[i]);
      case 34:  return(F_Lower[i]);
      case 35:  return(F_CL[i]);
      case 36:  return(X_MarkMid[i]);
      case 37:  return(X_CMarkMid[i]);
      case 38:  return(X_MarkHalf[i]);
      case 39:  return(X_CMarkHalf[i]);
      case 40:  return(X_Step[i]);
      case 41:  return(X_CrossM[i]);
      case 42:  return(X_CrossL[i]);
      case 43:  return(X_CrossU[i]);
      case 44:  return(X_MergedU[i]);
      case 45:  return(X_MergedL[i]);
      case 46:  return(T_Exit1Long[i]);
      case 47:  return(T_CExit1Long[i]);
      case 48:  return(T_Exit1Short[i]);
      case 49:  return(T_CExit1Short[i]);
      case 50:  return(T_Pos1[i]);
      case 51:  return(T_Pos2[i]);
      case 52:  return(T_Exit2Long[i]);
      case 53:  return(T_Exit2Short[i]);
      case 54:  return(P_SlowMid[i]);
      case 55:  return(P_CSlowMid[i]);
      case 56:  return(P_FastMid[i]);
      case 57:  return(P_CFastMid[i]);
      case 58:  return(P_Exit1[i]);
      case 59:  return(P_CExit1[i]);
      case 60:  return(P_Exit2[i]);
      case 61:  return(P_CExit2[i]);
      case 62:  return(P_Cross[i]);
      case 63:  return(P_CCross[i]);
      case 64:  return(X_CalCross[i]);
      case 65:  return(T_Exit1Next[i]);
      case 66:  return(T_Exit1NextIn[i]);
      case 67:  return(T_Exit2Next[i]);
      case 68:  return(T_Exit2NextIn[i]);
      case 69:  return(S_MoveU[i]);
      case 70:  return(S_MoveM[i]);
      case 71:  return(S_MoveL[i]);
      case 72:  return(S_AgeH[i]);
      case 73:  return(S_LeftH[i]);
      case 74:  return(S_AgeL[i]);
      case 75:  return(S_LeftL[i]);
      case 76:  return(F_MoveU[i]);
      case 77:  return(F_MoveM[i]);
      case 78:  return(F_MoveL[i]);
      case 79:  return(F_AgeH[i]);
      case 80:  return(F_LeftH[i]);
      case 81:  return(F_AgeL[i]);
      case 82:  return(F_LeftL[i]);
      case 83:  return(E_Upper[i]);
      case 84:  return(E_Mid[i]);
      case 85:  return(E_Lower[i]);
      case 86:  return(E_MoveU[i]);
      case 87:  return(E_MoveM[i]);
      case 88:  return(E_MoveL[i]);
      case 89:  return(E_AgeH[i]);
      case 90:  return(E_LeftH[i]);
      case 91:  return(E_AgeL[i]);
      case 92:  return(E_LeftL[i]);
      case 93:  return(S_KU[i]);
      case 94:  return(S_KM[i]);
      case 95:  return(S_KL[i]);
      case 96:  return(F_KU[i]);
      case 97:  return(F_KM[i]);
      case 98:  return(F_KL[i]);
      case 99:  return(T_Stop1L[i]);
      case 100: return(T_Stop1S[i]);
      case 101: return(T_Stop2L[i]);
      case 102: return(T_Stop2S[i]);
      case 103: return(V_N[i]);
      case 104: return(V_Zone[i]);
      case 105: return(T_S1Won[i]);
      case 106: return(EV_Long[i]);
      case 107: return(EV_Short[i]);
      case 108: return(EV_Exit[i]);
      case 109: return(W_SideU[i]);
      case 110: return(W_SideM[i]);
      case 111: return(W_SideL[i]);
      case 112: return(E_KU[i]);
      case 113: return(E_KM[i]);
      case 114: return(E_KL[i]);
      case 115: return(W_Th[i]);
      case 116: return(V_Unit[i]);
      case 117: return(T_Fill1[i]);
      case 118: return(T_Age1[i]);
      case 119: return(T_Lvl1[i]);
      case 120: return(T_Fill2[i]);
      case 121: return(T_Age2[i]);
      case 122: return(T_Lvl2[i]);
      case 123: return(SH_Pos[i]);
      case 124: return(SH_Fill[i]);
      case 125: return(SH_Age[i]);
      case 126: return(SH_Lvl[i]);
     }
   return(EMPTY_VALUE);
  }

//--- the columns that hold prices; every other column holds a whole number
bool DevIsPrice(const int k)
  {
   return(k == 0 || k == 1 || k == 2 || k == 4 || k == 6 || k == 7 || k == 8 || k == 9 || k == 10 || k == 11 ||
          k == 12 || k == 13 || k == 14 || k == 15 || k == 16 || k == 17 || k == 18 || k == 19 || k == 20 ||
          k == 21 || k == 23 || k == 24 || k == 26 || k == 28 || k == 30 || k == 32 || k == 34 || k == 36 ||
          k == 38 || k == 46 || k == 48 || k == 52 || k == 53 || k == 54 || k == 56 || k == 58 || k == 60 ||
          k == 62 || k == 65 || k == 67 || k == 83 || k == 84 || k == 85 || k == 99 || k == 100 || k == 101 ||
          k == 102 || k == 103 || k == 104 || k == 106 || k == 107 || k == 108 || k == 115 || k == 116 ||
          k == 117 || k == 119 || k == 120 || k == 122 || k == 124 || k == 126);
  }

string DevTf()
  {
   string s = EnumToString((ENUM_TIMEFRAMES)_Period);
   StringReplace(s, "PERIOD_", "");
   return(s);
  }

//--- 17 significant digits, so the text parses back to the very same double.
//--- 16 decimals were not enough below 1: an N of 0.001 kept 13 digits and
//--- lost the last ones (MQLPASS 6.9)
string DevNum(const double v)
  {
   if(v == EMPTY_VALUE)
      return("NA");
   return(StringFormat("%.17g", v));
  }

string DevInt(const double v)
  {
   if(v == EMPTY_VALUE)
      return("NA");
   return(IntegerToString((long)MathRound(v)));
  }

void DevTake(const int from, const int count, double &snap[][ATDC_BUFFERS])
  {
   for(int j = 0; j < count; j++)
      for(int k = 0; k < ATDC_BUFFERS; k++)
         snap[j][k] = DevGet(k, from + j);
  }

int DevDiff(const int from, const int count, double &snap[][ATDC_BUFFERS])
  {
   int bad = 0;
   for(int j = 0; j < count; j++)
     {
      bool same = true;
      for(int k = 0; k < ATDC_BUFFERS && same; k++)
         if(snap[j][k] != DevGet(k, from + j))
            same = false;
      if(!same)
         bad++;
     }
   return(bad);
  }

//+------------------------------------------------------------------+
//| MQLPASS 3 Blok 10: the same bar processed N times, N = 1,3,10,50. |
//| A tick re-runs the forming bar; a history reload re-runs a whole  |
//| stretch in order. Neither may change a single value.              |
//+------------------------------------------------------------------+
void DevReplay(const int rates_total, const double &open[], const double &high[], const double &low[],
               const double &close[])
  {
   string name = "ATDC\\replay_" + _Symbol + "_" + DevTf() + InpDevTag + ".txt";
   int fh = FileOpen(name, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(fh == INVALID_HANDLE)
     {
      PrintFormat("Donchian Trend Engine DEV: cannot write %s, error %d", name, GetLastError());
      return;
     }
   int count = MathMin(500, rates_total - InpSlowPeriod);
   if(count < 2)
     {
      FileWriteString(fh, "too few bars\nDONE\n");
      FileClose(fh);
      return;
     }
   int from = rates_total - count;
   double snap[][ATDC_BUFFERS];
   ArrayResize(snap, count, 1000);
   DevTake(from, count, snap);

   //--- as OnCalculate runs them: a tick is the forming bar and then the calendar ahead
   int reps[4] = {1, 3, 10, 50};
   int total = 0;
   for(int r = 0; r < 4; r++)
     {
      for(int k = 0; k < reps[r]; k++)
        {
         CalcAll(rates_total - 1, rates_total, open, high, low, close);
         ATDC_DrawAhead(rates_total, open, high, low, close);
        }
      int bad = DevDiff(from, count, snap);
      FileWriteString(fh, StringFormat("forming_bar reps=%d mismatches=%d\n", reps[r], bad));
      total += bad;
     }
   for(int r = 0; r < 4; r++)
     {
      for(int k = 0; k < reps[r]; k++)
        {
         for(int i = from; i < rates_total; i++)
            CalcAll(i, rates_total, open, high, low, close);
         ATDC_DrawAhead(rates_total, open, high, low, close);
        }
      int bad = DevDiff(from, count, snap);
      FileWriteString(fh, StringFormat("stretch bars=%d reps=%d mismatches=%d\n", count, reps[r], bad));
      total += bad;
     }
   //--- new bars, as OnCalculate meets them: the last call saw m bars fewer - its last bar
   //--- forming, its projection drawn - then the slots the new bars bring filled with garbage
   //--- (the terminal does not initialise them), then the bars from that last one on again
   int adv[3] = {1, 2, 5};
   for(int r = 0; r < 3; r++)
     {
      int was = rates_total - adv[r];
      CalcAll(was - 1, was, open, high, low, close);
      ATDC_DrawAhead(was, open, high, low, close);
      for(int s = was; s < rates_total; s++)
        {
         P_SlowMid[s] = 12345.0;  P_CSlowMid[s] = 7;
         P_FastMid[s] = 12345.0;  P_CFastMid[s] = 7;
         P_Exit1[s]   = 12345.0;  P_CExit1[s]   = 7;
         P_Exit2[s]   = 12345.0;  P_CExit2[s]   = 7;
         P_Cross[s]   = 12345.0;  P_CCross[s]   = 7;
         C_Fast[s] = 12345.0;  C_Slow[s] = 12345.0;
         G_Up[s] = 12345.0;  G_CUp[s] = 7;  G_Dn[s] = 12345.0;  G_CDn[s] = 7;
         T_CExit1Long[s] = 7;  T_CExit1Short[s] = 7;
         EV_Long[s] = 12345.0;  EV_Short[s] = 12345.0;  EV_Exit[s] = 12345.0;
         K_UpO[s] = 12345.0;  K_UpH[s] = 12345.0;  K_UpL[s] = 12345.0;  K_UpC[s] = 12345.0;
         K_DnO[s] = 12345.0;  K_DnH[s] = 12345.0;  K_DnL[s] = 12345.0;  K_DnC[s] = 12345.0;
         K_DjO[s] = 12345.0;  K_DjH[s] = 12345.0;  K_DjL[s] = 12345.0;  K_DjC[s] = 12345.0;
         B_O[s] = 12345.0;  B_H[s] = 12345.0;  B_L[s] = 12345.0;  B_C[s] = 12345.0;  B_Col[s] = 7;
         L_Close[s] = 12345.0;
        }
      for(int i = was - 1; i < rates_total; i++)
         CalcAll(i, rates_total, open, high, low, close);
      ATDC_DrawAhead(rates_total, open, high, low, close);
      int bad = DevDiff(from, count, snap);
      FileWriteString(fh, StringFormat("advance bars=%d mismatches=%d\n", adv[r], bad));
      total += bad;
     }
   FileWriteString(fh, StringFormat("total mismatches=%d\nDONE\n", total));
   FileClose(fh);
  }

void DevDump(const int rates_total, const datetime &time[], const double &open[],
             const double &high[], const double &low[], const double &close[])
  {
   FolderCreate("ATDC");
   string name = "ATDC\\dump_" + _Symbol + "_" + DevTf() + InpDevTag + ".txt";
   int fh = FileOpen(name, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(fh == INVALID_HANDLE)
     {
      PrintFormat("Donchian Trend Engine DEV: cannot write %s, error %d", name, GetLastError());
      return;
     }
   int from = MathMax(0, rates_total - InpDevBars);
   FileWriteString(fh, StringFormat("# Donchian Trend Engine DEV %s symbol=%s tf=%s exit=%d fast=%d slow=%d mode=%d rates_total=%d from=%d digits=%d plots=%d build=%d",
                                    ATDC_VERSION, _Symbol, DevTf(), InpExitPeriod, InpFastPeriod, InpSlowPeriod,
                                    (int)InpFollow, rates_total, from, _Digits, g_plotsAvail,
                                    (int)TerminalInfoInteger(TERMINAL_BUILD)));
   FileWriteString(fh, StringFormat(" vol_unit=%d vol_zone=%.4f vol_at=%d stop_n=%.4f s1_filter=%d",
                                    (int)InpVolUnit, InpVolZone, (int)InpVolAt, InpStopN, InpS1Filter ? 1 : 0));
   FileWriteString(fh, StringFormat(" cloud_pct=%d show_ahead=%d chart_mode=%d view=%d glow=%d numfmt=17g\n",
                                    InpCloudPct, InpShowAhead ? 1 : 0, (int)g_mode, (int)InpView, InpGlow ? 1 : 0));
   string head = "time\topen\thigh\tlow\tclose";
   for(int k = 0; k < ATDC_BUFFERS; k++)
      head += "\t" + g_devNames[k];
   FileWriteString(fh, head + "\n");
   for(int i = from; i < rates_total; i++)
     {
      string s = IntegerToString((long)time[i]) + "\t" + DevNum(open[i]) + "\t" + DevNum(high[i]) + "\t" +
                 DevNum(low[i]) + "\t" + DevNum(close[i]);
      for(int k = 0; k < ATDC_BUFFERS; k++)
         s += "\t" + (DevIsPrice(k) ? DevNum(DevGet(k, i)) : DevInt(DevGet(k, i)));
      FileWriteString(fh, s + "\n");
     }
   FileWriteString(fh, "DONE\n");
   FileClose(fh);
   DevReading(rates_total, time);
   DevReplay(rates_total, open, high, low, close);
  }

//--- the reading layer's words for the last bar, as the panel and the tags say them - the glyphs
//--- as tokens, so the file stays ANSI; dc_port.reading must say the same from the dumped bars
string DevTok(const string s)
  {
   string r = s;
   StringReplace(r, g_up, "{UP}");
   StringReplace(r, g_dn, "{DN}");
   StringReplace(r, g_x, "{X}");
   StringReplace(r, g_dot, "{DOT}");
   return(r);
  }

void DevReading(const int rates_total, const datetime &time[])
  {
   string name = "ATDC\\reading_" + _Symbol + "_" + DevTf() + InpDevTag + ".txt";
   int fh = FileOpen(name, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(fh == INVALID_HANDLE)
     {
      PrintFormat("Donchian Trend Engine DEV: cannot write %s, error %d", name, GetLastError());
      return;
     }
   FileWriteString(fh, StringFormat("# Donchian Trend Engine DEV reading symbol=%s tf=%s t=%d view=%d follow=%d\n", _Symbol,
                                    DevTf(), (long)time[rates_total - 1], (int)InpView, (int)InpFollow));
   FileWriteString(fh, "head\t" + DevTok(g_head) + "\t" + g_headKey + "\n");
   for(int r = 0; r < g_nRows; r++)
      FileWriteString(fh, StringFormat("row\t%d\t%d\t%s\t%s\t%s\t%s\t%s\n", g_rows[r].swatch, g_rows[r].lit ? 1 : 0,
                                       g_rows[r].name, DevTok(g_rows[r].role), g_rows[r].roleKey,
                                       DevTok(g_rows[r].level), DevTok(g_rows[r].dist)));
   for(int k = 0; k < g_nTags; k++)
      FileWriteString(fh, StringFormat("tag\t%s\t%s\t%s\t%d\n", DevNum(g_tags[k].price), DevTok(g_tags[k].text),
                                       g_tags[k].key, g_tags[k].boxed ? 1 : 0));
   if(g_calText != "")
      FileWriteString(fh, StringFormat("cal\t%d\t%s\t%s\t%s\n", g_calK, DevNum(g_calPrice), g_calText, g_calKey));
   //--- the colours the reading layer mixes - toward the panel's plate and toward the chart - the
   //--- cloud's swatch fills, and the chart's background: the gate mixes them itself (MQLPASS 11.11)
   string keys[6] = {"slow", "slow-dim", "fast", "fast-dim", "exit", "exit-dim"};
   for(int k = 0; k < 6; k++)
      FileWriteString(fh, StringFormat("colour\t%s\t%d\t%d\n", keys[k], (int)ATDC_Colour(keys[k], true),
                                       (int)ATDC_Colour(keys[k], false)));
   FileWriteString(fh, StringFormat("fill\t%d\t%d\t%d\t%d\t%d\n", g_cloudNow, (int)ATDC_Mix(InpColUp, ATDC_PANEL_BG, 25),
                                    (int)ATDC_Mix(InpColUp, ATDC_PANEL_BG, 65), (int)ATDC_Mix(InpColDown, ATDC_PANEL_BG, 25),
                                    (int)ATDC_Mix(InpColDown, ATDC_PANEL_BG, 65)));
   FileWriteString(fh, StringFormat("bg\t%d\t%d\n", (int)g_bg, g_readingOn ? 1 : 0));
   FileWriteString(fh, "DONE\n");
   FileClose(fh);
  }
#endif
//+------------------------------------------------------------------+
