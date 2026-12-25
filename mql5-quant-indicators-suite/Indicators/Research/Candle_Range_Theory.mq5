//+------------------------------------------------------------------+
//|                                          Candle Range Theory.mq5 |
//|                                                        algoteknik |
//|                         https://www.mql5.com/en/users/bugraky123 |
//+------------------------------------------------------------------+
//| Candle Range Theory on one chart.                                  |
//|                                                                    |
//| C1 is a closed higher timeframe candle, its high and low are the   |
//| range. C2 is the next candle: a bearish CRT trades above C1's high |
//| and closes back inside the range, a bullish CRT mirrors that below |
//| the low. The target is the opposite extreme of C1, the 50% line is |
//| C1's midpoint and the invalidation is C2's sweep extreme.          |
//|                                                                    |
//| The engine is transcribed line by line from crt_port.py, which is  |
//| the executable specification; the verification gate runs both on  |
//| the same bars and requires the two event lists to be identical.    |
//| Where this file and the port disagree, the port is the spec.       |
//|                                                                    |
//| Zero indicator buffers: everything is a chart object with the bare |
//| prefix ATCRT_, swept in OnInit before drawing and in OnDeinit.     |
//+------------------------------------------------------------------+
#property copyright "algoteknik"
#property link      "https://www.mql5.com/en/users/bugraky123"
#define ATCRT_VERSION "1.0"
#property version   ATCRT_VERSION
#property description "Candle Range Theory on one chart: higher timeframe range candles, sweeps and closes back inside, the 50% line, target and invalidation with a lifecycle, New York time 4H and daily candles, killzones, and lower timeframe confirmation (market structure shift, fair value gap, order block)."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include <Generic\HashMap.mqh>
#include <Generic\HashSet.mqh>

//--- Bare product prefix. Never ChartID() in it (MQLPASS 3 Blok 2): chart
//--- ids change on restart while objects come back from the profile.
#define ATCRT_PFX        "ATCRT_"
#define ATCRT_MAX_SCAN   500        // HTF candles examined as C2, newest first
#define ATCRT_LOOKBACK   300        // chart bars searched back from the sweep bar
#define ATCRT_MAX_FVG    3          // gaps kept per CRT, nearest to the MSS first
#define ATCRT_REF_PERIOD 3600       // reference market read on H1
#define ATCRT_INF        ((datetime)32535215999)

//+------------------------------------------------------------------+
//| Enums                                                             |
//+------------------------------------------------------------------+
enum ENUM_ATCRT_HTF
  {
   ATCRT_HTF_AUTO = 0,     // Auto, paired to the chart timeframe
   ATCRT_HTF_M5   = 1,     // M5
   ATCRT_HTF_M15  = 2,     // M15
   ATCRT_HTF_M30  = 3,     // M30
   ATCRT_HTF_H1   = 4,     // H1
   ATCRT_HTF_H4   = 5,     // H4
   ATCRT_HTF_D1   = 6,     // D1
   ATCRT_HTF_W1   = 7,     // W1
   ATCRT_HTF_MN1  = 8      // MN1
  };

enum ENUM_ATCRT_BOTH
  {
   ATCRT_BOTH_IGNORE   = 0, // Not a CRT
   ATCRT_BOTH_CLASSIFY = 1  // Classify by the close against C1's 50%
  };

enum ENUM_ATCRT_CONFIRM
  {
   ATCRT_CONFIRM_C2_CLOSE = 0, // C2 closes back inside the range
   ATCRT_CONFIRM_C3_BREAK = 1  // C3 also closes beyond C2's opposite extreme
  };

enum ENUM_ATCRT_OBZONE
  {
   ATCRT_OB_BODY = 0,       // Candle body
   ATCRT_OB_FULL = 1        // Full range, wick to wick
  };

enum ENUM_ATCRT_OFFSET
  {
   ATCRT_OFFSET_AUTO   = 0, // Measured from the reference market
   ATCRT_OFFSET_MANUAL = 1  // Manual offsets below
  };

//+------------------------------------------------------------------+
//| Inputs                                                            |
//+------------------------------------------------------------------+
input group "1. HTF & Alignment"
input ENUM_ATCRT_HTF    InpHTF                = ATCRT_HTF_AUTO;         // CRT timeframe
input bool              InpNYAlignedCandles   = true;                   // Build H4 and D1 candles on New York time
input int               InpNYAnchorHour       = 17;                     // New York anchor hour, candles start here
input int               InpNYAnchorMinute     = 0;                      // New York anchor minute

input group "2. CRT Detection"
input ENUM_ATCRT_BOTH   InpBothSidesSweep     = ATCRT_BOTH_IGNORE;      // C2 takes both sides of C1
input bool              InpRequireCloseInside = true;                   // C2 must close back inside the range
input ENUM_ATCRT_CONFIRM InpConfirmRule       = ATCRT_CONFIRM_C2_CLOSE; // Confirmation rule

input group "3. Targets & Lifecycle"
input int               InpExpiryCandles      = 3;                      // Expire after this many CRT candles after C2

input group "4. LTF Confirmation"
input bool              InpShowMSS            = true;                   // Show the market structure shift
input int               InpSwingStrength      = 2;                      // Swing strength, bars on each side
input bool              InpShowFVG            = true;                   // Show fair value gaps in the displacement leg
input bool              InpShowOB             = true;                   // Show the order block
input ENUM_ATCRT_OBZONE InpOBZone             = ATCRT_OB_BODY;          // Order block zone

input group "5. New York Time & Killzones"
input bool              InpShowKillzones      = true;                   // Show killzones
input int               InpLondonKZStartHour  = 2;                      // London killzone start hour, NY time
input int               InpLondonKZStartMin   = 0;                      // London killzone start minute
input int               InpLondonKZEndHour    = 5;                      // London killzone end hour, NY time
input int               InpLondonKZEndMin     = 0;                      // London killzone end minute
input int               InpNewYorkKZStartHour = 7;                      // New York killzone start hour, NY time
input int               InpNewYorkKZStartMin  = 0;                      // New York killzone start minute
input int               InpNewYorkKZEndHour   = 10;                     // New York killzone end hour, NY time
input int               InpNewYorkKZEndMin    = 0;                      // New York killzone end minute
input bool              InpShowKey4HMarkers   = true;                   // Mark the 01:00, 05:00 and 09:00 NY 4H candles
input int               InpKillzoneDays       = 5;                      // Days of killzones and markers
input ENUM_ATCRT_OFFSET InpBrokerOffsetMode   = ATCRT_OFFSET_AUTO;      // Broker clock
input string            InpReferenceSymbols   = "XAUUSD,GOLD,XAU";      // Reference market name parts, comma separated
input int               InpManualWinterOffset = 2;                      // Manual broker offset in US winter, hours from UTC
input int               InpManualSummerOffset = 3;                      // Manual broker offset in US summer, hours from UTC

input group "6. Display & History"
input int               InpMaxCRT             = 5;                      // Resolved CRTs kept, active ones always stay
input bool              InpShowLabels         = true;                   // Show labels
input int               InpLabelFontSize      = 8;                      // Label font size
input int               InpFadePercent        = 40;                     // Resolved CRT strength, percent
input int               InpRangeFillPercent   = 12;                     // Range box fill strength, percent
input int               InpKillzonePercent    = 14;                     // Killzone band strength, percent

input group "7. Colors"
input color             InpColRange           = C'95,110,125';          // Range box, slate
input color             InpColBear            = C'180,100,90';          // Bearish CRT levels, soft brick
input color             InpColBull            = C'90,150,110';          // Bullish CRT levels, soft sage
input color             InpColHalf            = C'170,140,60';          // CRT 50%, muted gold
input color             InpColMSS             = C'140,120,150';         // MSS line, muted violet
input color             InpColFVGBull         = C'70,110,130';          // Bullish FVG, blue-teal
input color             InpColFVGBear         = C'150,120,70';          // Bearish FVG, amber-brown
input color             InpColOB              = C'110,130,150';         // Order block, steel
input color             InpColKZLondon        = C'70,90,125';           // London killzone band
input color             InpColKZNewYork       = C'125,95,70';           // New York killzone band
input color             InpColKeyMarker       = C'130,130,130';         // Key 4H candle markers

#ifdef ATCRT_DEV
input group "DEV"
input string            InpDevTag             = "";                     // Dump file name suffix
#endif

//+------------------------------------------------------------------+
//| Types                                                             |
//+------------------------------------------------------------------+
#define ATCRT_BEAR  (-1)
#define ATCRT_BULL  (1)

enum ENUM_ATCRT_STATE
  {
   ST_FORMING = 0,
   ST_CONFIRMED,
   ST_HALF,
   ST_TARGET,
   ST_INVALID,
   ST_EXPIRED,
   ST_AMBIG
  };

enum ENUM_ATCRT_EVENT
  {
   EV_CONFIRMED = 0,
   EV_HALF,
   EV_TARGET,
   EV_INVALID,
   EV_EXPIRED,
   EV_AMBIG
  };

struct SCandle
  {
   long              key;
   datetime          start;
   datetime          end;
   double            o;
   double            h;
   double            l;
   double            c;
   int               b0;
   int               b1;
  };

struct SEvent
  {
   int               type;
   datetime          t;
   datetime          det;
  };

struct SFvg
  {
   datetime          t3;
   double            top;
   double            bot;
   datetime          t1;
   datetime          fill;
  };

struct SCrt
  {
   int               d;
   bool              weak;
   int               i;
   datetime          c1s;
   datetime          c1e;
   datetime          c2s;
   datetime          c2e;
   double            c1h;
   double            c1l;
   double            c2h;
   double            c2l;
   double            c2c;
   double            mid;
   double            target;
   double            inval;
   datetime          sweep_t;
   datetime          t_conf;
   int               state;
   SEvent            ev[4];
   int               nev;
   datetime          d_act;
   datetime          d_term;
   bool              hasMss;
   datetime          mss_t;
   double            mss_level;
   datetime          mss_swing_t;
   datetime          mss_h_t;
   SFvg              fvg[3];
   int               nfvg;
   bool              hasOb;
   datetime          ob_t;
   double            ob_top;
   double            ob_bot;
   bool              live;
  };

struct SOffRec
  {
   datetime          from;
   int               hours;
  };

//+------------------------------------------------------------------+
//| Globals                                                           |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES g_chartTf  = PERIOD_CURRENT;
ENUM_TIMEFRAMES g_htf      = PERIOD_CURRENT;
ENUM_TIMEFRAMES g_baseTf   = PERIOD_CURRENT;
bool            g_tfOk     = false;
string          g_tfReason = "";
bool            g_ny       = false;
bool            g_baseIsChart = true;

MqlRates        g_rc[];            // chart bars, oldest first, last one forming
MqlRates        g_rb[];            // base bars when base != chart
MqlRates        g_rr[];            // reference market H1
int             g_nc = 0;          // effective counts (replay truncates them)
int             g_nb = 0;
int             g_nr = 0;

SOffRec         g_offs[];
int             g_noffs    = 0;
bool            g_offAuto  = false;
string          g_refName  = "";
string          g_offSource = "";
string          g_offReported = "";

