//+------------------------------------------------------------------+
//|                                                        TKpro.mq5 |
//|                                                       algoteknik |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#define EA_BUILD "1.1"

#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     EA_BUILD
#property description "ARC Tenkensen, Kijunsen and non-repainting Kijunsen Squeeze Channel (Keltner ATR, Bollinger StdDev, Fibonacci) built from Welles Wilder's ARC."
#property strict

#property indicator_chart_window
#property indicator_buffers 18
#property indicator_plots   10
#property indicator_type1   DRAW_LINE
#property indicator_type2   DRAW_LINE
#property indicator_type3   DRAW_LINE
#property indicator_type4   DRAW_LINE
#property indicator_type5   DRAW_LINE
#property indicator_type6   DRAW_LINE
#property indicator_type7   DRAW_LINE
#property indicator_type8   DRAW_LINE
#property indicator_type9   DRAW_LINE
#property indicator_type10  DRAW_LINE

//+------------------------------------------------------------------+
//| WHAT THIS DRAWS                                                   |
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
//| the Wilder RMA smoothing. That single difference is what          |
//| separates this from every Super Trend on the market.              |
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
//| MEASURING a reference indicator through iCustom and fitting the   |
//| rule to its printed buffers. Over 400 GOLD M15 bars the rule      |
//| reproduces the reference on 280 of 280 comparable bars, mean      |
//| absolute error 0.00000, and a factor sweep from 0.50 to 4.00 puts |
//| one sharp peak on 1.00. Do not simplify this back into a Super    |
//| Trend. The capture is kept beside the source as a permanent       |
//| fixture and the verification script scores the port against it on |
//| every run.                                                        |
//|                                                                   |
//| ⛔ EACH SIDE IS ITS OWN PLOT, never one two colour line. Colour   |
//| swapping inside a single buffer looks right until the trend       |
//| turns, and then the terminal joins the last support to the first  |
//| resistance and draws a near vertical segment two band widths      |
//| long. Measured on XAUUSD M15 over 2000 bars: 235 such joins on    |
//| the fast line, 59 on the slow one. Those are not levels. With one |
//| plot per side the idle one holds EMPTY_VALUE, the line BREAKS at  |
//| the handover, and the count is zero.                              |
//+------------------------------------------------------------------+

#define TKP_PREFIX     "TKP_"
#define TKP_MAX_LABELS 12
#define TKP_LABEL_PAD  6

//--- plot indices, fixed. See ApplyPlotStyles for why the draw type is never
//--- bound to an input.
#define P_TEN_UP    0
#define P_TEN_DN    1
#define P_KIJ_UP    2
#define P_KIJ_DN    3
#define P_CH_UP1    4
#define P_CH_DN1    5
#define P_CH_UP2    6
#define P_CH_DN2    7
#define P_CH_UP3    8
#define P_CH_DN3    9

//--- fixed label slot indices for in-memory caching (no chart readbacks)
#define LB_SLOT_TEN     0
#define LB_SLOT_KIJ     1
#define LB_SLOT_CH_U1   2
#define LB_SLOT_CH_D1   3
#define LB_SLOT_CH_U2   4
#define LB_SLOT_CH_D2   5
#define LB_SLOT_CH_U3   6
#define LB_SLOT_CH_D3   7

//--- Kijunsen channel architecture, calculation method and structure:
enum ENUM_TKP_CH_SYSTEM
  {
   TKP_CH_SYS_SYMMETRIC = 0, // System 1: Symmetric Envelope (Dual-Sided Keltner / Bollinger - Default)
   TKP_CH_SYS_CORRIDOR  = 1  // System 2: Dynamic ARC Corridor (Trend-Aligned Asymmetric)
  };

enum ENUM_TKP_CH_CALC
  {
   TKP_CH_CALC_KIJUN   = 0,  // TKpro Kijunsen Spine (Live ATR / StdDev Squeeze - Default)
   TKP_CH_CALC_STEPPED = 1   // Stepped Shelf Envelope (Expansion-Synced ARC Shelves)
  };

enum ENUM_TKP_CH_MODE
  {
   TKP_CH_ATR    = 0,  // Keltner Channel (ATR - Default)
   TKP_CH_STDDEV = 1,  // Bollinger Bands (StdDev)
   TKP_CH_FIB    = 2   // Fibonacci Bands (1.618 / 2.618 / 4.236)
  };

input group "=== GENERAL ==="
input bool   InpShowLabels      = true;             // Right edge label on every line (ON)
input int    InpLabelFontSize   = 8;                // Label font size
input int    InpRightPadBars    = 6;                // Label distance from the last bar, in bars
input bool   InpLabelSideBySide = true;             // Labels landing on one row: side by side, 25% smaller

input group "=== TENKENSEN - the fast ARC line ==="
input bool   InpArcTen          = true;             // Tenkensen (ON)
input int    InpArcTenPeriod    = 9;                // Tenkensen ATR period
input double InpArcTenFactor    = 1.0;              // Tenkensen ATR factor
input color  InpColArcTenUp     = clrWhite;         // Tenkensen while support is below price
input color  InpColArcTenDn     = clrWhite;         // Tenkensen while resistance is above price
input int    InpArcTenWidth     = 1;                // Tenkensen line width

input group "=== KIJUNSEN - the slow ARC line ==="
input bool   InpArcKij          = true;             // Kijunsen (ON)
input int    InpArcKijPeriod    = 26;               // Kijunsen ATR period
input double InpArcKijFactor    = 2.9;              // Kijunsen ATR factor
input color  InpColArcKijUp     = clrAqua;          // Kijunsen while support is below price
input color  InpColArcKijDn     = clrAqua;          // Kijunsen while resistance is above price
input int    InpArcKijWidth     = 2;                // Kijunsen line width

input group "=== KIJUNSEN CHANNEL - Keltner / Bollinger Squeeze Engine ==="
input bool               InpKijCh       = true;                  // Kijunsen channel (ON)
input ENUM_TKP_CH_SYSTEM InpKijChSystem = TKP_CH_SYS_SYMMETRIC;  // Channel system architecture (System 1: Symmetric Envelope)
input ENUM_TKP_CH_CALC   InpKijChCalc   = TKP_CH_CALC_KIJUN;     // Channel calculation logic (default: TKpro Kijunsen)
input ENUM_TKP_CH_MODE   InpKijChMode   = TKP_CH_ATR;            // Channel structure: Keltner (ATR) / Bollinger (StdDev) / Fib
input int              InpKijChPeriod = 26;                 // Channel ATR / StdDev period
input double           InpKijChFactor = 2.0;                // Channel factor (for ATR and StdDev modes)
input double           InpKijChFib1   = 1.618;              // Fibonacci level 1 ratio (Golden Ratio)
input double           InpKijChFib2   = 2.618;              // Fibonacci level 2 ratio (0 = off)
input double           InpKijChFib3   = 4.236;              // Fibonacci level 3 ratio (0 = off)
input color            InpColKijChUp  = clrDodgerBlue;      // Upper channel colour
input color            InpColKijChDn  = clrDodgerBlue;      // Lower channel colour
input int              InpKijChWidth  = 1;                  // Main channel line width
input ENUM_LINE_STYLE  InpKijChStyle  = STYLE_DOT;          // Main channel line style

input group "=== ALERTS (every alert OFF by default) ==="
input bool   InpAlertTenFlip    = false;            // Alert when Tenkensen changes side (OFF)
input bool   InpAlertKijFlip    = false;            // Alert when Kijunsen changes side (OFF)
input bool   InpAlertCross      = false;            // Alert when Tenkensen crosses Kijunsen (OFF)
input bool   InpAlertPopup      = true;             // Deliver alerts as a terminal popup (ON)
input bool   InpAlertPush       = false;            // Deliver alerts as a push notification (OFF)

//--- DATA buffers first, CALCULATION buffers last. MQL5 hands buffers to plots
//--- in order, so one calculation buffer in the middle slides every plot after
//--- it: the lines then draw the wrong data, or nothing at all.
double B_TEN_UP[], B_TEN_DN[];
double B_KIJ_UP[], B_KIJ_DN[];
double B_CH_UP1[], B_CH_DN1[];
double B_CH_UP2[], B_CH_DN2[];
double B_CH_UP3[], B_CH_DN3[];
double A_TEN_ATR[], A_TEN_LVL[], A_TEN_DIR[];
double A_KIJ_ATR[], A_KIJ_LVL[], A_KIJ_DIR[];
double A_CH_UNIT[], A_CH_ARC[];

string   g_inst_prefix = "";
int      g_win_start = 0;
int      g_ten_cleared = -1, g_kij_cleared = -1, g_ch_cleared = -1;
bool     g_ten_ok = false,   g_kij_ok = false,   g_ch_ok = false;
double   g_ten_val = 0.0,    g_kij_val = 0.0;
double   g_ch_u1 = EMPTY_VALUE, g_ch_d1 = EMPTY_VALUE;
double   g_ch_u2 = EMPTY_VALUE, g_ch_d2 = EMPTY_VALUE;
double   g_ch_u3 = EMPTY_VALUE, g_ch_d3 = EMPTY_VALUE;
int      g_ten_dir = 0,      g_kij_dir = 0;
bool     g_plots_applied = false;
int      g_last_db_ten = -1, g_last_db_kij = -1, g_last_db_ch = -1;
datetime g_last_bar = 0, g_prev_bar = 0;
bool     g_labels_dirty = false;
int      g_labels_retry = 0;
uint     g_last_sib_hash = 0;
bool     g_has_sib_hash = false;
int      g_timer_ticks = 0;
int      g_post_bar_ticks = 0;

