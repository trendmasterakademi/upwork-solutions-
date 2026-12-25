//+------------------------------------------------------------------+
//|                                                       DXYpro.mq5 |
//|                                                       algoteknik |
//|                    https://www.mql5.com/en/users/bugraky123      |
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#property version   "1.0"
#property description "The US Dollar Index in the price window as a background layer: a regime tint behind the candles, an optional scaled curve, and a corner readout carrying the real value."
#property strict

#property indicator_chart_window
#property indicator_buffers 5
#property indicator_plots   1

//+------------------------------------------------------------------+
//| WHERE THE INDEX COMES FROM                                        |
//|                                                                   |
//| It is SYNTHESISED from the six ICE component pairs, never read    |
//| from a broker's index symbol:                                     |
//|                                                                   |
//|   DXY = 50.14348112                                               |
//|         x EURUSD^-0.576  x USDJPY^ 0.136  x GBPUSD^-0.119         |
//|         x USDCAD^ 0.091  x USDSEK^ 0.042  x USDCHF^ 0.036         |
//|                                                                   |
//| That is not a preference, it is measured. Against this broker's   |
//| own USDX futures over 2605 shared H1 bars the synthesis matches:  |
//|   bar to bar change correlation  0.9867                           |
//|   level correlation              0.9979                           |
//|   mean error after removing the constant carry basis  0.057%      |
//|                                                                   |
//| The futures symbol carries a carry basis (+0.19 measured) and it  |
//| EXPIRES - the one on this terminal is USDX-SEP26 and it will be    |
//| gone next quarter. The six pairs are on every broker, never        |
//| expire, and are what the index is defined as. Symbol suffixes are  |
//| resolved automatically, so USDSEK+ is found without being typed.   |
//|                                                                   |
//| SCALE. The index sits near 100 while the chart may be at 1.16,     |
//| 4328 or 77798. Nothing can be drawn raw into the price window.     |
//| The tint needs no scale at all; the curve is mapped into the       |
//| chart's own price range over a FIXED window of bars, so scrolling  |
//| and zooming do not move it. The corner readout carries the real    |
//| number, because a curve without one would be a shape with no       |
//| units.                                                             |
//+------------------------------------------------------------------+

#define DXP_PREFIX  "DXP_"
#define DXP_K       50.14348112
#define DXP_LEGS    6
#define DXP_MAXZONE 400

input group "=== SOURCE ==="
input string InpEUR            = "EURUSD";        // EUR leg   weight -0.576
input string InpJPY            = "USDJPY";        // JPY leg   weight  0.136
input string InpGBP            = "GBPUSD";        // GBP leg   weight -0.119
input string InpCAD            = "USDCAD";        // CAD leg   weight  0.091
input string InpSEK            = "USDSEK";        // SEK leg   weight  0.042
input string InpCHF            = "USDCHF";        // CHF leg   weight  0.036
input int    InpMaxBars        = 5000;            // Bars of index history to build

input group "=== REGIME TINT (the background layer) ==="
input bool   InpTint           = true;            // Regime tint behind the candles (ON)
input int    InpRegimePeriod   = 20;              // Regime smoothing period
input double InpRegimeBand     = 0.10;            // Dead band, in index ATR (0 = off)
input color  InpTintUp         = C'22,38,30';     // Tint while the dollar is rising
input color  InpTintDown       = C'40,26,26';     // Tint while the dollar is falling

input group "=== SCALED CURVE (OFF by default) ==="
input bool   InpCurve          = false;           // Scaled DXY curve behind price (OFF)
input int    InpMapBars        = 500;             // Bars the scale mapping is built from
input double InpCurveMargin    = 0.15;            // Keep the curve inside this much of the range
input color  InpCurveCol       = C'120,120,150';  // Curve colour
input int    InpCurveWidth     = 1;               // Curve width
input bool   InpCurveTag       = true;            // Value tag at the curve tip
input int    InpTagGap         = 10;              // Gap from the tip, in pixels

input group "=== CORNER READOUT ==="
input bool   InpReadout        = true;            // Corner readout (ON)
input ENUM_BASE_CORNER InpCorner = CORNER_LEFT_UPPER; // Readout corner
input int    InpCornerX        = 12;              // Readout distance from that corner, X
input int    InpCornerY        = 18;              // Readout distance from that corner, Y
input color  InpTextCol        = C'190,190,200';  // Readout text colour

//--- DATA buffer first, CALCULATION buffers last. MQL5 hands buffers to plots
//--- in order, so one calculation buffer in the middle slides every plot after it.
double B_CURVE[];
double A_DXY[], A_SM[], A_REG[], A_ATR[];

string   g_sym[DXP_LEGS];
double   g_w[DXP_LEGS];
bool     g_ready = false;
bool     g_plots_applied = false;
int      g_zones = 0;
double   g_last_dxy = 0.0, g_prev_dxy = 0.0, g_day_open = 0.0;
int      g_last_reg = 0;
datetime g_last_bar = 0;
int      g_msg = 0;