SCandle         g_cd[];
int             g_ncd      = 0;
int             g_cidx[];
int             g_L        = -1;

SCrt            g_com[];           // committed: decided by closed bars only
int             g_ncom     = 0;
SCrt            g_view[];          // committed + live overlay
int             g_nview    = 0;

int             g_ambigNoData = 0;
ulong           g_refFailSince   = 0;    // first failed reference load, 0 = none
ulong           g_drillFailSince = 0;    // first M1 not-ready answer, 0 = none
bool            g_refPending  = false;   // clock still loading, killzones wait
ulong           g_usLoad = 0, g_usCommit = 0, g_usLive = 0, g_usRender = 0;   // last pass, microseconds
bool            g_clockReady  = true;
bool            g_committed   = false;
bool            g_needCommit  = true;
datetime        g_lastChartT  = 0;
datetime        g_lastBaseT   = 0;
int             g_retryMs     = 250;
bool            g_timerOn     = false;
bool            g_commentOwned = false;
string          g_commentText = "";

color           g_bg = clrBlack;
string          g_arrowDn = "";
string          g_arrowUp = "";

#ifdef ATCRT_DEV
bool            g_dumped = false;
#endif

//+------------------------------------------------------------------+
//| Calendar - UTC arithmetic only, Sunday = 0                        |
//+------------------------------------------------------------------+
datetime MakeT(const int y,const int mon,const int d,const int hh,const int mm)
  {
   MqlDateTime s;
   s.year=y; s.mon=mon; s.day=d; s.hour=hh; s.min=mm; s.sec=0;
   s.day_of_week=0; s.day_of_year=0;
   return(StructToTime(s));
  }

int DowOf(const datetime t)
  {
   MqlDateTime s;
   TimeToStruct(t,s);
   return(s.day_of_week);
  }

int NthDowOfMonth(const int y,const int mon,const int wantDow,const int nth)
  {
   datetime first = MakeT(y,mon,1,0,0);
   int firstDow = 1 + ((wantDow - DowOf(first)) + 7) % 7;
   return(firstDow + 7*(nth-1));
  }

//--- US rule since 2007: 2nd Sunday of March 07:00 UTC -> 1st Sunday of
//--- November 06:00 UTC. The argument is UTC, never broker time.
int      g_dstYear = -1;           // the two boundaries of one year, cached
datetime g_dstA    = 0;
datetime g_dstB    = 0;

bool IsUSDST(const datetime utc)
  {
   MqlDateTime s;
   TimeToStruct(utc,s);
   int y = s.year;
   if(y!=g_dstYear)
     {
      g_dstA = MakeT(y, 3,NthDowOfMonth(y, 3,0,2),7,0);
      g_dstB = MakeT(y,11,NthDowOfMonth(y,11,0,1),6,0);
      g_dstYear = y;
     }
   return(utc>=g_dstA && utc<g_dstB);
  }

long NYOffsetSec(const datetime utc)
  {
   return(IsUSDST(utc) ? -4*3600 : -5*3600);
  }

//--- New York wall clock -> UTC. EDT first: an hour that exists twice in
//--- November resolves to its first occurrence, an hour that does not
//--- exist in March falls back to EST.
datetime NYWallToUtc(const long wall)
  {
   for(int k=0;k<2;k++)
     {
      int h = (k==0 ? 4 : 5);
      datetime cand = (datetime)(wall + (long)h*3600);
      if(IsUSDST(cand) == (h==4))
         return(cand);
     }
   return((datetime)(wall + 5*3600));
  }

long FloorDiv(const long a,const long b)
  {
   long q = a / b;
   if((a % b != 0) && ((a < 0) != (b < 0)))
      q--;
   return(q);
  }

//+------------------------------------------------------------------+
//| Broker offset, measured from a Globex reference market            |
//| (MQLPASS 8.1). The chart's own symbol is never the anchor: FX is   |
//| trimmed to broker midnight at many brokers and reads an hour off.  |
//+------------------------------------------------------------------+
string ResolveReference(const string tokens)
  {
   string toks[];
   int k = StringSplit(tokens,(ushort)',',toks);
   int total = SymbolsTotal(false);
   for(int t=0;t<k;t++)
     {
      string tk = toks[t];
      StringTrimLeft(tk);
      StringTrimRight(tk);
      StringToUpper(tk);
      if(StringLen(tk)<3)
         continue;
      string best = "";
      for(int i=0;i<total;i++)
        {
         string nm = SymbolName(i,false);
         string up = nm;
         StringToUpper(up);
         if(up==tk)
            return(nm);
         if(StringFind(up,tk)>=0 && (best=="" || StringLen(nm)<StringLen(best)))
            best = nm;
        }
      if(best!="")
         return(best);
     }
   return("");
  }

//--- the whole-hour offset that puts the weekly open on Sunday 22:00 UTC
//--- (US summer) or 23:00 UTC (US winter): Globex opens 18:00 New York
bool SolveWeekOffset(const datetime firstBarAfterGap,int &off)
  {
   for(int o=-12;o<=14;o++)
     {
      datetime u = (datetime)((long)firstBarAfterGap - (long)o*3600);
      if(DowOf(u)!=0)
         continue;
      MqlDateTime s;
      TimeToStruct(u,s);
      if(s.hour != (IsUSDST(u) ? 22 : 23))
         continue;
      off = o;
      return(true);
     }
   return(false);
  }

//--- A record takes effect when the reference CLOSED before the weekend
//--- gap, so a Monday 00:00 FX bar that precedes the Globex reopen already
//--- reads the new week. Unsolved gaps (weekday holiday reopens) are skipped.
void BuildOffsetTable()
  {
   g_noffs = 0;
   ArrayResize(g_offs,0,1000);
   for(int i=1;i<g_nr;i++)
     {
      if((long)g_rr[i].time - (long)g_rr[i-1].time < 86400)
         continue;
      int off = 0;
      if(!SolveWeekOffset(g_rr[i].time,off))
         continue;
      ArrayResize(g_offs,g_noffs+1,1000);
      g_offs[g_noffs].from  = (datetime)((long)g_rr[i-1].time + ATCRT_REF_PERIOD);
      g_offs[g_noffs].hours = off;
      g_noffs++;
     }
  }

int OffsetHours(const datetime t)
  {
   if(!g_offAuto)
     {
      datetime approx = (datetime)((long)t - (long)InpManualWinterOffset*3600);
      return(IsUSDST(approx) ? InpManualSummerOffset : InpManualWinterOffset);
     }
   if(t < g_offs[0].from)
      return(g_offs[0].hours);
   int lo = 0, hi = g_noffs-1;
   while(lo<hi)
     {
      int mid = (lo+hi+1)/2;
      if(g_offs[mid].from <= t)
         lo = mid;
      else
         hi = mid-1;
     }
   return(g_offs[lo].hours);
  }

//+------------------------------------------------------------------+
//| Timeframe plumbing                                                |
//+------------------------------------------------------------------+
int TfSec(const ENUM_TIMEFRAMES tf)
  {
   return(PeriodSeconds(tf));
  }

string TfName(const ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);
   StringReplace(s,"PERIOD_","");
   return(s);
  }

ENUM_TIMEFRAMES HtfFromInput(const ENUM_ATCRT_HTF v)
  {
   switch(v)
     {
      case ATCRT_HTF_M5:  return(PERIOD_M5);
      case ATCRT_HTF_M15: return(PERIOD_M15);
      case ATCRT_HTF_M30: return(PERIOD_M30);
      case ATCRT_HTF_H1:  return(PERIOD_H1);
      case ATCRT_HTF_H4:  return(PERIOD_H4);
      case ATCRT_HTF_D1:  return(PERIOD_D1);
      case ATCRT_HTF_W1:  return(PERIOD_W1);
      case ATCRT_HTF_MN1: return(PERIOD_MN1);
     }
   return(PERIOD_CURRENT);
  }

bool ResolveHtf(const ENUM_TIMEFRAMES chart,ENUM_TIMEFRAMES &htf,string &why)
  {
   if(InpHTF==ATCRT_HTF_AUTO)
     {
      switch(chart)
        {
         case PERIOD_M1:  htf = PERIOD_M15; return(true);
         case PERIOD_M5:  htf = PERIOD_H1;  return(true);
         case PERIOD_M15: htf = PERIOD_H4;  return(true);
         case PERIOD_M30: htf = PERIOD_H4;  return(true);
         case PERIOD_H1:  htf = PERIOD_D1;  return(true);
         case PERIOD_H4:  htf = PERIOD_W1;  return(true);
         case PERIOD_D1:  htf = PERIOD_MN1; return(true);
        }
      why = "no automatic CRT timeframe for " + TfName(chart) + " - choose one in the inputs";
      return(false);
     }
   htf = HtfFromInput(InpHTF);
   if(TfSec(htf) <= TfSec(chart))
     {
      why = "the CRT timeframe must be above the chart timeframe";
      return(false);
     }
   return(true);
  }

bool IsNYMode(const ENUM_TIMEFRAMES htf)
  {
   return(InpNYAlignedCandles && (htf==PERIOD_H4 || htf==PERIOD_D1));
  }

bool Aligned(const ENUM_TIMEFRAMES tf,const ENUM_TIMEFRAMES htf)
  {
   int ptf = TfSec(tf), phtf = TfSec(htf);
   if(ptf >= phtf)
      return(false);
   if(IsNYMode(htf))
      return((3600 % ptf == 0) && ((InpNYAnchorMinute*60) % ptf == 0));
   if(htf==PERIOD_W1 || htf==PERIOD_MN1)
      return(ptf <= 86400);
   return(phtf % ptf == 0);
  }

ENUM_TIMEFRAMES ResolveBase(const ENUM_TIMEFRAMES chart,const ENUM_TIMEFRAMES htf)
  {
   if(Aligned(chart,htf))
      return(chart);
   ENUM_TIMEFRAMES cands[3] = {PERIOD_M15,PERIOD_M5,PERIOD_M1};
   for(int k=0;k<3;k++)
      if(TfSec(cands[k]) <= TfSec(chart) && Aligned(cands[k],htf))
         return(cands[k]);
   return(PERIOD_M1);
  }

int MaxCandleSec(const ENUM_TIMEFRAMES htf)
  {
   return(htf==PERIOD_MN1 ? 31*86400 : TfSec(htf));
  }

int BarsNeeded(const ENUM_TIMEFRAMES htf,const ENUM_TIMEFRAMES tf,const int extra)
  {
   int ratio = (int)MathCeil((double)MaxCandleSec(htf) / (double)TfSec(tf));
   return(ratio*(ATCRT_MAX_SCAN+3) + extra + 16);
  }

