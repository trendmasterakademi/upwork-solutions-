//+------------------------------------------------------------------+
//|                                         algoteknik_Tick_Chart.mq5 |
//|                                  Copyright 2026, algoteknik      |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     "1.0"
#property description "Institutional Multi-Mode Real-Time Tick Chart Engine with Zero-Latency CCanvas Rendering, Spread Ribbon & Telemetry HUD"
#property indicator_chart_window
#property indicator_plots 0

#include <Canvas\Canvas.mqh>

#define IND_VERSION      "1.0"
#define IND_PREFIX       "atck_"
#define TICK_BUFFER_CAP  1000

//--- Chart Display Mode
enum ENUM_TICK_CHART_MODE
{
   MODE_TICK_FLOW    = 0, // Saf Tick Akisi (Ask & Bid Cizgisi + Spread Seridi)
   MODE_TICK_CANDLES = 1, // Tick Mumlari (Hacim/Tick Bazli Barlar)
   MODE_MID_PRICE    = 2  // Mid-Price & Volatilite Kanallari (Z-Score)
};

//+------------------------------------------------------------------+
//| INPUT PARAMETERS                                                 |
//+------------------------------------------------------------------+

input group "=== Chart Display Engine ==="
input bool                 InpHideNativeChart  = true;              // Hide Native MT5 Candles/Bars
input ENUM_TICK_CHART_MODE InpDefaultMode      = MODE_TICK_FLOW;    // Default Chart Mode
input int                  InpTickHistory      = 300;               // Visible Ticks Window (Default: 300)
input int                  InpCandleTickSize   = 25;                // Ticks per Candle (for Candle Mode)

input group "=== Technical & Volatility Overlays ==="
input bool                 InpShowMeanLine     = true;              // Show Rolling Mean Line (Adil Fiyat)
input bool                 InpShowZScoreBands  = true;              // Show Z-Score Volatility Bands
input int                  InpRollingPeriod    = 80;                // Rolling Tick Calculation Period
input double               InpZScoreMultiplier = 2.0;               // Z-Score Band Multiplier (Sigma)
input bool                 InpShowHighLow      = true;              // Show Visible Window High/Low Tags

input group "=== Color Palette & Styling ==="
input color                InpColorBg          = C'14,16,22';       // Canvas Background Color (Onyx)
input color                InpColorBid         = C'0,215,255';      // Bid Line Color (Bright Cyan)
input color                InpColorAsk         = C'255,90,100';     // Ask Line Color (Coral Red)
input color                InpColorSpreadRibbon= C'255,185,0';      // Spread Ribbon Tint (Gold)
input color                InpColorBullCandle  = C'46,204,113';     // Bullish Candle Color (Emerald Green)
input color                InpColorBearCandle  = C'231,76,60';      // Bearish Candle Color (Ruby Red)

input group "=== Telemetry HUD & Interactive Toolbar ==="
input bool                 InpShowTelemetryHUD = true;              // Show Bloomberg-Style Telemetry HUD
input bool                 InpShowToolbar      = true;              // Show Interactive On-Chart Toolbar
input double               InpSpreadWarningUSD = 0.20;              // Spread Alert Threshold ($ USD)

//+------------------------------------------------------------------+
//| INTERNAL STRUCTURES & STATE                                      |
//+------------------------------------------------------------------+

struct STickData
{
   datetime time;
   double   bid;
   double   ask;
   double   mid;
   double   spread;
};

//--- Canvas & Layout State
CCanvas              g_canvas;
bool                 g_canvas_initialized = false;
int                  g_chart_width        = 0;
int                  g_chart_height       = 0;
string               g_canvas_name        = "";

//--- Interactive Runtime State (Can be toggled via toolbar)
ENUM_TICK_CHART_MODE g_current_mode;
bool                 g_show_bands;
bool                 g_show_hud;

//--- Tick Ring Buffer
STickData            g_ticks[];
int                  g_tick_count         = 0;

