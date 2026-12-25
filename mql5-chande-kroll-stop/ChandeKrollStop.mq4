//+------------------------------------------------------------------+
//|                                              ChandeKrollStop.mq4 |
//|                                  Copyright 2026, algoteknik      |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     "1.0"
#property description "Chande Kroll Stop - TradingView-exact Wilder ATR stop channel with trend regime fill,"
#property description "optional Multi-Timeframe (MTF) overlay, confirmed flip arrows, alerts, and HUD panel."
#property strict

#property indicator_chart_window
#property indicator_buffers 8

//--- Plot 0 & 1: Trend Channel Fill (Paired Histogram between Stop Long and Stop Short)
#property indicator_label1  ""
#property indicator_type1   DRAW_HISTOGRAM
#property indicator_color1  C'10,48,36'
#property indicator_width1  2

#property indicator_label2  ""
#property indicator_type2   DRAW_HISTOGRAM
#property indicator_color2  C'56,22,16'
#property indicator_width2  2

//--- Plot 2: Stop Long (Lower Trailing Stop)
#property indicator_label3  "Stop Long"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrDodgerBlue
#property indicator_style3  STYLE_SOLID
#property indicator_width3  2

//--- Plot 3: Stop Short (Upper Trailing Stop)
#property indicator_label4  "Stop Short"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrDarkOrange
#property indicator_style4  STYLE_SOLID
#property indicator_width4  2

//--- Plot 4: Confirmed Bullish Flip Arrow
#property indicator_label5  "Bull Flip"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  clrLimeGreen
#property indicator_width5  2

//--- Plot 5: Confirmed Bearish Flip Arrow
#property indicator_label6  "Bear Flip"
#property indicator_type6   DRAW_ARROW
#property indicator_color6  clrOrangeRed
#property indicator_width6  2

//--- Plot 6: EA-Readable Trend Direction (+1 Bullish / -1 Bearish)
#property indicator_label7  "CKS Direction"
#property indicator_type7   DRAW_NONE
#property indicator_color7  clrNONE

//--- Plot 7: EA-Readable Confirmed Flip Signal (+1 Bull / -1 Bear / 0 None)
#property indicator_label8  "CKS Flip Signal"
#property indicator_type8   DRAW_NONE
#property indicator_color8  clrNONE

//--- Chande Kroll Stop Core
input int             InpP              = 10;                // ATR Length (p)
input double          InpX              = 1.0;               // ATR Coefficient (x)
input int             InpQ              = 9;                 // Stop Length (q)
input ENUM_TIMEFRAMES InpTimeframe      = PERIOD_CURRENT;    // Calculation Timeframe (MTF)
input bool            InpNonRepaint     = false;             // Hide Forming Bar (Non-Repaint)

//--- Visuals & Colors
input bool            InpShowFill       = true;              // Show Trend Channel Fill
input bool            InpShowArrows     = true;              // Show Confirmed Flip Arrows
input color           InpColStopLong    = clrDodgerBlue;     // Stop Long Line Color
input color           InpColStopShort   = clrDarkOrange;     // Stop Short Line Color
input color           InpColFillBull    = C'10,48,36';       // Bullish Channel Fill Color
input color           InpColFillBear    = C'56,22,16';       // Bearish Channel Fill Color
input color           InpColArrowBull   = clrLimeGreen;      // Bullish Flip Arrow Color
input color           InpColArrowBear   = clrOrangeRed;      // Bearish Flip Arrow Color
input int             InpLineWidth      = 2;                 // Stop Line Width (1-5)

//--- Alerts (Confirmed Bar Close)
input bool            InpAlertPopup     = false;             // Popup Alert on Trend Flip
input bool            InpAlertPush      = false;             // Push Notification on Trend Flip
input bool            InpAlertEmail     = false;             // Email Alert on Trend Flip
input bool            InpAlertSound     = false;             // Sound Alert on Trend Flip
input string          InpAlertSoundFile = "alert.wav";       // Alert Sound File

//--- On-Chart HUD Panel
input bool            InpShowPanel      = true;              // Show Info Panel
input ENUM_BASE_CORNER InpPanelCorner   = CORNER_LEFT_UPPER; // Panel Corner
input int             InpCornerX        = 14;                // Horizontal Offset (px)
input int             InpCornerY        = 24;                // Vertical Offset (px)

//--- Indicator Data Buffers (MT4 series order: 0 = newest, rates_total-1 = oldest)
//--- Buffer indices 2..7 match MT5 ChandeKrollStop.mq5 identically for iCustom()
double bufFillA[];
double bufFillB[];
double bufStopLong[];
double bufStopShort[];
double bufBullArrow[];
double bufBearArrow[];
double bufTrendDir[];
double bufFlipSig[];

