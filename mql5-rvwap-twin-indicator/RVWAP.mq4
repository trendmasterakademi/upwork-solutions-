//+------------------------------------------------------------------+
//|                                                        RVWAP.mq4 |
//|                                  Copyright 2026, algoteknik      |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     "1.0"
#property description "Rolling Volume Weighted Average Price (RVWAP) with Multi-Sigma Bands"
#property strict
#property indicator_chart_window
#property indicator_buffers 7

//--- Plot Settings
#property indicator_label1  "Rolling VWAP"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDarkOrange
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

#property indicator_label2  "RVWAP Upper 1"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrLimeGreen
#property indicator_style2  STYLE_SOLID
#property indicator_width2  1

#property indicator_label3  "RVWAP Lower 1"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrLimeGreen
#property indicator_style3  STYLE_SOLID
#property indicator_width3  1

#property indicator_label4  "RVWAP Upper 2"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrGold
#property indicator_style4  STYLE_SOLID
#property indicator_width4  1

#property indicator_label5  "RVWAP Lower 2"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrGold
#property indicator_style5  STYLE_SOLID
#property indicator_width5  1

#property indicator_label6  "RVWAP Upper 3"
#property indicator_type6   DRAW_LINE
#property indicator_color6  clrRed
#property indicator_style6  STYLE_SOLID
#property indicator_width6  1

#property indicator_label7  "RVWAP Lower 3"
#property indicator_type7   DRAW_LINE
#property indicator_color7  clrRed
#property indicator_style7  STYLE_SOLID
#property indicator_width7  1

//--- Enumerations
enum ENUM_TIME_MODE
{
   MODE_AUTO   = 0, // Auto (Timeframe Adaptive)
   MODE_CUSTOM = 1  // Custom Time Window
};

enum ENUM_RVWAP_VOLUME
{
   RVWAP_VOL_TICK = 0, // Tick Volume
   RVWAP_VOL_REAL = 1  // Real Volume (Fallback to Tick)
};

//--- Window Settings
input ENUM_TIME_MODE    InpTimeMode   = MODE_AUTO;      // Time Window Mode
input int               InpDays       = 1;              // Days (Custom Mode)
input int               InpHours      = 0;              // Hours (Custom Mode)
input int               InpMins       = 0;              // Minutes (Custom Mode)
input int               InpMinBars    = 10;             // Minimum Bars to Maintain

//--- Standard Deviation Bands
input double            InpMult1      = 1.0;            // StDev Band 1 (0 to disable)
input double            InpMult2      = 2.0;            // StDev Band 2 (0 to disable)
input double            InpMult3      = 3.0;            // StDev Band 3 (0 to disable)

//--- Calculation Settings
input ENUM_RVWAP_VOLUME InpVolumeType = RVWAP_VOL_TICK; // Applied Volume (Tick or Real)

//--- Indicator Data Buffers (MT4 series order: index 0 = newest bar)
double RVWAPBuffer[];
double UB1Buffer[], LB1Buffer[];
double UB2Buffer[], LB2Buffer[];
double UB3Buffer[], LB3Buffer[];

//--- Internal Chronological Prefix-Sum Arrays (index 0 = oldest bar)
double   g_cum_vol[];
double   g_cum_src_vol[];
datetime g_first_bar_time = 0;