//--- chart geometry state for OnChartEvent (reset on every OnInit)
int      g_ev_w = 0, g_ev_h = 0, g_ev_scale = -1, g_ev_first_bar = -1;
double   g_ev_pmin = 0.0, g_ev_pmax = 0.0;
bool     g_ev_shift = false;
double   g_ev_shift_sz = -1.0;
int      g_ev_vis_bars = -1;
ulong    g_ev_last_ms = 0;

//--- alert latches: one shot per closed bar, never for history
datetime g_alert_from = 0, g_alert_bar = 0;
int      g_prev_ten_dir = 0, g_prev_kij_dir = 0, g_prev_cross = 0;

//--- label queue & in-memory cache per slot
int      g_lb_slot[TKP_MAX_LABELS];
string   g_lb_name[TKP_MAX_LABELS];
double   g_lb_price[TKP_MAX_LABELS];
string   g_lb_tag[TKP_MAX_LABELS];
color    g_lb_col[TKP_MAX_LABELS];
string   g_lb_tip[TKP_MAX_LABELS];
int      g_lb_n = 0;

bool     g_cache_created[TKP_MAX_LABELS];
bool     g_cache_vis[TKP_MAX_LABELS];
datetime g_cache_t[TKP_MAX_LABELS];
double   g_cache_p[TKP_MAX_LABELS];
string   g_cache_txt[TKP_MAX_LABELS];
color    g_cache_col[TKP_MAX_LABELS];
string   g_cache_tip[TKP_MAX_LABELS];
int      g_cache_fs[TKP_MAX_LABELS];

//+------------------------------------------------------------------+
//| Degenerate volatility threshold scaled to price & point precision|
//+------------------------------------------------------------------+
double VolEps(const double refPrice)
  {
   return(MathMax(_Point * 1e-4, 1e-9 * MathMax(1.0, MathAbs(refPrice))));
  }

//+------------------------------------------------------------------+
//| Objects & In-Memory Cache                                        |
//+------------------------------------------------------------------+
void ResetObjectCaches()
  {
   for(int i=0;i<TKP_MAX_LABELS;i++)
     {
      g_cache_created[i] = false;
      g_cache_vis[i]     = false;
      g_cache_t[i]       = 0;
      g_cache_p[i]       = 0.0;
      g_cache_txt[i]     = "";
      g_cache_col[i]     = clrNONE;
      g_cache_tip[i]     = "";
      g_cache_fs[i]      = 0;
     }
  }

datetime RightEdge()
  {
   datetime t0 = (g_last_bar>0) ? g_last_bar : TimeCurrent();
   if(_Period==PERIOD_MN1)
     {
      MqlDateTime dt;
      TimeToStruct(t0,dt);
      dt.year += (dt.mon - 1 + InpRightPadBars) / 12;
      dt.mon   = ((dt.mon - 1 + InpRightPadBars) % 12) + 1;
      dt.day   = 1;
      dt.hour  = 0;
      dt.min   = 0;
      dt.sec   = 0;
      return(StructToTime(dt));
     }
   return((datetime)(((long)t0) + (long)InpRightPadBars*PeriodSeconds(_Period)));
  }

void HideLabelSlot(const int slot,const string name)
  {
   if(slot<0 || slot>=TKP_MAX_LABELS)
      return;
   if(g_cache_created[slot] && g_cache_vis[slot])
     {
      ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,OBJ_NO_PERIODS);
      g_cache_vis[slot] = false;
     }
  }

void ObjTextCached(const int slot,const string name,const datetime t,const double p,
                   const string txt,const color c,const string tip,const int fontSize)
  {
   if(slot<0 || slot>=TKP_MAX_LABELS)
      return;

   if(!g_cache_created[slot] || (!g_cache_vis[slot] && ObjectFind(0,name)<0))
     {
      g_cache_created[slot] = false;
      if(!ObjectCreate(0,name,OBJ_TEXT,0,t,p))
        {
         if(ObjectFind(0,name)>=0)
            ObjectMove(0,name,0,t,p);
         else
            return;
        }
      ObjectSetString (0,name,OBJPROP_FONT,"Consolas");
      ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
      ObjectSetString (0,name,OBJPROP_TEXT,txt);
      ObjectSetString (0,name,OBJPROP_TOOLTIP,tip);
      ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
      ObjectSetInteger(0,name,OBJPROP_COLOR,c);

      g_cache_created[slot] = true;
      g_cache_vis[slot]     = true;
      g_cache_t[slot]       = t;
      g_cache_p[slot]       = p;
      g_cache_txt[slot]     = txt;
      g_cache_col[slot]     = c;
      g_cache_tip[slot]     = tip;
      g_cache_fs[slot]      = fontSize;
      return;
     }

   if(!g_cache_vis[slot])
     {
      ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
      g_cache_vis[slot] = true;
     }
   if(g_cache_t[slot]!=t || g_cache_p[slot]!=p)
     {
      ObjectMove(0,name,0,t,p);
      g_cache_t[slot] = t;
      g_cache_p[slot] = p;
     }
   if(g_cache_txt[slot]!=txt)
     {
      ObjectSetString(0,name,OBJPROP_TEXT,txt);
      g_cache_txt[slot] = txt;
     }
   if(g_cache_tip[slot]!=tip)
     {
      ObjectSetString(0,name,OBJPROP_TOOLTIP,tip);
      g_cache_tip[slot] = tip;
     }
   if(g_cache_fs[slot]!=fontSize)
     {
      ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
      g_cache_fs[slot] = fontSize;
     }
   if(g_cache_col[slot]!=c)
     {
      ObjectSetInteger(0,name,OBJPROP_COLOR,c);
      g_cache_col[slot] = c;
     }
  }

//+------------------------------------------------------------------+
//| RIGHT EDGE LABELS                                                 |
//|                                                                   |
//| Every line carries a label at its right end, in THAT LINE'S OWN   |
//| COLOUR: if you can see a line you can read what it is, and the    |
//| colour tells you which line without tracing it back.              |
//|                                                                   |
//| When both lines land on the same row the labels are written SIDE  |
//| BY SIDE rather than on top of each other, 25 percent smaller,     |
//| each keeping its own text and its own colour. Nothing is merged   |
//| and nothing is dropped.                                           |
//|                                                                   |
//| Crowding is a PIXEL problem, not a price one: two levels two      |
//| points apart collide zoomed out and do not zoomed in. The layout  |
//| is therefore recomputed on every chart change, and the widths are |
//| measured with the real font metrics rather than guessed from a    |
//| character count.                                                  |
//+------------------------------------------------------------------+
int LabelWidthPx(const string txt,const int fontSize)
  {
   TextSetFont("Consolas",-fontSize*10,0,0);
   uint w=0,h=0;
   if(TextGetSize(txt,w,h) && w>0)
      return((int)w);
   return((int)(StringLen(txt)*fontSize*0.62)+4);
  }

void ResetLabels() { g_lb_n = 0; }

void QueueLabel(const int slot,const string nm,const double price,const string tag,
                const color c,const string tip)
  {
   if(!InpShowLabels || g_lb_n>=TKP_MAX_LABELS)
     {
      HideLabelSlot(slot,nm);
      return;
     }
   g_lb_slot [g_lb_n] = slot;
   g_lb_name [g_lb_n] = nm;
   g_lb_price[g_lb_n] = price;
   g_lb_tag  [g_lb_n] = tag;
   g_lb_col  [g_lb_n] = c;
   g_lb_tip  [g_lb_n] = tip;
   g_lb_n++;
  }

uint HashForeignLabels()
  {
   uint h = 2166136261u;
   int totalTxt = ObjectsTotal(0,0,OBJ_TEXT);
   for(int k=0;k<totalTxt;k++)
     {
      string onm = ObjectName(0,k,0,OBJ_TEXT);
      if(StringFind(onm,TKP_PREFIX)!=0 || StringFind(onm,g_inst_prefix)==0)
         continue;
      if(ObjectGetInteger(0,onm,OBJPROP_TIMEFRAMES)==OBJ_NO_PERIODS)
         continue;

      //--- mix name
      int nlen = StringLen(onm);
      for(int c=0;c<nlen;c++)
         h = HashMixUInt(h,(uint)StringGetCharacter(onm,c));

      //--- mix time
      datetime ot = (datetime)ObjectGetInteger(0,onm,OBJPROP_TIME,0);
      h = HashMixUInt(h,(uint)ot);
      h = HashMixUInt(h,(uint)((ulong)ot >> 32));

      //--- mix normalized price units
      double op = ObjectGetDouble(0,onm,OBJPROP_PRICE,0);
      long pNorm = (long)MathRound(op / MathMax(_Point, 1e-9));
      h = HashMixUInt(h,(uint)pNorm);
      h = HashMixUInt(h,(uint)((ulong)pNorm >> 32));

      //--- mix text content
      string otxt = ObjectGetString(0,onm,OBJPROP_TEXT);
      int tlen = StringLen(otxt);
      for(int c=0;c<tlen;c++)
         h = HashMixUInt(h,(uint)StringGetCharacter(otxt,c));
     }
   return(h);
  }

