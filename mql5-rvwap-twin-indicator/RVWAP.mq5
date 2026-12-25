//+------------------------------------------------------------------+
//|                                                        RVWAP.mq5 |
//|                                  Copyright 2026, algoteknik      |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#property copyright   "algoteknik"
#property link        "https://www.mql5.com/en/users/bugraky123"
#property version     "1.0"
#property description "Rolling Volume Weighted Average Price (RVWAP) with Multi-Sigma Bands"
#property indicator_chart_window
#property indicator_buffers 9
#property indicator_plots   7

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
#property indicator_label3  "RVWAP Lower 1"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrLimeGreen
#property indicator_style3  STYLE_SOLID

#property indicator_label4  "RVWAP Upper 2"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrGold
#property indicator_style4  STYLE_SOLID
#property indicator_label5  "RVWAP Lower 2"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrGold
#property indicator_style5  STYLE_SOLID

#property indicator_label6  "RVWAP Upper 3"
#property indicator_type6   DRAW_LINE
#property indicator_color6  clrRed
#property indicator_style6  STYLE_SOLID
#property indicator_label7  "RVWAP Lower 3"
#property indicator_type7   DRAW_LINE
#property indicator_color7  clrRed
#property indicator_style7  STYLE_SOLID

//--- Enumerations
enum ENUM_TIME_MODE
{
   MODE_AUTO   = 0, // Auto (Timeframe Adaptive)
   MODE_CUSTOM = 1  // Custom Time Window
};

//--- Input Parameters
input group "=== Window Settings ===";
input ENUM_TIME_MODE       InpTimeMode   = MODE_AUTO;   // Time Window Mode
input int                  InpDays       = 1;           // Days (Custom Mode)
input int                  InpHours      = 0;           // Hours (Custom Mode)
input int                  InpMins       = 0;           // Minutes (Custom Mode)
input int                  InpMinBars    = 10;          // Minimum Bars to Maintain

input group "=== Standard Deviation Bands ===";
input double               InpMult1      = 1.0;         // StDev Band 1 (0 to disable)
input double               InpMult2      = 2.0;         // StDev Band 2 (0 to disable)
input double               InpMult3      = 3.0;         // StDev Band 3 (0 to disable)

input group "=== Calculation Settings ===";
input ENUM_APPLIED_VOLUME  InpVolumeType = VOLUME_TICK; // Applied Volume (Tick or Real)

//--- Indicator Data Buffers
double RVWAPBuffer[];
double UB1Buffer[], LB1Buffer[];
double UB2Buffer[], LB2Buffer[];
double UB3Buffer[], LB3Buffer[];

//--- Internal Calculation Buffers (Prefix Sums for O(1) Rolling VWAP)
double CumVol[];
double CumSrcVol[];