//+------------------------------------------------------------------+
//| Bar accessors - base reads the chart array when base == chart     |
//+------------------------------------------------------------------+
datetime BT(const int i) { return(g_baseIsChart ? g_rc[i].time : g_rb[i].time); }
double   BO(const int i) { return(g_baseIsChart ? g_rc[i].open : g_rb[i].open); }
double   BH(const int i) { return(g_baseIsChart ? g_rc[i].high : g_rb[i].high); }
double   BL(const int i) { return(g_baseIsChart ? g_rc[i].low  : g_rb[i].low);  }
double   BC(const int i) { return(g_baseIsChart ? g_rc[i].close: g_rb[i].close);}
int      NB()            { return(g_baseIsChart ? g_nc : g_nb); }

int LowerBoundChart(const datetime v)
  {
   int lo = 0, hi = g_nc;
   while(lo<hi)
     {
      int mid = (lo+hi)/2;
      if(g_rc[mid].time < v)
         lo = mid+1;
      else
         hi = mid;
     }
   return(lo);
  }

//+------------------------------------------------------------------+
//| Data. 1 = ready, 0 = not ready yet (retry), never partial data.   |
//+------------------------------------------------------------------+
bool SeriesReady(const string sym,const ENUM_TIMEFRAMES tf)
  {
   if(MQLInfoInteger(MQL_TESTER))
      return(true);
   if(!TerminalInfoInteger(TERMINAL_CONNECTED))
      return(true);                 // offline: the local history is all there is
   return((bool)SeriesInfoInteger(sym,tf,SERIES_SYNCHRONIZED));
  }

int LoadCount(const string sym,const ENUM_TIMEFRAMES tf,const int count,MqlRates &out[])
  {
   ArraySetAsSeries(out,false);
   ResetLastError();
   int n = CopyRates(sym,tf,0,count,out);
   if(n<=0)
      return(0);
   if(!SeriesReady(sym,tf))
      return(0);
   if(n<count)
     {
      int avail = Bars(sym,tf);
      if(avail>n)
         return(0);
     }
   return(n);
  }

bool LoadAll(string &why)
  {
   int k = InpSwingStrength;
   if(g_baseIsChart)
     {
      int need = BarsNeeded(g_htf,g_chartTf,ATCRT_LOOKBACK+k);
      int n = LoadCount(_Symbol,g_chartTf,need,g_rc);
      if(n<=0) { why = "chart history"; return(false); }
      g_nc = n;
      g_nb = n;
     }
   else
     {
      int nc = LoadCount(_Symbol,g_chartTf,BarsNeeded(g_htf,g_chartTf,ATCRT_LOOKBACK+k),g_rc);
      if(nc<=0) { why = "chart history"; return(false); }
      int nb = LoadCount(_Symbol,g_baseTf,BarsNeeded(g_htf,g_baseTf,0),g_rb);
      if(nb<=0) { why = TfName(g_baseTf) + " history"; return(false); }
      g_nc = nc;
      g_nb = nb;
     }
   if(g_nc<ATCRT_LOOKBACK/2 || NB()<8)
     {
      why = "chart history";
      return(false);
     }
   //--- reference market for the broker clock
   g_offAuto = false;
   g_nr = 0;
   g_clockReady = true;
   g_refPending = false;
   bool needClock = (g_ny || InpShowKillzones || InpShowKey4HMarkers);
   if(needClock && InpBrokerOffsetMode==ATCRT_OFFSET_AUTO)
     {
      if(g_refName=="")
         g_refName = ResolveReference(InpReferenceSymbols);
      if(g_refName!="")
        {
         SymbolSelect(g_refName,true);
         datetime from = (datetime)((long)BT(0) - 8*86400);
         datetime to   = BT(NB()-1);
         ArraySetAsSeries(g_rr,false);
         ResetLastError();
         int n = CopyRates(g_refName,PERIOD_H1,from,to,g_rr);
         if(n<=0 || !SeriesReady(g_refName,PERIOD_H1))
           {
            //--- The budget is TIME, not attempts: every tick calls this, and
            //--- a count was spent in two seconds on a live chart before the
            //--- reference H1 series had even started to load (measured).
            //--- New York candles cannot be built without the clock, so they
            //--- wait; killzones alone never hold the CRTs back - they are
            //--- simply not drawn until the clock is known. After the budget
            //--- the manual offsets take over and the status line says so.
            if(g_refFailSince==0)
               g_refFailSince = GetTickCount64();
            bool budgetLeft = (GetTickCount64() - g_refFailSince) < 30000;
            if(budgetLeft)
              {
               if(g_ny)
                 {
                  why = g_refName + " H1 history";
                  return(false);
                 }
               g_refPending = true;
               g_clockReady = false;
              }
            g_noffs = 0;
           }
         else
           {
            g_refFailSince = 0;
            g_nr = n;
            BuildOffsetTable();
            g_offAuto = (g_noffs>0);
           }
        }
     }
   if(!needClock)
      g_offSource = "";
   else if(InpBrokerOffsetMode==ATCRT_OFFSET_MANUAL)
      g_offSource = "manual";
   else if(g_offAuto)
      g_offSource = "auto from " + g_refName;
   else if(g_refPending)
      g_offSource = "";
   else
      g_offSource = "manual fallback, reference market unavailable";
   return(true);
  }

//+------------------------------------------------------------------+
//| Candles                                                           |
//+------------------------------------------------------------------+
long KeyNative(const datetime t,const ENUM_TIMEFRAMES htf)
  {
   if(htf==PERIOD_W1)
      return(FloorDiv((long)t - 259200,604800));      // MT5 weeks open Sunday 00:00
   if(htf==PERIOD_MN1)
     {
      MqlDateTime s;
      TimeToStruct(t,s);
      return((long)s.year*12 + s.mon - 1);
     }
   return(FloorDiv((long)t,TfSec(htf)));
  }

datetime StartNative(const long key,const ENUM_TIMEFRAMES htf)
  {
   if(htf==PERIOD_W1)
      return((datetime)(key*604800 + 259200));
   if(htf==PERIOD_MN1)
     {
      int y = (int)FloorDiv(key,12);
      int m = (int)(key - (long)y*12);
      return(MakeT(y,m+1,1,0,0));
     }
   return((datetime)(key*TfSec(htf)));
  }

//--- The first candle is dropped: nothing proves the loaded window starts at
//--- its bucket start. Its bars get candle index -1.
void BuildCandles()
  {
   int n = NB();
   ArrayResize(g_cidx,n,1000);
   ArrayResize(g_cd,0,1000);
   int cnt = 0;
   long P = TfSec(g_htf);
   long A = (long)InpNYAnchorHour*3600 + (long)InpNYAnchorMinute*60;
   long lastKey = 0;
   bool have = false;
   for(int i=0;i<n;i++)
     {
      datetime ti = BT(i);
      long k;
      int off = 0;
      if(g_ny)
        {
         off = OffsetHours(ti);
         datetime u = (datetime)((long)ti - (long)off*3600);
         long wall = (long)u + NYOffsetSec(u);
         k = FloorDiv(wall - A,P);
        }
      else
         k = KeyNative(ti,g_htf);
      if(have && k<lastKey)
         k = lastKey;
      if(!have || k!=lastKey)
        {
         ArrayResize(g_cd,cnt+1,1000);
         g_cd[cnt].key = k;
         if(g_ny)
           {
            g_cd[cnt].start = (datetime)((long)NYWallToUtc(k*P + A) + (long)off*3600);
            g_cd[cnt].end   = (datetime)((long)NYWallToUtc((k+1)*P + A) + (long)off*3600);
           }
         else
           {
            g_cd[cnt].start = StartNative(k,g_htf);
            g_cd[cnt].end   = StartNative(k+1,g_htf);
           }
         g_cd[cnt].o = BO(i);
         g_cd[cnt].h = BH(i);
         g_cd[cnt].l = BL(i);
         g_cd[cnt].c = BC(i);
         g_cd[cnt].b0 = i;
         g_cd[cnt].b1 = i;
         cnt++;
         lastKey = k;
         have = true;
        }
      else
        {
         if(BH(i) > g_cd[cnt-1].h)
            g_cd[cnt-1].h = BH(i);
         if(BL(i) < g_cd[cnt-1].l)
            g_cd[cnt-1].l = BL(i);
         g_cd[cnt-1].c = BC(i);
         g_cd[cnt-1].b1 = i;
        }
      g_cidx[i] = cnt-1;
     }
   if(cnt==0)
     {
      g_ncd = 0;
      return;
     }
   int droppedB1 = g_cd[0].b1;
   for(int c=1;c<cnt;c++)
      g_cd[c-1] = g_cd[c];
   cnt--;
   ArrayResize(g_cd,cnt,1000);
   for(int i=0;i<n;i++)
      g_cidx[i] = (i<=droppedB1 ? -1 : g_cidx[i]-1);
   g_ncd = cnt;
  }

//+------------------------------------------------------------------+
//| Engine - detection                                                |
//+------------------------------------------------------------------+
int Detect(const SCandle &c1,const SCandle &c2,const bool requireInside,bool &weak)
  {
   bool hi = (c2.h > c1.h);
   bool lo = (c2.l < c1.l);
   bool inside = (c2.c < c1.h) && (c2.c > c1.l);
   int d = 0;
   weak = false;
   if(hi && lo)
     {
      if(InpBothSidesSweep==ATCRT_BOTH_IGNORE)
         return(0);
      double mid = (c1.h + c1.l) * 0.5;
      if(c2.c < mid)
         d = ATCRT_BEAR;
      else if(c2.c > mid)
         d = ATCRT_BULL;
      else
         return(0);
     }
   else if(hi)
      d = ATCRT_BEAR;
   else if(lo)
      d = ATCRT_BULL;
   else
      return(0);
   if(requireInside && InpRequireCloseInside && !inside)
      return(0);
   weak = !inside;
   return(d);
  }

void ClearCrt(SCrt &x)
  {
   x.d = 0; x.weak = false; x.i = -1;
   x.c1s = 0; x.c1e = 0; x.c2s = 0; x.c2e = 0;
   x.c1h = 0; x.c1l = 0; x.c2h = 0; x.c2l = 0; x.c2c = 0;
   x.mid = 0; x.target = 0; x.inval = 0;
   x.sweep_t = 0; x.t_conf = 0;
   x.state = ST_CONFIRMED;
   x.nev = 0;
   for(int e=0;e<4;e++) { x.ev[e].type = 0; x.ev[e].t = 0; x.ev[e].det = 0; }
   x.d_act = ATCRT_INF; x.d_term = ATCRT_INF;
   x.hasMss = false; x.mss_t = 0; x.mss_level = 0; x.mss_swing_t = 0; x.mss_h_t = 0;
   x.nfvg = 0;
   for(int f=0;f<3;f++) { x.fvg[f].t3 = 0; x.fvg[f].top = 0; x.fvg[f].bot = 0; x.fvg[f].t1 = 0; x.fvg[f].fill = 0; }
   x.hasOb = false; x.ob_t = 0; x.ob_top = 0; x.ob_bot = 0;
   x.live = false;
  }

