//+------------------------------------------------------------------+
//| CRT MVP v1.0                                                     |
//| CRT C1-C2-C3 + CISD + Pattern Lifecycle                           |
//| Single-file implementation for MetaTrader 5                     |
//+------------------------------------------------------------------+
#property copyright "CRT MVP"
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//====================================================================
// 01. CONFIG & DOMAIN
//====================================================================

enum ENUM_CRT_TF_PAIR
  {
   PAIR_W1_D1 = 0,
   PAIR_D1_H4,
   PAIR_D1_H1,
   PAIR_H4_M30,
   PAIR_H4_M15,
   PAIR_H1_M5,
   PAIR_M15_M1
  };

enum ENUM_CRT_INVALID_MODE
  {
   INVALID_BY_CLOSE = 0,
   INVALID_BY_WICK
  };

enum ENUM_CRT_STATE
  {
   CRT_VALID = 0,
   CRT_CISD,
   CRT_TP1,
   CRT_TP2,
   CRT_INVALID,
   CRT_EXPIRED
  };

input group "=== Timeframe & Scan ==="
input ENUM_CRT_TF_PAIR InpTimeframePair = PAIR_H4_M15;
input int              InpLookbackBars  = 200;
input int              InpMaxPatterns   = 1;

input group "=== CRT Detection ==="
input bool   InpAllowDoubleSweep = false;
input double InpMaxSweepDepth    = 0.0;    // 0 = disabled, measured in C1 ranges
input bool   InpPremiumDiscount  = false;
input bool   InpWaitC3Closed      = false;

input group "=== Lifecycle ==="
input ENUM_CRT_INVALID_MODE InpInvalidMode = INVALID_BY_CLOSE;
input int                   InpExpireBars  = 4;
input bool                  InpHideFinished = false;

input group "=== CISD ==="
input bool InpShowCISD     = true;
input int  InpCISDLookback = 48;

input group "=== Display & Debug ==="
input bool   InpShowLabels     = true;
input bool   InpEnableDebugLog = true;
input string InpObjectPrefix   = "CRT_MVP_";

struct SCRTConfig
  {
   ENUM_TIMEFRAMES htf;
   ENUM_TIMEFRAMES ltf;
   int lookback;
   int max_patterns;
   bool allow_double_sweep;
   double max_sweep_depth;
   bool premium_discount;
   bool wait_c3_closed;
   ENUM_CRT_INVALID_MODE invalid_mode;
   int expire_bars;
   bool hide_finished;
   bool show_cisd;
   int cisd_lookback;
   bool show_labels;
   bool debug;
   string prefix;
  };

struct SCRTPattern
  {
   bool bull;
   datetime c1_time;
   datetime c2_time;
   double c1_high;
   double c1_low;
   double c1_mid;
   double c2_high;
   double c2_low;
   double stop;
   ENUM_CRT_STATE state;
   datetime state_time;
  };

struct SCISD
  {
   bool found;
   datetime leg_time;
   datetime trigger_time;
   double level;
  };

struct SCISDSearchState
  {
   int break_index;
   int extreme_index;
   int leg_index;
   int bars_after_break;
   double extreme;
   double level;
   bool done;
  };

struct SPatternWindow
  {
   datetime c2_close;
   datetime c3_end;
   datetime expire_time;
  };

struct SScanStats
  {
   int accepted;
   int hidden;
   int drawn;
  };

datetime g_last_htf_time = 0;
datetime g_last_ltf_time = 0;
bool g_data_incomplete = false;

//====================================================================
// 02. DATA MODULE
//====================================================================