//--- Global Variables
long g_window_seconds;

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
      int tf_seconds = PeriodSeconds();
      if(tf_seconds <= 60)         g_window_seconds = 3600;     // M1  -> 1 Hour
      else if(tf_seconds <= 300)   g_window_seconds = 14400;    // M5  -> 4 Hours
      else if(tf_seconds <= 3600)  g_window_seconds = 86400;    // H1  -> 1 Day
      else if(tf_seconds <= 14400) g_window_seconds = 259200;   // H4  -> 3 Days
      else if(tf_seconds <= 43200) g_window_seconds = 604800;   // H12 -> 7 Days
      else if(tf_seconds <= 86400) g_window_seconds = 2629800;  // D1  -> ~30 Days
      else if(tf_seconds <= 604800)g_window_seconds = 7776000;  // W1  -> ~90 Days
      else                         g_window_seconds = 31536000; // MN  -> 1 Year
   }

   // Bind Data Buffers
   SetIndexBuffer(0, RVWAPBuffer, INDICATOR_DATA);
   SetIndexBuffer(1, UB1Buffer,   INDICATOR_DATA);
   SetIndexBuffer(2, LB1Buffer,   INDICATOR_DATA);
   SetIndexBuffer(3, UB2Buffer,   INDICATOR_DATA);
   SetIndexBuffer(4, LB2Buffer,   INDICATOR_DATA);
   SetIndexBuffer(5, UB3Buffer,   INDICATOR_DATA);
   SetIndexBuffer(6, LB3Buffer,   INDICATOR_DATA);

   // Bind Calculation Buffers
   SetIndexBuffer(7, CumVol,      INDICATOR_CALCULATIONS);
   SetIndexBuffer(8, CumSrcVol,   INDICATOR_CALCULATIONS);

   // Configure empty drawing values and default solid line styles for all plots
   for(int p = 0; p < 7; p++)
   {
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
      PlotIndexSetInteger(p, PLOT_LINE_STYLE, STYLE_SOLID);
   }

   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);
   IndicatorSetString(INDICATOR_SHORTNAME, "Rolling VWAP");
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

   int limit;
   if(prev_calculated > rates_total || prev_calculated <= 0)
   {
      limit = 0;
   }
   else
   {
      limit = prev_calculated - 1;
   }

   // Two-pointer sliding window left index initialized with rewind safety
   datetime target_time = time[limit] - (datetime)g_window_seconds;
   int left_idx = limit;
   while(left_idx > 0 && time[left_idx - 1] >= target_time)
   {
      left_idx--;
   }

   for(int i = limit; i < rates_total; i++)
   {
      double src = (high[i] + low[i] + close[i]) / 3.0;
      double vol = (InpVolumeType == VOLUME_REAL && volume[i] > 0) ? (double)volume[i] : (double)tick_volume[i];
      if(vol < 1.0)
         vol = 1.0;

      // 1. Build cumulative prefix sums
      CumVol[i]    = (i > 0 ? CumVol[i - 1] : 0.0) + vol;
      CumSrcVol[i] = (i > 0 ? CumSrcVol[i - 1] : 0.0) + (src * vol);

      // 2. Advance sliding window forward monotonically
      target_time = time[i] - (datetime)g_window_seconds;
      while(left_idx < i && time[left_idx] < target_time)
      {
         left_idx++;
      }

      // Maintain minimum bars constraint
      int final_left_idx = left_idx;
      if((i - final_left_idx + 1) < InpMinBars)
      {
         final_left_idx = i - InpMinBars + 1;
         if(final_left_idx < 0)
            final_left_idx = 0;
      }

      // 3. Compute Rolling VWAP in O(1) time
      double sum_vol     = CumVol[i] - (final_left_idx > 0 ? CumVol[final_left_idx - 1] : 0.0);
      double sum_src_vol = CumSrcVol[i] - (final_left_idx > 0 ? CumSrcVol[final_left_idx - 1] : 0.0);

      if(sum_vol > DBL_EPSILON)
      {
         double rvwap = sum_src_vol / sum_vol;
         RVWAPBuffer[i] = rvwap;

         // 4. Exact weighted variance calculation (computed only when at least one band is enabled)
         double stdev = 0.0;
         if(InpMult1 > 0.0 || InpMult2 > 0.0 || InpMult3 > 0.0)
         {
            double sum_weighted_diff2 = 0.0;
            for(int k = final_left_idx; k <= i; k++)
            {
               double k_src = (high[k] + low[k] + close[k]) / 3.0;
               double k_vol = (InpVolumeType == VOLUME_REAL && volume[k] > 0) ? (double)volume[k] : (double)tick_volume[k];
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
            UB1Buffer[i] = rvwap + stdev * InpMult1;
            LB1Buffer[i] = rvwap - stdev * InpMult1;
         }
         else
         {
            UB1Buffer[i] = EMPTY_VALUE;
            LB1Buffer[i] = EMPTY_VALUE;
         }

         if(InpMult2 > 0.0)
         {
            UB2Buffer[i] = rvwap + stdev * InpMult2;
            LB2Buffer[i] = rvwap - stdev * InpMult2;
         }
         else
         {
            UB2Buffer[i] = EMPTY_VALUE;
            LB2Buffer[i] = EMPTY_VALUE;
         }

         if(InpMult3 > 0.0)
         {
            UB3Buffer[i] = rvwap + stdev * InpMult3;
            LB3Buffer[i] = rvwap - stdev * InpMult3;
         }
         else
         {
            UB3Buffer[i] = EMPTY_VALUE;
            LB3Buffer[i] = EMPTY_VALUE;
         }
      }
      else
      {
         RVWAPBuffer[i] = src;
         UB1Buffer[i]   = EMPTY_VALUE;
         LB1Buffer[i]   = EMPTY_VALUE;
         UB2Buffer[i]   = EMPTY_VALUE;
         LB2Buffer[i]   = EMPTY_VALUE;
         UB3Buffer[i]   = EMPTY_VALUE;
         LB3Buffer[i]   = EMPTY_VALUE;
      }
   }

   return(rates_total);
}
//+------------------------------------------------------------------+