//--- liveHigh/liveLow override the forming base bar (index NB()-1) when
//--- useLive is set; the committed pass never reads that bar.
void MakeCrt(const SCandle &c1,const SCandle &c2,const int i,const int d,const bool weak,
             SCrt &x,const bool useLive,const double liveHigh,const double liveLow)
  {
   ClearCrt(x);
   x.d = d; x.weak = weak; x.i = i;
   x.c1s = c1.start; x.c1e = c1.end; x.c2s = c2.start; x.c2e = c2.end;
   x.c1h = c1.h; x.c1l = c1.l; x.c2h = c2.h; x.c2l = c2.l; x.c2c = c2.c;
   x.mid = (c1.h + c1.l) * 0.5;
   x.target = (d==ATCRT_BEAR ? c1.l : c1.h);
   x.inval  = (d==ATCRT_BEAR ? c2.h : c2.l);
   int nb = NB();
   x.sweep_t = BT(c2.b0);
   for(int b=c2.b0;b<=c2.b1;b++)
     {
      double bh = (useLive && b==nb-1) ? liveHigh : BH(b);
      double bl = (useLive && b==nb-1) ? liveLow  : BL(b);
      if((d==ATCRT_BEAR && bh==c2.h) || (d==ATCRT_BULL && bl==c2.l))
        {
         x.sweep_t = BT(b);
         break;
        }
     }
  }

void AddEvent(SCrt &x,const int type,const datetime t,const datetime det)
  {
   if(x.nev>=4)
      return;
   x.ev[x.nev].type = type;
   x.ev[x.nev].t    = t;
   x.ev[x.nev].det  = det;
   x.nev++;
  }

//+------------------------------------------------------------------+
//| Engine - lifecycle                                                |
//+------------------------------------------------------------------+
//--- Order of target and invalidation inside one base bar, on M1.
//--- Returns the state, or -1 when M1 history is not ready yet.
int Drill(const SCrt &x,const datetime tBar,datetime &m1t)
  {
   m1t = 0;
   if(g_baseTf==PERIOD_M1)
      return(ST_AMBIG);
   MqlRates r[];
   ArraySetAsSeries(r,false);
   datetime to = (datetime)((long)tBar + TfSec(g_baseTf) - 1);
   ResetLastError();
   int n = CopyRates(_Symbol,PERIOD_M1,tBar,to,r);
   if(n<=0)
     {
      //--- a time budget, not a count: ticks call this many times a second
      if(!SeriesReady(_Symbol,PERIOD_M1))
        {
         if(g_drillFailSince==0)
            g_drillFailSince = GetTickCount64();
         if(GetTickCount64() - g_drillFailSince < 30000)
            return(-1);
        }
      g_ambigNoData++;
      return(ST_AMBIG);
     }
   for(int j=0;j<n;j++)
     {
      bool tT, tI;
      if(x.d==ATCRT_BEAR) { tT = (r[j].low  <= x.target); tI = (r[j].high > x.inval); }
      else                { tT = (r[j].high >= x.target); tI = (r[j].low  < x.inval); }
      if(tT && tI) { m1t = r[j].time; return(ST_AMBIG); }
      if(tT)       { m1t = r[j].time; return(ST_TARGET); }
      if(tI)       { m1t = r[j].time; return(ST_INVALID); }
     }
   g_ambigNoData++;
   return(ST_AMBIG);
  }

//--- Walk closed base bars inside the InpExpiryCandles candles after C2.
//--- Returns false only when M1 history needed for an ordering is not ready.
bool Lifecycle(SCrt &x,const int nClosedBase)
  {
   int N = InpExpiryCandles;
   int i = x.i;
   bool half = false;
   int startB = g_cd[i].b1 + 1;
   for(int b=startB;b<nClosedBase;b++)
     {
      int ci = g_cidx[b];
      if(ci > i+N)
         break;
      bool tT, tI, tH;
      if(x.d==ATCRT_BEAR)
        {
         tT = (BL(b) <= x.target); tI = (BH(b) > x.inval); tH = (BL(b) <= x.mid);
        }
      else
        {
         tT = (BH(b) >= x.target); tI = (BL(b) < x.inval); tH = (BH(b) >= x.mid);
        }
      datetime tb = BT(b);
      if(tT && tI)
        {
         datetime m1t = 0;
         int res = Drill(x,tb,m1t);
         if(res<0)
            return(false);
         if(res==ST_TARGET && !half)
           {
            AddEvent(x,EV_HALF,tb,0);
            half = true;
           }
         AddEvent(x,(res==ST_TARGET ? EV_TARGET : (res==ST_INVALID ? EV_INVALID : EV_AMBIG)),tb,m1t);
         x.state = res;
         x.d_term = (datetime)((long)tb + 1);
         break;
        }
      if(tT)
        {
         if(!half)
           {
            AddEvent(x,EV_HALF,tb,0);
            half = true;
           }
         AddEvent(x,EV_TARGET,tb,0);
         x.state = ST_TARGET;
         x.d_term = (datetime)((long)tb + 1);
         break;
        }
      if(tI)
        {
         AddEvent(x,EV_INVALID,tb,0);
         x.state = ST_INVALID;
         x.d_term = (datetime)((long)tb + 1);
         break;
        }
      if(tH && !half)
        {
         AddEvent(x,EV_HALF,tb,0);
         half = true;
         x.state = ST_HALF;
        }
     }
   if(!IsResolved(x.state) && i+N <= g_L)
     {
      datetime te = g_cd[i+N].end;
      AddEvent(x,EV_EXPIRED,te,0);
      x.state = ST_EXPIRED;
      x.d_term = te;
     }
   datetime dAct = x.d_term;
   for(int e=0;e<x.nev;e++)
      if(x.ev[e].type==EV_HALF)
        {
         datetime h1 = (datetime)((long)x.ev[e].t + 1);
         if(h1 < dAct)
            dAct = h1;
         break;
        }
   x.d_act = dAct;
   return(true);
  }

bool IsResolved(const int st)
  {
   return(st==ST_TARGET || st==ST_INVALID || st==ST_EXPIRED || st==ST_AMBIG);
  }