bool ResolveTimeframes(const ENUM_CRT_TF_PAIR pair,
                       ENUM_TIMEFRAMES &htf,
                       ENUM_TIMEFRAMES &ltf)
  {
   switch(pair)
     {
      case PAIR_W1_D1:  htf=PERIOD_W1;  ltf=PERIOD_D1;  return true;
      case PAIR_D1_H4:  htf=PERIOD_D1;  ltf=PERIOD_H4;  return true;
      case PAIR_D1_H1:  htf=PERIOD_D1;  ltf=PERIOD_H1;  return true;
      case PAIR_H4_M30: htf=PERIOD_H4;  ltf=PERIOD_M30; return true;
      case PAIR_H4_M15: htf=PERIOD_H4;  ltf=PERIOD_M15; return true;
      case PAIR_H1_M5:  htf=PERIOD_H1;  ltf=PERIOD_M5;  return true;
      case PAIR_M15_M1: htf=PERIOD_M15; ltf=PERIOD_M1;  return true;
     }
   return false;
  }

bool ValidateConfig(const SCRTConfig &cfg)
  {
   if(PeriodSeconds(cfg.htf)<=0 || PeriodSeconds(cfg.ltf)<=0)
      return false;

   if(PeriodSeconds(cfg.ltf)>=PeriodSeconds(cfg.htf))
      return false;

   if(cfg.lookback<10 || cfg.max_patterns<1)
      return false;

   if(cfg.cisd_lookback<1)
      return false;

   return true;
  }

bool BuildConfig(SCRTConfig &cfg)
  {
   if(!ResolveTimeframes(InpTimeframePair,cfg.htf,cfg.ltf))
      return false;

   cfg.lookback=MathMax(10,InpLookbackBars);
   cfg.max_patterns=MathMax(1,InpMaxPatterns);
   cfg.allow_double_sweep=InpAllowDoubleSweep;
   cfg.max_sweep_depth=MathMax(0.0,InpMaxSweepDepth);
   cfg.premium_discount=InpPremiumDiscount;
   cfg.wait_c3_closed=InpWaitC3Closed;
   cfg.invalid_mode=InpInvalidMode;
   cfg.expire_bars=InpExpireBars;
   cfg.hide_finished=InpHideFinished;
   cfg.show_cisd=InpShowCISD;
   cfg.cisd_lookback=MathMax(1,InpCISDLookback);
   cfg.show_labels=InpShowLabels;
   cfg.debug=InpEnableDebugLog;
   cfg.prefix=InpObjectPrefix;

   return ValidateConfig(cfg);
  }

void Log(const SCRTConfig &cfg,const string message)
  {
   if(cfg.debug)
      Print("[CRT MVP] ",_Symbol," | ",message);
  }

// Arrays are copied in series order: index 0 is the current bar.
bool LoadHTFData(const SCRTConfig &cfg,
                 datetime &time[],
                 double &open[],
                 double &high[],
                 double &low[],
                 double &close[],
                 int &available)
  {
   int requested=MathMin(cfg.lookback+2,iBars(_Symbol,cfg.htf));
   available=0;
   if(requested<5)
      return false;

   ArraySetAsSeries(time,true);
   ArraySetAsSeries(open,true);
   ArraySetAsSeries(high,true);
   ArraySetAsSeries(low,true);
   ArraySetAsSeries(close,true);

   int a=CopyTime(_Symbol,cfg.htf,0,requested,time);
   int b=CopyOpen(_Symbol,cfg.htf,0,requested,open);
   int c=CopyHigh(_Symbol,cfg.htf,0,requested,high);
   int d=CopyLow(_Symbol,cfg.htf,0,requested,low);
   int e=CopyClose(_Symbol,cfg.htf,0,requested,close);
   available=MathMin(a,MathMin(b,MathMin(c,MathMin(d,e))));
   return available>=5;
  }