void FlushLabels()
  {
   if(g_lb_n<=0)
      return;

   datetime t     = RightEdge();
   int      big   = InpLabelFontSize;
   int      small = (int)MathRound(InpLabelFontSize*0.75);
   if(small<6)
      small = 6;

   //--- row height in pixels, from the real font metrics
   int rowPx = LabelWidthPx("0",big);
   TextSetFont("Consolas",-big*10,0,0);
   uint tw=0,th=0;
   if(TextGetSize("0",tw,th) && th>0)
      rowPx = (int)th;
   if(rowPx<6)
      rowPx = 10;

   int  sub = 0, y[TKP_MAX_LABELS];
   int  base_xx = 0;
   bool haveY = true;
   for(int i=0;i<g_lb_n;i++)
     {
      int xx=0, yy=0;
      if(!ChartTimePriceToXY(0,0,t,g_lb_price[i],xx,yy))
        { haveY = false; break; }
      if(i==0) base_xx = xx;
      y[i] = yy;
     }

   if(!haveY && g_labels_retry<8)
     {
      g_labels_retry++;
      g_labels_dirty = true;
     }
   else if(haveY)
      g_labels_retry = 0;

   //--- measure pixels-per-bar & chart dimensions for right-edge viewport clamping
   int  chartW   = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   int  chartH   = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   long barSec   = (long)PeriodSeconds(_Period);
   if(barSec<=0) barSec = 60;
   int  scale    = (int)ChartGetInteger(0,CHART_SCALE);
   int  pxPerBar = (scale>=0 && scale<=5) ? (1<<scale) : 8;

   if(haveY && g_last_bar>0 && g_prev_bar>0)
     {
      int bx1=0,by1=0,bx2=0,by2=0;
      if(ChartTimePriceToXY(0,0,g_last_bar,g_lb_price[0],bx2,by2) &&
         ChartTimePriceToXY(0,0,g_prev_bar,g_lb_price[0],bx1,by1) &&
         bx2>bx1)
         pxPerBar = bx2 - bx1;
     }

   //--- scan visible sibling TKpro instance labels so dual-instance charts (TKpro.tpl)
   //--- lay out deterministically side-by-side instead of colliding or clipping off-screen
   int    sib_y[32];
   int    sib_w_small[32];
   bool   sib_before[32];
   int    sib_n = 0;
   if(haveY && InpLabelSideBySide)
     {
      int totalTxt = ObjectsTotal(0,0,OBJ_TEXT);
      for(int k=0;k<totalTxt && sib_n<32;k++)
        {
         string onm = ObjectName(0,k,0,OBJ_TEXT);
         if(StringFind(onm,TKP_PREFIX)!=0 || StringFind(onm,g_inst_prefix)==0)
            continue;
         if(ObjectGetInteger(0,onm,OBJPROP_TIMEFRAMES)==OBJ_NO_PERIODS)
            continue;
         double   sp  = ObjectGetDouble(0,onm,OBJPROP_PRICE,0);
         datetime st  = (datetime)ObjectGetInteger(0,onm,OBJPROP_TIME,0);
         string   stx = ObjectGetString(0,onm,OBJPROP_TEXT);
         int sx=0, sy=0;
         if(!ChartTimePriceToXY(0,0,st,sp,sx,sy))
            continue;
         sib_y[sib_n]       = sy;
         sib_w_small[sib_n] = LabelWidthPx(stx,small) + TKP_LABEL_PAD;
         sib_before[sib_n]  = (StringCompare(g_inst_prefix,onm)>0);
         sib_n++;
        }
      g_last_sib_hash = HashForeignLabels();
      g_has_sib_hash  = true;
     }

   int row[TKP_MAX_LABELS];
   for(int i=0;i<g_lb_n;i++)
      row[i] = i;

   if(haveY && InpLabelSideBySide)
     {
      //--- a label joins an earlier row when it is within one text height of it
      for(int i=0;i<g_lb_n;i++)
        {
         row[i] = i;
         for(int j=0;j<i;j++)
            if(row[j]==j && MathAbs(y[i]-y[j])<=rowPx)
              { row[i] = j; break; }
        }
     }

   for(int i=0;i<g_lb_n;i++)
     {
      int members   = 0;
      int sibShift  = 0;
      int sibTotalW = 0;
      int anchorY   = haveY ? y[row[i]] : 0;

      for(int j=0;j<g_lb_n;j++)
        {
         if(row[j]==row[i])
            members++;
        }

      if(haveY && InpLabelSideBySide)
        {
         for(int s=0;s<sib_n;s++)
           {
            if(MathAbs(anchorY-sib_y[s])<=rowPx)
              {
               members++;
               sibTotalW += sib_w_small[s];
               if(sib_before[s])
                  sibShift += sib_w_small[s];
              }
           }
        }

      int    fs  = (members>1) ? small : big;
      string txt = " " + g_lb_tag[i] + " " + DoubleToString(g_lb_price[i],_Digits);

      if(!haveY)
        {
         ObjTextCached(g_lb_slot[i],g_lb_name[i],t,g_lb_price[i],txt,g_lb_col[i],g_lb_tip[i],fs);
         continue;
        }

      int ownRowW = 0;
      int ownSeen = 0;
      int cum     = sibShift;
      for(int j=0;j<g_lb_n;j++)
        {
         if(row[j]!=row[i])
            continue;
         string jTxt = " " + g_lb_tag[j] + " " + DoubleToString(g_lb_price[j],_Digits);
         int    jw   = LabelWidthPx(jTxt,fs);
         ownRowW += jw + ((ownSeen>0) ? TKP_LABEL_PAD : 0);
         ownSeen++;
         if(InpLabelSideBySide && j<i)
            cum += jw + TKP_LABEL_PAD;
        }

      int    totalRowW = ownRowW + sibTotalW;
      double pp        = (members>1) ? g_lb_price[row[i]] : g_lb_price[i];
      int    rawRowX   = base_xx;
      int    dummyY    = anchorY;
      ChartTimePriceToXY(0,0,t,pp,rawRowX,dummyY);

      int rowStartX = rawRowX;
      if(chartW>24)
        {
         int maxRowX = MathMax(4,chartW - 4 - totalRowW);
         if(rowStartX>maxRowX)
            rowStartX = maxRowX;
        }
      int targetX = rowStartX + cum;

      if(targetX==rawRowX)
        {
         ObjTextCached(g_lb_slot[i],g_lb_name[i],t,pp,txt,g_lb_col[i],g_lb_tip[i],fs);
         continue;
        }

      if(chartW>24 && chartH>10 && targetX>0 && targetX<(chartW-1))
        {
         int      safeY  = MathMax(2,MathMin(chartH-2,dummyY));
         datetime t2     = 0;
         double   dummyP = 0.0;
         if(ChartXYToTimePrice(0,targetX,safeY,sub,t2,dummyP) && t2>0)
           {
            ObjTextCached(g_lb_slot[i],g_lb_name[i],t2,pp,txt,g_lb_col[i],g_lb_tip[i],fs);
            continue;
           }
        }

      //--- Signed bar-shift fallback when ChartXYToTimePrice is unavailable
      int      deltaPx   = targetX - rawRowX;
      long     shiftBars = (deltaPx>=0)
                           ?  (long)MathCeil((double)deltaPx/(double)MathMax(1,pxPerBar))
                           : -(long)MathCeil((double)(-deltaPx)/(double)MathMax(1,pxPerBar));
      datetime tFallback = (datetime)((long)t + shiftBars*barSec);
      ObjTextCached(g_lb_slot[i],g_lb_name[i],tFallback,pp,txt,g_lb_col[i],g_lb_tip[i],fs);
     }
  }

//+------------------------------------------------------------------+
//| ARC ENGINE                                                        |
//+------------------------------------------------------------------+
#define TKP_MAX_CALC_BARS 50000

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
   atr[i]=0.0; lvl[i]=EMPTY_VALUE; dir[i]=0.0;
  }