//+------------------------------------------------------------------+
//| Engine - structure on the chart timeframe                         |
//|                                                                   |
//| sweep bar h : first closed chart bar inside C2 holding C2's        |
//|               extreme (highest high for bearish)                   |
//| swing ref   : most recent swing low (bearish) whose right side had |
//|               closed by h: s + k <= h, searched LOOKBACK bars.     |
//|               MT5 Fractals convention: >= the k older bars and     |
//|               strictly beyond the k newer bars.                    |
//| MSS         : first closed chart bar after h closing below the     |
//|               swing low while the CRT is still FORMING/CONFIRMED   |
//|               at that bar's open.                                  |
//| FVG         : Quant Key Levels' definition - bearish when          |
//|               high[c3] < low[c1], gap [high[c3], low[c1]] - with   |
//|               c1 at or after h and c3 at or before the MSS bar,    |
//|               newest first, at most 3; filled when a later closed  |
//|               bar trades through the far edge, until the terminal  |
//|               state.                                               |
//| OB          : last up-close candle at or before h (bearish).       |
//+------------------------------------------------------------------+
void Structure(SCrt &x,const int jc)
  {
   int k = InpSwingStrength;
   datetime c2End = x.c2e;
   if(jc+1 < g_nc && g_rc[jc+1].time < c2End)
      c2End = g_rc[jc+1].time;
   int j0 = LowerBoundChart(x.c2s);
   int j1 = LowerBoundChart(c2End) - 1;
   if(j1 > jc)
      j1 = jc;
   if(j0 > j1)
      return;
   int h = j0;
   if(x.d==ATCRT_BEAR)
     {
      double ext = g_rc[j0].high;
      for(int j=j0;j<=j1;j++)
         if(g_rc[j].high > ext) { ext = g_rc[j].high; h = j; }
     }
   else
     {
      double ext = g_rc[j0].low;
      for(int j=j0;j<=j1;j++)
         if(g_rc[j].low < ext) { ext = g_rc[j].low; h = j; }
     }
   int sRef = -1;
   int loS = MathMax(k,h-ATCRT_LOOKBACK);
   for(int s=h-k;s>=loS;s--)
     {
      bool ok = true;
      for(int j=1;j<=k;j++)
        {
         if(x.d==ATCRT_BEAR)
           {
            if(!(g_rc[s].low <= g_rc[s-j].low && g_rc[s].low < g_rc[s+j].low)) { ok = false; break; }
           }
         else
           {
            if(!(g_rc[s].high >= g_rc[s-j].high && g_rc[s].high > g_rc[s+j].high)) { ok = false; break; }
           }
        }
      if(ok)
        {
         sRef = s;
         break;
        }
     }
   if(sRef<0)
      return;
   double level = (x.d==ATCRT_BEAR ? g_rc[sRef].low : g_rc[sRef].high);
   int m = -1;
   for(int j=h+1;j<=jc;j++)
     {
      if(g_rc[j].time >= x.d_act)
         break;
      if((x.d==ATCRT_BEAR && g_rc[j].close < level) || (x.d==ATCRT_BULL && g_rc[j].close > level))
        {
         m = j;
         break;
        }
     }
   if(m<0)
      return;
   x.hasMss = true;
   x.mss_t = g_rc[m].time;
   x.mss_level = level;
   x.mss_swing_t = g_rc[sRef].time;
   x.mss_h_t = g_rc[h].time;
   if(InpShowFVG)
     {
      for(int j=m;j>=h+2 && x.nfvg<ATCRT_MAX_FVG;j--)
        {
         double top, bot;
         bool hit;
         if(x.d==ATCRT_BEAR) { top = g_rc[j-2].low; bot = g_rc[j].high;   hit = (g_rc[j].high < g_rc[j-2].low); }
         else                { top = g_rc[j].low;   bot = g_rc[j-2].high; hit = (g_rc[j].low > g_rc[j-2].high); }
         if(!(hit && top > bot))
            continue;
         datetime fill = 0;
         for(int q=j+1;q<=jc;q++)
           {
            if(g_rc[q].time >= x.d_term)
               break;
            if((x.d==ATCRT_BEAR && g_rc[q].high >= top) || (x.d==ATCRT_BULL && g_rc[q].low <= bot))
              {
               fill = g_rc[q].time;
               break;
              }
           }
         x.fvg[x.nfvg].t3 = g_rc[j].time;
         x.fvg[x.nfvg].top = top;
         x.fvg[x.nfvg].bot = bot;
         x.fvg[x.nfvg].t1 = g_rc[j-2].time;
         x.fvg[x.nfvg].fill = fill;
         x.nfvg++;
        }
     }
   if(InpShowOB)
     {
      int loJ = MathMax(0,h-ATCRT_LOOKBACK);
      for(int j=h;j>=loJ;j--)
        {
         bool up = (g_rc[j].close > g_rc[j].open);
         bool dn = (g_rc[j].close < g_rc[j].open);
         if((x.d==ATCRT_BEAR && up) || (x.d==ATCRT_BULL && dn))
           {
            if(InpOBZone==ATCRT_OB_BODY)
              {
               x.ob_top = MathMax(g_rc[j].open,g_rc[j].close);
               x.ob_bot = MathMin(g_rc[j].open,g_rc[j].close);
              }
            else
              {
               x.ob_top = g_rc[j].high;
               x.ob_bot = g_rc[j].low;
              }
            x.ob_t = g_rc[j].time;
            x.hasOb = true;
            break;
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Engine - committed state: decided by CLOSED bars only. A pure     |
//| rebuild from the loaded bars, taken at the start of every bar;    |
//| every tick restores it and adds the live overlay on a copy.       |
//| Returns false when M1 needed for an ordering is not ready.        |
//+------------------------------------------------------------------+
bool Commit()
  {
   g_ambigNoData = 0;
   g_ncom = 0;
   ArrayResize(g_com,0,1000);
   g_L = -1;
   if(NB()<2 || g_nc<2)
     {
      g_ncd = 0;
      return(true);
     }
   BuildCandles();
   int nb = NB();
   datetime tCut = BT(nb-1);
   g_L = -1;
   for(int c=g_ncd-1;c>=0;c--)
      if(g_cd[c].end <= tCut)
        {
         g_L = c;
         break;
        }
   if(g_L<1)
      return(true);
   int jc = g_nc-2;
   int k = InpSwingStrength;
   int resolved = 0;
   int lowest = MathMax(1,g_L-ATCRT_MAX_SCAN+1);
   bool c3rule = (InpConfirmRule==ATCRT_CONFIRM_C3_BREAK);
   for(int i=g_L;i>=lowest;i--)
     {
      int j0 = LowerBoundChart(g_cd[i].start);
      if(j0 - ATCRT_LOOKBACK - k < 0)
         break;
      bool weak = false;
      int d = Detect(g_cd[i-1],g_cd[i],true,weak);
      if(d==0)
         continue;
      if(c3rule)
        {
         if(i+1 > g_L)
            continue;
         if(!((d==ATCRT_BEAR && g_cd[i+1].c < g_cd[i].l) || (d==ATCRT_BULL && g_cd[i+1].c > g_cd[i].h)))
            continue;
        }
      SCrt x;
      MakeCrt(g_cd[i-1],g_cd[i],i,d,weak,x,false,0.0,0.0);
      x.t_conf = (c3rule ? g_cd[i+1].end : g_cd[i].end);
      AddEvent(x,EV_CONFIRMED,x.t_conf,0);
      if(!Lifecycle(x,nb-1))
         return(false);
      Structure(x,jc);
      ArrayResize(g_com,g_ncom+1,1000);
      g_com[g_ncom] = x;
      g_ncom++;
      if(IsResolved(x.state))
        {
         resolved++;
         if(resolved >= InpMaxCRT)
            break;
        }
     }
   //--- ascending by C2 start
   for(int a=1;a<g_ncom;a++)
     {
      SCrt tmp = g_com[a];
      int b = a-1;
      while(b>=0 && g_com[b].c2s > tmp.c2s)
        {
         g_com[b+1] = g_com[b];
         b--;
        }
      g_com[b+1] = tmp;
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| Engine - live overlay: FORMING CRTs from the open candle, on a    |
//| copy of the committed list. The forming base bar is read fresh.   |
//+------------------------------------------------------------------+
bool LiveOverlay(const double liveOpen,const double liveHigh,const double liveLow,const double liveClose)
  {
   g_nview = g_ncom;
   ArrayResize(g_view,g_nview,1000);
   for(int v=0;v<g_ncom;v++)
      g_view[v] = g_com[v];
   if(g_ncd<=0)
      return(true);
   int nb = NB();
   int F = g_cidx[nb-1];
   if(F<1 || F>=g_ncd)
      return(true);
   int jc = g_nc-2;
   SCandle c2 = g_cd[F];
   c2.b1 = nb-1;
   double hh = liveHigh, ll = liveLow;
   for(int b=g_cd[F].b0;b<nb-1;b++)
     {
      if(BH(b) > hh) hh = BH(b);
      if(BL(b) < ll) ll = BL(b);
     }
   c2.h = hh;
   c2.l = ll;
   c2.c = liveClose;
   bool weak = false;
   int d = Detect(g_cd[F-1],c2,false,weak);
   if(d!=0)
     {
      SCrt x;
      MakeCrt(g_cd[F-1],c2,F,d,weak,x,true,liveHigh,liveLow);
      //--- C2 has not closed: whether it closes inside is not known yet, and
      //--- price standing outside the range is the normal state of a sweep
      x.weak = false;
      x.state = ST_FORMING;
      x.live = true;
      x.t_conf = 0;
      Structure(x,jc);
      ArrayResize(g_view,g_nview+1,1000);
      g_view[g_nview] = x;
      g_nview++;
     }
   if(InpConfirmRule==ATCRT_CONFIRM_C3_BREAK && F-1>=1 && F-1==g_L)
     {
      int i = F-1;
      bool weak2 = false;
      int d2 = Detect(g_cd[i-1],g_cd[i],true,weak2);
      if(d2!=0)
        {
         SCrt y;
         MakeCrt(g_cd[i-1],g_cd[i],i,d2,weak2,y,false,0.0,0.0);
         if(!Lifecycle(y,nb-1))
            return(false);
         y.state = ST_FORMING;
         y.live = true;
         Structure(y,jc);
         ArrayResize(g_view,g_nview+1,1000);
         g_view[g_nview] = y;
         g_nview++;
        }
     }
   //--- ascending by (C2 start, live)
   for(int a=1;a<g_nview;a++)
     {
      SCrt tmp = g_view[a];
      int b = a-1;
      while(b>=0 && (g_view[b].c2s > tmp.c2s || (g_view[b].c2s==tmp.c2s && g_view[b].live && !tmp.live)))
        {
         g_view[b+1] = g_view[b];
         b--;
        }
      g_view[b+1] = tmp;
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| Colors - MT5 has no alpha: blend with the chart background        |
//| blended = background + (color - background) x opacity             |
//+------------------------------------------------------------------+
color Blend(const color c,const int percent)
  {
   double op = MathMax(0.0,MathMin(100.0,(double)percent)) / 100.0;
   int cr = (int)(c & 0xFF),       cg = (int)((c >> 8) & 0xFF),    cb = (int)((c >> 16) & 0xFF);
   int br = (int)(g_bg & 0xFF),    bgg = (int)((g_bg >> 8) & 0xFF), bb = (int)((g_bg >> 16) & 0xFF);
   int r = (int)MathRound(br  + (cr - br)  * op);
   int g = (int)MathRound(bgg + (cg - bgg) * op);
   int b = (int)MathRound(bb  + (cb - bb)  * op);
   return((color)((b << 16) | (g << 8) | r));
  }

//+------------------------------------------------------------------+
//| Objects - mark and sweep with a property signature.               |
//|                                                                   |
//| Every draw builds one string from every property it wants and     |
//| compares it with the last one it SENT for that name. Only a       |
//| changed signature reaches the chart, and only through the         |
//| asynchronous ObjectSet* calls. Nothing on the draw path reads the |
//| chart back: ObjectGet*, ObjectFind, ObjectsTotal and ChartGet*    |
//| wait for the chart thread, and on a chart still loading deep      |
//| history the first build's read-backs held the indicator 4 to 7.5  |
//| seconds per pass (measured: "indicator is too slow" in the        |
//| journal, EURUSD M5 / M15 and US100Cash M5).                       |
//| A pass deletes every name it sent before and did not draw again.  |
//+------------------------------------------------------------------+
CHashMap<string,string> g_sig;      // name -> last signature sent to the chart
CHashSet<string>        g_touch;    // names drawn in this pass
bool                    g_dirty = false;

void SeenReset()
  {
   g_touch.Clear();
   g_dirty = false;
  }

string SigT(const datetime v) { return(IntegerToString((long)v)); }
string SigD(const double v)   { return(DoubleToString(v,10)); }
string SigL(const long v)     { return(IntegerToString(v)); }

//--- true when the properties have to be sent
bool Ensure(const string nm,const ENUM_OBJECT type,const datetime t1,const double p1,
            const datetime t2,const double p2,const string sig)
  {
   g_touch.Add(nm);
   string old = "";
   bool known = g_sig.TryGetValue(nm,old);
   if(known && old==sig)
      return(false);
   if(!known)
     {
      ObjectCreate(0,nm,type,0,t1,p1,t2,p2);       // a name that exists keeps its object
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      g_sig.Add(nm,sig);
     }
   else
      g_sig.TrySetValue(nm,sig);
   g_dirty = true;
   return(true);
  }

void SweepUntouched()
  {
   string keys[];
   string vals[];
   int n = g_sig.CopyTo(keys,vals);
   for(int i=0;i<n;i++)
     {
      if(g_touch.Contains(keys[i]))
         continue;
      ObjectDelete(0,keys[i]);
      g_sig.Remove(keys[i]);
      g_dirty = true;
     }
  }

void DrawRect(const string nm,const datetime t1,const double p1,const datetime t2,const double p2,
              const color clr,const bool fill,const int style,const bool back,const string tip)
  {
   string sig = SigT(t1)+"|"+SigD(p1)+"|"+SigT(t2)+"|"+SigD(p2)+"|"+SigL(clr)+"|"+(fill ? "1" : "0")+"|"+
                SigL(style)+"|"+(back ? "1" : "0")+"|"+tip;
   if(!Ensure(nm,OBJ_RECTANGLE,t1,p1,t2,p2,sig))
      return;
   ObjectSetInteger(0,nm,OBJPROP_TIME,0,t1);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,0,p1);
   ObjectSetInteger(0,nm,OBJPROP_TIME,1,t2);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,1,p2);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_FILL,fill);
   ObjectSetInteger(0,nm,OBJPROP_STYLE,style);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,nm,OBJPROP_BACK,back);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip);
  }

void DrawSeg(const string nm,const datetime t1,const datetime t2,const double p,
             const color clr,const int style,const string tip)
  {
   string sig = SigT(t1)+"|"+SigT(t2)+"|"+SigD(p)+"|"+SigL(clr)+"|"+SigL(style)+"|"+tip;
   if(!Ensure(nm,OBJ_TREND,t1,p,t2,p,sig))
      return;
   ObjectSetInteger(0,nm,OBJPROP_TIME,0,t1);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,0,p);
   ObjectSetInteger(0,nm,OBJPROP_TIME,1,t2);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,1,p);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_STYLE,style);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,nm,OBJPROP_RAY_LEFT,false);
   ObjectSetInteger(0,nm,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,nm,OBJPROP_BACK,false);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip);
  }

void DrawText(const string nm,const datetime t,const double p,const string txt,const color clr,
              const ENUM_ANCHOR_POINT anchor,const string tip)
  {
   if(!InpShowLabels)
      return;
   string sig = SigT(t)+"|"+SigD(p)+"|"+txt+"|"+SigL(clr)+"|"+SigL(anchor)+"|"+SigL(InpLabelFontSize)+"|"+tip;
   if(!Ensure(nm,OBJ_TEXT,t,p,0,0,sig))
      return;
   ObjectSetInteger(0,nm,OBJPROP_TIME,0,t);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,0,p);
   ObjectSetString(0,nm,OBJPROP_TEXT,txt);
   ObjectSetString(0,nm,OBJPROP_FONT,"Arial");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,InpLabelFontSize);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,anchor);
   ObjectSetInteger(0,nm,OBJPROP_BACK,false);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip);
  }