bool ResolvePatternWindow(const SCRTConfig &cfg,
                          const datetime c2_start,
                          SPatternWindow &window,
                          bool &data_incomplete)
  {
   window.c2_close=0;
   window.c3_end=0;
   window.expire_time=0;

   int shift=iBarShift(_Symbol,cfg.htf,c2_start,true);
   if(shift<1)
     {
      data_incomplete=true;
      return false;
     }

   window.c2_close=iTime(_Symbol,cfg.htf,shift-1);
   if(window.c2_close<=0)
     {
      data_incomplete=true;
      return false;
     }

   if(shift>=2)
      window.c3_end=iTime(_Symbol,cfg.htf,shift-2);

   if(cfg.expire_bars<=0)
      window.expire_time=window.c2_close;
   else
     {
      int expire_shift=shift-cfg.expire_bars-1;
      if(expire_shift>=0)
         window.expire_time=iTime(_Symbol,cfg.htf,expire_shift);
     }
   return true;
  }

// Copy only completed LTF bars in chronological order.
int LoadLTFData(const SCRTConfig &cfg,
                const datetime from_time,
                const datetime to_time,
                datetime &time[],
                double &open[],
                double &high[],
                double &low[],
                double &close[],
                bool &data_incomplete)
  {
   ArraySetAsSeries(time,false);
   ArraySetAsSeries(open,false);
   ArraySetAsSeries(high,false);
   ArraySetAsSeries(low,false);
   ArraySetAsSeries(close,false);

   int n=CopyTime(_Symbol,cfg.ltf,from_time,to_time,time);
   if(n<=0)
     {
      data_incomplete=true;
      return 0;
     }

   int a=CopyOpen(_Symbol,cfg.ltf,from_time,to_time,open);
   int b=CopyHigh(_Symbol,cfg.ltf,from_time,to_time,high);
   int c=CopyLow(_Symbol,cfg.ltf,from_time,to_time,low);
   int d=CopyClose(_Symbol,cfg.ltf,from_time,to_time,close);
   if(a<n || b<n || c<n || d<n)
     {
      data_incomplete=true;
      return 0;
     }

   datetime current=iTime(_Symbol,cfg.ltf,0);
   while(n>0 && time[n-1]>=current)
      n--;
   return n;
  }

//====================================================================
// 03. CRT ENGINE
//====================================================================

string StateText(const ENUM_CRT_STATE state)
  {
   switch(state)
     {
      case CRT_VALID:   return "VALID";
      case CRT_CISD:    return "CISD";
      case CRT_TP1:     return "TP1";
      case CRT_TP2:     return "TP2";
      case CRT_INVALID:return "INVALID";
      case CRT_EXPIRED:return "EXPIRED";
     }
   return "UNKNOWN";
  }

bool IsFinished(const ENUM_CRT_STATE state)
  {
   return state==CRT_INVALID || state==CRT_EXPIRED || state==CRT_TP2;
  }

bool DetectCRT(const SCRTConfig &cfg,
               const int c2_index,
               const datetime &time[],
               const double &open[],
               const double &high[],
               const double &low[],
               const double &close[],
               SCRTPattern &pattern)
  {
   int c1_index=c2_index+1;
   double c1h=high[c1_index];
   double c1l=low[c1_index];
   double range=c1h-c1l;
   if(range<=0.0)
      return false;

   double c2h=high[c2_index];
   double c2l=low[c2_index];
   double c2o=open[c2_index];
   double c2c=close[c2_index];
   if(c2h<=c2l)
      return false;

   bool swept_low=(c2l<c1l);
   bool swept_high=(c2h>c1h);
   if(!swept_low && !swept_high)
      return false;

   // C2 must close back inside the C1 range.
   if(!(c2c>c1l && c2c<c1h))
      return false;

   bool bull=false;
   if(swept_low && !swept_high)
      bull=true;
   else if(swept_high && !swept_low)
      bull=false;
   else
     {
      if(!cfg.allow_double_sweep)
         return false;
      bull=(c2c>c2o);
     }

   if(cfg.max_sweep_depth>0.0)
     {
      double depth=bull ? (c1l-c2l)/range : (c2h-c1h)/range;
      if(depth>cfg.max_sweep_depth)
         return false;
     }

   double midpoint=0.5*(c1h+c1l);
   if(cfg.premium_discount)
     {
      if((bull && c2c>=midpoint) || (!bull && c2c<=midpoint))
         return false;
     }

   pattern.bull=bull;
   pattern.c1_time=time[c1_index];
   pattern.c2_time=time[c2_index];
   pattern.c1_high=c1h;
   pattern.c1_low=c1l;
   pattern.c1_mid=midpoint;
   pattern.c2_high=c2h;
   pattern.c2_low=c2l;
   pattern.stop=bull ? c2l : c2h;
   pattern.state=CRT_VALID;
   pattern.state_time=0;
   return true;
  }