//--- Internal Chronological Calculation Arrays (0 = oldest, rates_total-1 = newest)
double   g_fh[];
double   g_fl[];
double   g_atr[];
datetime g_first_bar_time = 0;

//--- Constants
const string HUD_PFX       = "CKS_HUD_";
const int    HUD_PANEL_W   = 248;
const int    HUD_PANEL_H   = 176;
const int    HUD_ROWS      = 6;
const int    ARROW_UP_CODE = 233;
const int    ARROW_DN_CODE = 234;

//--- Runtime State
int             g_atr_seed            = 0;
int             g_fs_begin            = 0;
int             g_draw_begin          = 0;
ENUM_TIMEFRAMES g_calc_tf             = PERIOD_CURRENT;
bool            g_use_mtf             = false;
bool            g_styles_applied      = false;
bool            g_insufficient_warned = false;
datetime        g_last_alert_bar_time = 0;

//--- HUD Cell Cache (eliminates tick flicker)
bool   g_hud_created = false;
int    g_hud_ox      = -1;
int    g_hud_oy      = -1;
string g_hud_val_cache[6];
color  g_hud_col_cache[6];

//+------------------------------------------------------------------+
//| Format MT4 timeframe enum into clean short label                 |
//+------------------------------------------------------------------+
string TimeframeLabel(const ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN1";
      default:         return EnumToString(tf);
   }
}

//+------------------------------------------------------------------+
//| Apply all plot styles (called in OnInit and first OnCalculate)   |
//+------------------------------------------------------------------+
void ApplyPlotStyles()
{
   int lw = MathMax(1, MathMin(5, InpLineWidth));
   int draw_begin = (g_use_mtf ? 0 : g_draw_begin);

   SetIndexStyle(0, DRAW_HISTOGRAM, STYLE_SOLID, 2, InpColFillBull);
   SetIndexStyle(1, DRAW_HISTOGRAM, STYLE_SOLID, 2, InpColFillBear);
   SetIndexStyle(2, DRAW_LINE,      STYLE_SOLID, lw, InpColStopLong);
   SetIndexStyle(3, DRAW_LINE,      STYLE_SOLID, lw, InpColStopShort);
   SetIndexStyle(4, DRAW_ARROW,     STYLE_SOLID, 2, InpColArrowBull);
   SetIndexStyle(5, DRAW_ARROW,     STYLE_SOLID, 2, InpColArrowBear);
   SetIndexStyle(6, DRAW_NONE,      STYLE_SOLID, 1, clrNONE);
   SetIndexStyle(7, DRAW_NONE,      STYLE_SOLID, 1, clrNONE);

   SetIndexArrow(4, ARROW_UP_CODE);
   SetIndexArrow(5, ARROW_DN_CODE);

   SetIndexLabel(0, NULL);
   SetIndexLabel(1, NULL);
   SetIndexLabel(2, "Stop Long");
   SetIndexLabel(3, "Stop Short");
   SetIndexLabel(4, "Bull Flip");
   SetIndexLabel(5, "Bear Flip");
   SetIndexLabel(6, "CKS Direction");
   SetIndexLabel(7, "CKS Flip Signal");

   for(int p = 0; p < 8; p++)
   {
      SetIndexDrawBegin(p, draw_begin);
      SetIndexEmptyValue(p, EMPTY_VALUE);
   }
}

//+------------------------------------------------------------------+
//| Compute absolute HUD origin using single CORNER_LEFT_UPPER coord |
//+------------------------------------------------------------------+
void ComputeHudOrigin(int &ox, int &oy)
{
   int chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   if(chart_w <= 0) chart_w = 1280;
   if(chart_h <= 0) chart_h = 720;

   int pad_x = MathMax(0, InpCornerX);
   int pad_y = MathMax(0, InpCornerY);

   switch(InpPanelCorner)
   {
      case CORNER_RIGHT_UPPER:
         ox = chart_w - HUD_PANEL_W - pad_x;
         oy = pad_y;
         break;
      case CORNER_LEFT_LOWER:
         ox = pad_x;
         oy = chart_h - HUD_PANEL_H - pad_y;
         break;
      case CORNER_RIGHT_LOWER:
         ox = chart_w - HUD_PANEL_W - pad_x;
         oy = chart_h - HUD_PANEL_H - pad_y;
         break;
      default:
         ox = pad_x;
         oy = pad_y;
         break;
   }

   if(ox < 0) ox = 0;
   if(oy < 0) oy = 0;
}

//+------------------------------------------------------------------+
//| Create or move a rectangle label anchored to CORNER_LEFT_UPPER   |
//+------------------------------------------------------------------+
void EnsureHudRect(const string name, const int x, const int y, const int w, const int h,
                   const color bg, const color brd, const int z)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER,      CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR,     bg);
      ObjectSetInteger(0, name, OBJPROP_COLOR,       brd);
      ObjectSetInteger(0, name, OBJPROP_WIDTH,       1);
      ObjectSetInteger(0, name, OBJPROP_BACK,        false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED,    false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,      true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER,      z);
   }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE,     h);
}