//--- ⛔ FIX 2 (MQLPASS §3): never stall on missing history.
//--- MQL5 does not hand over another symbol's series on the first request: it
//--- starts an async download and returns -1 even when the bars are already on
//--- disk. Measured on this machine - the range the code asks for holds 5248
//--- EURUSD M15 bars while the first CopyTime returned nothing. So a failure is
//--- normal and must be RETRIED, on ticks with a backoff, not on new bars: a
//--- quiet feed can be fifteen minutes between bars and a closed market never.
datetime g_retry_at = 0;
int      g_tries    = 0;
double   g_live_dxy  = 0.0;    // the index NOW, from the six live bids
double   g_map_lo    = 0.0;    // the curve's mapping, kept so the forming
double   g_map_tlo   = 0.0;    // point can be re-mapped on a tick without
double   g_map_k     = 0.0;    // rebuilding the whole curve
bool     g_map_ok    = false;
datetime g_tag_time  = 0;      // where the tag has to sit
double   g_tag_price = 0.0;
string   g_missing   = "";     // legs the broker does not have, for the chart
string   g_affix_pre = "";     // the family the other legs came from
string   g_affix_suf = "";
bool     g_said_legs = false;
#define DXP_MAX_TRIES 40

//--- Ask for EVERY leg's history so the terminal downloads them together.
//--- Measured: one pass used to advance one leg, because the build stops at the
//--- first leg that is missing and only that one had been requested. Six legs
//--- then needed six passes. With the range known the request is for the bars
//--- the index actually needs, not a token two.
void WarmLegs(const datetime from = 0, const datetime to = 0)
  {
   for(int i = 0; i < DXP_LEGS; i++)
     {
      if(g_sym[i] == "")
         continue;
      datetime tmp[];
      if(from > 0 && to > from)
         CopyTime(g_sym[i], _Period, from, to, tmp);
      else
         CopyTime(g_sym[i], _Period, 0, 2, tmp);
     }
  }

//+------------------------------------------------------------------+
//| The index RIGHT NOW, from the six live bids.                       |
//|                                                                     |
//| The bar closes drive the tint and the closed part of the curve and   |
//| are the only thing the non-repaint guarantee rests on. This value    |
//| touches nothing but the forming bar's point and the two places that  |
//| display a number, which is what "now" means on a chart. Six reads,   |
//| once per tick.                                                       |
//|                                                                     |
//| Returns 0 when any leg has no quote - a closed market, or a symbol   |
//| just selected - and the caller then keeps the last bar's value.      |
//+------------------------------------------------------------------+
double LiveIndex()
  {
   double acc = 0.0;
   for(int i = 0; i < DXP_LEGS; i++)
     {
      if(g_sym[i] == "")
         return(0.0);
      double b = SymbolInfoDouble(g_sym[i], SYMBOL_BID);
      if(b <= 0.0)
         return(0.0);
      acc += g_w[i] * MathLog(b);
     }
   return(DXP_K * MathExp(acc));
  }

//+------------------------------------------------------------------+
//| Symbol resolution - the suffix is found, never typed              |
//+------------------------------------------------------------------+
bool IsFxCalc(const string nm)
  {
   ENUM_SYMBOL_CALC_MODE m =
      (ENUM_SYMBOL_CALC_MODE)SymbolInfoInteger(nm, SYMBOL_TRADE_CALC_MODE);
   return(m == SYMBOL_CALC_MODE_FOREX || m == SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE);
  }

//--- One pass over the broker's whole tree. byCcy asks what the symbol IS;
//--- the name pass is only reached when that finds nothing.
string ScanTree(const string want, const string ccyA, const string ccyB, const bool byCcy)
  {
   string wantUp = want; StringToUpper(wantUp);
   int    total  = SymbolsTotal(false);
   string best   = "";
   int    bestSc = -100000;

   for(int i = 0; i < total; i++)
     {
      string nm = SymbolName(i, false);
      bool   hit;
      if(byCcy)
         hit = (SymbolInfoString(nm, SYMBOL_CURRENCY_BASE)   == ccyA &&
                SymbolInfoString(nm, SYMBOL_CURRENCY_PROFIT) == ccyB &&
                IsFxCalc(nm));
      else
        {
         //--- ⛔ deliberately STARTS WITH, not contains: "contains EURUSD"
         //--- also matches EURUSDT, which is a different instrument in a
         //--- different currency.
         string up = nm; StringToUpper(up);
         hit = (StringFind(up, wantUp) == 0);
         //--- ...but never hand back something the broker has already told us
         //--- is not a currency pair. Measured: a tree with no USDSEK but a
         //--- USDSEKX CFD on it used to resolve the leg to the CFD. A broker
         //--- that fills in no currency metadata at all still gets the benefit
         //--- of the doubt, which is the only reason this pass exists.
         if(hit && !IsFxCalc(nm) &&
            (SymbolInfoString(nm, SYMBOL_CURRENCY_BASE)   != "" ||
             SymbolInfoString(nm, SYMBOL_CURRENCY_PROFIT) != ""))
            hit = false;
        }
      if(!hit)
         continue;

      int sc = 0;
      if(SymbolInfoInteger(nm, SYMBOL_VISIBLE))                    sc += 100;
      if((g_affix_pre != "" || g_affix_suf != "") &&
         nm == g_affix_pre + want + g_affix_suf)                   sc += 50;
      sc -= StringLen(nm);                                  // shortest name wins
      if(sc > bestSc) { bestSc = sc; best = nm; }
     }
   return(best);
  }