void DrawDot(const string nm,const datetime t,const double p,const color clr,const string tip)
  {
   string sig = SigT(t)+"|"+SigD(p)+"|"+SigL(clr)+"|"+tip;
   if(!Ensure(nm,OBJ_ARROW,t,p,0,0,sig))
      return;
   ObjectSetInteger(0,nm,OBJPROP_TIME,0,t);
   ObjectSetDouble(0,nm,OBJPROP_PRICE,0,p);
   ObjectSetInteger(0,nm,OBJPROP_ARROWCODE,159);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,2);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,ANCHOR_CENTER);
   ObjectSetInteger(0,nm,OBJPROP_BACK,false);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip);
  }

void DrawVLine(const string nm,const datetime t,const color clr,const string tip)
  {
   string sig = SigT(t)+"|"+SigL(clr)+"|"+tip;
   if(!Ensure(nm,OBJ_VLINE,t,0,0,0,sig))
      return;
   ObjectSetInteger(0,nm,OBJPROP_TIME,0,t);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_STYLE,STYLE_DOT);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,nm,OBJPROP_BACK,true);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip);
  }

//+------------------------------------------------------------------+
//| Render - one CRT                                                  |
//+------------------------------------------------------------------+
string StateName(const int st)
  {
   switch(st)
     {
      case ST_FORMING:   return("FORMING");
      case ST_CONFIRMED: return("CONFIRMED");
      case ST_HALF:      return("HALF_REACHED");
      case ST_TARGET:    return("TARGET_REACHED");
      case ST_INVALID:   return("INVALIDATED");
      case ST_EXPIRED:   return("EXPIRED");
      case ST_AMBIG:     return("AMBIGUOUS");
     }
   return("?");
  }

datetime CrtEnd(const SCrt &x,const datetime nowEdge)
  {
   for(int e=0;e<x.nev;e++)
      if(x.ev[e].type==EV_TARGET || x.ev[e].type==EV_INVALID || x.ev[e].type==EV_AMBIG || x.ev[e].type==EV_EXPIRED)
         return(x.ev[e].t);
   return(nowEdge);
  }

void RenderCrt(const SCrt &x,const datetime nowEdge)
  {
   string id = (x.live ? "L" : "C") + IntegerToString((long)x.c2s) + (x.d==ATCRT_BEAR ? "S" : "B");
   string base = ATCRT_PFX + id + "_";
   int st = x.state;
   bool faded = (st==ST_HALF || IsResolved(st));
   int pct = (faded ? InpFadePercent : 100);
   bool dotted = (st==ST_INVALID);
   color dirCol = (x.d==ATCRT_BEAR ? InpColBear : InpColBull);
   datetime xEnd = CrtEnd(x,nowEdge);
   if(xEnd <= x.c2s)
      xEnd = x.c2e;
   string dirTxt = (x.d==ATCRT_BEAR ? "bearish" : "bullish");
   string tipHead = "CRT " + dirTxt + (x.weak ? " (weak: C2 closed outside)" : "") +
                    "  C1 " + TimeToString(x.c1s,TIME_DATE|TIME_MINUTES) + "  " + StateName(st);

   //--- range box of C1: faint fill + thin outline
   int fillPct = InpRangeFillPercent * pct / 100;
   if(x.weak)
      fillPct = fillPct / 2;
   DrawRect(base+"BOXF",x.c1s,x.c1h,x.c1e,x.c1l,Blend(InpColRange,fillPct),true,STYLE_SOLID,true,tipHead);
   int boxStyle = (st==ST_FORMING ? STYLE_DASH : (dotted ? STYLE_DOT : STYLE_SOLID));
   DrawRect(base+"BOXO",x.c1s,x.c1h,x.c1e,x.c1l,Blend(InpColRange,pct),false,boxStyle,false,tipHead);

   //--- levels from C2 to the end of the CRT
   color cDir  = Blend(dirCol,pct);
   color cHalf = Blend(InpColHalf,pct);
   DrawSeg(base+"TP", x.c2s,xEnd,x.target,cDir, (dotted ? STYLE_DOT : STYLE_SOLID),"Target  " + DoubleToString(x.target,_Digits));
   DrawSeg(base+"MID",x.c2s,xEnd,x.mid,   cHalf,(dotted ? STYLE_DOT : STYLE_DASH), "CRT 50%  " + DoubleToString(x.mid,_Digits));
   datetime invFrom = (x.sweep_t > 0 ? x.sweep_t : x.c2s);
   DrawSeg(base+"INV",invFrom,xEnd,x.inval,cDir, STYLE_DOT,"Invalidation  " + DoubleToString(x.inval,_Digits));
   DrawDot(base+"SWP",x.sweep_t,x.inval,cDir,"Sweep  " + DoubleToString(x.inval,_Digits));

   string arrow = (x.d==ATCRT_BEAR ? g_arrowDn : g_arrowUp);
   string lbl = "CRT " + arrow + (x.weak ? " w" : "");
   if(x.d==ATCRT_BEAR)
      DrawText(base+"LBL",x.c1s,x.c1h,lbl,cDir,ANCHOR_LEFT_LOWER,tipHead);
   else
      DrawText(base+"LBL",x.c1s,x.c1l,lbl,cDir,ANCHOR_LEFT_UPPER,tipHead);
   DrawText(base+"LTP", xEnd,x.target,"TP", cDir, ANCHOR_LEFT,"Target");
   DrawText(base+"LMID",xEnd,x.mid,   "50%",cHalf,ANCHOR_LEFT,"CRT 50%");
   DrawText(base+"LINV",xEnd,x.inval, "INV",cDir, ANCHOR_LEFT,"Invalidation");
   if(st==ST_AMBIG)
      DrawText(base+"AMB",x.c1e,(x.d==ATCRT_BEAR ? x.c1h : x.c1l),"?",cDir,
               (x.d==ATCRT_BEAR ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER),
               "Target and invalidation inside one M1 bar - order unknown");

   //--- lower timeframe confirmation, tied to this CRT and faded with it
   if(x.hasMss)
     {
      color cM = Blend(InpColMSS,pct);
      if(InpShowMSS)
        {
         DrawSeg(base+"MSS",x.mss_swing_t,x.mss_t,x.mss_level,cM,STYLE_SOLID,"Market structure shift  " + DoubleToString(x.mss_level,_Digits));
         DrawText(base+"LMSS",x.mss_t,x.mss_level,"MSS",cM,(x.d==ATCRT_BEAR ? ANCHOR_LEFT_UPPER : ANCHOR_LEFT_LOWER),"Market structure shift");
        }
      for(int f=0;f<x.nfvg;f++)
        {
         color cF = Blend((x.d==ATCRT_BEAR ? InpColFVGBear : InpColFVGBull),pct);
         datetime fEnd = (x.fvg[f].fill>0 ? x.fvg[f].fill : xEnd);
         string fn = base + "FVG" + IntegerToString(f);
         string ftip = "Fair value gap  " + DoubleToString(x.fvg[f].bot,_Digits) + " - " + DoubleToString(x.fvg[f].top,_Digits) +
                       (x.fvg[f].fill>0 ? "  [filled]" : "");
         DrawRect(fn,x.fvg[f].t1,x.fvg[f].top,fEnd,x.fvg[f].bot,cF,true,STYLE_SOLID,true,ftip);
         DrawText(base+"LFVG"+IntegerToString(f),x.fvg[f].t1,(x.d==ATCRT_BEAR ? x.fvg[f].bot : x.fvg[f].top),"FVG",cF,
                  (x.d==ATCRT_BEAR ? ANCHOR_LEFT_UPPER : ANCHOR_LEFT_LOWER),ftip);
        }
      if(x.hasOb)
        {
         color cO = Blend(InpColOB,pct);
         string otip = "Order block  " + DoubleToString(x.ob_bot,_Digits) + " - " + DoubleToString(x.ob_top,_Digits);
         DrawRect(base+"OB",x.ob_t,x.ob_top,xEnd,x.ob_bot,cO,true,STYLE_SOLID,true,otip);
         DrawText(base+"LOB",x.ob_t,(x.d==ATCRT_BEAR ? x.ob_top : x.ob_bot),"OB",cO,
                  (x.d==ATCRT_BEAR ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER),otip);
        }
     }
  }

//+------------------------------------------------------------------+
//| Render - killzones and key 4H markers (chart timeframe H1 or less)|
//+------------------------------------------------------------------+
datetime NYWallToServer(const long wall,const int offHint)
  {
   datetime u = NYWallToUtc(wall);
   int off = OffsetHours((datetime)((long)u + (long)offHint*3600));
   return((datetime)((long)u + (long)off*3600));
  }