//+------------------------------------------------------------------+
//| Create or move a text label anchored to CORNER_LEFT_UPPER        |
//+------------------------------------------------------------------+
void EnsureHudLabel(const string name, const int x, const int y, const string text,
                    const string font, const int font_size, const color clr, const int z)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR,     ANCHOR_LEFT_UPPER);
      ObjectSetString(0,  name, OBJPROP_FONT,       font);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   font_size);
      ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
      ObjectSetString(0,  name, OBJPROP_TEXT,       text);
      ObjectSetInteger(0, name, OBJPROP_BACK,       false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER,     z);
   }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
}

//+------------------------------------------------------------------+
//| Build or reposition static Bloomberg-style HUD layout            |
//+------------------------------------------------------------------+
void EnsureHudLayout(const bool force_reposition)
{
   if(!InpShowPanel)
      return;

   int ox = 0, oy = 0;
   ComputeHudOrigin(ox, oy);

   if(g_hud_created && !force_reposition && ox == g_hud_ox && oy == g_hud_oy)
      return;

   g_hud_ox = ox;
   g_hud_oy = oy;

   const color col_bg     = C'15,15,15';
   const color col_border = C'200,120,0';
   const color col_hdr_bg = C'24,22,18';
   const color col_sep    = C'55,42,20';
   const color col_key    = clrSilver;
   const color col_foot   = C'130,130,130';

   EnsureHudRect(HUD_PFX + "BG",    ox,     oy,       HUD_PANEL_W,      HUD_PANEL_H, col_bg,     col_border, 10);
   EnsureHudRect(HUD_PFX + "HDRBG", ox + 1, oy + 1,   HUD_PANEL_W - 2,  24,          col_hdr_bg, col_hdr_bg, 11);
   EnsureHudRect(HUD_PFX + "SEP1",  ox + 8, oy + 25,  HUD_PANEL_W - 16, 1,           col_sep,    col_sep,    11);
   EnsureHudRect(HUD_PFX + "SEP2",  ox + 8, oy + 150, HUD_PANEL_W - 16, 1,           col_sep,    col_sep,    11);

   EnsureHudLabel(HUD_PFX + "TITLE", ox + 10, oy + 5, "CHANDE KROLL STOP", "Trebuchet MS", 9, col_border, 12);

   string keys[6] = {"TIMEFRAME", "REGIME", "STOP LONG", "STOP SHORT", "CORRIDOR", "ATR"};
   for(int r = 0; r < HUD_ROWS; r++)
   {
      int ry = oy + 32 + r * 19;
      EnsureHudLabel(HUD_PFX + "K" + IntegerToString(r), ox + 10, ry, keys[r], "Consolas", 8, col_key, 12);
      EnsureHudLabel(HUD_PFX + "V" + IntegerToString(r), ox + 96, ry, "-",     "Consolas", 8, clrWhite, 12);
   }

   EnsureHudLabel(HUD_PFX + "FOOT", ox + 10, oy + 156, "algoteknik  |  v1.0", "Trebuchet MS", 8, col_foot, 12);

   if(!g_hud_created)
   {
      for(int r = 0; r < HUD_ROWS; r++)
      {
         g_hud_val_cache[r] = "";
         g_hud_col_cache[r] = clrNONE;
      }
      g_hud_created = true;
   }
}

//+------------------------------------------------------------------+
//| Update single HUD value cell only when text or color changes     |
//+------------------------------------------------------------------+
void SetHudCell(const int row, const string text, const color clr)
{
   if(row < 0 || row >= HUD_ROWS)
      return;

   string name = HUD_PFX + "V" + IntegerToString(row);
   if(g_hud_val_cache[row] != text)
   {
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      g_hud_val_cache[row] = text;
   }
   if(g_hud_col_cache[row] != clr)
   {
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      g_hud_col_cache[row] = clr;
   }
}