//--- Rolling Metrics
double               g_rolling_mean       = 0.0;
double               g_rolling_std        = 0.0;
double               g_current_zscore     = 0.0;
double               g_tick_velocity      = 0.0; // Ticks per second (last 5s)

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- Input parameters validation (MQLPASS §3)
   if(InpTickHistory < 10 || InpCandleTickSize < 2 || InpRollingPeriod < 5 || InpZScoreMultiplier <= 0.0)
   {
      Print("[algoteknik ERROR] Invalid indicator input parameters.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   //--- Object sweep (MQLPASS §1 & §3)
   g_canvas_name = IND_PREFIX + "Canvas";
   ObjectsDeleteAll(0, IND_PREFIX);

   //--- Initialize State from inputs
   g_current_mode = InpDefaultMode;
   g_show_bands   = InpShowZScoreBands;
   g_show_hud     = InpShowTelemetryHUD;

   //--- Allocate tick ring buffer with reserve capacity (MQLPASS §3)
   ArrayResize(g_ticks, TICK_BUFFER_CAP, 1000);
   g_tick_count = 0;

   //--- Apply Clean Chart Template if requested
   if(InpHideNativeChart)
   {
      ApplyCleanChartTemplate();
   }

   //--- Setup Canvas
   InitCanvas();

   //--- Setup Interactive Toolbar
   if(InpShowToolbar)
   {
      CreateToolbar();
   }

   //--- Pre-populate buffer with initial ticks if available
   MqlTick last_ticks[];
   int copied = CopyTicks(_Symbol, last_ticks, COPY_TICKS_ALL, 0, InpTickHistory);
   if(copied > 0)
   {
      for(int i = 0; i < copied; i++)
      {
         double mid = (last_ticks[i].ask + last_ticks[i].bid) * 0.5;
         double sp  = last_ticks[i].ask - last_ticks[i].bid;
         PushTick(last_ticks[i].time, last_ticks[i].bid, last_ticks[i].ask, mid, sp);
      }
      CalculateMetrics();
   }

   Print("[algoteknik] Tick Chart Engine v", IND_VERSION, " initialized successfully.");
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   //--- Destroy Canvas
   if(g_canvas_initialized)
   {
      g_canvas.Destroy();
      g_canvas_initialized = false;
   }

   //--- Clean Sweep all indicator objects (MQLPASS §3)
   ObjectsDeleteAll(0, IND_PREFIX);

   //--- Restore Chart if it was hidden
   if(InpHideNativeChart)
   {
      ChartSetInteger(0, CHART_MODE, CHART_CANDLES);
      ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, true);
      ChartSetInteger(0, CHART_SHOW_DATE_SCALE, true);
      ChartSetInteger(0, CHART_SHOW_GRID, true);
      ChartSetInteger(0, CHART_COLOR_CHART_LINE, clrSilver);
      ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, C'46,204,113');
      ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, C'231,76,60');
      ChartSetInteger(0, CHART_COLOR_CHART_UP, C'46,204,113');
      ChartSetInteger(0, CHART_COLOR_CHART_DOWN, C'231,76,60');
   }
   ChartRedraw(0);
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
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick)) return(rates_total);

   double sp  = tick.ask - tick.bid;
   double mid = (tick.ask + tick.bid) * 0.5;

   //--- Push Tick to Rolling Ring Buffer
   PushTick(tick.time, tick.bid, tick.ask, mid, sp);

   //--- Recalculate Statistics
   CalculateMetrics();

   //--- Render Canvas Frame
   RenderInterface(tick);

   return(rates_total);
}

//+------------------------------------------------------------------+
//| Chart event handler (Resize, Clicks, Toolbar Interactions)       |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   //--- Chart Resize Event
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      InitCanvas();
      if(InpShowToolbar)
      {
         UpdateToolbarPositions();
      }
      MqlTick tick;
      if(SymbolInfoTick(_Symbol, tick))
      {
         RenderInterface(tick);
      }
   }
   //--- Interactive Toolbar Click Handling
   else if(id == CHARTEVENT_OBJECT_CLICK)
   {
      if(sparam == IND_PREFIX + "Btn_Mode")
      {
         // Cycle through modes: FLOW -> CANDLES -> MID -> FLOW
         if(g_current_mode == MODE_TICK_FLOW) g_current_mode = MODE_TICK_CANDLES;
         else if(g_current_mode == MODE_TICK_CANDLES) g_current_mode = MODE_MID_PRICE;
         else g_current_mode = MODE_TICK_FLOW;

         UpdateToolbarLabels();
         ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      }
      else if(sparam == IND_PREFIX + "Btn_Bands")
      {
         g_show_bands = !g_show_bands;
         UpdateToolbarLabels();
         ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      }
      else if(sparam == IND_PREFIX + "Btn_Hud")
      {
         g_show_hud = !g_show_hud;
         UpdateToolbarLabels();
         ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      }

      MqlTick tick;
      if(SymbolInfoTick(_Symbol, tick))
      {
         RenderInterface(tick);
      }
   }
}