bool IsInvalidated(const SCRTConfig &cfg,const SCRTPattern &pattern,
                   const double high,const double low,const double close)
  {
   if(pattern.bull)
      return cfg.invalid_mode==INVALID_BY_WICK ? low<pattern.stop : close<pattern.stop;
   return cfg.invalid_mode==INVALID_BY_WICK ? high>pattern.stop : close>pattern.stop;
  }

void InitializeCISDSearch(const bool bull,
                          const bool enabled,
                          SCISDSearchState &search)
  {
   search.break_index=-1;
   search.extreme_index=-1;
   search.leg_index=-1;
   search.bars_after_break=0;
   search.extreme=bull ? DBL_MAX : -DBL_MAX;
   search.level=0.0;
   search.done=!enabled;
  }

void UpdateCISDExtreme(const bool bull,const int i,
                       const double &open[],
                       const double &high[],
                       const double &low[],
                       const double &close[],
                       SCISDSearchState &search)
  {
   bool new_extreme=bull ? low[i]<search.extreme : high[i]>search.extreme;
   if(!new_extreme)
      return;

   search.extreme=bull ? low[i] : high[i];
   search.extreme_index=i;

   int k=i;
   bool counter=bull ? close[k]<open[k] : close[k]>open[k];
   if(!counter)
     {
      bool previous_counter=(k>0) &&
         (bull ? close[k-1]<open[k-1] : close[k-1]>open[k-1]);
      k=previous_counter ? k-1 : -1;
     }

   if(k>=0)
     {
      while(k>0 && (bull ? close[k-1]<open[k-1] : close[k-1]>open[k-1]))
         k--;

      search.level=open[k];
      search.leg_index=k;
     }
   else
     {
      search.level=bull ? high[i] : low[i];
      search.leg_index=i;
     }
  }

bool DetectCISD(const SCRTConfig &cfg,
                const SCRTPattern &pattern,
                const SPatternWindow &window,
                const int i,
                const datetime bar_time,
                const bool after_c2,
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const datetime &time[],
                SCISDSearchState &search,
                SCISD &cisd)
  {
   if(search.done)
      return false;

   if(window.c3_end>0 && bar_time>=window.c3_end)
     {
      search.done=true;
      return false;
     }

   if(search.break_index<0)
     {
      bool broke=pattern.bull ?
                 low[i]<pattern.c1_low :
                 high[i]>pattern.c1_high;

      if(broke)
         search.break_index=i;
     }

   if(search.break_index<0)
      return false;

   search.bars_after_break++;

   if(search.bars_after_break>cfg.cisd_lookback)
     {
      search.done=true;
      return false;
     }

   UpdateCISDExtreme(pattern.bull,i,open,high,low,close,search);

   if(after_c2 && search.extreme_index>=0 && i>search.extreme_index)
     {
      bool triggered=pattern.bull ?
                     close[i]>search.level :
                     close[i]<search.level;

      if(triggered)
        {
         cisd.found=true;
         cisd.leg_time=time[search.leg_index];
         cisd.trigger_time=bar_time;
         cisd.level=search.level;
         search.done=true;
         return true;
        }
     }

   return false;
  }