//--- Global Variables
long g_window_seconds = 86400;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   // Input parameter validations
   if(InpMinBars < 1)
   {
      Print("RVWAP Error: InpMinBars must be >= 1. Provided: ", InpMinBars);
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpMult1 < 0.0 || InpMult2 < 0.0 || InpMult3 < 0.0)
   {
      Print("RVWAP Error: Band multipliers must be >= 0.0.");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpTimeMode == MODE_CUSTOM)
   {
      if(InpDays < 0 || InpHours < 0 || InpMins < 0)
      {
         Print("RVWAP Error: Custom window values (Days, Hours, Mins) must be >= 0.");
         return(INIT_PARAMETERS_INCORRECT);
      }
      long custom_seconds = ((long)InpDays * 86400) + ((long)InpHours * 3600) + ((long)InpMins * 60);
      if(custom_seconds <= 0)
      {
         Print("RVWAP Error: Custom window must be greater than 0 seconds.");
         return(INIT_PARAMETERS_INCORRECT);
      }
      g_window_seconds = custom_seconds;
   }
   else
   {
      long tf_seconds = (long)Period() * 60;
      if(tf_seconds <= 60)          g_window_seconds = 3600;     // M1  -> 1 Hour
      else if(tf_seconds <= 300)    g_window_seconds = 14400;    // M5  -> 4 Hours
      else if(tf_seconds <= 3600)   g_window_seconds = 86400;    // H1  -> 1 Day
      else if(tf_seconds <= 14400)  g_window_seconds = 259200;   // H4  -> 3 Days
      else if(tf_seconds <= 43200)  g_window_seconds = 604800;   // H12 -> 7 Days
      else if(tf_seconds <= 86400)  g_window_seconds = 2629800;  // D1  -> ~30 Days
      else if(tf_seconds <= 604800) g_window_seconds = 7776000;  // W1  -> ~90 Days
      else                          g_window_seconds = 31536000; // MN  -> 1 Year
   }

   // Bind indicator data buffers
   SetIndexBuffer(0, RVWAPBuffer);
   SetIndexBuffer(1, UB1Buffer);
   SetIndexBuffer(2, LB1Buffer);
   SetIndexBuffer(3, UB2Buffer);
   SetIndexBuffer(4, LB2Buffer);
   SetIndexBuffer(5, UB3Buffer);
   SetIndexBuffer(6, LB3Buffer);

   // Configure plot styles and labels
   SetIndexStyle(0, DRAW_LINE, STYLE_SOLID, 2, clrDarkOrange);
   SetIndexStyle(1, DRAW_LINE, STYLE_SOLID, 1, clrLimeGreen);
   SetIndexStyle(2, DRAW_LINE, STYLE_SOLID, 1, clrLimeGreen);
   SetIndexStyle(3, DRAW_LINE, STYLE_SOLID, 1, clrGold);
   SetIndexStyle(4, DRAW_LINE, STYLE_SOLID, 1, clrGold);
   SetIndexStyle(5, DRAW_LINE, STYLE_SOLID, 1, clrRed);
   SetIndexStyle(6, DRAW_LINE, STYLE_SOLID, 1, clrRed);

   SetIndexLabel(0, "Rolling VWAP");
   SetIndexLabel(1, "RVWAP Upper 1");
   SetIndexLabel(2, "RVWAP Lower 1");
   SetIndexLabel(3, "RVWAP Upper 2");
   SetIndexLabel(4, "RVWAP Lower 2");
   SetIndexLabel(5, "RVWAP Upper 3");
   SetIndexLabel(6, "RVWAP Lower 3");

   for(int p = 0; p < 7; p++)
   {
      SetIndexEmptyValue(p, EMPTY_VALUE);
   }

   // Reset internal prefix-sum cache
   g_first_bar_time = 0;
   ArrayResize(g_cum_vol, 0);
   ArrayResize(g_cum_src_vol, 0);

   IndicatorDigits(_Digits);
   IndicatorShortName("Rolling VWAP");
   return(INIT_SUCCEEDED);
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
   if(rates_total < 2)
      return(0);

   int prev_arr_size = ArraySize(g_cum_vol);
   bool full_rebuild = (prev_calculated <= 0 ||
                        prev_calculated > rates_total ||
                        prev_arr_size < prev_calculated ||
                        time[rates_total - 1] != g_first_bar_time);

   if(prev_arr_size < rates_total)
   {
      if(ArrayResize(g_cum_vol, rates_total, 256) < rates_total ||
         ArrayResize(g_cum_src_vol, rates_total, 256) < rates_total)
         return(0);
   }

   int start_pos;
   if(full_rebuild)
   {
      g_first_bar_time = time[rates_total - 1];
      start_pos = 0;
   }
   else
   {
      start_pos = prev_calculated - 1;
   }

   // Two-pointer sliding window left index in chronological space (0 = oldest, rates_total-1 = newest)
   long init_diff = (long)time[rates_total - 1 - start_pos] - g_window_seconds;
   datetime target_time = (init_diff > 0 ? (datetime)init_diff : (datetime)0);
   int left_pos = start_pos;
   while(left_pos > 0 && time[rates_total - 1 - (left_pos - 1)] >= target_time)
   {
      left_pos--;
   }

   bool need_bands = (InpMult1 > 0.0 || InpMult2 > 0.0 || InpMult3 > 0.0);

   for(int pos = start_pos; pos < rates_total; pos++)
   {
      int s = rates_total - 1 - pos;

      double src = (high[s] + low[s] + close[s]) / 3.0;
      double vol = (InpVolumeType == RVWAP_VOL_REAL && volume[s] > 0) ? (double)volume[s] : (double)tick_volume[s];
      if(vol < 1.0)
         vol = 1.0;

      // 1. Build cumulative prefix sums chronologically
      g_cum_vol[pos]     = (pos > 0 ? g_cum_vol[pos - 1] : 0.0) + vol;
      g_cum_src_vol[pos] = (pos > 0 ? g_cum_src_vol[pos - 1] : 0.0) + (src * vol);

      // 2. Advance sliding window forward monotonically
      long bar_diff = (long)time[s] - g_window_seconds;
      target_time = (bar_diff > 0 ? (datetime)bar_diff : (datetime)0);
      while(left_pos < pos && time[rates_total - 1 - left_pos] < target_time)
      {
         left_pos++;
      }

      // Maintain minimum bars constraint
      int final_left_pos = left_pos;
      if((pos - final_left_pos + 1) < InpMinBars)
      {
         final_left_pos = pos - InpMinBars + 1;
         if(final_left_pos < 0)
            final_left_pos = 0;
      }

      // 3. Compute Rolling VWAP in O(1) time
      double sum_vol     = g_cum_vol[pos]     - (final_left_pos > 0 ? g_cum_vol[final_left_pos - 1] : 0.0);
      double sum_src_vol = g_cum_src_vol[pos] - (final_left_pos > 0 ? g_cum_src_vol[final_left_pos - 1] : 0.0);

      if(sum_vol > DBL_EPSILON)
      {
         double rvwap = sum_src_vol / sum_vol;
         RVWAPBuffer[s] = rvwap;

         // 4. Exact weighted variance calculation (computed only when at least one band is enabled)
         double stdev = 0.0;
         if(need_bands)
         {
            double sum_weighted_diff2 = 0.0;
            for(int k = final_left_pos; k <= pos; k++)
            {
               int sk = rates_total - 1 - k;
               double k_src = (high[sk] + low[sk] + close[sk]) / 3.0;
               double k_vol = (InpVolumeType == RVWAP_VOL_REAL && volume[sk] > 0) ? (double)volume[sk] : (double)tick_volume[sk];
               if(k_vol < 1.0)
                  k_vol = 1.0;

               double diff = k_src - rvwap;
               sum_weighted_diff2 += k_vol * (diff * diff);
            }

            double variance = sum_weighted_diff2 / sum_vol;
            if(variance < 0.0)
               variance = 0.0;
            stdev = MathSqrt(variance);
         }

         // StDev Bands
         if(InpMult1 > 0.0)
         {
            UB1Buffer[s] = rvwap + stdev * InpMult1;
            LB1Buffer[s] = rvwap - stdev * InpMult1;
         }
         else
         {
            UB1Buffer[s] = EMPTY_VALUE;
            LB1Buffer[s] = EMPTY_VALUE;
         }

         if(InpMult2 > 0.0)
         {
            UB2Buffer[s] = rvwap + stdev * InpMult2;
            LB2Buffer[s] = rvwap - stdev * InpMult2;
         }
         else
         {
            UB2Buffer[s] = EMPTY_VALUE;
            LB2Buffer[s] = EMPTY_VALUE;
         }

         if(InpMult3 > 0.0)
         {
            UB3Buffer[s] = rvwap + stdev * InpMult3;
            LB3Buffer[s] = rvwap - stdev * InpMult3;
         }
         else
         {
            UB3Buffer[s] = EMPTY_VALUE;
            LB3Buffer[s] = EMPTY_VALUE;
         }
      }
      else
      {
         RVWAPBuffer[s] = src;
         UB1Buffer[s]   = EMPTY_VALUE;
         LB1Buffer[s]   = EMPTY_VALUE;
         UB2Buffer[s]   = EMPTY_VALUE;
         LB2Buffer[s]   = EMPTY_VALUE;
         UB3Buffer[s]   = EMPTY_VALUE;
         LB3Buffer[s]   = EMPTY_VALUE;
      }
   }

   return(rates_total);
}
//+------------------------------------------------------------------+