//+------------------------------------------------------------------+
//| Push Tick into Circular Buffer                                   |
//+------------------------------------------------------------------+
void PushTick(datetime t, double bid, double ask, double mid, double spread)
{
   if(g_tick_count < TICK_BUFFER_CAP)
   {
      g_ticks[g_tick_count].time   = t;
      g_ticks[g_tick_count].bid    = bid;
      g_ticks[g_tick_count].ask    = ask;
      g_ticks[g_tick_count].mid    = mid;
      g_ticks[g_tick_count].spread = spread;
      g_tick_count++;
   }
   else
   {
      for(int i = 0; i < TICK_BUFFER_CAP - 1; i++)
      {
         g_ticks[i] = g_ticks[i + 1];
      }
      g_ticks[TICK_BUFFER_CAP - 1].time   = t;
      g_ticks[TICK_BUFFER_CAP - 1].bid    = bid;
      g_ticks[TICK_BUFFER_CAP - 1].ask    = ask;
      g_ticks[TICK_BUFFER_CAP - 1].mid    = mid;
      g_ticks[TICK_BUFFER_CAP - 1].spread = spread;
   }
}

//+------------------------------------------------------------------+
//| Calculate Metrics (Mean, Volatility, Z-Score, Velocity)          |
//+------------------------------------------------------------------+
void CalculateMetrics()
{
   int period = InpRollingPeriod;
   if(g_tick_count < period) period = g_tick_count;
   if(period < 5) return;

   int start_idx = g_tick_count - period;
   double sum = 0.0;
   for(int i = start_idx; i < g_tick_count; i++)
   {
      sum += g_ticks[i].mid;
   }
   g_rolling_mean = sum / (double)period;

   double variance_sum = 0.0;
   for(int i = start_idx; i < g_tick_count; i++)
   {
      double diff = g_ticks[i].mid - g_rolling_mean;
      variance_sum += (diff * diff);
   }

   double variance = variance_sum / (double)(period - 1);
   g_rolling_std = MathSqrt(variance);

   // Zero divide protection (MQLPASS §3)
   double min_std = (_Point > 0.0) ? _Point : 0.01;
   if(g_rolling_std < min_std) g_rolling_std = min_std;

   double latest_mid = g_ticks[g_tick_count - 1].mid;
   g_current_zscore = (latest_mid - g_rolling_mean) / g_rolling_std;

   // Tick velocity: count ticks in the last 5 seconds
   datetime cur_time = g_ticks[g_tick_count - 1].time;
   int ticks_in_5s = 0;
   for(int i = g_tick_count - 1; i >= 0; i--)
   {
      if((cur_time - g_ticks[i].time) <= 5)
      {
         ticks_in_5s++;
      }
      else break;
   }
   g_tick_velocity = (double)ticks_in_5s / 5.0;
}

//+------------------------------------------------------------------+
//| Apply Clean Chart Template                                       |
//+------------------------------------------------------------------+
void ApplyCleanChartTemplate()
{
   ChartSetInteger(0, CHART_MODE, CHART_LINE);
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, true);
   ChartSetInteger(0, CHART_SHOW_DATE_SCALE, false);
   ChartSetInteger(0, CHART_SHOW_GRID, false);
   ChartSetInteger(0, CHART_COLOR_BACKGROUND, InpColorBg);
   ChartSetInteger(0, CHART_COLOR_CHART_LINE, clrNONE);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, clrNONE);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, clrNONE);
   ChartSetInteger(0, CHART_COLOR_CHART_UP, clrNONE);
   ChartSetInteger(0, CHART_COLOR_CHART_DOWN, clrNONE);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Initialize CCanvas Graphics Engine                               |