bool CheckPatternExpiration(const SPatternWindow &window,
                            const datetime bar_time,
                            const bool after_c2,
                            SCRTPattern &pattern)
  {
   if(!after_c2 || window.expire_time<=0 ||
      bar_time<window.expire_time)
      return false;

   if(pattern.state==CRT_VALID)
     {
      pattern.state=CRT_EXPIRED;
      pattern.state_time=window.expire_time;
     }

   return true;
  }

bool CheckPatternInvalidation(const SCRTConfig &cfg,
                              const SCRTPattern &pattern,
                              const double high,
                              const double low,
                              const double close)
  {
   if(pattern.state!=CRT_VALID && pattern.state!=CRT_CISD)
      return false;

   return IsInvalidated(cfg,pattern,high,low,close);
  }

void UpdatePatternTargets(SCRTPattern &pattern,
                          const datetime bar_time,
                          const bool after_c2,
                          const double high,
                          const double low)
  {
   if(!after_c2)
      return;

   if(pattern.state==CRT_VALID || pattern.state==CRT_CISD)
     {
      bool tp1=pattern.bull ?
               high>=pattern.c1_mid :
               low<=pattern.c1_mid;

      if(tp1)
        {
         pattern.state=CRT_TP1;
         pattern.state_time=bar_time;
        }
     }

   if(pattern.state==CRT_TP1)
     {
      bool tp2=pattern.bull ?
               high>=pattern.c1_high :
               low<=pattern.c1_low;

      if(tp2)
        {
         pattern.state=CRT_TP2;
         pattern.state_time=bar_time;
        }
     }
  }

bool ProcessPatternBar(const SCRTConfig &cfg,
                       SCRTPattern &pattern,
                       SCISD &cisd,
                       const SPatternWindow &window,
                       const int i,
                       const datetime &time[],
                       const double &open[],
                       const double &high[],
                       const double &low[],
                       const double &close[],
                       SCISDSearchState &search)
  {
   datetime bar_time=time[i];
   bool after_c2=(bar_time>=window.c2_close);

   if(CheckPatternExpiration(window,bar_time,after_c2,pattern))
      return true;

   if(after_c2 &&
      CheckPatternInvalidation(cfg,pattern,high[i],low[i],close[i]))
     {
      pattern.state=CRT_INVALID;
      pattern.state_time=bar_time;
      return true;
     }

   bool cisd_triggered=DetectCISD(cfg,pattern,window,i,bar_time,
                                  after_c2,open,high,low,close,
                                  time,search,cisd);

   if(cisd_triggered && pattern.state==CRT_VALID)
      pattern.state=CRT_CISD;

   UpdatePatternTargets(pattern,bar_time,after_c2,high[i],low[i]);

   return pattern.state==CRT_TP2;
  }

bool EvaluatePattern(const SCRTConfig &cfg,
                     SCRTPattern &pattern,
                     SCISD &cisd,
                     bool &data_incomplete)
  {
   cisd.found=false;
   cisd.leg_time=0;
   cisd.trigger_time=0;
   cisd.level=0.0;

   SPatternWindow window;
   if(!ResolvePatternWindow(cfg,pattern.c2_time,window,data_incomplete))
      return false;

   datetime stop_time=(window.expire_time>0 ?
                       window.expire_time : TimeCurrent());

   if(stop_time>TimeCurrent())
      stop_time=TimeCurrent();

   datetime time[];
   double open[],high[],low[],close[];

   int count=LoadLTFData(cfg,pattern.c2_time,stop_time,
                         time,open,high,low,close,data_incomplete);

   if(count<=0)
      return false;

   SCISDSearchState search;
   InitializeCISDSearch(pattern.bull,cfg.show_cisd,search);

   for(int i=0;i<count;i++)
     {
      if(ProcessPatternBar(cfg,pattern,cisd,window,i,
                           time,open,high,low,close,search))
         break;
     }

   if(pattern.state==CRT_VALID && window.expire_time>0 &&
      iTime(_Symbol,cfg.htf,0)>=window.expire_time)
     {
      pattern.state=CRT_EXPIRED;
      pattern.state_time=window.expire_time;
     }

   Log(cfg,"C2="+TimeToString(pattern.c2_time,TIME_DATE|TIME_MINUTES)+
           " state="+StateText(pattern.state)+
           " CISD="+(cisd.found ? "found" : "none"));

   return true;
  }