//+------------------------------------------------------------------+
//| Refresh HUD data rows from latest valid bar                      |
//+------------------------------------------------------------------+
void UpdateHudValues(const double price, const double stop_long, const double stop_short,
                     const double dir_val, const double atr_val)
{
   if(!InpShowPanel)
      return;

   EnsureHudLayout(false);

   string tf_str = TimeframeLabel(g_calc_tf) + (g_use_mtf ? " [MTF]" : "");
   if(InpNonRepaint)
      tf_str += " [NRP]";
   SetHudCell(0, tf_str, clrWhite);

   string reg_str = "NEUTRAL";
   color  reg_col = clrSilver;
   if(dir_val > 0.0)
   {
      reg_str = "BULLISH";
      reg_col = clrLimeGreen;
   }
   else if(dir_val < 0.0)
   {
      reg_str = "BEARISH";
      reg_col = clrOrangeRed;
   }
   SetHudCell(1, reg_str, reg_col);

   if(stop_long != EMPTY_VALUE && stop_long > 0.0)
   {
      string sl_str = DoubleToString(stop_long, _Digits);
      if(atr_val > DBL_EPSILON)
      {
         double dist_r = (price - stop_long) / atr_val;
         sl_str += StringFormat(" (%+.2fR)", dist_r);
      }
      SetHudCell(2, sl_str, InpColStopLong);
   }
   else
      SetHudCell(2, "-", clrSilver);

   if(stop_short != EMPTY_VALUE && stop_short > 0.0)
   {
      string ss_str = DoubleToString(stop_short, _Digits);
      if(atr_val > DBL_EPSILON)
      {
         double dist_r = (stop_short - price) / atr_val;
         ss_str += StringFormat(" (%+.2fR)", dist_r);
      }
      SetHudCell(3, ss_str, InpColStopShort);
   }
   else
      SetHudCell(3, "-", clrSilver);

   if(stop_long != EMPTY_VALUE && stop_short != EMPTY_VALUE)
   {
      double width = MathAbs(stop_short - stop_long);
      double pts   = (_Point > DBL_EPSILON ? width / _Point : 0.0);
      string cw_str = StringFormat("%.0f pts", pts);
      if(atr_val > DBL_EPSILON)
         cw_str += StringFormat(" (%.2f ATR)", width / atr_val);
      SetHudCell(4, cw_str, clrWhite);
   }
   else
      SetHudCell(4, "-", clrSilver);

   if(atr_val > DBL_EPSILON)
      SetHudCell(5, DoubleToString(atr_val, _Digits) + " (p=" + IntegerToString(InpP) + ")", clrGold);
   else
      SetHudCell(5, "-", clrSilver);
}

//+------------------------------------------------------------------+
//| Fire enabled alert channels on confirmed trend flip              |
//+------------------------------------------------------------------+
void FireFlipAlerts(const double sig, const datetime bar_time, const double close_px,
                    const double stop_l, const double stop_s)
{
   if(!InpAlertPopup && !InpAlertPush && !InpAlertEmail && !InpAlertSound)
      return;
   if(sig == 0.0 || bar_time == g_last_alert_bar_time)
      return;

   g_last_alert_bar_time = bar_time;

   string dir_txt = (sig > 0.0 ? "BULLISH FLIP" : "BEARISH FLIP");
   double active_stop = (sig > 0.0 ? stop_l : stop_s);
   string msg = StringFormat("Chande Kroll Stop [%s %s]: %s | Close=%s | Stop=%s",
                             _Symbol,
                             TimeframeLabel(g_calc_tf),
                             dir_txt,
                             DoubleToString(close_px, _Digits),
                             DoubleToString(active_stop, _Digits));

   if(InpAlertPopup)
      Alert(msg);
   if(InpAlertPush)
      SendNotification(msg);
   if(InpAlertEmail)
      SendMail("Chande Kroll Stop - " + _Symbol + " " + dir_txt, msg);
   if(InpAlertSound && StringLen(InpAlertSoundFile) > 0)
      PlaySound(InpAlertSoundFile);
}

//+------------------------------------------------------------------+
//| Populate fill and arrow plot values for series bar index s       |
//+------------------------------------------------------------------+
void WriteVisualPlots(const int s, const double stop_l, const double stop_s,
                      const double dir_val, const double flip_sig,
                      const double bar_low, const double bar_high, const double atr_val)
{
   if(InpShowFill && stop_l != EMPTY_VALUE && stop_s != EMPTY_VALUE)
   {
      double hi_val = MathMax(stop_l, stop_s);
      double lo_val = MathMin(stop_l, stop_s);
      if(dir_val >= 0.0)
      {
         bufFillA[s] = hi_val;
         bufFillB[s] = lo_val;
      }
      else
      {
         bufFillA[s] = lo_val;
         bufFillB[s] = hi_val;
      }
   }
   else
   {
      bufFillA[s] = EMPTY_VALUE;
      bufFillB[s] = EMPTY_VALUE;
   }

   bufBullArrow[s] = EMPTY_VALUE;
   bufBearArrow[s] = EMPTY_VALUE;

   if(InpShowArrows && flip_sig != 0.0)
   {
      double pad = (atr_val > DBL_EPSILON ? atr_val * 0.35 : (bar_high - bar_low) * 0.5);
      if(pad <= DBL_EPSILON)
         pad = _Point * 10.0;

      if(flip_sig > 0.0)
         bufBullArrow[s] = MathMin(bar_low, stop_l) - pad;
      else
         bufBearArrow[s] = MathMax(bar_high, stop_s) + pad;
   }
}