void RenderSessions()
  {
   if(!(InpShowKillzones || InpShowKey4HMarkers))
      return;
   if(TfSec(g_chartTf) > 3600 || g_nc<2 || !g_clockReady)
      return;
   datetime last = g_rc[g_nc-1].time;
   int off = OffsetHours(last);
   datetime u = (datetime)((long)last - (long)off*3600);
   long wall = (long)u + NYOffsetSec(u);
   long day = FloorDiv(wall,86400)*86400;
   double hiP = g_rc[g_nc-1].high, loP = g_rc[g_nc-1].low;
   for(int j=MathMax(0,g_nc-2000);j<g_nc;j++)
     {
      if(g_rc[j].high > hiP) hiP = g_rc[j].high;
      if(g_rc[j].low  < loP) loP = g_rc[j].low;
     }
   double span = MathMax(hiP-loP,_Point*100);
   double top = hiP + span*3.0;
   double bot = MathMax(0.0,loP - span*3.0);
   int drawn = 0;
   for(int back=0;back<14 && drawn<InpKillzoneDays;back++)
     {
      long d0 = day - (long)back*86400;
      int dw = DowOf((datetime)d0);
      if(dw==0 || dw==6)
         continue;
      drawn++;
      string ds = IntegerToString(d0);
      if(InpShowKillzones)
        {
         datetime l1 = NYWallToServer(d0 + InpLondonKZStartHour*3600 + InpLondonKZStartMin*60,off);
         datetime l2 = NYWallToServer(d0 + InpLondonKZEndHour*3600   + InpLondonKZEndMin*60,off);
         datetime n1 = NYWallToServer(d0 + InpNewYorkKZStartHour*3600 + InpNewYorkKZStartMin*60,off);
         datetime n2 = NYWallToServer(d0 + InpNewYorkKZEndHour*3600   + InpNewYorkKZEndMin*60,off);
         DrawRect(ATCRT_PFX+"KZL_"+ds,l1,top,l2,bot,Blend(InpColKZLondon,InpKillzonePercent),true,STYLE_SOLID,true,"London killzone (New York time)");
         DrawRect(ATCRT_PFX+"KZN_"+ds,n1,top,n2,bot,Blend(InpColKZNewYork,InpKillzonePercent),true,STYLE_SOLID,true,"New York killzone (New York time)");
        }
      if(InpShowKey4HMarkers)
        {
         int hrs[3] = {1,5,9};
         for(int q=0;q<3;q++)
           {
            datetime mt = NYWallToServer(d0 + hrs[q]*3600,off);
            DrawVLine(ATCRT_PFX+"K4_"+ds+"_"+IntegerToString(hrs[q]),mt,Blend(InpColKeyMarker,60),
                      StringFormat("%02d:00 New York 4H candle",hrs[q]));
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Render - whole chart                                              |
//+------------------------------------------------------------------+
//--- g_bg is read in OnInit and on CHARTEVENT_CHART_CHANGE only: a chart
//--- read on every tick is a synchronous wait for the chart thread
void RenderAll()
  {
   SeenReset();
   datetime nowEdge = (g_nc>0 ? (datetime)((long)g_rc[g_nc-1].time + TfSec(g_chartTf)) : TimeCurrent());
   for(int v=0;v<g_nview;v++)
      RenderCrt(g_view[v],nowEdge);
   RenderSessions();
   SweepUntouched();
   if(g_dirty)
      ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Status - one short chart comment, cleared only if it is ours      |
//+------------------------------------------------------------------+
void SetStatus(const string txt)
  {
   if(txt=="")
     {
      if(g_commentOwned)
        {
         Comment("");
         g_commentOwned = false;
         g_commentText = "";
        }
      return;
     }
   if(!g_commentOwned || g_commentText!=txt)
     {
      Comment(txt);
      g_commentOwned = true;
      g_commentText = txt;
     }
  }

void ReportOffset()
  {
   if(g_offSource=="" || g_offSource==g_offReported)
      return;
   g_offReported = g_offSource;
   PrintFormat("Candle Range Theory %s: broker clock %s, New York %s",ATCRT_VERSION,g_offSource,
               (g_offAuto ? IntegerToString(g_noffs) + " weekly opens measured" : "offsets from the inputs"));
  }

//+------------------------------------------------------------------+
//| Retry with backoff - never blocks, never stalls on one bar        |
//+------------------------------------------------------------------+
void ScheduleRetry()
  {
   EventSetMillisecondTimer(g_retryMs);
   g_timerOn = true;
   g_retryMs = MathMin(8000,g_retryMs*2);
  }

void StopRetry()
  {
   if(g_timerOn)
      EventKillTimer();
   g_timerOn = false;
   g_retryMs = 250;
  }

bool FreshFormingBase(double &o,double &h,double &l,double &c)
  {
   if(NB()<1)
      return(false);
   MqlRates r[];
   ArraySetAsSeries(r,false);
   ENUM_TIMEFRAMES tf = (g_baseIsChart ? g_chartTf : g_baseTf);
   if(CopyRates(_Symbol,tf,0,1,r)!=1)
      return(false);
   if(r[0].time != BT(NB()-1))
      return(false);                 // a new bar: commit first
   o = r[0].open; h = r[0].high; l = r[0].low; c = r[0].close;
   return(true);
  }

//--- load, commit, overlay, draw. false = not ready, a retry is scheduled.
bool Refresh(const bool forceCommit)
  {
   if(!g_tfOk)
      return(true);
   datetime lastChart = iTime(_Symbol,g_chartTf,0);
   datetime lastBase  = (g_baseIsChart ? lastChart : iTime(_Symbol,g_baseTf,0));
   bool commitNow = forceCommit || g_needCommit || !g_committed ||
                    lastChart!=g_lastChartT || lastBase!=g_lastBaseT;
   if(commitNow)
     {
      string why = "";
      ulong t0 = GetMicrosecondCount();
      bool loaded = LoadAll(why);
      g_usLoad = GetMicrosecondCount() - t0;
      if(!loaded)
        {
         SetStatus("Candle Range Theory: loading " + why + "...");
         ScheduleRetry();
         g_needCommit = true;
         return(false);
        }
      ulong t1 = GetMicrosecondCount();
      bool done = Commit();
      g_usCommit = GetMicrosecondCount() - t1;
      if(!done)
        {
         SetStatus("Candle Range Theory: loading M1 history...");
         ScheduleRetry();
         g_needCommit = true;
         return(false);
        }
      g_committed  = true;
      g_needCommit = false;
      g_drillFailSince = 0;
      g_lastChartT = g_rc[g_nc-1].time;
      g_lastBaseT  = BT(NB()-1);
      StopRetry();
      if(g_refPending)
         ScheduleRetry();            // CRTs are drawn; the killzone clock is still loading
      ReportOffset();
     }
   double o,h,l,c;
   if(!FreshFormingBase(o,h,l,c))
     {
      int nb = NB();
      if(nb<1)
         return(true);
      o = BO(nb-1); h = BH(nb-1); l = BL(nb-1); c = BC(nb-1);
      g_needCommit = true;
     }
   ulong t2 = GetMicrosecondCount();
   bool overlaid = LiveOverlay(o,h,l,c);
   g_usLive = GetMicrosecondCount() - t2;
   if(!overlaid)
     {
      SetStatus("Candle Range Theory: loading M1 history...");
      ScheduleRetry();
      g_needCommit = true;
      return(false);
     }
   if(g_offSource!="" && StringFind(g_offSource,"fallback")>=0)
      SetStatus("Candle Range Theory: New York time from manual broker offsets (reference market unavailable)");
   else
      SetStatus("");
   ulong t3 = GetMicrosecondCount();
   RenderAll();
   g_usRender = GetMicrosecondCount() - t3;
#ifdef ATCRT_DEV
   if(!g_dumped && !g_refPending)
     {
      g_dumped = true;
      DevDump();
     }
#endif
   return(true);
  }

#ifdef ATCRT_DEV
//+------------------------------------------------------------------+
//| DEVELOPMENT BUILD ONLY - event dump, replay test, object count.   |
//| Compiled in by "Candle Range Theory DEV.mq5"; the release build   |
//| has no file I/O at all.                                           |
//+------------------------------------------------------------------+
string Fp(const double v) { return(DoubleToString(v,8)); }
string It(const datetime t) { return(IntegerToString((long)t)); }

string EvName(const int t)
  {
   switch(t)
     {
      case EV_CONFIRMED: return("CONFIRMED");
      case EV_HALF:      return("HALF");
      case EV_TARGET:    return("TARGET");
      case EV_INVALID:   return("INVALID");
      case EV_EXPIRED:   return("EXPIRED");
      case EV_AMBIG:     return("AMBIGUOUS");
     }
   return("?");
  }

void SerialiseCrt(const SCrt &x,string &lines[],int &n)
  {
   string tag = (x.live ? "LIVE" : "CRT");
   string s = tag + "\t" + It(x.c2s) + "\t" + (x.d==ATCRT_BEAR ? "BEAR" : "BULL") + "\t" + (x.weak ? "1" : "0") + "\t" +
              It(x.c1s) + "\t" + It(x.c1e) + "\t" + It(x.c2e) + "\t" +
              Fp(x.c1h) + "\t" + Fp(x.c1l) + "\t" + Fp(x.c2h) + "\t" + Fp(x.c2l) + "\t" + Fp(x.c2c) + "\t" +
              Fp(x.mid) + "\t" + Fp(x.target) + "\t" + Fp(x.inval) + "\t" + It(x.sweep_t) + "\t" + StateName(x.state);
   ArrayResize(lines,n+1,1000); lines[n++] = s;
   for(int e=0;e<x.nev;e++)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = "EV\t" + It(x.c2s) + "\t" + EvName(x.ev[e].type) + "\t" + It(x.ev[e].t) + "\t" + It(x.ev[e].det);
     }
   if(x.hasMss)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = "MSS\t" + It(x.c2s) + "\t" + It(x.mss_t) + "\t" + Fp(x.mss_level) + "\t" + It(x.mss_swing_t) + "\t" + It(x.mss_h_t);
     }
   for(int f=0;f<x.nfvg;f++)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = "FVG\t" + It(x.c2s) + "\t" + It(x.fvg[f].t3) + "\t" + Fp(x.fvg[f].top) + "\t" + Fp(x.fvg[f].bot) + "\t" +
                   It(x.fvg[f].t1) + "\t" + It(x.fvg[f].fill);
     }
   if(x.hasOb)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = "OB\t" + It(x.c2s) + "\t" + It(x.ob_t) + "\t" + Fp(x.ob_top) + "\t" + Fp(x.ob_bot);
     }
  }

void SerialiseView(string &lines[],int &n)
  {
   for(int v=0;v<g_nview;v++)
      SerialiseCrt(g_view[v],lines,n);
  }

//--- the objects this build has SENT to the chart; the harness measures what
//--- the chart holds once it has settled, from its own thread
int CountOwnObjects(int &crtObjs,int &sessObjs)
  {
   crtObjs = 0; sessObjs = 0;
   string keys[];
   string vals[];
   int total = g_sig.CopyTo(keys,vals);
   for(int i=0;i<total;i++)
     {
      if(StringFind(keys[i],ATCRT_PFX+"KZ")==0 || StringFind(keys[i],ATCRT_PFX+"K4")==0)
         sessObjs++;
      else
         crtObjs++;
     }
   return(crtObjs+sessObjs);
  }

//--- the same bar processed N times: commit N times, then N ticks walking
//--- the forming base bar from its open to its final values
bool ReplayOnce(const int formingChartIdx,const int N,string &lines[],int &n)
  {
   int fullNc = g_nc, fullNb = g_nb;
   g_nc = formingChartIdx+1;
   if(!g_baseIsChart)
     {
      datetime tc = g_rc[formingChartIdx].time;
      int cnt = 0;
      for(int b=0;b<fullNb;b++)
         if(g_rb[b].time <= tc) cnt = b+1;
      g_nb = cnt;
     }
   else
      g_nb = g_nc;
   bool ok = true;
   for(int r=0;r<N && ok;r++)
      ok = Commit();
   int nb = NB();
   double fo = BO(nb-1), fh = BH(nb-1), fl = BL(nb-1), fc = BC(nb-1);
   for(int t=1;t<=N && ok;t++)
     {
      int stage = (N==1 ? 3 : MathMin(3,((t-1)*4)/N));
      if(t==N) stage = 3;
      double lo_ = fo, hi_ = fo, lo2 = fo, cl_ = fo;
      if(stage==0) { hi_ = fo; lo2 = fo; cl_ = fo; }
      if(stage==1) { hi_ = fh; lo2 = fo; cl_ = fh; }
      if(stage==2) { hi_ = fh; lo2 = fl; cl_ = fl; }
      if(stage==3) { hi_ = fh; lo2 = fl; cl_ = fc; }
      ok = LiveOverlay(lo_,hi_,lo2,cl_);
     }
   if(ok)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = "BEGIN\t" + It(g_rc[formingChartIdx].time) + "\t" + IntegerToString(N);
      SerialiseView(lines,n);
      ArrayResize(lines,n+1,1000);
      lines[n++] = "END";
     }
   g_nc = fullNc;
   g_nb = fullNb;
   return(ok);
  }