//====================================================================
// 04. DRAWING MODULE
//====================================================================

void DeleteObject(const string name)
  {
   if(ObjectFind(0,name)>=0)
      ObjectDelete(0,name);
  }

void DrawLine(const string name,const datetime t1,const datetime t2,
              const double price,const color clr,
              const ENUM_LINE_STYLE style,const int width)
  {
   DeleteObject(name);
   if(!ObjectCreate(0,name,OBJ_TREND,0,t1,price,t2,price))
      return;
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_STYLE,style);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,width);
   ObjectSetInteger(0,name,OBJPROP_RAY_LEFT,false);
   ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,name,OBJPROP_BACK,true);
  }

void DrawLabel(const SCRTConfig &cfg,const string name,
               const datetime time,const double price,
               const string caption,const color clr,
               const ENUM_ANCHOR_POINT anchor)
  {
   DeleteObject(name);
   if(!cfg.show_labels)
      return;
   if(!ObjectCreate(0,name,OBJ_TEXT,0,time,price))
      return;
   ObjectSetString(0,name,OBJPROP_TEXT,caption);
   ObjectSetString(0,name,OBJPROP_FONT,"Consolas");
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,8);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,anchor);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
  }

void DrawPattern(const SCRTConfig &cfg,const SCRTPattern &pattern,
                 const SCISD &cisd,const bool draw_range,
                 const bool draw_setup)
  {
   string id=IntegerToString((long)pattern.c1_time);
   datetime end_time=pattern.c2_time+(datetime)(2*PeriodSeconds(cfg.htf));
   bool finished=(pattern.state==CRT_INVALID || pattern.state==CRT_EXPIRED);
   color main_color=finished ? clrDimGray :
                    (pattern.bull ? clrDodgerBlue : clrTomato);

   if(draw_range)
     {
      DrawLine(cfg.prefix+"C1H_"+id,pattern.c1_time,end_time,
               pattern.c1_high,main_color,STYLE_DASH,1);
      DrawLine(cfg.prefix+"C1L_"+id,pattern.c1_time,end_time,
               pattern.c1_low,main_color,STYLE_DASH,1);
     }

   if(!draw_setup)
      return;

   DrawLine(cfg.prefix+"EQ_"+id,pattern.c1_time,end_time,
            pattern.c1_mid,clrSilver,STYLE_DOT,1);
   DrawLine(cfg.prefix+"SL_"+id,pattern.c2_time,end_time,
            pattern.stop,clrOrange,STYLE_DASHDOT,1);

   string direction=pattern.bull ? "CRT+ " : "CRT- ";
   string state=direction+StateText(pattern.state);
   double label_price=pattern.bull ?
      pattern.c2_low-0.30*(pattern.c1_high-pattern.c1_low) :
      pattern.c2_high+0.30*(pattern.c1_high-pattern.c1_low);

   DrawLabel(cfg,cfg.prefix+"STATE_"+id,pattern.c2_time,label_price,
             state,main_color,pattern.bull ? ANCHOR_UPPER : ANCHOR_LOWER);

   if(cisd.found)
     {
      DrawLine(cfg.prefix+"CISD_"+id,cisd.leg_time,cisd.trigger_time,
               cisd.level,main_color,STYLE_DASHDOT,1);
      DrawLabel(cfg,cfg.prefix+"CISD_TXT_"+id,cisd.trigger_time,
                cisd.level,pattern.bull ? " CISD+ " : " CISD- ",
                main_color,ANCHOR_LEFT);
     }
  }