void CalcArcOne(double &up[],double &dn[],double &atr[],double &lvl[],double &dir[],
                int &clearedFlag,bool &lastOk,double &lastVal,int &lastDir,
                const int period,const double factor,const bool on,const bool show,
                const int win_start,const int rates_total,const int prev_calculated,
                const double &high[],const double &low[],const double &close[])
  {
   if(!on || rates_total<period+3)
     {
      if(clearedFlag!=rates_total)
        {
         for(int i=win_start;i<rates_total;i++)
            ArcClearOne(up,dn,atr,lvl,dir,i);
         clearedFlag = rates_total;
         lastOk      = false;
        }
      return;
     }
   clearedFlag = -1;

   //--- ATR exists from bar `begin`, so does the level; the DRAWN value only
   //--- from `begin+1`, because it always comes from the bar before.
   //--- Capping cold-start history to TKP_MAX_CALC_BARS (50,000 bars = 35 days M1,
   //--- where ARC converges identically inside 300 bars) prevents multi-second
   //--- CS_Symbol freezes when terminal MaxBars is set to Unlimited (10,000,000+).
   int begin = win_start + period;
   int start;
   if(prev_calculated<=0 || prev_calculated-1<=begin+1)
      start = win_start;
   else
      start = prev_calculated-1;

   for(int i=start;i<rates_total;i++)
     {
      if(i<begin)
        {
         ArcClearOne(up,dn,atr,lvl,dir,i);
         continue;
        }

      //--- plain average of true range, seeded once then rolled (re-anchored
      //--- every 4096 bars on cold runs so float drift is strictly zero)
      if(i==begin || ((i-begin)&4095)==0)
        {
         double sum=0.0;
         for(int k=i-period+1;k<=i;k++)
            sum += ArcTR(k,high,low,close);
         atr[i] = sum/(double)period;
        }
      else
         atr[i] = atr[i-1] +
                  (ArcTR(i,high,low,close)-ArcTR(i-period,high,low,close))/(double)period;

      if(atr[i]<0.0)
         atr[i] = 0.0;

      //--- Stage A: State update (lvl[i])
      double eps = VolEps(close[i]);
      if(atr[i]<=eps)
        {
         if(i>begin && lvl[i-1]!=EMPTY_VALUE)
            lvl[i] = lvl[i-1];
         else
            lvl[i] = EMPTY_VALUE;
        }
      else
        {
         double sup = close[i] - factor*atr[i];
         double res = close[i] + factor*atr[i];

         if(i==begin || lvl[i-1]==EMPTY_VALUE)
            lvl[i] = sup; // seed
         else
           {
            double prev = lvl[i-1];
            if(sup>prev)
               lvl[i] = sup; // price pulled it up
            else if(res<prev)
               lvl[i] = res; // price pulled it down
            else
               lvl[i] = prev; // inside the band, nothing moves
           }
        }

      //--- Stage B: Drawing of bar i (strictly bar-open locked from i-1)
      if(i>begin && lvl[i-1]!=EMPTY_VALUE)
        {
         double shown = lvl[i-1];
         int    side  = (shown<=close[i-1]) ? 1 : -1;
         dir[i] = (double)side;
         if(show)
           {
            up[i] = (side>0) ? shown : EMPTY_VALUE;
            dn[i] = (side<0) ? shown : EMPTY_VALUE;
           }
         else
           {
            up[i] = EMPTY_VALUE;
            dn[i] = EMPTY_VALUE;
           }
        }
      else
        {
         up[i] = EMPTY_VALUE;
         dn[i] = EMPTY_VALUE;
         dir[i] = 0.0;
        }
     }

   //--- Split pass. Runs one bar early so a handover written on an earlier
   //--- pass is always rebuilt rather than left behind. Skipped when `show` is
   //--- false (e.g. dual-instance Bollinger overlay with Kijunsen hidden) so
   //--- B_KIJ_UP / B_KIJ_DN stay 100% EMPTY_VALUE at every bar index.
   if(show)
     {
      int dstart = (start>begin+1) ? start-1 : begin+1;
      for(int i=dstart;i<rates_total;i++)
        {
         if(dir[i]==0.0)
            continue;
         double shown = lvl[i-1];
         up[i] = (dir[i]>0.0) ? shown : EMPTY_VALUE;
         dn[i] = (dir[i]<0.0) ? shown : EMPTY_VALUE;
         //--- HANDOVER STUB (MQLPASS §3.10):
         //--- Write the flat handover stub onto `i-1` ONLY when (1) the level
         //--- did not move (`lvl[i-1]==lvl[i-2]`) AND (2) bar `i-2` left that
         //--- target side empty (`EMPTY_VALUE`), preventing 1-bar flip-and-return
         //--- bounces after an earlier ratchet from bridging to `i-2`.
         if(i>begin+1 && dir[i-1]!=0.0 && dir[i]!=dir[i-1] && lvl[i-1]==lvl[i-2])
           {
            if(dir[i]>0.0 && up[i-2]==EMPTY_VALUE)
               up[i-1] = lvl[i-2];
            else if(dir[i]<0.0 && dn[i-2]==EMPTY_VALUE)
               dn[i-1] = lvl[i-2];
           }
        }
     }

   int lastIdx = rates_total-1;
   lastOk  = (dir[lastIdx]!=0.0);
   lastDir = (int)dir[lastIdx];
   lastVal = (lastIdx>begin && lvl[lastIdx-1]!=EMPTY_VALUE) ? lvl[lastIdx-1] : 0.0;
  }

bool IsChCorridor()
  {
   return(InpKijChSystem==TKP_CH_SYS_CORRIDOR);
  }

bool IsChStepped()
  {
   return(InpKijChCalc==TKP_CH_CALC_STEPPED);
  }

bool IsChStdDev()
  {
   return(InpKijChMode==TKP_CH_STDDEV);
  }

bool IsChFib()
  {
   return(InpKijChMode==TKP_CH_FIB);
  }

void ChClearOne(const int i)
  {
   B_CH_UP1[i]=EMPTY_VALUE; B_CH_DN1[i]=EMPTY_VALUE;
   B_CH_UP2[i]=EMPTY_VALUE; B_CH_DN2[i]=EMPTY_VALUE;
   B_CH_UP3[i]=EMPTY_VALUE; B_CH_DN3[i]=EMPTY_VALUE;
   A_CH_UNIT[i]=0.0;        A_CH_ARC[i]=EMPTY_VALUE;
  }

void StepArcUnit(const int i,const int ch_begin,const double close_i,const double raw_u,
                 const double mult,const bool kij_stepped,const bool is_stepped,
                 double &arc_buf[],double &unit_buf[])
  {
   //--- Default mode (TKP_CH_CALC_KIJUN): ARC Kijunsen spine replaces 20 EMA / 20 SMA
   //--- while ATR and StdDev breathe live on every closed bar, giving authentic Squeeze
   //--- contraction and opposite-direction jaw expansion before Kijunsen steps into trend.
   if(!is_stepped)
     {
      arc_buf[i]  = close_i;
      unit_buf[i] = raw_u;
      return;
     }
   double eps = VolEps(close_i);
   if(raw_u<=eps)
     {
      arc_buf[i]  = (i>ch_begin && arc_buf[i-1]!=EMPTY_VALUE) ? arc_buf[i-1] : close_i;
      unit_buf[i] = (i>ch_begin) ? unit_buf[i-1] : 0.0;
      return;
     }
   double sup_ch = close_i - mult*raw_u;
   double res_ch = close_i + mult*raw_u;
   bool   ch_stepped = false;
   if(i==ch_begin || arc_buf[i-1]==EMPTY_VALUE)
     {
      arc_buf[i] = sup_ch;
      ch_stepped = true;
     }
   else
     {
      double prev_arc = arc_buf[i-1];
      if(sup_ch>prev_arc)
        {
         arc_buf[i] = sup_ch;
         ch_stepped = true;
        }
      else if(res_ch<prev_arc)
        {
         arc_buf[i] = res_ch;
         ch_stepped = true;
        }
      else
         arc_buf[i] = prev_arc;
     }

   //--- Expansion-synced shelves: update immediately on volatility expansion
   //--- (`raw_u > unit_buf[i-1]`), ARC step, or Kijunsen step; hold flat on quiet contraction.
   if(ch_stepped || kij_stepped || raw_u>unit_buf[i-1] || unit_buf[i-1]<=eps)
      unit_buf[i] = raw_u;
   else
      unit_buf[i] = unit_buf[i-1];
  }