void WriteLines(const string file,const string &lines[],const int n)
  {
   int fh = FileOpen(file,FILE_WRITE|FILE_TXT|FILE_ANSI);
   if(fh==INVALID_HANDLE)
     {
      PrintFormat("Candle Range Theory DEV: cannot write %s (%d)",file,GetLastError());
      return;
     }
   for(int i=0;i<n;i++)
      FileWriteString(fh,lines[i] + "\n");
   FileClose(fh);
  }

void DevDump()
  {
   string tag = _Symbol + "_" + TfName(g_chartTf) + InpDevTag;
   string lines[];
   int n = 0;
   int crtObjs = 0, sessObjs = 0;
   int objs = CountOwnObjects(crtObjs,sessObjs);
   string meta[];
   int nm = 0;
   ArrayResize(meta,40,1000);
   meta[nm++] = "META\tversion\t" + ATCRT_VERSION;
   meta[nm++] = "META\tsymbol\t" + _Symbol;
   meta[nm++] = "META\tchart_tf\t" + TfName(g_chartTf);
   meta[nm++] = "META\thtf\t" + (g_tfOk ? TfName(g_htf) : "NONE");
   meta[nm++] = "META\tbase_tf\t" + (g_tfOk ? TfName(g_baseTf) : "NONE");
   meta[nm++] = "META\tny\t" + (g_ny ? "1" : "0");
   meta[nm++] = "META\tchart_n\t" + IntegerToString(g_nc) + "\t" + It(g_nc>0 ? g_rc[0].time : 0) + "\t" + It(g_nc>0 ? g_rc[g_nc-1].time : 0);
   meta[nm++] = "META\tbase_n\t" + IntegerToString(NB()) + "\t" + It(NB()>0 ? BT(0) : 0) + "\t" + It(NB()>0 ? BT(NB()-1) : 0);
   meta[nm++] = "META\tref\t" + (g_refName=="" ? "-" : g_refName) + "\t" + IntegerToString(g_nr) + "\t" +
                It(g_nr>0 ? g_rr[0].time : 0) + "\t" + It(g_nr>0 ? g_rr[g_nr-1].time : 0) + "\t" + IntegerToString(g_noffs);
   meta[nm++] = "META\toffset_source\t" + g_offSource;
   meta[nm++] = "META\tcandles\t" + IntegerToString(g_ncd) + "\t" + IntegerToString(g_L);
   meta[nm++] = "META\tambiguous_nodata\t" + IntegerToString(g_ambigNoData);
   meta[nm++] = "META\tobjects\t" + IntegerToString(objs) + "\t" + IntegerToString(crtObjs) + "\t" + IntegerToString(sessObjs);
   meta[nm++] = "META\tchart_bars_total\t" + IntegerToString(Bars(_Symbol,g_chartTf));
   meta[nm++] = "META\ttiming_us\t" + IntegerToString((long)g_usLoad) + "\t" + IntegerToString((long)g_usCommit) + "\t" +
                IntegerToString((long)g_usLive) + "\t" + IntegerToString((long)g_usRender);
   meta[nm++] = "META\tparams\t" + IntegerToString((int)InpHTF) + "\t" + (InpNYAlignedCandles ? "1" : "0") + "\t" +
                IntegerToString(InpNYAnchorHour) + "\t" + IntegerToString(InpNYAnchorMinute) + "\t" +
                IntegerToString((int)InpBothSidesSweep) + "\t" + (InpRequireCloseInside ? "1" : "0") + "\t" +
                IntegerToString((int)InpConfirmRule) + "\t" + IntegerToString(InpExpiryCandles) + "\t" +
                IntegerToString(InpSwingStrength) + "\t" + (InpShowFVG ? "1" : "0") + "\t" + (InpShowOB ? "1" : "0") + "\t" +
                IntegerToString((int)InpOBZone) + "\t" + IntegerToString(InpMaxCRT) + "\t" + IntegerToString((int)InpBrokerOffsetMode);
   for(int i=0;i<nm;i++)
     {
      ArrayResize(lines,n+1,1000);
      lines[n++] = meta[i];
     }
   //--- committed state only: the live overlay depends on the moment
   for(int v=0;v<g_ncom;v++)
      SerialiseCrt(g_com[v],lines,n);
   for(int v=0;v<g_nview;v++)
      if(g_view[v].live)
         SerialiseCrt(g_view[v],lines,n);
   ArrayResize(lines,n+1,1000);
   lines[n++] = "DONE";
   WriteLines("ATCRT\\dump_" + tag + ".txt",lines,n);

   //--- replay: three forming bars, each processed 1, 3, 10 and 50 times
   string rl[];
   int rn = 0;
   int cuts[3];
   cuts[0] = g_nc-1; cuts[1] = g_nc-8; cuts[2] = g_nc-34;
   int Ns[4] = {1,3,10,50};
   for(int c=0;c<3;c++)
     {
      if(cuts[c] < ATCRT_LOOKBACK)
         continue;
      for(int q=0;q<4;q++)
         if(!ReplayOnce(cuts[c],Ns[q],rl,rn))
           {
            ArrayResize(rl,rn+1,1000);
            rl[rn++] = "NOTREADY\t" + It(g_rc[cuts[c]].time) + "\t" + IntegerToString(Ns[q]);
           }
     }
   ArrayResize(rl,rn+1,1000);
   rl[rn++] = "DONE";
   //--- restore the full state the chart shows
   Commit();
   double o,h,l,c;
   if(FreshFormingBase(o,h,l,c))
      LiveOverlay(o,h,l,c);
   WriteLines("ATCRT\\replay_" + tag + ".txt",rl,rn);
   PrintFormat("Candle Range Theory DEV: dumped %s, %d committed CRTs, %d objects",tag,g_ncom,objs);
  }
#endif

//+------------------------------------------------------------------+
//| Event handlers                                                    |
//+------------------------------------------------------------------+
int OnInit()
  {
   //--- numeric inputs
   if(InpNYAnchorHour<0 || InpNYAnchorHour>23)                return(INIT_PARAMETERS_INCORRECT);
   if(InpNYAnchorMinute<0 || InpNYAnchorMinute>59)            return(INIT_PARAMETERS_INCORRECT);
   if(InpExpiryCandles<1 || InpExpiryCandles>50)              return(INIT_PARAMETERS_INCORRECT);
   if(InpSwingStrength<1 || InpSwingStrength>10)              return(INIT_PARAMETERS_INCORRECT);
   if(InpMaxCRT<1 || InpMaxCRT>50)                            return(INIT_PARAMETERS_INCORRECT);
   if(InpKillzoneDays<1 || InpKillzoneDays>10)                return(INIT_PARAMETERS_INCORRECT);
   if(InpLabelFontSize<6 || InpLabelFontSize>24)              return(INIT_PARAMETERS_INCORRECT);
   if(InpFadePercent<5 || InpFadePercent>100)                 return(INIT_PARAMETERS_INCORRECT);
   if(InpRangeFillPercent<0 || InpRangeFillPercent>100)       return(INIT_PARAMETERS_INCORRECT);
   if(InpKillzonePercent<1 || InpKillzonePercent>100)         return(INIT_PARAMETERS_INCORRECT);
   if(InpManualWinterOffset<-12 || InpManualWinterOffset>14)  return(INIT_PARAMETERS_INCORRECT);
   if(InpManualSummerOffset<-12 || InpManualSummerOffset>14)  return(INIT_PARAMETERS_INCORRECT);
   if(InpLondonKZStartHour<0 || InpLondonKZStartHour>23 || InpLondonKZEndHour<0 || InpLondonKZEndHour>24)
      return(INIT_PARAMETERS_INCORRECT);
   if(InpNewYorkKZStartHour<0 || InpNewYorkKZStartHour>23 || InpNewYorkKZEndHour<0 || InpNewYorkKZEndHour>24)
      return(INIT_PARAMETERS_INCORRECT);
   if(InpLondonKZStartMin<0 || InpLondonKZStartMin>59 || InpLondonKZEndMin<0 || InpLondonKZEndMin>59 ||
      InpNewYorkKZStartMin<0 || InpNewYorkKZStartMin>59 || InpNewYorkKZEndMin<0 || InpNewYorkKZEndMin>59)
      return(INIT_PARAMETERS_INCORRECT);
   if(InpLondonKZStartHour*60+InpLondonKZStartMin >= InpLondonKZEndHour*60+InpLondonKZEndMin)
      return(INIT_PARAMETERS_INCORRECT);
   if(InpNewYorkKZStartHour*60+InpNewYorkKZStartMin >= InpNewYorkKZEndHour*60+InpNewYorkKZEndMin)
      return(INIT_PARAMETERS_INCORRECT);

   //--- orphan sweep with the bare prefix BEFORE anything is drawn
   ObjectsDeleteAll(0,ATCRT_PFX);
   g_sig.Clear();
   g_touch.Clear();
   g_bg = (color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);

   g_arrowDn = ShortToString((ushort)0x25BC);
   g_arrowUp = ShortToString((ushort)0x25B2);

   //--- the timeframe never fails OnInit: the Market validator runs every TF
   g_chartTf = (ENUM_TIMEFRAMES)_Period;
   g_tfOk = ResolveHtf(g_chartTf,g_htf,g_tfReason);
   if(g_tfOk)
     {
      g_ny = IsNYMode(g_htf);
      g_baseTf = ResolveBase(g_chartTf,g_htf);
      g_baseIsChart = (g_baseTf==g_chartTf);
     }
   g_committed = false;
   g_needCommit = true;
   g_lastChartT = 0;
   g_lastBaseT = 0;
   g_retryMs = 250;
   g_timerOn = false;
   g_refName = "";
   g_offReported = "";
   g_refFailSince = 0;
   g_drillFailSince = 0;
   g_refPending = false;
   g_clockReady = true;
   g_ncom = 0;
   g_nview = 0;
#ifdef ATCRT_DEV
   g_dumped = false;
   IndicatorSetString(INDICATOR_SHORTNAME,"Candle Range Theory DEV");
#else
   IndicatorSetString(INDICATOR_SHORTNAME,"Candle Range Theory");
#endif
   if(!g_tfOk)
     {
      SetStatus("Candle Range Theory: " + g_tfReason);
      PrintFormat("Candle Range Theory %s: nothing drawn on %s %s - %s",ATCRT_VERSION,_Symbol,TfName(g_chartTf),g_tfReason);
#ifdef ATCRT_DEV
      DevDump();
      g_dumped = true;
#endif
     }
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   StopRetry();
   ObjectsDeleteAll(0,ATCRT_PFX);
   g_sig.Clear();
   if(g_commentOwned)
      Comment("");
   ChartRedraw(0);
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
   if(!g_tfOk)
      return(rates_total);
   Refresh(prev_calculated==0);
   return(rates_total);
  }

void OnTimer()
  {
   if(!g_tfOk)
     {
      StopRetry();
      return;
     }
   Refresh(true);
  }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_CHART_CHANGE && g_committed)
     {
      color bg = (color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
      if(bg!=g_bg)
        {
         g_bg = bg;
         RenderAll();
        }
     }
  }
//+------------------------------------------------------------------+