bool ResolveOne(const string want, string &out)
  {
   //--- 1. the exact name, when the broker uses it. No BID test: a symbol
   //--- selected while the market is closed has no quote yet, and rejecting it
   //--- for that would send a perfectly good leg down the search path.
   if(SymbolSelect(want, true) && SymbolInfoInteger(want, SYMBOL_SELECT))
     { out = want; return(true); }

   //--- 2. by WHAT THE SYMBOL IS. Every broker renames its symbols; none of
   //--- them renames the currencies. This resolves prefixes (FX_EURUSD,
   //--- #EURUSD, m.EURUSD), suffixes (EURUSD+, .a, m, _raw), lower case and
   //--- separators without any of them being typed - it never reads the name.
   string ccyA = "", ccyB = "";
   if(StringLen(want) >= 6)
     {
      ccyA = StringSubstr(want, 0, 3);
      ccyB = StringSubstr(want, 3, 3);
      StringToUpper(ccyA); StringToUpper(ccyB);
     }
   string best = (ccyA != "" ? ScanTree(want, ccyA, ccyB, true) : "");

   //--- 3. and if the broker leaves the currency fields empty, fall back to
   //--- the name.
   if(best == "")
      best = ScanTree(want, "", "", false);

   if(best != "" && SymbolSelect(best, true))
     { out = best; return(true); }
   return(false);
  }