//+------------------------------------------------------------------+
//| Compute TV-exact Chande Kroll Stop arrays on chronological rates |
//+------------------------------------------------------------------+
bool ComputeCKSOnRates(const MqlRates &rates[], const int total,
                       double &out_stop_l[], double &out_stop_s[],
                       double &out_dir[], double &out_atr[])
{
   if(total < InpP + InpQ - 1)
      return false;

   double fh[], fl[];
   if(ArrayResize(out_stop_l, total, 1000) < total ||
      ArrayResize(out_stop_s, total, 1000) < total ||
      ArrayResize(out_dir,    total, 1000) < total ||
      ArrayResize(out_atr,    total, 1000) < total ||
      ArrayResize(fh,         total, 1000) < total ||
      ArrayResize(fl,         total, 1000) < total)
      return false;

   ArrayInitialize(out_stop_l, EMPTY_VALUE);
   ArrayInitialize(out_stop_s, EMPTY_VALUE);
   ArrayInitialize(out_dir,    0.0);
   ArrayInitialize(out_atr,    0.0);
   ArrayInitialize(fh,         0.0);
   ArrayInitialize(fl,         0.0);

   // 1. Wilder RMA ATR (TradingView exact)
   for(int i = 0; i < total && !IsStopped(); i++)
   {
      double tr = (i == 0 ? (rates[0].high - rates[0].low)
                          : (MathMax(rates[i].high, rates[i - 1].close) - MathMin(rates[i].low, rates[i - 1].close)));
      if(i < g_atr_seed)
         out_atr[i] = 0.0;
      else if(i == g_atr_seed)
      {
         double sum_tr = 0.0;
         for(int k = 0; k < InpP; k++)
         {
            if(k == 0) sum_tr += (rates[0].high - rates[0].low);
            else sum_tr += (MathMax(rates[k].high, rates[k - 1].close) - MathMin(rates[k].low, rates[k - 1].close));
         }
         out_atr[i] = sum_tr / (double)InpP;
      }
      else
         out_atr[i] = (out_atr[i - 1] * (InpP - 1.0) + tr) / (double)InpP;
   }

   // 2. First High / Low Stops
   for(int i = g_fs_begin; i < total && !IsStopped(); i++)
   {
      double hh = rates[i].high;
      double ll = rates[i].low;
      for(int j = 0; j < InpP; j++)
      {
         if(rates[i - j].high > hh) hh = rates[i - j].high;
         if(rates[i - j].low  < ll) ll = rates[i - j].low;
      }
      fh[i] = hh - InpX * out_atr[i];
      fl[i] = ll + InpX * out_atr[i];
   }

   // 3. Final Stop Long / Stop Short & Trend Regime
   for(int i = g_draw_begin; i < total && !IsStopped(); i++)
   {
      double stop_s = fh[i];
      double stop_l = fl[i];
      for(int j = 0; j < InpQ; j++)
      {
         if(fh[i - j] > stop_s) stop_s = fh[i - j];
         if(fl[i - j] < stop_l) stop_l = fl[i - j];
      }
      out_stop_s[i] = stop_s;
      out_stop_l[i] = stop_l;

      double prev_dir = (i > g_draw_begin ? out_dir[i - 1] : 0.0);
      double cur_dir  = prev_dir;
      if(rates[i].close > stop_s)
         cur_dir = 1.0;
      else if(rates[i].close < stop_l)
         cur_dir = -1.0;
      else if(cur_dir == 0.0)
         cur_dir = (rates[i].close >= 0.5 * (stop_l + stop_s) ? 1.0 : -1.0);

      out_dir[i] = cur_dir;
   }

   return !IsStopped();
}

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   // 1. Validate Inputs
   if(InpP < 1 || InpP > 1000)
   {
      Print("Chande Kroll Stop Error: InpP must be between 1 and 1000.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpQ < 1 || InpQ > 1000)
   {
      Print("Chande Kroll Stop Error: InpQ must be between 1 and 1000.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpX <= 0.0 || InpX > 100.0)
   {
      Print("Chande Kroll Stop Error: InpX must be between 0.0 and 100.0.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpLineWidth < 1 || InpLineWidth > 5)
   {
      Print("Chande Kroll Stop Error: InpLineWidth must be between 1 and 5.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpCornerX < 0 || InpCornerY < 0)
   {
      Print("Chande Kroll Stop Error: HUD offset values must be >= 0.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   // 2. Resolve Calculation Timeframe (MTF)
   ENUM_TIMEFRAMES chart_tf = (ENUM_TIMEFRAMES)_Period;
   int chart_sec = PeriodSeconds(chart_tf);
   int req_sec   = (InpTimeframe == PERIOD_CURRENT ? chart_sec : PeriodSeconds(InpTimeframe));
   if(InpTimeframe != PERIOD_CURRENT && req_sec > chart_sec)
   {
      g_use_mtf = true;
      g_calc_tf = InpTimeframe;
   }
   else
   {
      if(InpTimeframe != PERIOD_CURRENT && req_sec < chart_sec)
         Print("Chande Kroll Stop Notice: Selected MTF (", TimeframeLabel(InpTimeframe),
               ") is lower than chart timeframe (", TimeframeLabel(chart_tf), "). Using chart timeframe.");
      g_use_mtf = false;
      g_calc_tf = chart_tf;
   }

   // 3. Derived Warm-up Constants & Cache Reset
   g_atr_seed            = InpP - 1;
   g_fs_begin            = InpP - 1;
   g_draw_begin          = InpP + InpQ - 2;
   g_styles_applied      = false;
   g_insufficient_warned = false;
   g_last_alert_bar_time = 0;
   g_first_bar_time      = 0;
   g_hud_created         = false;
   g_hud_ox              = -1;
   g_hud_oy              = -1;

   ArrayResize(g_fh,  0);
   ArrayResize(g_fl,  0);
   ArrayResize(g_atr, 0);

   // 4. Bind 8 Indicator Buffers (indices 2..7 match MT5 identically)
   SetIndexBuffer(0, bufFillA);
   SetIndexBuffer(1, bufFillB);
   SetIndexBuffer(2, bufStopLong);
   SetIndexBuffer(3, bufStopShort);
   SetIndexBuffer(4, bufBullArrow);
   SetIndexBuffer(5, bufBearArrow);
   SetIndexBuffer(6, bufTrendDir);
   SetIndexBuffer(7, bufFlipSig);

   // 5. Apply Plot Styles & Metadata
   ApplyPlotStyles();

   string short_name = "Chande Kroll Stop (" + IntegerToString(InpP) + ", " +
                       DoubleToString(InpX, 2) + ", " + IntegerToString(InpQ) + ")";
   if(g_use_mtf)
      short_name += " [" + TimeframeLabel(g_calc_tf) + "]";
   IndicatorShortName(short_name);
   IndicatorDigits(_Digits);

   ObjectsDeleteAll(0, HUD_PFX);
   if(InpShowPanel)
      EnsureHudLayout(true);

   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, HUD_PFX);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Chart event handler (keeps right/bottom-anchored HUD aligned)    |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE && InpShowPanel)
   {
      EnsureHudLayout(true);
      ChartRedraw(0);
   }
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
   if(!g_styles_applied)
   {
      ApplyPlotStyles();
      g_styles_applied = true;
   }

   if(rates_total < 2)
      return(0);

   //==================================================================
   // PATH A: MULTI-TIMEFRAME (MTF) OVERLAY MODE
   //==================================================================
   if(g_use_mtf)
   {
      int htf_sec   = PeriodSeconds(g_calc_tf);
      int chart_sec = PeriodSeconds((ENUM_TIMEFRAMES)_Period);
      if(htf_sec <= 0 || chart_sec <= 0)
         return(0);

      int span_bars = (int)(((long)(time[0] - time[rates_total - 1])) / htf_sec) + InpP + InpQ + 32;
      int avail_htf = iBars(_Symbol, g_calc_tf);
      if(avail_htf < InpP + InpQ - 1)
         return(0);

      int req_htf = MathMin(avail_htf, MathMax(span_bars, InpP + InpQ + 64));
      MqlRates htf_rates[];
      ArraySetAsSeries(htf_rates, false);
      int copied = CopyRates(_Symbol, g_calc_tf, 0, req_htf, htf_rates);
      if(copied < InpP + InpQ - 1)
         return(0);

      double htf_sl[], htf_ss[], htf_dir[], htf_atr[];
      if(!ComputeCKSOnRates(htf_rates, copied, htf_sl, htf_ss, htf_dir, htf_atr))
         return(0);

      int start_pos = 0;
      if(prev_calculated > 0 && prev_calculated <= rates_total && time[rates_total - 1] == g_first_bar_time)
      {
         int ratio = MathMax(2, (htf_sec / chart_sec) + 2);
         start_pos = MathMax(0, prev_calculated - ratio * 2);
      }
      else
      {
         g_first_bar_time = time[rates_total - 1];
      }

      if(ArraySize(g_atr) < rates_total)
      {
         if(ArrayResize(g_atr, rates_total, 1000) < rates_total)
            return(0);
      }

      // Monotonic pointer into chronological htf_rates[]
      int h_idx = 0;
      datetime start_t = time[rates_total - 1 - start_pos];
      while(h_idx + 1 < copied && htf_rates[h_idx + 1].time <= start_t)
         h_idx++;

      for(int pos = start_pos; pos < rates_total && !IsStopped(); pos++)
      {
         int s = rates_total - 1 - pos;
         datetime bt = time[s];

         while(h_idx + 1 < copied && htf_rates[h_idx + 1].time <= bt)
            h_idx++;

         int use_idx = (InpNonRepaint ? (h_idx - 1) : h_idx);
         if(use_idx < g_draw_begin || use_idx >= copied || htf_rates[use_idx].time > bt)
         {
            bufFillA[s]     = EMPTY_VALUE;
            bufFillB[s]     = EMPTY_VALUE;
            bufStopLong[s]  = EMPTY_VALUE;
            bufStopShort[s] = EMPTY_VALUE;
            bufBullArrow[s] = EMPTY_VALUE;
            bufBearArrow[s] = EMPTY_VALUE;
            bufTrendDir[s]  = 0.0;
            bufFlipSig[s]   = 0.0;
            g_atr[pos]      = 0.0;
            continue;
         }

         double sl  = htf_sl[use_idx];
         double ss  = htf_ss[use_idx];
         double dir = htf_dir[use_idx];
         double atr = htf_atr[use_idx];

         bufStopLong[s]  = sl;
         bufStopShort[s] = ss;
         bufTrendDir[s]  = dir;
         g_atr[pos]      = atr;

         double prev_dir = (pos > 0 ? bufTrendDir[s + 1] : 0.0);
         double sig = 0.0;
         if(dir > 0.0 && prev_dir < 0.0)
            sig = 1.0;
         else if(dir < 0.0 && prev_dir > 0.0)
            sig = -1.0;
         bufFlipSig[s] = sig;

         WriteVisualPlots(s, sl, ss, dir, sig, low[s], high[s], atr);
      }

      if(IsStopped())
         return(0);

      // Alert seeding / firing on confirmed closed bar (series index 1)
      if(prev_calculated == 0)
         g_last_alert_bar_time = time[1];
      else if(bufFlipSig[1] != 0.0)
         FireFlipAlerts(bufFlipSig[1], time[1], close[1], bufStopLong[1], bufStopShort[1]);

      int hud_s   = (InpNonRepaint ? 1 : 0);
      int hud_pos = rates_total - 1 - hud_s;
      if(hud_pos >= 0 && hud_pos < ArraySize(g_atr))
         UpdateHudValues(close[0], bufStopLong[hud_s], bufStopShort[hud_s],
                         bufTrendDir[hud_s], g_atr[hud_pos]);

      return(rates_total);
   }

   //==================================================================
   // PATH B: NATIVE TIMEFRAME (INCREMENTAL TV-EXACT ENGINE)
   //==================================================================
   if(rates_total < InpP + InpQ - 1)
   {
      if(!g_insufficient_warned)
      {
         Print("Chande Kroll Stop Warning: Insufficient history. Required bars: ",
               InpP + InpQ - 1, ", available: ", rates_total);
         g_insufficient_warned = true;
      }
      return(0);
   }

   int prev_arr_size = ArraySize(g_atr);
   bool full_rebuild = (prev_calculated <= 0 ||
                        prev_calculated > rates_total ||
                        prev_arr_size < prev_calculated ||
                        time[rates_total - 1] != g_first_bar_time);

   if(prev_arr_size < rates_total)
   {
      if(ArrayResize(g_fh,  rates_total, 1000) < rates_total ||
         ArrayResize(g_fl,  rates_total, 1000) < rates_total ||
         ArrayResize(g_atr, rates_total, 1000) < rates_total)
         return(0);
   }

   int start_atr, start_fs, start_final;
   if(full_rebuild)
   {
      g_first_bar_time = time[rates_total - 1];
      for(int pos = 0; pos < g_draw_begin; pos++)
      {
         int s = rates_total - 1 - pos;
         bufFillA[s]     = EMPTY_VALUE;
         bufFillB[s]     = EMPTY_VALUE;
         bufStopLong[s]  = EMPTY_VALUE;
         bufStopShort[s] = EMPTY_VALUE;
         bufBullArrow[s] = EMPTY_VALUE;
         bufBearArrow[s] = EMPTY_VALUE;
         bufTrendDir[s]  = 0.0;
         bufFlipSig[s]   = 0.0;
      }
      for(int pos = 0; pos < g_fs_begin; pos++)
      {
         g_fh[pos] = 0.0;
         g_fl[pos] = 0.0;
      }
      start_atr   = 0;
      start_fs    = g_fs_begin;
      start_final = g_draw_begin;
   }
   else
   {
      int base_pos = prev_calculated - 1;
      start_atr   = (base_pos < 0)            ? 0            : base_pos;
      start_fs    = (base_pos < g_fs_begin)   ? g_fs_begin   : base_pos;
      start_final = (base_pos < g_draw_begin) ? g_draw_begin : base_pos;
   }

   // 1. Wilder RMA ATR (TradingView exact)
   for(int pos = start_atr; pos < rates_total && !IsStopped(); pos++)
   {
      int s = rates_total - 1 - pos;
      double tr_val;
      if(pos == 0)
         tr_val = high[s] - low[s];
      else
         tr_val = MathMax(high[s], close[s + 1]) - MathMin(low[s], close[s + 1]);

      if(pos < g_atr_seed)
      {
         g_atr[pos] = 0.0;
      }
      else if(pos == g_atr_seed)
      {
         double sum_tr = 0.0;
         for(int k = 0; k < InpP; k++)
         {
            int sk = rates_total - 1 - k;
            if(k == 0) sum_tr += (high[sk] - low[sk]);
            else sum_tr += (MathMax(high[sk], close[sk + 1]) - MathMin(low[sk], close[sk + 1]));
         }
         g_atr[pos] = sum_tr / (double)InpP;
      }
      else
      {
         g_atr[pos] = (g_atr[pos - 1] * (InpP - 1.0) + tr_val) / (double)InpP;
      }
   }

   // 2. First High / Low Stops
   for(int pos = start_fs; pos < rates_total && !IsStopped(); pos++)
   {
      int s = rates_total - 1 - pos;
      double hh = high[s];
      double ll = low[s];
      for(int j = 0; j < InpP; j++)
      {
         double hj = high[s + j];
         double lj = low[s + j];
         if(hj > hh) hh = hj;
         if(lj < ll) ll = lj;
      }
      g_fh[pos] = hh - InpX * g_atr[pos];
      g_fl[pos] = ll + InpX * g_atr[pos];
   }

   // 3. Final Stop Long / Stop Short, Regime & Visual Plots
   for(int pos = start_final; pos < rates_total && !IsStopped(); pos++)
   {
      int s = rates_total - 1 - pos;
      double stop_s = g_fh[pos];
      double stop_l = g_fl[pos];
      for(int j = 0; j < InpQ; j++)
      {
         if(g_fh[pos - j] > stop_s) stop_s = g_fh[pos - j];
         if(g_fl[pos - j] < stop_l) stop_l = g_fl[pos - j];
      }

      bufStopShort[s] = stop_s;
      bufStopLong[s]  = stop_l;

      double prev_dir = (pos > g_draw_begin ? bufTrendDir[s + 1] : 0.0);
      double cur_dir  = prev_dir;
      if(close[s] > stop_s)
         cur_dir = 1.0;
      else if(close[s] < stop_l)
         cur_dir = -1.0;
      else if(cur_dir == 0.0)
         cur_dir = (close[s] >= 0.5 * (stop_l + stop_s) ? 1.0 : -1.0);

      bufTrendDir[s] = cur_dir;

      double sig = 0.0;
      if(cur_dir > 0.0 && prev_dir < 0.0)
         sig = 1.0;
      else if(cur_dir < 0.0 && prev_dir > 0.0)
         sig = -1.0;
      bufFlipSig[s] = sig;

      WriteVisualPlots(s, stop_l, stop_s, cur_dir, sig, low[s], high[s], g_atr[pos]);
   }

   if(IsStopped())
      return(0);

   // Non-Repaint Option: blank ONLY forming bar (series index 0)
   if(InpNonRepaint)
   {
      bufFillA[0]     = EMPTY_VALUE;
      bufFillB[0]     = EMPTY_VALUE;
      bufStopLong[0]  = EMPTY_VALUE;
      bufStopShort[0] = EMPTY_VALUE;
      bufBullArrow[0] = EMPTY_VALUE;
      bufBearArrow[0] = EMPTY_VALUE;
      bufFlipSig[0]   = 0.0;
   }

   // Alert seeding / firing on confirmed closed bar (series index 1)
   if(prev_calculated == 0)
      g_last_alert_bar_time = time[1];
   else if(rates_total - 2 >= g_draw_begin && bufFlipSig[1] != 0.0)
      FireFlipAlerts(bufFlipSig[1], time[1], close[1], bufStopLong[1], bufStopShort[1]);

   // Refresh HUD Panel
   int hud_s   = (InpNonRepaint ? 1 : 0);
   int hud_pos = rates_total - 1 - hud_s;
   if(hud_pos >= g_draw_begin)
      UpdateHudValues(close[0], bufStopLong[hud_s], bufStopShort[hud_s],
                      bufTrendDir[hud_s], g_atr[hud_pos]);

   return(rates_total);
}
//+------------------------------------------------------------------+