void CalcKijChannel(const int win_start,const int rates_total,const int prev_calculated,
                    const double &high[],const double &low[],const double &close[])
  {
   int max_p        = MathMax(InpArcKijPeriod,InpKijChPeriod);
   int active_begin = win_start + max_p + 1;
   if(!InpKijCh || rates_total<max_p+3)
     {
      if(g_ch_cleared!=rates_total)
        {
         for(int i=win_start;i<rates_total;i++)
            ChClearOne(i);
         g_ch_cleared = rates_total;
         g_ch_ok      = false;
        }
      return;
     }
   g_ch_cleared = -1;

   bool is_corridor = IsChCorridor();
   bool is_stepped  = IsChStepped();
   bool is_stddev   = IsChStdDev();
   bool is_fib      = IsChFib();

   int ch_begin  = win_start + InpKijChPeriod;
   int kij_begin = win_start + InpArcKijPeriod;
   int start;
   if(prev_calculated<=0 || prev_calculated-1<=active_begin)
      start = win_start;
   else
      start = prev_calculated-1;

   double run_tr = 0.0;
   bool   have_run_tr = false;

   for(int i=start;i<rates_total;i++)
     {
      if(i<ch_begin)
        {
         ChClearOne(i);
         continue;
        }

      double raw_u = 0.0;
      if(is_stddev)
        {
         double sum_c = 0.0;
         for(int k=i-InpKijChPeriod+1;k<=i;k++)
            sum_c += close[k];
         double mean_c = sum_c/(double)InpKijChPeriod;
         double sq_c = 0.0;
         for(int k=i-InpKijChPeriod+1;k<=i;k++)
           {
            double d = close[k]-mean_c;
            sq_c += d*d;
           }
         raw_u = MathSqrt(sq_c/(double)InpKijChPeriod);
        }
      else
        {
         if(!have_run_tr || ((i-ch_begin)&2047)==0)
           {
            run_tr = 0.0;
            for(int k=i-InpKijChPeriod+1;k<=i;k++)
               run_tr += ArcTR(k,high,low,close);
            have_run_tr = true;
           }
         else
            run_tr += ArcTR(i,high,low,close) - ArcTR(i-InpKijChPeriod,high,low,close);
         if(run_tr < 0.0) run_tr = 0.0;
         raw_u = run_tr/(double)InpKijChPeriod;
        }

      bool   kij_stepped = (i<=kij_begin) || (A_KIJ_LVL[i]!=A_KIJ_LVL[i-1]);
      double mult        = is_fib ? InpKijChFib1 : InpKijChFactor;
      StepArcUnit(i,ch_begin,close[i],raw_u,mult,kij_stepped,is_stepped,A_CH_ARC,A_CH_UNIT);

      B_CH_UP1[i]=EMPTY_VALUE; B_CH_DN1[i]=EMPTY_VALUE;
      B_CH_UP2[i]=EMPTY_VALUE; B_CH_DN2[i]=EMPTY_VALUE;
      B_CH_UP3[i]=EMPTY_VALUE; B_CH_DN3[i]=EMPTY_VALUE;

      if(i<active_begin || A_KIJ_DIR[i]==0.0 || A_CH_UNIT[i-1]<=VolEps(close[i]))
         continue;

      double base = A_KIJ_LVL[i-1];
      double unit = A_CH_UNIT[i-1];
      int    kdir = (int)A_KIJ_DIR[i];

      if(InpKijCh)
        {
         if(!is_corridor)
           {
            //--- System 1: Symmetric Dual-Sided Envelope
            if(is_fib)
              {
               double d1 = InpKijChFib1*unit;
               B_CH_UP1[i] = base + d1;
               B_CH_DN1[i] = base - d1;

               if(InpKijChFib2>0.0)
                 {
                  double d2 = InpKijChFib2*unit;
                  B_CH_UP2[i] = base + d2;
                  B_CH_DN2[i] = base - d2;
                 }
               if(InpKijChFib3>0.0)
                 {
                  double d3 = InpKijChFib3*unit;
                  B_CH_UP3[i] = base + d3;
                  B_CH_DN3[i] = base - d3;
                 }
              }
            else
              {
               double d1 = InpKijChFactor*unit;
               B_CH_UP1[i] = base + d1;
               B_CH_DN1[i] = base - d1;
              }
           }
         else
           {
            //--- System 2: Dynamic ARC Corridor (Trend-Aligned Asymmetric)
            if(kdir>0)
              {
               //--- Bullish trend: Kijunsen is support below price; project corridor ABOVE price
               if(is_fib)
                 {
                  B_CH_UP1[i] = base + InpKijChFib1*unit;
                  if(InpKijChFib2>0.0)
                     B_CH_UP2[i] = base + InpKijChFib2*unit;
                  if(InpKijChFib3>0.0)
                     B_CH_UP3[i] = base + InpKijChFib3*unit;
                 }
               else
                 {
                  B_CH_UP1[i] = base + InpKijChFactor*unit;
                 }
              }
            else if(kdir<0)
              {
               //--- Bearish trend: Kijunsen is resistance above price; project corridor BELOW price
               if(is_fib)
                 {
                  B_CH_DN1[i] = base - InpKijChFib1*unit;
                  if(InpKijChFib2>0.0)
                     B_CH_DN2[i] = base - InpKijChFib2*unit;
                  if(InpKijChFib3>0.0)
                     B_CH_DN3[i] = base - InpKijChFib3*unit;
                 }
               else
                 {
                  B_CH_DN1[i] = base - InpKijChFactor*unit;
                 }
              }
           }
        }
     }

   int lastIdx = rates_total-1;
   g_ch_ok = (InpKijCh && lastIdx>=active_begin &&
              (B_CH_UP1[lastIdx]!=EMPTY_VALUE || B_CH_DN1[lastIdx]!=EMPTY_VALUE));
   g_ch_u1 = (g_ch_ok && B_CH_UP1[lastIdx]!=EMPTY_VALUE) ? B_CH_UP1[lastIdx] : EMPTY_VALUE;
   g_ch_d1 = (g_ch_ok && B_CH_DN1[lastIdx]!=EMPTY_VALUE) ? B_CH_DN1[lastIdx] : EMPTY_VALUE;
   g_ch_u2 = (g_ch_ok && B_CH_UP2[lastIdx]!=EMPTY_VALUE) ? B_CH_UP2[lastIdx] : EMPTY_VALUE;
   g_ch_d2 = (g_ch_ok && B_CH_DN2[lastIdx]!=EMPTY_VALUE) ? B_CH_DN2[lastIdx] : EMPTY_VALUE;
   g_ch_u3 = (g_ch_ok && B_CH_UP3[lastIdx]!=EMPTY_VALUE) ? B_CH_UP3[lastIdx] : EMPTY_VALUE;
   g_ch_d3 = (g_ch_ok && B_CH_DN3[lastIdx]!=EMPTY_VALUE) ? B_CH_DN3[lastIdx] : EMPTY_VALUE;
  }

void CalcArc(const int rates_total,const int prev_calculated,
             const double &high[],const double &low[],const double &close[])
  {
   if(prev_calculated<=0)
     {
      g_win_start = (rates_total>TKP_MAX_CALC_BARS) ? (rates_total-TKP_MAX_CALC_BARS) : 0;
      ArrayInitialize(B_TEN_UP ,EMPTY_VALUE);
      ArrayInitialize(B_TEN_DN ,EMPTY_VALUE);
      ArrayInitialize(B_KIJ_UP ,EMPTY_VALUE);
      ArrayInitialize(B_KIJ_DN ,EMPTY_VALUE);
      ArrayInitialize(B_CH_UP1 ,EMPTY_VALUE);
      ArrayInitialize(B_CH_DN1 ,EMPTY_VALUE);
      ArrayInitialize(B_CH_UP2 ,EMPTY_VALUE);
      ArrayInitialize(B_CH_DN2 ,EMPTY_VALUE);
      ArrayInitialize(B_CH_UP3 ,EMPTY_VALUE);
      ArrayInitialize(B_CH_DN3 ,EMPTY_VALUE);
      ArrayInitialize(A_TEN_ATR,0.0);
      ArrayInitialize(A_TEN_LVL,EMPTY_VALUE);
      ArrayInitialize(A_TEN_DIR,0.0);
      ArrayInitialize(A_KIJ_ATR,0.0);
      ArrayInitialize(A_KIJ_LVL,EMPTY_VALUE);
      ArrayInitialize(A_KIJ_DIR,0.0);
      ArrayInitialize(A_CH_UNIT,0.0);
      ArrayInitialize(A_CH_ARC ,EMPTY_VALUE);
     }

   int db_ten = g_win_start + InpArcTenPeriod + 1;
   int db_kij = g_win_start + InpArcKijPeriod + 1;
   int db_ch  = g_win_start + MathMax(InpArcKijPeriod,InpKijChPeriod) + 1;

   if(db_ten!=g_last_db_ten)
     {
      PlotIndexSetInteger(P_TEN_UP,PLOT_DRAW_BEGIN,db_ten);
      PlotIndexSetInteger(P_TEN_DN,PLOT_DRAW_BEGIN,db_ten);
      g_last_db_ten = db_ten;
     }
   if(db_kij!=g_last_db_kij)
     {
      PlotIndexSetInteger(P_KIJ_UP,PLOT_DRAW_BEGIN,db_kij);
      PlotIndexSetInteger(P_KIJ_DN,PLOT_DRAW_BEGIN,db_kij);
      g_last_db_kij = db_kij;
     }
   if(db_ch!=g_last_db_ch)
     {
      PlotIndexSetInteger(P_CH_UP1,PLOT_DRAW_BEGIN,db_ch);
      PlotIndexSetInteger(P_CH_DN1,PLOT_DRAW_BEGIN,db_ch);
      PlotIndexSetInteger(P_CH_UP2,PLOT_DRAW_BEGIN,db_ch);
      PlotIndexSetInteger(P_CH_DN2,PLOT_DRAW_BEGIN,db_ch);
      PlotIndexSetInteger(P_CH_UP3,PLOT_DRAW_BEGIN,db_ch);
      PlotIndexSetInteger(P_CH_DN3,PLOT_DRAW_BEGIN,db_ch);
      g_last_db_ch = db_ch;
     }

   CalcArcOne(B_TEN_UP,B_TEN_DN,A_TEN_ATR,A_TEN_LVL,A_TEN_DIR,
              g_ten_cleared,g_ten_ok,g_ten_val,g_ten_dir,
              InpArcTenPeriod,InpArcTenFactor,InpArcTen,InpArcTen,
              g_win_start,rates_total,prev_calculated,high,low,close);

   CalcArcOne(B_KIJ_UP,B_KIJ_DN,A_KIJ_ATR,A_KIJ_LVL,A_KIJ_DIR,
              g_kij_cleared,g_kij_ok,g_kij_val,g_kij_dir,
              InpArcKijPeriod,InpArcKijFactor,(InpArcKij || InpKijCh),InpArcKij,
              g_win_start,rates_total,prev_calculated,high,low,close);

   CalcKijChannel(g_win_start,rates_total,prev_calculated,high,low,close);
  }