void ClearDrawings(const SCRTConfig &cfg)
  {
   ObjectsDeleteAll(0,cfg.prefix);
  }

//====================================================================
// 05. RUNTIME MODULE
//====================================================================

int OnInit()
  {
   SCRTConfig cfg;
   if(!BuildConfig(cfg))
     {
      Print("[CRT MVP] Invalid timeframe configuration.");
      return INIT_PARAMETERS_INCORRECT;
     }

   g_last_htf_time=0;
   g_last_ltf_time=0;
   g_data_incomplete=false;

   Log(cfg,"Initialized | HTF="+EnumToString(cfg.htf)+
           " | LTF="+EnumToString(cfg.ltf));
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   SCRTConfig cfg;
   if(BuildConfig(cfg))
      ClearDrawings(cfg);
   ChartRedraw(0);
  }

bool ShouldUpdate(const datetime current_htf,
                  const datetime current_ltf,
                  const int prev_calculated)
  {
   if(current_htf<=0 || current_ltf<=0)
      return false;

   if(prev_calculated<=0)
      return true;

   return current_htf!=g_last_htf_time ||
          current_ltf!=g_last_ltf_time;
  }

bool ScanPatterns(const SCRTConfig &cfg,
                  const bool draw_range,
                  const bool draw_setup,
                  SScanStats &stats,
                  bool &data_incomplete)
  {
   stats.accepted=0;
   stats.hidden=0;
   stats.drawn=0;

   datetime htf_time[];
   double htf_open[],htf_high[],htf_low[],htf_close[];
   int available=0;

   if(!LoadHTFData(cfg,htf_time,htf_open,htf_high,htf_low,
                   htf_close,available))
     {
      Log(cfg,"Waiting for HTF history.");
      return false;
     }

   ClearDrawings(cfg);

   int first_c2=cfg.wait_c3_closed ? 2 : 1;
   int max_c2=available-2;

   for(int index=first_c2;
       (draw_range || draw_setup) &&
       index<=max_c2 &&
       stats.drawn<cfg.max_patterns;
       index++)
     {
      SCRTPattern pattern;

      if(!DetectCRT(cfg,index,htf_time,htf_open,htf_high,
                    htf_low,htf_close,pattern))
         continue;

      stats.accepted++;

      SCISD cisd;
      if(!EvaluatePattern(cfg,pattern,cisd,data_incomplete))
         continue;

      if(cfg.hide_finished && IsFinished(pattern.state))
        {
         stats.hidden++;
         continue;
        }

      DrawPattern(cfg,pattern,cisd,draw_range,draw_setup);
      stats.drawn++;
     }

   return true;
  }

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const int begin,
                const double &price[])
  {
   SCRTConfig cfg;
   if(!BuildConfig(cfg))
      return 0;

   datetime current_htf=iTime(_Symbol,cfg.htf,0);
   datetime current_ltf=iTime(_Symbol,cfg.ltf,0);

   if(!ShouldUpdate(current_htf,current_ltf,prev_calculated))
      return (current_htf>0 && current_ltf>0) ? rates_total : 0;

   g_data_incomplete=false;

   bool draw_range=((ENUM_TIMEFRAMES)_Period==cfg.htf);
   bool draw_setup=((ENUM_TIMEFRAMES)_Period==cfg.ltf);

   SScanStats stats;
   if(!ScanPatterns(cfg,draw_range,draw_setup,stats,g_data_incomplete))
      return 0;

   Log(cfg,"Scan complete | accepted="+IntegerToString(stats.accepted)+
           " | hidden="+IntegerToString(stats.hidden)+
           " | drawn="+IntegerToString(stats.drawn));

   if(g_data_incomplete)
     {
      g_last_htf_time=0;
      g_last_ltf_time=0;
      return rates_total;
     }

   g_last_htf_time=current_htf;
   g_last_ltf_time=current_ltf;
   ChartRedraw(0);
   return rates_total;
  }
//+------------------------------------------------------------------+