//+------------------------------------------------------------------+
void InitCanvas()
{
   g_chart_width  = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   g_chart_height = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);

   if(g_chart_width <= 100 || g_chart_height <= 100) return;

   if(g_canvas_initialized)
   {
      g_canvas.Destroy();
      g_canvas_initialized = false;
   }

   // Attach DirectX bitmap label to chart origin (MQLPASS §11)
   if(g_canvas.CreateBitmapLabel(0, 0, g_canvas_name, 0, 0, g_chart_width, g_chart_height, COLOR_FORMAT_ARGB_NORMALIZE))
   {
      ObjectSetInteger(0, g_canvas_name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, g_canvas_name, OBJPROP_XDISTANCE, 0);
      ObjectSetInteger(0, g_canvas_name, OBJPROP_YDISTANCE, 0);
      ObjectSetInteger(0, g_canvas_name, OBJPROP_SELECTABLE, false);
      g_canvas_initialized = true;
   }
}

//+------------------------------------------------------------------+
//| Create Interactive Toolbar Buttons                               |
//+------------------------------------------------------------------+
void CreateToolbar()
{
   int btn_w = 95;
   int btn_h = 24;
   int start_x = 20;
   int y = 46;

   CreateButton(IND_PREFIX + "Btn_Mode",  start_x, y, btn_w, btn_h, "MODE: FLOW");
   CreateButton(IND_PREFIX + "Btn_Bands", start_x + (btn_w + 6), y, btn_w, btn_h, "BANDS: ON");
   CreateButton(IND_PREFIX + "Btn_Hud",   start_x + (btn_w + 6) * 2, y, btn_w, btn_h, "HUD: ON");

   UpdateToolbarLabels();
}

//+------------------------------------------------------------------+
//| Helper to create standard MT5 Button                             |
//+------------------------------------------------------------------+
void CreateButton(string name, int x, int y, int w, int h, string text)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
   }
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString(0,  name, OBJPROP_TEXT, text);
   ObjectSetString(0,  name, OBJPROP_FONT, "Trebuchet MS");
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrWhite);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, C'28,35,50');
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, C'45,60,85');
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
}

//+------------------------------------------------------------------+
//| Update Toolbar Labels and Colors                                 |
//+------------------------------------------------------------------+
void UpdateToolbarLabels()
{
   string mode_str = "MODE: FLOW";
   if(g_current_mode == MODE_TICK_CANDLES) mode_str = "MODE: CANDLE";
   else if(g_current_mode == MODE_MID_PRICE) mode_str = "MODE: MID";

   ObjectSetString(0, IND_PREFIX + "Btn_Mode", OBJPROP_TEXT, mode_str);
   ObjectSetString(0, IND_PREFIX + "Btn_Bands", OBJPROP_TEXT, g_show_bands ? "BANDS: ON" : "BANDS: OFF");
   ObjectSetString(0, IND_PREFIX + "Btn_Hud", OBJPROP_TEXT, g_show_hud ? "HUD: ON" : "HUD: OFF");

   ObjectSetInteger(0, IND_PREFIX + "Btn_Bands", OBJPROP_COLOR, g_show_bands ? C'46,204,113' : C'140,150,165');
   ObjectSetInteger(0, IND_PREFIX + "Btn_Hud", OBJPROP_COLOR, g_show_hud ? C'46,204,113' : C'140,150,165');
}

//+------------------------------------------------------------------+
//| Update Toolbar Positions on Resize                               |
//+------------------------------------------------------------------+
void UpdateToolbarPositions()
{
   int btn_w = 95;
   int start_x = 20;
   int y = 46;

   ObjectSetInteger(0, IND_PREFIX + "Btn_Mode",  OBJPROP_XDISTANCE, start_x);
   ObjectSetInteger(0, IND_PREFIX + "Btn_Bands", OBJPROP_XDISTANCE, start_x + (btn_w + 6));
   ObjectSetInteger(0, IND_PREFIX + "Btn_Hud",   OBJPROP_XDISTANCE, start_x + (btn_w + 6) * 2);
}