//+------------------------------------------------------------------+
//| Labels for the lines                                              |
//+------------------------------------------------------------------+
void ArcLabels()
  {
   ResetLabels();

   string nT = g_inst_prefix+"TEN_T";
   if(InpArcTen && g_ten_ok)
     {
      color c = (g_ten_dir>0) ? InpColArcTenUp : InpColArcTenDn;
      string tip = "ARC Tenkensen, ATR " + IntegerToString(InpArcTenPeriod) +
                   " x " + DoubleToString(InpArcTenFactor,2) + "\n" +
                   ((g_ten_dir>0) ? "Currently support: the level sits below price."
                                  : "Currently resistance: the level sits above price.") + "\n" +
                   "It only moves when price gets more than one ARC away from it.\n" +
                   "The value drawn on a bar is the level as it stood after the previous\n" +
                   "bar closed, so it is already fixed when the bar opens.";
      QueueLabel(LB_SLOT_TEN,nT,g_ten_val,"TENKAN",c,tip);
     }
   else
      HideLabelSlot(LB_SLOT_TEN,nT);

   string nK = g_inst_prefix+"KIJ_T";
   if(InpArcKij && g_kij_ok)
     {
      color c = (g_kij_dir>0) ? InpColArcKijUp : InpColArcKijDn;
      string tip = "ARC Kijunsen, ATR " + IntegerToString(InpArcKijPeriod) +
                   " x " + DoubleToString(InpArcKijFactor,2) + "\n" +
                   ((g_kij_dir>0) ? "Currently support: the level sits below price."
                                  : "Currently resistance: the level sits above price.") + "\n" +
                   "The slow line. A wider ARC means longer flat shelves and fewer side\n" +
                   "changes, so price can cross it without moving it at all.";
      QueueLabel(LB_SLOT_KIJ,nK,g_kij_val,"KIJUN",c,tip);
     }
   else
      HideLabelSlot(LB_SLOT_KIJ,nK);

   //--- Kijunsen channel labels
   string nCU1 = g_inst_prefix+"CH_U1";
   string nCD1 = g_inst_prefix+"CH_D1";
   string nCU2 = g_inst_prefix+"CH_U2";
   string nCD2 = g_inst_prefix+"CH_D2";
   string nCU3 = g_inst_prefix+"CH_U3";
   string nCD3 = g_inst_prefix+"CH_D3";

   if(InpKijCh && g_ch_ok)
     {
      string sysTag    = IsChCorridor() ? "ARC Corridor" : "Symmetric Envelope";
      string calcTag   = IsChStepped()  ? "Stepped Shelves" : "TKpro Kijunsen Spine";
      string shortPfx  = IsChStdDev()   ? "BB"
                       : IsChFib()      ? "FIB"
                                        : "KELT";
      string mDisp     = IsChFib()      ? DoubleToString(InpKijChFib1,3)
                                        : DoubleToString(InpKijChFactor,1);
      string tagU1     = shortPfx + " +" + mDisp;
      string tagD1     = shortPfx + " -" + mDisp;
      string mult1     = DoubleToString(IsChFib() ? InpKijChFib1 : InpKijChFactor,3);
      string modeTitle = IsChStdDev() ? "Bollinger Bands (StdDev)"
                       : IsChFib()    ? "Fibonacci Channel (ATR)"
                                      : "Keltner Channel (ATR)";
      string tip1  = "TKpro Kijunsen " + modeTitle + " (" + calcTag + ", " + sysTag + "), period " +
                     IntegerToString(InpKijChPeriod) + " x " + mult1 +
                     "\nCentred on " + IntegerToString(InpArcKijPeriod) + "-period ARC Kijunsen trailing shelf (replaces 20 SMA/EMA)." +
                     "\nFixed at bar open from the previous closed bar (non-repainting).";

      if(g_ch_u1!=EMPTY_VALUE)
         QueueLabel(LB_SLOT_CH_U1,nCU1,g_ch_u1,tagU1,InpColKijChUp,tip1);
      else
         HideLabelSlot(LB_SLOT_CH_U1,nCU1);

      if(g_ch_d1!=EMPTY_VALUE)
         QueueLabel(LB_SLOT_CH_D1,nCD1,g_ch_d1,tagD1,InpColKijChDn,tip1);
      else
         HideLabelSlot(LB_SLOT_CH_D1,nCD1);

      if(IsChFib() && InpKijChFib2>0.0)
        {
         string m2   = DoubleToString(InpKijChFib2,3);
         string tip2 = "Kijunsen Fibonacci Channel (" + calcTag + ", " + sysTag + "), period " +
                       IntegerToString(InpKijChPeriod) + " x " + m2;
         if(g_ch_u2!=EMPTY_VALUE)
            QueueLabel(LB_SLOT_CH_U2,nCU2,g_ch_u2,"FIB +"+m2,InpColKijChUp,tip2);
         else
            HideLabelSlot(LB_SLOT_CH_U2,nCU2);

         if(g_ch_d2!=EMPTY_VALUE)
            QueueLabel(LB_SLOT_CH_D2,nCD2,g_ch_d2,"FIB -"+m2,InpColKijChDn,tip2);
         else
            HideLabelSlot(LB_SLOT_CH_D2,nCD2);
        }
      else
        {
         HideLabelSlot(LB_SLOT_CH_U2,nCU2);
         HideLabelSlot(LB_SLOT_CH_D2,nCD2);
        }

      if(IsChFib() && InpKijChFib3>0.0)
        {
         string m3   = DoubleToString(InpKijChFib3,3);
         string tip3 = "Kijunsen Fibonacci Channel (" + calcTag + ", " + sysTag + "), period " +
                       IntegerToString(InpKijChPeriod) + " x " + m3;
         if(g_ch_u3!=EMPTY_VALUE)
            QueueLabel(LB_SLOT_CH_U3,nCU3,g_ch_u3,"FIB +"+m3,InpColKijChUp,tip3);
         else
            HideLabelSlot(LB_SLOT_CH_U3,nCU3);

         if(g_ch_d3!=EMPTY_VALUE)
            QueueLabel(LB_SLOT_CH_D3,nCD3,g_ch_d3,"FIB -"+m3,InpColKijChDn,tip3);
         else
            HideLabelSlot(LB_SLOT_CH_D3,nCD3);
        }
      else
        {
         HideLabelSlot(LB_SLOT_CH_U3,nCU3);
         HideLabelSlot(LB_SLOT_CH_D3,nCD3);
        }
     }
   else
     {
      HideLabelSlot(LB_SLOT_CH_U1,nCU1);
      HideLabelSlot(LB_SLOT_CH_D1,nCD1);
      HideLabelSlot(LB_SLOT_CH_U2,nCU2);
      HideLabelSlot(LB_SLOT_CH_D2,nCD2);
      HideLabelSlot(LB_SLOT_CH_U3,nCU3);
      HideLabelSlot(LB_SLOT_CH_D3,nCD3);
     }

   FlushLabels();
  }

//+------------------------------------------------------------------+
//| ALERTS                                                            |
//|                                                                   |
//| Only the LAST CLOSED bar is judged, never the forming one, and    |
//| nothing fires for history that was already on the chart when the  |
//| indicator was attached.                                           |
//+------------------------------------------------------------------+
void FireAlert(const string what)
  {
   string msg = _Symbol + " " + EnumToString((ENUM_TIMEFRAMES)_Period) + "  TKpro: " + what;
   if(InpAlertPopup)
      Alert(msg);
   if(InpAlertPush)
      SendNotification(msg);
   if(!InpAlertPopup && !InpAlertPush)
      Print(msg);
  }

void ArcAlerts(const int rates_total,const int prev_calculated,const datetime &time[])
  {
   if(!InpAlertTenFlip && !InpAlertKijFlip && !InpAlertCross)
      return;

   int idx = rates_total - 1;
   if(rates_total < 4 || idx < 1)
      return;

   //--- first pass after attach only arms the latches, it never fires
   if(prev_calculated <= 0 || g_alert_from == 0)
     {
      g_alert_from   = time[idx];
      g_alert_bar    = time[idx];
      g_prev_ten_dir = (int)A_TEN_DIR[idx];
      g_prev_kij_dir = (int)A_KIJ_DIR[idx];
      g_prev_cross   = 0;
      if(A_TEN_DIR[idx] != 0.0 && A_KIJ_DIR[idx] != 0.0)
        {
         double tv = A_TEN_LVL[idx - 1];
         double kv = A_KIJ_LVL[idx - 1];
         if(tv != EMPTY_VALUE && kv != EMPTY_VALUE)
           {
            const double cmp_eps = MathMax(_Point * 1e-4, 1e-9 * MathMax(1.0, MathAbs(kv)));
            if(tv > kv + cmp_eps)      g_prev_cross = 1;
            else if(tv < kv - cmp_eps) g_prev_cross = -1;
           }
        }
      return;
     }

   if(time[idx] <= g_alert_bar)
      return;                              // this bar was already judged
   g_alert_bar = time[idx];

   int tdir = (int)A_TEN_DIR[idx];
   int kdir = (int)A_KIJ_DIR[idx];

   //--- Warm-up seeding: seed without firing on first non-zero direction
   if(g_prev_ten_dir == 0 && tdir != 0)
      g_prev_ten_dir = tdir;
   else if(InpArcTen && InpAlertTenFlip && tdir != 0 && g_prev_ten_dir != 0 && tdir != g_prev_ten_dir)
     {
      FireAlert(tdir > 0 ? "Tenkensen turned to support" : "Tenkensen turned to resistance");
      g_prev_ten_dir = tdir;
     }

   if(g_prev_kij_dir == 0 && kdir != 0)
      g_prev_kij_dir = kdir;
   else if(InpArcKij && InpAlertKijFlip && kdir != 0 && g_prev_kij_dir != 0 && kdir != g_prev_kij_dir)
     {
      FireAlert(kdir > 0 ? "Kijunsen turned to support" : "Kijunsen turned to resistance");
      g_prev_kij_dir = kdir;
     }

   if(InpAlertCross && InpArcTen && InpArcKij && tdir != 0 && kdir != 0)
     {
      double tv = A_TEN_LVL[idx - 1];
      double kv = A_KIJ_LVL[idx - 1];
      if(tv != EMPTY_VALUE && kv != EMPTY_VALUE)
        {
         const double cmp_eps = MathMax(_Point * 1e-4, 1e-9 * MathMax(1.0, MathAbs(kv)));
         int cross = (tv > kv + cmp_eps) ? 1 : ((tv < kv - cmp_eps) ? -1 : g_prev_cross);
         if(cross != 0)
           {
            if(g_prev_cross == 0)
              {
               g_prev_cross = cross;
              }
            else if(cross != g_prev_cross)
              {
               FireAlert(cross > 0 ? "Tenkensen crossed above Kijunsen"
                                   : "Tenkensen crossed below Kijunsen");
               g_prev_cross = cross;
              }
           }
        }
     }

   if(tdir != 0) g_prev_ten_dir = tdir;
   if(kdir != 0) g_prev_kij_dir = kdir;
  }