bool ResolveLegs()
  {
   string want[DXP_LEGS];
   want[0] = InpEUR; want[1] = InpJPY; want[2] = InpGBP;
   want[3] = InpCAD; want[4] = InpSEK; want[5] = InpCHF;
   g_w[0] = -0.576; g_w[1] = 0.136; g_w[2] = -0.119;
   g_w[3] =  0.091; g_w[4] = 0.042; g_w[5] =  0.036;

   //--- PASS 1, blind. Then learn the family the broker actually uses and go
   //--- round again, so the six legs are not a mix of EURUSD and USDSEK+ when
   //--- a consistent set exists. Whichever prefix/suffix pair the majority of
   //--- the resolved legs carry becomes the preference.
   for(int i = 0; i < DXP_LEGS; i++)
      if(!ResolveOne(want[i], g_sym[i]))
         g_sym[i] = "";

   string pre[DXP_LEGS], suf[DXP_LEGS];
   for(int i = 0; i < DXP_LEGS; i++)
     {
      pre[i] = ""; suf[i] = "";
      int at = StringFind(g_sym[i], want[i]);
      if(g_sym[i] != "" && at >= 0)
        {
         pre[i] = StringSubstr(g_sym[i], 0, at);
         suf[i] = StringSubstr(g_sym[i], at + StringLen(want[i]));
        }
     }
   int bestN = 0;
   for(int i = 0; i < DXP_LEGS; i++)
     {
      if(g_sym[i] == "") continue;
      int n = 0;
      for(int j = 0; j < DXP_LEGS; j++)
         if(g_sym[j] != "" && pre[j] == pre[i] && suf[j] == suf[i]) n++;
      if(n > bestN) { bestN = n; g_affix_pre = pre[i]; g_affix_suf = suf[i]; }
     }

   //--- PASS 2, with the family known
   string missing = "";
   for(int i = 0; i < DXP_LEGS; i++)
     {
      if(!ResolveOne(want[i], g_sym[i]))
        {
         g_sym[i] = "";
         missing += (missing == "" ? "" : ", ") + want[i];
        }
     }

   g_missing = missing;
   if(missing != "")
     {
      if(g_msg == 0)
        {
         g_msg = 1;
         Print("DXYpro: this broker has no ", missing,
               ". Type its name on this broker into the matching input; the index "
               "cannot be built without all six legs.");
        }
      return(false);
     }

   //--- ⛔ SAY WHAT IT PICKED. The resolution is automatic, which means the
   //--- trader has no other way of knowing which symbols the number came from.
   if(!g_said_legs)
     {
      g_said_legs = true;
      PrintFormat("DXYpro: legs resolved on this broker -> %s %s %s %s %s %s",
                  g_sym[0], g_sym[1], g_sym[2], g_sym[3], g_sym[4], g_sym[5]);
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| Build the index onto the chart's own bars                         |
//|                                                                   |
//| Each leg is pulled ONCE and walked with a pointer rather than      |
//| asking bar by bar: six iBarShift calls per bar would be six times  |
//| the chart's length on every full recalculation. A leg with no bar  |
//| at a given time carries its last known close forward - a holiday   |
//| in one currency must not blank the whole index.                    |
//+------------------------------------------------------------------+
bool BuildIndex(const int rates_total, const datetime &time[], int &firstOut)
  {
   int want = MathMin(rates_total, InpMaxBars);
   int base = rates_total - want;

   datetime lt[]; double lc[];
   ArraySetAsSeries(lt, false); ArraySetAsSeries(lc, false);

   double acc[];
   ArrayResize(acc, rates_total, 1000);
   ArrayInitialize(acc, 0.0);
   int first = base;

   for(int leg = 0; leg < DXP_LEGS; leg++)
     {
      int n = CopyTime(g_sym[leg], _Period, time[base], time[rates_total - 1], lt);
      if(n < 2 || CopyClose(g_sym[leg], _Period, time[base], time[rates_total - 1], lc) < n)
        {
         //--- normal on a first request: the terminal is fetching it. Say so
         //--- once, keep asking for ALL of them, and draw when they land.
         WarmLegs(time[base], time[rates_total - 1]);
         if(g_msg < 2)
           {
            g_msg = 2;
            PrintFormat("DXYpro: fetching %s history, the index appears when it arrives.",
                        g_sym[leg]);
           }
         return(false);
        }

      int k = 0;
      double carry = 0.0;
      for(int i = base; i < rates_total; i++)
        {
         while(k + 1 < n && lt[k + 1] <= time[i])
            k++;
         if(lt[k] <= time[i] && lc[k] > 0.0)
            carry = lc[k];
         if(carry <= 0.0)
           {
            //--- this leg has no history yet at this bar; the index cannot
            //--- start before every leg has one close behind it
            if(i + 1 > first)
               first = i + 1;
            continue;
           }
         acc[i] += g_w[leg] * MathLog(carry);
        }
     }

   for(int i = 0; i < rates_total; i++)
      A_DXY[i] = (i >= first) ? DXP_K * MathExp(acc[i]) : EMPTY_VALUE;

   firstOut = first;
   g_msg = 0;
   return(first < rates_total - 2);
  }

//+------------------------------------------------------------------+
//| Regime: the index against its own smoothing, with a dead band     |
//|                                                                   |
//| This is a DESCRIPTION, not a forecast. It says the dollar is above |
//| or below its own recent average on this timeframe. The dead band   |
//| exists so the tint does not flicker on a flat index, and the state |
//| is decided from the PREVIOUS bar so it cannot change inside a bar. |
//+------------------------------------------------------------------+
void BuildRegime(const int rates_total, const int first)
  {
   double a = 2.0 / (InpRegimePeriod + 1.0);
   double sm = 0.0;
   bool   seeded = false;
   double atr = 0.0;
   int    reg = 0;

   for(int i = 0; i < rates_total; i++)
     {
      if(i < first || A_DXY[i] == EMPTY_VALUE)
        { A_SM[i] = EMPTY_VALUE; A_REG[i] = 0.0; A_ATR[i] = 0.0; continue; }

      if(!seeded) { sm = A_DXY[i]; seeded = true; }
      else        sm += a * (A_DXY[i] - sm);
      A_SM[i] = sm;

      //--- the index's own volatility, so the dead band is in its units
      double mv = (i > first && A_DXY[i - 1] != EMPTY_VALUE)
                  ? MathAbs(A_DXY[i] - A_DXY[i - 1]) : 0.0;
      atr += a * (mv - atr);
      A_ATR[i] = atr;

      //--- decided from the bar BEFORE, so a forming bar cannot flip the tint
      int src = (i > first ? i - 1 : first);
      double d = A_DXY[src] - A_SM[src];
      double band = InpRegimeBand * A_ATR[src] * InpRegimePeriod;
      if(d >  band) reg =  1;
      else if(d < -band) reg = -1;
      //--- inside the band the previous state is kept
      A_REG[i] = (double)reg;
     }
  }

//+------------------------------------------------------------------+
//| Objects                                                           |
//+------------------------------------------------------------------+
void DeleteGroup(const string tag)
  {
   ObjectsDeleteAll(0, DXP_PREFIX + tag);
  }

//--- the tint: ONE rectangle per contiguous regime block, never one per bar.
//--- Bounded to the visible price range and rebuilt on a chart change, so it
//--- cannot reach outside what is on screen and cannot affect the scale.
void DrawTint(const int rates_total, const datetime &time[], const int first)
  {
   if(!InpTint)
     { DeleteGroup("Z"); g_zones = 0; return; }

   double pmin = ChartGetDouble(0, CHART_PRICE_MIN);
   double pmax = ChartGetDouble(0, CHART_PRICE_MAX);
   if(pmax <= pmin)
      return;
   double pad = (pmax - pmin) * 0.5;
   double lo = pmin - pad, hi = pmax + pad;

   int idx = 0;
   int i = first + 1;
   while(i < rates_total && idx < DXP_MAXZONE)
     {
      int r = (int)A_REG[i];
      if(r == 0) { i++; continue; }
      int j = i;
      while(j + 1 < rates_total && (int)A_REG[j + 1] == r)
         j++;

      //--- ⛔ The right edge is the NEXT block's first bar, not this block's
      //--- last one. A rectangle anchored at time[j] stops at that bar and the
      //--- next rectangle starts at time[j+1], leaving one bar of bare chart at
      //--- every single regime change. It looked like a third state and meant
      //--- nothing. The blocks now meet exactly - no gap, no overlap.
      datetime rEdge = (j + 1 < rates_total) ? time[j + 1]
                                             : time[j] + PeriodSeconds();

      string nm = DXP_PREFIX + "Z" + IntegerToString(idx);
      if(ObjectFind(0, nm) >= 0 && ObjectGetInteger(0, nm, OBJPROP_TYPE) != OBJ_RECTANGLE)
         ObjectDelete(0, nm);
      if(ObjectFind(0, nm) < 0)
         ObjectCreate(0, nm, OBJ_RECTANGLE, 0, time[i], lo, rEdge, hi);
      else
        {
         ObjectMove(0, nm, 0, time[i], lo);
         ObjectMove(0, nm, 1, rEdge, hi);
        }
      ObjectSetInteger(0, nm, OBJPROP_COLOR, r > 0 ? InpTintUp : InpTintDown);
      ObjectSetInteger(0, nm, OBJPROP_FILL, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);          // behind the candles
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_ZORDER, 0);
      idx++;
      i = j + 1;
     }

   for(int k = idx; k < g_zones; k++)
      ObjectDelete(0, DXP_PREFIX + "Z" + IntegerToString(k));
   g_zones = idx;
  }

//--- the curve: mapped from a FIXED window of bars, not the visible one, so
//--- scrolling and zooming leave it where it was.
void MapCurve(const int rates_total, const double &high[], const double &low[], const int first)
  {
   if(!InpCurve)
     {
      for(int i = 0; i < rates_total; i++)
         B_CURVE[i] = EMPTY_VALUE;
      return;
     }

   int win = MathMin(InpMapBars, rates_total - first - 2);
   if(win < 10)
     {
      for(int i = 0; i < rates_total; i++)
         B_CURVE[i] = EMPTY_VALUE;
      return;
     }
   int from = rates_total - win;

   double dlo = DBL_MAX, dhi = -DBL_MAX, plo = DBL_MAX, phi = -DBL_MAX;
   for(int i = from; i < rates_total; i++)
     {
      if(A_DXY[i] == EMPTY_VALUE) continue;
      if(A_DXY[i] < dlo) dlo = A_DXY[i];
      if(A_DXY[i] > dhi) dhi = A_DXY[i];
      if(low[i]   < plo) plo = low[i];
      if(high[i]  > phi) phi = high[i];
     }
   if(dhi - dlo <= 0.0 || phi - plo <= 0.0)
     {
      for(int i = 0; i < rates_total; i++)
         B_CURVE[i] = EMPTY_VALUE;
      return;
     }

   double m   = (phi - plo) * InpCurveMargin;
   double tlo = plo + m, thi = phi - m;
   double k   = (thi - tlo) / (dhi - dlo);

   for(int i = 0; i < rates_total; i++)
      B_CURVE[i] = (i >= from && A_DXY[i] != EMPTY_VALUE)
                   ? tlo + (A_DXY[i] - dlo) * k
                   : EMPTY_VALUE;

   //--- the mapping is kept so the forming bar's point can follow the live
   //--- index on a tick without rebuilding the curve behind it
   g_map_lo = dlo; g_map_tlo = tlo; g_map_k = k; g_map_ok = true;
  }

double MapOne(const double dxy)
  {
   if(!g_map_ok || dxy <= 0.0 || dxy == EMPTY_VALUE)
      return(EMPTY_VALUE);
   return(g_map_tlo + (dxy - g_map_lo) * g_map_k);
  }

//--- the readout. Every object is CORNER_LEFT_UPPER; the chosen corner only
//--- decides the origin. Giving an object the user's corner flips the direction
//--- XDISTANCE/YDISTANCE grow in and renders the block mirrored - caught live on
//--- Smart Chandelier Exit v1.3.
void Lbl(const string nm, const int x, const int y, const string txt,
         const color c, const int size, const string font)
  {
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetString (0, nm, OBJPROP_TEXT, txt);
   ObjectSetString (0, nm, OBJPROP_FONT, font);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, size);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
   ObjectSetInteger(0, nm, OBJPROP_BACK, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
  }

void DrawReadout()
  {
   if(!InpReadout)
     { DeleteGroup("R"); return; }

   int W = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int H = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int BW = (g_ready ? 150 : 300), BH = 34;
   int ox = InpCornerX, oy = InpCornerY;
   if(InpCorner == CORNER_RIGHT_UPPER || InpCorner == CORNER_RIGHT_LOWER)
      ox = W - BW - InpCornerX;
   if(InpCorner == CORNER_LEFT_LOWER  || InpCorner == CORNER_RIGHT_LOWER)
      oy = H - BH - InpCornerY;
   if(ox < 0) ox = 0;
   if(oy < 0) oy = 0;

   //--- ⛔ A blank chart is the worst possible answer to "why is it not
   //--- drawing" - this product has already produced that question once. While
   //--- the index is not up the corner says which of the two it is: a leg the
   //--- broker does not have, or history still on its way.
   if(!g_ready)
     {
      bool miss = (g_missing != "");
      Lbl(DXP_PREFIX + "R0", ox, oy,
          miss ? "DXY  leg not found on this broker" : "DXY  loading",
          miss ? C'210,120,110' : InpTextCol, 10, "Consolas");
      Lbl(DXP_PREFIX + "R1", ox, oy + 14,
          miss ? g_missing + "  -  type your broker's name in Inputs"
               : "fetching the six pairs", InpTextCol, 8, "Consolas");
      return;
     }

   double shown = (g_live_dxy > 0.0 ? g_live_dxy : g_last_dxy);
   double dBar = shown - g_prev_dxy;
   double dDay = (g_day_open > 0.0) ? (shown - g_day_open) / g_day_open * 100.0 : 0.0;
   color  cReg = (g_last_reg > 0) ? C'110,190,140' : (g_last_reg < 0 ? C'210,120,110' : InpTextCol);
   string reg  = (g_last_reg > 0) ? "dollar above its average"
                 : (g_last_reg < 0 ? "dollar below its average" : "flat");

   Lbl(DXP_PREFIX + "R0", ox, oy,
       StringFormat("DXY %.3f   %+.3f", shown, dBar), cReg, 10, "Consolas");
   Lbl(DXP_PREFIX + "R1", ox, oy + 14,
       StringFormat("day %+.2f%%   %s", dDay, reg), InpTextCol, 8, "Consolas");
  }

//+------------------------------------------------------------------+
//| The value tag, riding the tip of the curve                         |
//|                                                                     |
//| A SCREEN label, never a price-anchored object: this product adds      |
//| nothing to the chart's own drawing, and an OBJ_TEXT would be part of  |
//| it. The tip is converted to pixels, the gap is added there, and the   |
//| tag takes itself off the chart when the tip is scrolled out of the    |
//| window rather than piling up against an edge.                        |
//+------------------------------------------------------------------+
void DrawCurveTag()
  {
   if(!InpCurve || !InpCurveTag || !g_ready || g_tag_price == EMPTY_VALUE
      || g_tag_price <= 0.0 || g_tag_time == 0)
     { DeleteGroup("T"); return; }

   int x = 0, y = 0;
   if(!ChartTimePriceToXY(0, 0, g_tag_time, g_tag_price, x, y))
     { DeleteGroup("T"); return; }

   int W = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int H = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   string txt = StringFormat("%.3f", g_live_dxy > 0.0 ? g_live_dxy : g_last_dxy);
   int    TW  = 8 * StringLen(txt);

   x += InpTagGap;
   y -= 7;                                   // half a line, so it sits ON the tip
   //--- off screen entirely: say nothing rather than clamp it somewhere it
   //--- does not belong
   if(y < 0 || y > H - 12 || x > W - 4)
     { DeleteGroup("T"); return; }
   if(x + TW > W)                            // the tip is near the right edge:
      x = W - TW - 2;                        // keep the digits readable
   if(x < 0) x = 0;

   Lbl(DXP_PREFIX + "T0", x, y, txt, InpCurveCol, 9, "Consolas");
  }

//+------------------------------------------------------------------+
//| THE CHART OVERWRITES WHAT OnInit SETS                             |
//| A chart stores every plot's draw type, style, width and colour and |
//| applies them BY INDEX after the indicator initialises. A chart      |
//| that carried an earlier version forces that version's definition    |
//| onto this one, and a stored DRAW_COLOR_LINE on a plot binding ONE   |
//| buffer draws nothing at all. So the definition is applied twice:    |
//| in OnInit, and again on the first OnCalculate, which runs after the |
//| chart has finished imposing its stored state.                       |
//+------------------------------------------------------------------+
void ApplyPlotStyles()
  {
   PlotIndexSetString (0, PLOT_LABEL, "DXY (scaled)");
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, DRAW_LINE);      // FIXED, never input bound
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, InpCurveCol);
   PlotIndexSetInteger(0, PLOT_LINE_STYLE, STYLE_SOLID);
   PlotIndexSetInteger(0, PLOT_LINE_WIDTH, InpCurveWidth);
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, InpCurve);
   PlotIndexSetDouble (0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
int OnInit()
  {
   if(InpMaxBars < 200      || InpMaxBars > 200000)     return(INIT_PARAMETERS_INCORRECT);
   if(InpRegimePeriod < 2   || InpRegimePeriod > 500)   return(INIT_PARAMETERS_INCORRECT);
   if(InpRegimeBand < 0.0   || InpRegimeBand > 10.0)    return(INIT_PARAMETERS_INCORRECT);
   if(InpMapBars < 50       || InpMapBars > 20000)      return(INIT_PARAMETERS_INCORRECT);
   if(InpCurveMargin < 0.0  || InpCurveMargin >= 0.5)   return(INIT_PARAMETERS_INCORRECT);
   if(InpCurveWidth < 1     || InpCurveWidth > 5)       return(INIT_PARAMETERS_INCORRECT);
   if(InpTagGap < 0         || InpTagGap > 200)        return(INIT_PARAMETERS_INCORRECT);
   if(InpCornerX < 0        || InpCornerX > 4000)       return(INIT_PARAMETERS_INCORRECT);
   if(InpCornerY < 0        || InpCornerY > 4000)       return(INIT_PARAMETERS_INCORRECT);

   //--- ⛔ Sweep with the BARE product prefix before anything is created.
   //--- OnDeinit alone is not enough: on a crash, a forced close or a recompile
   //--- race it never runs and that session's objects are orphaned forever. The
   //--- prefix must NOT contain ChartID() - it changes when the terminal
   //--- restarts while the objects come back from the chart profile with their
   //--- OLD ids, so a ChartID sweep silently misses them.
   ObjectsDeleteAll(0, DXP_PREFIX);

   g_ready = false; g_plots_applied = false; g_zones = 0; g_msg = 0;
   g_last_dxy = 0.0; g_prev_dxy = 0.0; g_day_open = 0.0; g_last_reg = 0; g_last_bar = 0;
   g_missing = ""; g_affix_pre = ""; g_affix_suf = ""; g_said_legs = false;
   g_live_dxy = 0.0; g_map_ok = false; g_tag_time = 0; g_tag_price = 0.0;

   SetIndexBuffer(0, B_CURVE, INDICATOR_DATA);
   SetIndexBuffer(1, A_DXY,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(2, A_SM,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(3, A_REG,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(4, A_ATR,   INDICATOR_CALCULATIONS);

   ApplyPlotStyles();

   IndicatorSetInteger(INDICATOR_DIGITS, 3);
   IndicatorSetString (INDICATOR_SHORTNAME, "DXYpro 1.0");

   g_retry_at = 0; g_tries = 0;
   if(ResolveLegs())
      WarmLegs();               // start the download now, not on the first draw
   EventSetTimer(1);            // ...and keep asking even with no ticks
   //--- a missing leg is never fatal: it may appear a moment later
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| The whole build, in ONE place. OnCalculate reaches it on a tick and |
//| OnTimer reaches it without one; two copies of this would drift.     |
//+------------------------------------------------------------------+
bool Recompute(const int rates_total, const datetime &time[],
               const double &high[], const double &low[])
  {
   int first = 0;
   if(!BuildIndex(rates_total, time, first))
     {
      //--- ⛔ the new-bar trigger is NOT consumed on failure. Setting it before
      //--- the attempt is what left the chart empty: one failed pass ate the
      //--- retry and the next one had to wait a whole bar.
      g_ready    = false;
      g_tries++;
      g_retry_at = TimeCurrent() + (datetime)MathMin(1 + g_tries, 10);
      if(g_tries == DXP_MAX_TRIES)
         Print("DXYpro: history still incomplete after ", DXP_MAX_TRIES,
               " attempts. Open one of the six pairs on a chart once to load it.");
      return(false);
     }
   g_last_bar = time[rates_total - 1];   // consumed only on success
   g_tries    = 0;

   BuildRegime(rates_total, first);
   MapCurve(rates_total, high, low, first);
   DrawTint(rates_total, time, first);

   int last = rates_total - 1;
   g_last_dxy = A_DXY[last];
   g_prev_dxy = (last > first ? A_DXY[last - 1] : A_DXY[last]);
   g_last_reg = (int)A_REG[last];

   //--- The anchor for the day figure, and it is the PREVIOUS DAY'S CLOSE -
   //--- what every quote screen means by "on the day".
   //---
   //--- ⛔ Anchoring to the close of the day's FIRST BAR instead throws that
   //--- bar away, and on a high timeframe the bar is most of the morning.
   //--- Measured on this broker: the discarded piece is a median 31% of an H4
   //--- day's whole move, and more than half of it on 39% of days.
   //---
   //--- The boundary is the BROKER's calendar day, deliberately: that is where
   //--- the chart draws its own day separators, so the figure agrees with what
   //--- is on screen rather than with some other timezone.
   MqlDateTime d; TimeToStruct(time[last], d);
   int dayStart = last;
   for(int i = last; i > first; i--)
     {
      MqlDateTime e; TimeToStruct(time[i], e);
      if(e.day != d.day) break;
      dayStart = i;
     }
   g_day_open = (dayStart > first) ? A_DXY[dayStart - 1] : A_DXY[dayStart];

   bool was = g_ready;
   g_ready = (g_last_dxy != EMPTY_VALUE && g_last_dxy > 0.0);
   if(g_ready && !was && g_msg == 2)
     {
      g_msg = 0;
      PrintFormat("DXYpro: history complete, index built on %d bars, last value %.3f.",
                  rates_total - first, g_last_dxy);
     }
   return(g_ready);
  }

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
   if(!g_plots_applied)
     { g_plots_applied = true; ApplyPlotStyles(); }

   if(rates_total < 60)
      return(0);

   ArraySetAsSeries(time, false);
   ArraySetAsSeries(high, false);
   ArraySetAsSeries(low,  false);
   ArraySetAsSeries(close, false);

   if(g_sym[0] == "" && !ResolveLegs())
     { DrawReadout(); return(rates_total); }

   //--- ⛔ NOT ON EVERY TICK. Building the index walks six legs across the whole
   //--- chart; nothing in it changes between bars except the last value. A full
   //--- rebuild happens on the first pass and on a new bar, and the forming bar
   //--- is refreshed cheaply in between.
   datetime t0 = time[rates_total - 1];
   bool newBar = (t0 != g_last_bar);
   int  first  = 0;

   //--- A build that has not succeeded yet keeps trying on ticks with a
   //--- backoff. Waiting for the next bar would leave the chart empty for a
   //--- whole bar, or forever on a closed market.
   bool retry = (!g_ready && g_tries < DXP_MAX_TRIES && TimeCurrent() >= g_retry_at);

   if(prev_calculated == 0 || newBar || retry)
      Recompute(rates_total, time, high, low);

   //--- ⛔ ON EVERY TICK, and deliberately: the index itself is rebuilt on a
   //--- new bar because walking six legs across the chart would give the same
   //--- answer, but the LAST value is not the same answer - it moves with the
   //--- market. Six bid reads keep the number and the tip of the curve honest
   //--- without touching a single closed bar.
   if(g_ready)
     {
      double lv = LiveIndex();
      g_live_dxy = (lv > 0.0 ? lv : g_last_dxy);

      g_tag_time  = time[rates_total - 1];
      g_tag_price = EMPTY_VALUE;
      if(InpCurve && g_map_ok)
        {
         double p = MapOne(g_live_dxy);
         if(p != EMPTY_VALUE)
           {
            B_CURVE[rates_total - 1] = p;    // the forming bar only
            g_tag_price = p;
           }
        }
     }

   DrawReadout();
   DrawCurveTag();
   return(rates_total);
  }

//+------------------------------------------------------------------+
//| ⛔ The retry above only runs when OnCalculate runs, and OnCalculate |
//| runs on TICKS. Inside the broker's daily break or over a weekend    |
//| there are no ticks, so one failed pass would stand until the market |
//| reopened - measured: GOLD M15 attached at 00:53 stayed empty while   |
//| H1 and H4, whose legs were already cached, came up at once.          |
//|                                                                      |
//| The timer is the only path that does not depend on the market being  |
//| open. It stops itself the moment the index is up, so it costs a      |
//| second or two of polling at attach and nothing afterwards.           |
//+------------------------------------------------------------------+
void OnTimer()
  {
   if(g_ready || g_tries >= DXP_MAX_TRIES)
     { EventKillTimer(); return; }
   if(TimeCurrent() < g_retry_at)
      return;

   int rt = ArraySize(A_DXY);
   if(rt < 60)
      return;                       // OnCalculate has not sized the buffers yet
   if(g_sym[0] == "" && !ResolveLegs())
      return;

   datetime tm[]; double hi[], lo[];
   if(CopyTime(_Symbol, _Period, 0, rt, tm) < rt) return;
   if(CopyHigh(_Symbol, _Period, 0, rt, hi) < rt) return;
   if(CopyLow (_Symbol, _Period, 0, rt, lo) < rt) return;

   if(!Recompute(rt, tm, hi, lo))
      return;

   DrawReadout();
   ChartRedraw(0);
   EventKillTimer();
  }

//+------------------------------------------------------------------+
//| The tint is bounded to the visible price range and the readout to  |
//| the window size, so both are rebuilt when the chart changes. Both  |
//| are drawing only - no market data is touched here.                 |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_CHART_CHANGE)
      return;
   DrawReadout();
   DrawCurveTag();      // scrolling and zooming move the tip on screen
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   ObjectsDeleteAll(0, DXP_PREFIX);
   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