//+------------------------------------------------------------------+
//| Render Live Tick Interface                                       |
//+------------------------------------------------------------------+
void RenderInterface(const MqlTick &tick)
{
   if(!g_canvas_initialized) return;

   //--- Background Fill
   g_canvas.Erase(ColorToARGB(InpColorBg, 255));

   int w = g_chart_width;
   int h = g_chart_height;

   //--- Chart area layout
   int chart_x1 = 20;
   int chart_x2 = g_show_hud ? (w - 270) : (w - 20);
   int chart_y1 = InpShowToolbar ? 80 : 50;
   int chart_y2 = h - 35;

   if(chart_x2 <= chart_x1 + 100 || chart_y2 <= chart_y1 + 100)
   {
      g_canvas.Update();
      return;
   }

   //--- Header Banner
   g_canvas.FontSet("Trebuchet MS", -140);
   g_canvas.TextOut(20, 14, "algoteknik  TICK CHART PRO", ColorToARGB(C'255,185,0', 255));

   g_canvas.FontSet("Consolas", -110);
   string sub_title = _Symbol + "  •  TICK ENGINE  •  SPREAD: " + DoubleToString(tick.ask - tick.bid, 2) + " $";
   g_canvas.TextOut(265, 17, sub_title, ColorToARGB(C'160,175,200', 255));

   //--- Determine Visible Ticks Bounds
   int visible_ticks = InpTickHistory;
   if(visible_ticks > g_tick_count) visible_ticks = g_tick_count;
   if(visible_ticks < 2)
   {
      g_canvas.Update();
      return;
   }

   int start_tick = g_tick_count - visible_ticks;
   double min_p = g_ticks[start_tick].bid;
   double max_p = g_ticks[start_tick].ask;

   for(int i = start_tick; i < g_tick_count; i++)
   {
      if(g_ticks[i].bid < min_p) min_p = g_ticks[i].bid;
      if(g_ticks[i].ask > max_p) max_p = g_ticks[i].ask;
   }

   // Include Z-Score bands in min/max if active
   if(g_show_bands && g_rolling_std > 0.0)
   {
      double up_b = g_rolling_mean + (InpZScoreMultiplier * g_rolling_std);
      double dn_b = g_rolling_mean - (InpZScoreMultiplier * g_rolling_std);
      if(up_b > max_p) max_p = up_b;
      if(dn_b < min_p) min_p = dn_b;
   }

   double range = max_p - min_p;
   if(range < 0.10) range = 0.10;
   min_p -= (range * 0.08);
   max_p += (range * 0.08);
   range = max_p - min_p;

   //--- Draw Main Chart Border & Grid
   g_canvas.FillRectangle(chart_x1, chart_y1, chart_x2, chart_y2, ColorToARGB(C'18,22,30', 255));
   g_canvas.Line(chart_x1, chart_y1, chart_x2, chart_y1, ColorToARGB(C'35,45,60', 255));
   g_canvas.Line(chart_x1, chart_y2, chart_x2, chart_y2, ColorToARGB(C'35,45,60', 255));
   g_canvas.Line(chart_x1, chart_y1, chart_x1, chart_y2, ColorToARGB(C'35,45,60', 255));
   g_canvas.Line(chart_x2, chart_y1, chart_x2, chart_y2, ColorToARGB(C'35,45,60', 255));

   // Grid lines (5 horizontal levels)
   g_canvas.FontSet("Consolas", -90);
   for(int g = 1; g <= 4; g++)
   {
      int gy = chart_y1 + (int)((chart_y2 - chart_y1) * (g / 5.0));
      g_canvas.Line(chart_x1 + 1, gy, chart_x2 - 1, gy, ColorToARGB(C'25,32,45', 255));
      double g_price = max_p - (range * (g / 5.0));
      g_canvas.TextOut(chart_x1 + 6, gy - 12, DoubleToString(g_price, 2), ColorToARGB(C'80,95,120', 255));
      g_canvas.TextOut(chart_x2 - 55, gy - 12, DoubleToString(g_price, 2), ColorToARGB(C'80,95,120', 255));
   }

   //--- Draw Rolling Mean Line & Z-Score Volatility Bands
   if(InpShowMeanLine && g_rolling_mean >= min_p && g_rolling_mean <= max_p)
   {
      int mean_y = chart_y2 - (int)(((g_rolling_mean - min_p) / range) * (chart_y2 - chart_y1));
      g_canvas.Line(chart_x1, mean_y, chart_x2, mean_y, ColorToARGB(C'70,90,120', 200));
      g_canvas.TextOut(chart_x2 - 95, mean_y - 12, "MEAN " + DoubleToString(g_rolling_mean, 2), ColorToARGB(C'110,130,160', 255));
   }

   if(g_show_bands && g_rolling_std > 0.0)
   {
      double upper_band = g_rolling_mean + (InpZScoreMultiplier * g_rolling_std);
      double lower_band = g_rolling_mean - (InpZScoreMultiplier * g_rolling_std);

      if(upper_band >= min_p && upper_band <= max_p)
      {
         int upper_y = chart_y2 - (int)(((upper_band - min_p) / range) * (chart_y2 - chart_y1));
         g_canvas.Line(chart_x1, upper_y, chart_x2, upper_y, ColorToARGB(C'231,76,60', 160));
         g_canvas.TextOut(chart_x2 - 110, upper_y - 12, "+Z (" + DoubleToString(InpZScoreMultiplier, 1) + "σ)", ColorToARGB(C'231,76,60', 220));
      }

      if(lower_band >= min_p && lower_band <= max_p)
      {
         int lower_y = chart_y2 - (int)(((lower_band - min_p) / range) * (chart_y2 - chart_y1));
         g_canvas.Line(chart_x1, lower_y, chart_x2, lower_y, ColorToARGB(C'46,204,113', 160));
         g_canvas.TextOut(chart_x2 - 110, lower_y - 12, "-Z (" + DoubleToString(InpZScoreMultiplier, 1) + "σ)", ColorToARGB(C'46,204,113', 220));
      }
   }

   //--- High / Low Watermark Tags
   if(InpShowHighLow)
   {
      double vis_high = g_ticks[start_tick].ask;
      double vis_low  = g_ticks[start_tick].bid;
      for(int i = start_tick; i < g_tick_count; i++)
      {
         if(g_ticks[i].ask > vis_high) vis_high = g_ticks[i].ask;
         if(g_ticks[i].bid < vis_low)  vis_low  = g_ticks[i].bid;
      }
      int hy = chart_y2 - (int)(((vis_high - min_p) / range) * (chart_y2 - chart_y1));
      int ly = chart_y2 - (int)(((vis_low - min_p) / range) * (chart_y2 - chart_y1));

      g_canvas.Line(chart_x1, hy, chart_x2, hy, ColorToARGB(C'243,156,18', 120));
      g_canvas.TextOut(chart_x1 + 80, hy - 12, "HIGH: " + DoubleToString(vis_high, 2), ColorToARGB(C'243,156,18', 220));

      g_canvas.Line(chart_x1, ly, chart_x2, ly, ColorToARGB(C'52,152,219', 120));
      g_canvas.TextOut(chart_x1 + 80, ly - 12, "LOW: " + DoubleToString(vis_low, 2), ColorToARGB(C'52,152,219', 220));
   }

   //--- Mode 1: Streaming Tick Flow
   if(g_current_mode == MODE_TICK_FLOW)
   {
      double x_step = (double)(chart_x2 - chart_x1 - 10) / (double)(visible_ticks - 1);
      int prev_bid_x = 0, prev_bid_y = 0;
      int prev_ask_x = 0, prev_ask_y = 0;

      for(int i = 0; i < visible_ticks; i++)
      {
         int idx = start_tick + i;
         int cur_x = chart_x1 + 5 + (int)(i * x_step);

         int cur_bid_y = chart_y2 - (int)(((g_ticks[idx].bid - min_p) / range) * (chart_y2 - chart_y1));
         int cur_ask_y = chart_y2 - (int)(((g_ticks[idx].ask - min_p) / range) * (chart_y2 - chart_y1));

         if(cur_bid_y < chart_y1) cur_bid_y = chart_y1;
         if(cur_bid_y > chart_y2) cur_bid_y = chart_y2;
         if(cur_ask_y < chart_y1) cur_ask_y = chart_y1;
         if(cur_ask_y > chart_y2) cur_ask_y = chart_y2;

         // Spread Ribbon
         g_canvas.LineVertical(cur_x, cur_ask_y, cur_bid_y, ColorToARGB(InpColorSpreadRibbon, 45));

         if(i > 0)
         {
            g_canvas.Line(prev_bid_x, prev_bid_y, cur_x, cur_bid_y, ColorToARGB(InpColorBid, 255));
            g_canvas.Line(prev_ask_x, prev_ask_y, cur_x, cur_ask_y, ColorToARGB(InpColorAsk, 255));
         }

         prev_bid_x = cur_x;
         prev_bid_y = cur_bid_y;
         prev_ask_x = cur_x;
         prev_ask_y = cur_ask_y;
      }

      // Latest Price Callout Badge
      g_canvas.FillRectangle(prev_bid_x - 50, prev_bid_y - 10, prev_bid_x + 5, prev_bid_y + 10, ColorToARGB(InpColorBid, 220));
      g_canvas.FontSet("Consolas", -90);
      g_canvas.TextOut(prev_bid_x - 46, prev_bid_y - 6, DoubleToString(tick.bid, 2), ColorToARGB(C'0,0,0', 255));
   }
   //--- Mode 2: Tick Candles
   else if(g_current_mode == MODE_TICK_CANDLES)
   {
      int candle_ticks = InpCandleTickSize;
      if(candle_ticks < 5) candle_ticks = 5;
      int num_candles = visible_ticks / candle_ticks;
      if(num_candles > 0)
      {
         double c_width = (double)(chart_x2 - chart_x1 - 20) / (double)num_candles;
         int body_w = (int)(c_width * 0.7);
         if(body_w < 3) body_w = 3;

         for(int c = 0; c < num_candles; c++)
         {
            int c_start = start_tick + (c * candle_ticks);
            double o = g_ticks[c_start].mid;
            double h_val = o;
            double l_val = o;
            double cl = g_ticks[c_start + candle_ticks - 1].mid;

            for(int k = 0; k < candle_ticks; k++)
            {
               double m = g_ticks[c_start + k].mid;
               if(m > h_val) h_val = m;
               if(m < l_val) l_val = m;
            }

            int cx = chart_x1 + 10 + (int)(c * c_width);
            int oy = chart_y2 - (int)(((o - min_p) / range) * (chart_y2 - chart_y1));
            int cy = chart_y2 - (int)(((cl - min_p) / range) * (chart_y2 - chart_y1));
            int hy = chart_y2 - (int)(((h_val - min_p) / range) * (chart_y2 - chart_y1));
            int ly = chart_y2 - (int)(((l_val - min_p) / range) * (chart_y2 - chart_y1));

            uint wick_clr = (cl >= o) ? ColorToARGB(InpColorBullCandle, 255) : ColorToARGB(InpColorBearCandle, 255);
            g_canvas.LineVertical(cx + (body_w / 2), hy, ly, wick_clr);

            int b_top = MathMin(oy, cy);
            int b_bot = MathMax(oy, cy);
            if(b_bot - b_top < 2) b_bot = b_top + 2;

            g_canvas.FillRectangle(cx, b_top, cx + body_w, b_bot, wick_clr);
         }
      }
   }
   //--- Mode 3: Mid Price Curve
   else if(g_current_mode == MODE_MID_PRICE)
   {
      double x_step = (double)(chart_x2 - chart_x1 - 10) / (double)(visible_ticks - 1);
      int prev_mid_x = 0, prev_mid_y = 0;

      for(int i = 0; i < visible_ticks; i++)
      {
         int idx = start_tick + i;
         int cur_x = chart_x1 + 5 + (int)(i * x_step);
         int cur_mid_y = chart_y2 - (int)(((g_ticks[idx].mid - min_p) / range) * (chart_y2 - chart_y1));

         if(i > 0)
         {
            g_canvas.Line(prev_mid_x, prev_mid_y, cur_x, cur_mid_y, ColorToARGB(C'255,185,0', 255));
         }
         prev_mid_x = cur_x;
         prev_mid_y = cur_mid_y;
      }
   }

   //--- Render Bloomberg-Style Telemetry HUD (Right Side)
   if(g_show_hud)
   {
      int hud_x1 = w - 250;
      int hud_x2 = w - 20;
      int hud_y1 = chart_y1;
      int hud_y2 = chart_y2;

      g_canvas.FillRectangle(hud_x1, hud_y1, hud_x2, hud_y2, ColorToARGB(C'18,22,30', 255));
      g_canvas.Line(hud_x1, hud_y1, hud_x2, hud_y1, ColorToARGB(C'45,55,75', 255));
      g_canvas.Line(hud_x1, hud_y2, hud_x2, hud_y2, ColorToARGB(C'45,55,75', 255));
      g_canvas.Line(hud_x1, hud_y1, hud_x1, hud_y2, ColorToARGB(C'45,55,75', 255));
      g_canvas.Line(hud_x2, hud_y1, hud_x2, hud_y2, ColorToARGB(C'45,55,75', 255));

      // Header Card
      g_canvas.FillRectangle(hud_x1, hud_y1, hud_x2, hud_y1 + 28, ColorToARGB(C'26,32,45', 255));
      g_canvas.FontSet("Trebuchet MS", -110);
      g_canvas.TextOut(hud_x1 + 10, hud_y1 + 7, "TELEMETRY MONITOR", ColorToARGB(C'255,185,0', 255));

      int ry = hud_y1 + 40;
      int row_gap = 22;
      g_canvas.FontSet("Consolas", -100);

      // 1. SPREAD
      double sp = tick.ask - tick.bid;
      uint sp_clr = (sp <= InpSpreadWarningUSD) ? ColorToARGB(C'46,204,113', 255) : ColorToARGB(C'231,76,60', 255);
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "SPREAD:", DoubleToString(sp, 2) + " $", sp_clr);
      ry += row_gap;

      // 2. BID / ASK
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "BID PRICE:", DoubleToString(tick.bid, 2), ColorToARGB(InpColorBid, 255));
      ry += row_gap;
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "ASK PRICE:", DoubleToString(tick.ask, 2), ColorToARGB(InpColorAsk, 255));
      ry += row_gap;

      // Divider
      g_canvas.Line(hud_x1 + 10, ry + 2, hud_x2 - 10, ry + 2, ColorToARGB(C'35,45,60', 255));
      ry += 10;

      // 3. Z-SCORE
      uint z_clr = ColorToARGB(C'180,195,210', 255);
      if(g_current_zscore >= InpZScoreMultiplier) z_clr = ColorToARGB(C'231,76,60', 255);
      else if(g_current_zscore <= -InpZScoreMultiplier) z_clr = ColorToARGB(C'46,204,113', 255);
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "Z-SCORE:", DoubleToString(g_current_zscore, 2) + " σ", z_clr);
      ry += row_gap;

      // 4. TICK VELOCITY
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "VELOCITY:", DoubleToString(g_tick_velocity, 1) + " t/s", ColorToARGB(C'170,185,200', 255));
      ry += row_gap;

      // 5. VOLATILITY (STD)
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "VOLATILITY σ:", DoubleToString(g_rolling_std, 2) + " $", ColorToARGB(C'170,185,200', 255));
      ry += row_gap;

      // Divider
      g_canvas.Line(hud_x1 + 10, ry + 2, hud_x2 - 10, ry + 2, ColorToARGB(C'35,45,60', 255));
      ry += 10;

      // 6. WINDOW HIGH / LOW / RANGE
      double vis_high = g_ticks[start_tick].ask;
      double vis_low  = g_ticks[start_tick].bid;
      for(int i = start_tick; i < g_tick_count; i++)
      {
         if(g_ticks[i].ask > vis_high) vis_high = g_ticks[i].ask;
         if(g_ticks[i].bid < vis_low)  vis_low  = g_ticks[i].bid;
      }
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "WIN HIGH:", DoubleToString(vis_high, 2), ColorToARGB(C'243,156,18', 255));
      ry += row_gap;
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "WIN LOW:", DoubleToString(vis_low, 2), ColorToARGB(C'52,152,219', 255));
      ry += row_gap;
      DrawHudRow(hud_x1 + 10, hud_x2 - 10, ry, "WIN RANGE:", DoubleToString(vis_high - vis_low, 2) + " $", ColorToARGB(C'220,230,240', 255));
      ry += row_gap;

      // Mode Badge Footer
      string mode_desc = "MODE: TICK FLOW";
      if(g_current_mode == MODE_TICK_CANDLES) mode_desc = "MODE: TICK BARS";
      else if(g_current_mode == MODE_MID_PRICE) mode_desc = "MODE: MID CHANNEL";

      g_canvas.FillRectangle(hud_x1 + 5, hud_y2 - 28, hud_x2 - 5, hud_y2 - 5, ColorToARGB(C'26,32,45', 255));
      g_canvas.FontSet("Trebuchet MS", -100);
      g_canvas.TextOut(hud_x1 + 12, hud_y2 - 23, mode_desc, ColorToARGB(C'46,204,113', 255));
   }

   // Update Canvas buffer
   g_canvas.Update();
}

//+------------------------------------------------------------------+
//| Helper: Draw Key-Value HUD Row                                   |
//+------------------------------------------------------------------+
void DrawHudRow(int x1, int x2, int y, string label, string val, uint val_clr)
{
   g_canvas.TextOut(x1, y, label, ColorToARGB(C'140,155,175', 255));
   g_canvas.TextOut(x2 - 75, y, val, val_clr);
}
//+------------------------------------------------------------------+