//+------------------------------------------------------------------+
//| THE CHART OVERWRITES WHAT OnInit SETS                             |
//|                                                                   |
//| A chart stores every plot of every attached indicator: draw type, |
//| line style, width and colour, in its own <graph> blocks, and it   |
//| applies them BY PLOT INDEX after the indicator initialises. A     |
//| chart that carried an earlier version of this indicator therefore |
//| forces that version's plot definition onto this one, and a stored |
//| DRAW_COLOR_LINE on a plot that binds ONE buffer draws NOTHING AT  |
//| ALL - no error, no wrong colour, just missing lines.              |
//|                                                                   |
//| So the plot definition is applied twice: in OnInit, and again on  |
//| the first OnCalculate, which runs after the chart has finished    |
//| imposing its stored state. The second call is the one that holds. |
//|                                                                   |
//| Consequence, and it is deliberate: the Colors tab does not stick. |
//| Colour belongs to the Inputs tab, which is the single source of   |
//| truth. Trading a settings tab nobody uses for lines that always   |
//| draw is not a close call.                                         |
//+------------------------------------------------------------------+
void SetupPlot(const int p,const string label,const color c,
               const int style,const int width,const bool on)
  {
   PlotIndexSetString (p,PLOT_LABEL,label);
   PlotIndexSetInteger(p,PLOT_DRAW_TYPE,DRAW_LINE);   // FIXED, never input bound
   PlotIndexSetInteger(p,PLOT_LINE_STYLE,style);
   PlotIndexSetInteger(p,PLOT_LINE_WIDTH,width);
   PlotIndexSetInteger(p,PLOT_LINE_COLOR,on ? c : clrNONE);
   PlotIndexSetInteger(p,PLOT_SHOW_DATA ,on);
   PlotIndexSetDouble (p,PLOT_EMPTY_VALUE,EMPTY_VALUE);
  }

uint HashMixUInt(uint h,const uint v)
  {
   h ^= (v & 0xFF);         h *= 16777619u;
   h ^= ((v>>8) & 0xFF);    h *= 16777619u;
   h ^= ((v>>16) & 0xFF);   h *= 16777619u;
   h ^= ((v>>24) & 0xFF);   h *= 16777619u;
   return(h);
  }

void ApplyPlotStyles()
  {
   //--- One plot per SIDE. The idle side holds EMPTY_VALUE so the line breaks
   //--- at a handover instead of drawing a vertical across the whole band.
   SetupPlot(P_TEN_UP  ,"Tenkensen support"        ,InpColArcTenUp,STYLE_SOLID   ,InpArcTenWidth,InpArcTen);
   SetupPlot(P_TEN_DN  ,"Tenkensen resistance"     ,InpColArcTenDn,STYLE_SOLID   ,InpArcTenWidth,InpArcTen);
   SetupPlot(P_KIJ_UP  ,"Kijunsen support"         ,InpColArcKijUp,STYLE_SOLID   ,InpArcKijWidth,InpArcKij);
   SetupPlot(P_KIJ_DN  ,"Kijunsen resistance"      ,InpColArcKijDn,STYLE_SOLID   ,InpArcKijWidth,InpArcKij);

   bool showFib2 = (InpKijCh && IsChFib() && InpKijChFib2>0.0);
   bool showFib3 = (InpKijCh && IsChFib() && InpKijChFib3>0.0);
   SetupPlot(P_CH_UP1  ,"Kijunsen channel upper 1" ,InpColKijChUp ,InpKijChStyle ,InpKijChWidth ,InpKijCh);
   SetupPlot(P_CH_DN1  ,"Kijunsen channel lower 1" ,InpColKijChDn ,InpKijChStyle ,InpKijChWidth ,InpKijCh);
   SetupPlot(P_CH_UP2  ,"Kijunsen channel upper 2" ,InpColKijChUp ,STYLE_DOT     ,1             ,showFib2);
   SetupPlot(P_CH_DN2  ,"Kijunsen channel lower 2" ,InpColKijChDn ,STYLE_DOT     ,1             ,showFib2);
   SetupPlot(P_CH_UP3  ,"Kijunsen channel upper 3" ,InpColKijChUp ,STYLE_DOT     ,1             ,showFib3);
   SetupPlot(P_CH_DN3  ,"Kijunsen channel lower 3" ,InpColKijChDn ,STYLE_DOT     ,1             ,showFib3);

   //--- Distinguish Keltner / Bollinger / Fibonacci series in the Data Window
   string chTag = IsChStdDev() ? "Bollinger" : (IsChFib() ? "Fibonacci" : "Keltner");
   PlotIndexSetString(P_CH_UP1,PLOT_LABEL,IsChFib() ? "Fibonacci upper 1" : (chTag + " upper"));
   PlotIndexSetString(P_CH_DN1,PLOT_LABEL,IsChFib() ? "Fibonacci lower 1" : (chTag + " lower"));
   PlotIndexSetString(P_CH_UP2,PLOT_LABEL,"Fibonacci upper 2");
   PlotIndexSetString(P_CH_DN2,PLOT_LABEL,"Fibonacci lower 2");
   PlotIndexSetString(P_CH_UP3,PLOT_LABEL,"Fibonacci upper 3");
   PlotIndexSetString(P_CH_DN3,PLOT_LABEL,"Fibonacci lower 3");
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- input validation
   if(InpLabelFontSize<6   || InpLabelFontSize>20)   return(INIT_PARAMETERS_INCORRECT);
   if(InpRightPadBars<0    || InpRightPadBars>200)   return(INIT_PARAMETERS_INCORRECT);
   if(InpArcTenPeriod<2    || InpArcTenPeriod>500)   return(INIT_PARAMETERS_INCORRECT);
   if(InpArcKijPeriod<2    || InpArcKijPeriod>500)   return(INIT_PARAMETERS_INCORRECT);
   if(InpArcTenFactor<=0.0 || InpArcTenFactor>50.0)  return(INIT_PARAMETERS_INCORRECT);
   if(InpArcKijFactor<=0.0 || InpArcKijFactor>50.0)  return(INIT_PARAMETERS_INCORRECT);
   if(InpArcTenWidth<1     || InpArcTenWidth>5)      return(INIT_PARAMETERS_INCORRECT);
   if(InpArcKijWidth<1     || InpArcKijWidth>5)      return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChPeriod<2     || InpKijChPeriod>500)    return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChFactor<=0.0  || InpKijChFactor>50.0)   return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChFib1<=0.0    || InpKijChFib1>50.0)     return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChFib2<0.0     || InpKijChFib2>50.0)     return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChFib3<0.0     || InpKijChFib3>50.0)     return(INIT_PARAMETERS_INCORRECT);
   if(InpKijChWidth<1      || InpKijChWidth>5)       return(INIT_PARAMETERS_INCORRECT);

   //--- ⛔ Sweep with the BARE product prefix before anything is created (§3.2).
   //--- Immediately after, assign a deterministic rank + FNV-1a instance prefix
   //--- (never ChartID) so multi-instance templates (Keltner + Bollinger) never
   //--- collide on microsecond ties, sort deterministically (KELT left, BB right),
   //--- and self-heal via OnTimer within <=250ms.
   ObjectsDeleteAll(0,TKP_PREFIX);
   int  coreRank = (InpArcTen || InpArcKij) ? 0 : 1;
   int  modeRank = (!InpKijCh) ? 0 : (IsChStdDev() ? 2 : (IsChFib() ? 3 : 1));
   uint fnv      = 2166136261u;
   fnv = HashMixUInt(fnv,(uint)((InpArcTen ? 1 : 0) | (InpArcKij ? 2 : 0) | (InpKijCh ? 4 : 0)));
   fnv = HashMixUInt(fnv,(uint)InpKijChSystem);
   fnv = HashMixUInt(fnv,(uint)InpKijChCalc);
   fnv = HashMixUInt(fnv,(uint)InpKijChMode);
   fnv = HashMixUInt(fnv,(uint)InpArcTenPeriod);
   fnv = HashMixUInt(fnv,(uint)InpArcKijPeriod);
   fnv = HashMixUInt(fnv,(uint)InpKijChPeriod);
   fnv = HashMixUInt(fnv,(uint)MathRound(InpArcTenFactor*1000.0));
   fnv = HashMixUInt(fnv,(uint)MathRound(InpArcKijFactor*1000.0));
   fnv = HashMixUInt(fnv,(uint)MathRound(InpKijChFactor*1000.0));
   fnv = HashMixUInt(fnv,(uint)MathRound(InpKijChFib1*1000.0));
   fnv = HashMixUInt(fnv,(uint)MathRound(InpKijChFib2*1000.0));
   fnv = HashMixUInt(fnv,(uint)MathRound(InpKijChFib3*1000.0));
   fnv = HashMixUInt(fnv,(uint)InpColArcTenUp);
   fnv = HashMixUInt(fnv,(uint)InpColArcTenDn);
   fnv = HashMixUInt(fnv,(uint)InpColArcKijUp);
   fnv = HashMixUInt(fnv,(uint)InpColArcKijDn);
   fnv = HashMixUInt(fnv,(uint)InpColKijChUp);
   fnv = HashMixUInt(fnv,(uint)InpColKijChDn);
   uint usecSalt = (uint)((GetMicrosecondCount() ^ GetTickCount64()) & 0xFFFFFFFF);
   g_inst_prefix = StringFormat("%sR%d%d_%08X_%08X_",TKP_PREFIX,coreRank,modeRank,fnv,usecSalt);

   g_win_start=0;
   g_ten_cleared=-1; g_kij_cleared=-1; g_ch_cleared=-1;
   g_ten_ok=false;   g_kij_ok=false;   g_ch_ok=false;
   g_ch_u1=EMPTY_VALUE; g_ch_d1=EMPTY_VALUE;
   g_ch_u2=EMPTY_VALUE; g_ch_d2=EMPTY_VALUE;
   g_ch_u3=EMPTY_VALUE; g_ch_d3=EMPTY_VALUE;
   g_plots_applied=false;
   g_last_db_ten=-1; g_last_db_kij=-1; g_last_db_ch=-1;
   g_last_bar=0;     g_prev_bar=0;
   g_labels_dirty=false;  g_labels_retry=0;
   g_last_sib_hash=0;     g_has_sib_hash=false;
   g_timer_ticks=0;       g_post_bar_ticks=0;
   g_ev_w=0; g_ev_h=0; g_ev_scale=-1; g_ev_first_bar=-1;
   g_ev_shift=false; g_ev_shift_sz=-1.0; g_ev_vis_bars=-1;
   g_ev_pmin=0.0; g_ev_pmax=0.0; g_ev_last_ms=0;
   g_alert_from=0; g_alert_bar=0;
   g_prev_ten_dir=0; g_prev_kij_dir=0; g_prev_cross=0;
   ResetLabels();
   ResetObjectCaches();

   //--- DATA buffers first, CALCULATION buffers last, no exceptions
   SetIndexBuffer(0 ,B_TEN_UP  ,INDICATOR_DATA);
   SetIndexBuffer(1 ,B_TEN_DN  ,INDICATOR_DATA);
   SetIndexBuffer(2 ,B_KIJ_UP  ,INDICATOR_DATA);
   SetIndexBuffer(3 ,B_KIJ_DN  ,INDICATOR_DATA);
   SetIndexBuffer(4 ,B_CH_UP1  ,INDICATOR_DATA);
   SetIndexBuffer(5 ,B_CH_DN1  ,INDICATOR_DATA);
   SetIndexBuffer(6 ,B_CH_UP2  ,INDICATOR_DATA);
   SetIndexBuffer(7 ,B_CH_DN2  ,INDICATOR_DATA);
   SetIndexBuffer(8 ,B_CH_UP3  ,INDICATOR_DATA);
   SetIndexBuffer(9 ,B_CH_DN3  ,INDICATOR_DATA);
   SetIndexBuffer(10,A_TEN_ATR ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(11,A_TEN_LVL ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(12,A_TEN_DIR ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(13,A_KIJ_ATR ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(14,A_KIJ_LVL ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(15,A_KIJ_DIR ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(16,A_CH_UNIT ,INDICATOR_CALCULATIONS);
   SetIndexBuffer(17,A_CH_ARC  ,INDICATOR_CALCULATIONS);

   ApplyPlotStyles();

   IndicatorSetInteger(INDICATOR_DIGITS,_Digits);
   string chShort = "";
   if(InpKijCh)
     {
      chShort = IsChStdDev() ? StringFormat(" [BB %dx%.1f]",InpKijChPeriod,InpKijChFactor)
              : IsChFib()    ? StringFormat(" [FIB %d]",InpKijChPeriod)
                             : StringFormat(" [KELT %dx%.1f]",InpKijChPeriod,InpKijChFactor);
     }
   string arcShort = (InpArcTen || InpArcKij)
                     ? StringFormat(" (%dx%.2f / %dx%.2f)",
                                    InpArcTenPeriod,InpArcTenFactor,
                                    InpArcKijPeriod,InpArcKijFactor)
                     : "";
   IndicatorSetString(INDICATOR_SHORTNAME,"TKpro " + EA_BUILD + chShort + arcShort);
   if(!MQLInfoInteger(MQL_TESTER))
      EventSetMillisecondTimer(250);
   return(INIT_SUCCEEDED);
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
   //--- the real definition back. See the note on ApplyPlotStyles.
   if(!g_plots_applied)
     {
      g_plots_applied = true;
      ApplyPlotStyles();
     }

   if(rates_total<4)
      return(0);

   ArraySetAsSeries(time ,false);
   ArraySetAsSeries(open ,false);
   ArraySetAsSeries(high ,false);
   ArraySetAsSeries(low  ,false);
   ArraySetAsSeries(close,false);

   CalcArc(rates_total,prev_calculated,high,low,close);
   ArcAlerts(rates_total,prev_calculated,time);

   datetime t0 = time[rates_total-1];
   g_prev_bar  = (rates_total>=2) ? time[rates_total-2] : 0;
   bool new_bar = (t0!=g_last_bar || prev_calculated<=0);
   if(new_bar)
     {
      g_last_bar = t0;
      g_post_bar_ticks = 0;
      g_labels_dirty = true;
     }

   //--- Drawn levels are locked on bar open. In visual backtester, flush directly
   //--- on new bar or dirty layout. In live charts, defer pixel layout
   //--- (ChartTimePriceToXY / TextGetSize) and ChartRedraw to OnTimer so OnCalculate
   //--- never touches CS_Chart while holding CS_Symbol.
   if(MQLInfoInteger(MQL_TESTER) && MQLInfoInteger(MQL_VISUAL_MODE) && (new_bar || g_labels_dirty))
     {
      g_labels_dirty = false;
      ArcLabels();
      ChartRedraw(0);
     }

   return(rates_total);
  }

//+------------------------------------------------------------------+
//| OnTimer - flush deferred bar-open right-edge labels outside      |
//| OnCalculate so CS_Symbol and CS_Chart never cross-lock.          |
//+------------------------------------------------------------------+
void OnTimer()
  {
   g_timer_ticks++;
   if(g_post_bar_ticks<=3)
      g_post_bar_ticks++;

   if(!g_labels_dirty && InpShowLabels)
     {
      bool check_labels = (g_post_bar_ticks<=3) || ((g_timer_ticks & 3)==0);
      if(check_labels)
        {
         if(InpLabelSideBySide)
           {
            uint sibHash = HashForeignLabels();
            if(!g_has_sib_hash || sibHash!=g_last_sib_hash)
               g_labels_dirty = true;
            g_last_sib_hash = sibHash;
            g_has_sib_hash  = true;
           }

         for(int q=0;q<g_lb_n;q++)
           {
            int s = g_lb_slot[q];
            if(s>=0 && s<TKP_MAX_LABELS && g_cache_created[s] && g_cache_vis[s])
              {
               if(ObjectFind(0,g_lb_name[q])<0)
                 {
                  g_cache_created[s] = false;
                  g_labels_dirty     = true;
                 }
              }
           }
        }
     }
   if(!g_labels_dirty)
      return;
   g_labels_dirty = false;
   ArcLabels();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| OnChartEvent - the label column is measured in PIXELS, so a zoom  |
//| or a rescale invalidates it. The relayout reuses what the last    |
//| calculation produced and touches no market data.                  |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id!=CHARTEVENT_CHART_CHANGE)
      return;

   //--- Recalculate and redraw when visible chart geometry changes (window resize,
   //--- horizontal zoom/scroll, shift toggle/size, OR vertical price-axis drag/rescale).
   int    w       = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   int    h       = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   int    s       = (int)ChartGetInteger(0,CHART_SCALE);
   int    fb      = (int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR);
   bool   shift   = (bool)ChartGetInteger(0,CHART_SHIFT);
   double shiftsz = ChartGetDouble(0,CHART_SHIFT_SIZE);
   int    visbars = (int)ChartGetInteger(0,CHART_VISIBLE_BARS);
   double pmin    = ChartGetDouble(0,CHART_PRICE_MIN);
   double pmax    = ChartGetDouble(0,CHART_PRICE_MAX);

   if(w==g_ev_w && h==g_ev_h && s==g_ev_scale && fb==g_ev_first_bar &&
      shift==g_ev_shift && MathAbs(shiftsz-g_ev_shift_sz)<=1e-6 && visbars==g_ev_vis_bars &&
      MathAbs(pmin-g_ev_pmin)<=1e-12 && MathAbs(pmax-g_ev_pmax)<=1e-12)
      return;

   g_ev_w = w; g_ev_h = h; g_ev_scale = s; g_ev_first_bar = fb;
   g_ev_shift = shift; g_ev_shift_sz = shiftsz; g_ev_vis_bars = visbars;
   g_ev_pmin = pmin; g_ev_pmax = pmax;

   if(!MQLInfoInteger(MQL_TESTER))
     {
      ulong nowMs = GetTickCount64();
      if(nowMs - g_ev_last_ms < 100)
        {
         g_labels_dirty = true;
         return;
        }
      g_ev_last_ms = nowMs;
     }

   ArcLabels();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   //--- ⛔ Never delete bare TKP_PREFIX in indicator OnDeinit (§3.2):
   //--- only sweep this instance's own prefix.
   if(StringLen(g_inst_prefix)>0)
      ObjectsDeleteAll(0,g_inst_prefix);
   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
