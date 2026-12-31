//+------------------------------------------------------------------+
//| CRT Indicator                                                     |
//| Single-file library architecture                                   |
//+------------------------------------------------------------------+
#property copyright "CRT MVP"
#property version   "1.14"
#ifndef CRT_UNIT_TEST
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0
#endif

// CẤU TRÚC MODULE (giữ cùng file để dễ phân phối):
// 1. Domain             - enum và struct dùng chung giữa các module.
// 2. ConfigBuilder      - chuẩn hóa SCRTRawInputs và kiểm tra cấu hình.
// 3. DataProvider       - tải HTF/LTF và cung cấp truy vấn series cơ bản.
// 4. WindowResolver     - tính các mốc C2/C3/expiration của pattern.
// 5. DetectionEngine   - nhận diện CRT từ dữ liệu HTF.
// 6. CISDDetector      - theo dõi leg, mức tham chiếu và trigger CISD.
// 7. Lifecycle         - expiration, invalidation, TP1/TP2.
// 8. BarProcessor      - phối hợp xử lý cho một LTF bar theo thứ tự.
// 9. EvaluationEngine  - đánh giá toàn bộ vòng đời của một pattern.
// 10. DrawingAdapter   - chuyển kết quả domain thành chart objects.
// 11. Runtime          - điều phối scan, cache và vòng đời indicator.
// 12. Indicator hooks  - chuyển tiếp sự kiện MT5 vào Runtime.

//==================== BEGIN MODULE 01: DOMAIN ========================
// Enum/struct và input là hợp đồng dữ liệu chung của các module CRT.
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

enum ENUM_CRT_BIAS_FILTER
  {
   UP = 0,
   DOWN,
   COMBINE
  };

enum ENUM_CRT_CISD_SETUP_FILTER
  {
   CISD_SETUP_WITH_CISD = 1,
   CISD_SETUP_EXPIRED = 3,
   CISD_SETUP_INVALID = 4,
   CISD_SETUP_COMBINE = 5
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
input int              InpMaxEvalPatterns = 10;
input int              InpMaxDrawPatterns = 8;
input ENUM_CRT_BIAS_FILTER InpBiasFilter = COMBINE;

input group "=== Lifecycle ==="
input ENUM_CRT_INVALID_MODE InpInvalidMode = INVALID_BY_CLOSE;
input int                   InpExpireBars  = 4;
input bool                  InpHideFinished = false;

input group "=== CISD ==="
input bool InpShowCISD     = true;
input int  InpCISDLookback = 48;
input ENUM_CRT_CISD_SETUP_FILTER InpCISDSetupFilter = CISD_SETUP_WITH_CISD;

input group "=== Display & Debug ==="
input bool   InpShowLabels     = true;
input bool   InpShowLevelLabels = false;
input bool   InpShowC1HOnLTF   = true;
input bool   InpShowC1LOnLTF   = true;
input bool   InpShowEQOnLTF    = true;
input bool   InpEnableDebugLog = true;
input string InpObjectPrefix   = "CRT_MVP_";

struct SCRTConfig
  {
   ENUM_TIMEFRAMES htf;
   ENUM_TIMEFRAMES ltf;
   int lookback;
   int max_eval_patterns;
   int max_draw_patterns;
   ENUM_CRT_BIAS_FILTER bias_filter;
   ENUM_CRT_INVALID_MODE invalid_mode;
   int expire_bars;
   bool hide_finished;
   bool show_cisd;
   int cisd_lookback;
   ENUM_CRT_CISD_SETUP_FILTER cisd_setup_filter;
   bool show_labels;
   bool show_level_labels;
   bool show_c1h_on_ltf;
   bool show_c1l_on_ltf;
   bool show_eq_on_ltf;
   bool debug;
   string prefix;
  };

struct SCRTRawInputs
  {
   ENUM_CRT_TF_PAIR timeframe_pair;
   int lookback_bars;
   int max_eval_patterns;
   int max_draw_patterns;
   ENUM_CRT_BIAS_FILTER bias_filter;
   ENUM_CRT_INVALID_MODE invalid_mode;
   int expire_bars;
   bool hide_finished;
   bool show_cisd;
   int cisd_lookback;
   ENUM_CRT_CISD_SETUP_FILTER cisd_setup_filter;
   bool show_labels;
   bool show_level_labels;
   bool show_c1h_on_ltf;
   bool show_c1l_on_ltf;
   bool show_eq_on_ltf;
   bool enable_debug_log;
   string object_prefix;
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

bool MatchesCISDSetupFilter(const ENUM_CRT_CISD_SETUP_FILTER filter,
                            const SCRTPattern &pattern,
                            const SCISD &cisd)
  {
   switch(filter)
     {
      case CISD_SETUP_WITH_CISD:
         return cisd.found;
      case CISD_SETUP_EXPIRED:
         return pattern.state==CRT_EXPIRED;
      case CISD_SETUP_INVALID:
         return pattern.state==CRT_INVALID;
      case CISD_SETUP_COMBINE:
         return true;
     }
   return false;
  }

string CISDSetupFilterName(const ENUM_CRT_CISD_SETUP_FILTER filter)
  {
   switch(filter)
     {
      case CISD_SETUP_WITH_CISD:
         return "WITH_CISD";
      case CISD_SETUP_EXPIRED:
         return "EXPIRED";
      case CISD_SETUP_INVALID:
         return "INVALID";
      case CISD_SETUP_COMBINE:
         return "COMBINE";
     }
   return "INVALID";
  }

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
   int evaluated;
   int hidden;
   int drawn;
  };

//===================== END MODULE 01: DOMAIN =========================
//================ BEGIN MODULE 02: CONFIG BUILDER ====================
// Chuẩn hóa SCRTRawInputs thành SCRTConfig và xác thực cấu hình.
class CCRTConfigBuilder
  {
private:
   bool ResolveTimeframes(const ENUM_CRT_TF_PAIR pair,
                          ENUM_TIMEFRAMES &htf,
                          ENUM_TIMEFRAMES &ltf) const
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

   bool Validate(const SCRTConfig &cfg) const
     {
      if(PeriodSeconds(cfg.htf)<=0 || PeriodSeconds(cfg.ltf)<=0)
         return false;
      if(PeriodSeconds(cfg.ltf)>=PeriodSeconds(cfg.htf))
         return false;
      if(cfg.lookback<10 ||
         cfg.max_eval_patterns<0 ||
         cfg.max_draw_patterns<1)
         return false;
      if(cfg.cisd_lookback<1)
         return false;
      if(cfg.cisd_setup_filter!=CISD_SETUP_WITH_CISD &&
         cfg.cisd_setup_filter!=CISD_SETUP_EXPIRED &&
         cfg.cisd_setup_filter!=CISD_SETUP_INVALID &&
         cfg.cisd_setup_filter!=CISD_SETUP_COMBINE)
         return false;
      return true;
     }

public:
   bool Build(const SCRTRawInputs &raw,SCRTConfig &cfg) const
     {
      if(!ResolveTimeframes(raw.timeframe_pair,cfg.htf,cfg.ltf))
         return false;

      cfg.lookback=MathMax(10,raw.lookback_bars);
      cfg.max_eval_patterns=MathMax(0,raw.max_eval_patterns);
      cfg.max_draw_patterns=MathMax(1,raw.max_draw_patterns);
      cfg.bias_filter=raw.bias_filter;
      cfg.invalid_mode=raw.invalid_mode;
      cfg.expire_bars=raw.expire_bars;
      cfg.hide_finished=raw.hide_finished;
      cfg.show_cisd=raw.show_cisd;
      cfg.cisd_lookback=MathMax(1,raw.cisd_lookback);
      cfg.cisd_setup_filter=raw.cisd_setup_filter;
      cfg.show_labels=raw.show_labels;
      cfg.show_level_labels=raw.show_level_labels;
      cfg.show_c1h_on_ltf=raw.show_c1h_on_ltf;
      cfg.show_c1l_on_ltf=raw.show_c1l_on_ltf;
      cfg.show_eq_on_ltf=raw.show_eq_on_ltf;
      cfg.debug=raw.enable_debug_log;
      cfg.prefix=raw.object_prefix;
      return Validate(cfg);
     }
  };

//================ END MODULE 02: CONFIG BUILDER ======================
//=================== BEGIN MODULE 03: DATA PROVIDER ==================
// Hợp đồng dữ liệu cho engine; cho phép test thay bằng fake provider.
class ICRTDataProvider
  {
public:
   virtual bool LoadHTF(const SCRTConfig &cfg,
                        datetime &time[],
                        double &open[],
                        double &high[],
                        double &low[],
                        double &close[],
                        int &available) const = 0;
   virtual int LoadLTF(const SCRTConfig &cfg,
                       const datetime from_time,
                       const datetime to_time,
                       datetime &time[],
                       double &open[],
                       double &high[],
                       double &low[],
                       double &close[],
                       bool &data_incomplete) const = 0;
   virtual int BarShift(const ENUM_TIMEFRAMES timeframe,
                       const datetime time) const = 0;
   virtual datetime BarTime(const ENUM_TIMEFRAMES timeframe,
                            const int shift) const = 0;
   virtual datetime Now() const = 0;
  };

// Adapter MT5 hiện thực truy cập lịch sử giá và thời gian terminal.
class CCRTDataProvider : public ICRTDataProvider
  {
private:
   string m_symbol;

   bool HasValidOHLC(const datetime &time[],
                     const double &open[],
                     const double &high[],
                     const double &low[],
                     const double &close[],
                     const int count,
                     const bool ascending) const
     {
      if(count<1 ||
         ArraySize(time)!=count ||
         ArraySize(open)!=count ||
         ArraySize(high)!=count ||
         ArraySize(low)!=count ||
         ArraySize(close)!=count)
         return false;

      for(int i=0;i<count;i++)
        {
         if(time[i]<=0 ||
            !MathIsValidNumber(open[i]) ||
            !MathIsValidNumber(high[i]) ||
            !MathIsValidNumber(low[i]) ||
            !MathIsValidNumber(close[i]))
            return false;
         if(high[i]<open[i] || high[i]<close[i] ||
            low[i]>open[i] || low[i]>close[i] ||
            high[i]<low[i])
            return false;
         if(i>0)
           {
            if(time[i]==time[i-1])
               return false;
            if(ascending ? time[i]<=time[i-1] : time[i]>=time[i-1])
               return false;
           }
        }
      return true;
     }

public:
   void Initialize(const string symbol)
     {
      m_symbol=symbol;
     }

   bool LoadHTF(const SCRTConfig &cfg,
                datetime &time[],
                double &open[],
                double &high[],
                double &low[],
                double &close[],
                int &available) const
     {
      int requested=MathMin(cfg.lookback+2,iBars(m_symbol,cfg.htf));
      available=0;
      if(requested<5)
         return false;

      ArraySetAsSeries(time,true);
      ArraySetAsSeries(open,true);
      ArraySetAsSeries(high,true);
      ArraySetAsSeries(low,true);
      ArraySetAsSeries(close,true);

      int a=CopyTime(m_symbol,cfg.htf,0,requested,time);
      int b=CopyOpen(m_symbol,cfg.htf,0,requested,open);
      int c=CopyHigh(m_symbol,cfg.htf,0,requested,high);
      int d=CopyLow(m_symbol,cfg.htf,0,requested,low);
      int e=CopyClose(m_symbol,cfg.htf,0,requested,close);
      available=MathMin(a,MathMin(b,MathMin(c,MathMin(d,e))));
      if(!HasValidOHLC(time,open,high,low,close,available,false))
        {
         available=0;
         return false;
        }
      return available>=5;
     }

   int LoadLTF(const SCRTConfig &cfg,
               const datetime from_time,
               const datetime to_time,
               datetime &time[],
               double &open[],
               double &high[],
               double &low[],
               double &close[],
               bool &data_incomplete) const
     {
      ArraySetAsSeries(time,false);
      ArraySetAsSeries(open,false);
      ArraySetAsSeries(high,false);
      ArraySetAsSeries(low,false);
      ArraySetAsSeries(close,false);

      int n=CopyTime(m_symbol,cfg.ltf,from_time,to_time,time);
      if(n<=0)
        {
         data_incomplete=true;
         return 0;
        }

      int a=CopyOpen(m_symbol,cfg.ltf,from_time,to_time,open);
      int b=CopyHigh(m_symbol,cfg.ltf,from_time,to_time,high);
      int c=CopyLow(m_symbol,cfg.ltf,from_time,to_time,low);
      int d=CopyClose(m_symbol,cfg.ltf,from_time,to_time,close);
      if(a<n || b<n || c<n || d<n)
        {
         data_incomplete=true;
         return 0;
        }

      datetime current=iTime(m_symbol,cfg.ltf,0);
      while(n>0 && time[n-1]>=current)
         n--;

      if(n<=0)
        {
         data_incomplete=true;
         return 0;
        }
      if(!HasValidOHLC(time,open,high,low,close,n,true))
        {
         data_incomplete=true;
         return 0;
        }
      return n;
     }

   int BarShift(const ENUM_TIMEFRAMES timeframe,
                const datetime time) const
     {
      return iBarShift(m_symbol,timeframe,time,true);
     }

   datetime BarTime(const ENUM_TIMEFRAMES timeframe,
                    const int shift=0) const
     {
      return iTime(m_symbol,timeframe,shift);
     }

   datetime Now() const
     {
      return TimeCurrent();
     }
  };

//================= END MODULE 03: DATA PROVIDER =======================
//============= BEGIN MODULE 04: PATTERN WINDOW RESOLVER ==============
// Ánh xạ C2 sang các mốc C2 close, C3 end và expiration của pattern.
class CCRTWindowResolver
  {
public:
   bool Resolve(const ICRTDataProvider &data,
                const SCRTConfig &cfg,
                const datetime c2_start,
                SPatternWindow &window,
                bool &data_incomplete) const
     {
      window.c2_close=0;
      window.c3_end=0;
      window.expire_time=0;

      int shift=data.BarShift(cfg.htf,c2_start);
      if(shift<1)
        {
         data_incomplete=true;
         return false;
        }

      window.c2_close=data.BarTime(cfg.htf,shift-1);
      if(window.c2_close<=0)
        {
         data_incomplete=true;
         return false;
        }

      if(shift>=2)
         window.c3_end=data.BarTime(cfg.htf,shift-2);

      if(cfg.expire_bars<=0)
         window.expire_time=window.c2_close;
      else
        {
         int expire_shift=shift-cfg.expire_bars-1;
         if(expire_shift>=0)
           {
            window.expire_time=data.BarTime(cfg.htf,expire_shift);
            if(window.expire_time<=0)
              {
               data_incomplete=true;
               return false;
              }
           }
         else
           {
            // Mốc HTF tương lai chưa có bar; dùng thời lượng lý thuyết.
            window.expire_time=(datetime)((long)window.c2_close+
               (long)cfg.expire_bars*(long)PeriodSeconds(cfg.htf));
           }
        }
      return true;
     }
  };

//=========== END MODULE 04: PATTERN WINDOW RESOLVER ==================
//============== BEGIN MODULE 05: CRT DETECTION =======================
// Quyết định một cặp C1-C2 có tạo thành CRT hay không.
class CCRTDetectionEngine
  {
private:
   bool HasValidCandidateInput(const int c2_index,
                               const datetime &time[],
                               const double &open[],
                               const double &high[],
                               const double &low[],
                               const double &close[]) const
     {
      int count=ArraySize(time);
      if(ArraySize(open)!=count ||
         ArraySize(high)!=count ||
         ArraySize(low)!=count ||
         ArraySize(close)!=count)
         return false;
      if(c2_index<1 || c2_index+1>=count)
         return false;

      for(int i=0;i<count;i++)
        {
         if(time[i]<=0 ||
            !MathIsValidNumber(open[i]) ||
            !MathIsValidNumber(high[i]) ||
            !MathIsValidNumber(low[i]) ||
            !MathIsValidNumber(close[i]))
            return false;
         if(high[i]<open[i] || high[i]<close[i] ||
            low[i]>open[i] || low[i]>close[i] ||
            high[i]<low[i])
            return false;
         if(i>0)
           {
            if(time[i]>=time[i-1])
               return false;
           }
        }
      return true;
     }

public:
   bool Detect(const SCRTConfig &cfg,
               const int c2_index,
               const datetime &time[],
               const double &open[],
               const double &high[],
               const double &low[],
               const double &close[],
               SCRTPattern &pattern) const
     {
      if(!HasValidCandidateInput(c2_index,time,open,high,low,close))
         return false;

      int c1_index=c2_index+1;
      double c1h=high[c1_index];
      double c1l=low[c1_index];
      double range=c1h-c1l;
      if(range<=0.0)
         return false;

      double c2h=high[c2_index];
      double c2l=low[c2_index];
      double c2c=close[c2_index];
      if(c2h<=c2l)
         return false;

      bool swept_low=(c2l<c1l);
      bool swept_high=(c2h>c1h);
      if(swept_low && swept_high)
         return false;
      if(!swept_low && !swept_high)
         return false;
      if(!(c2c>c1l && c2c<c1h))
         return false;

      bool bull=swept_low;

      double midpoint=0.5*(c1h+c1l);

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

  };

//================ END MODULE 05: CRT DETECTION =======================
//================== BEGIN MODULE 06: CISD ============================
// Quản lý state tìm kiếm riêng và xác nhận CISD, không đổi lifecycle.
class CCRTCISDDetector
  {
public:
   void Initialize(const bool bull,const bool enabled,
                   SCISDSearchState &search) const
     {
      search.break_index=-1;
      search.extreme_index=-1;
      search.leg_index=-1;
      search.bars_after_break=0;
      search.extreme=bull ? DBL_MAX : -DBL_MAX;
      search.level=0.0;
      search.done=!enabled;
     }

   void UpdateExtreme(const bool bull,const int i,
                      const double &open[],
                      const double &high[],
                      const double &low[],
                      const double &close[],
                      SCISDSearchState &search) const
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

   bool Detect(const SCRTConfig &cfg,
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
               SCISD &cisd) const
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
         bool broke=pattern.bull ? low[i]<pattern.c1_low : high[i]>pattern.c1_high;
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

      UpdateExtreme(pattern.bull,i,open,high,low,close,search);
      if(after_c2 && search.extreme_index>=0 && i>search.extreme_index)
        {
         bool triggered=pattern.bull ? close[i]>search.level : close[i]<search.level;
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
  };

//===================== END MODULE 06: CISD ===========================
//=============== BEGIN MODULE 07: PATTERN LIFECYCLE ==================
// Quy tắc chuyển trạng thái hết hạn, invalidation và targets.
class CCRTLifecycle
  {
public:
   void FinalizeExpiration(const SPatternWindow &window,
                           const datetime current_htf_time,
                           SCRTPattern &pattern) const
     {
      if(pattern.state==CRT_VALID && window.expire_time>0 &&
         current_htf_time>=window.expire_time)
        {
         pattern.state=CRT_EXPIRED;
         pattern.state_time=window.expire_time;
        }
     }

   bool IsInvalidated(const SCRTConfig &cfg,
                      const SCRTPattern &pattern,
                      const double high,
                      const double low,
                      const double close) const
     {
      if(pattern.bull)
         return cfg.invalid_mode==INVALID_BY_WICK ? low<pattern.stop : close<pattern.stop;
      return cfg.invalid_mode==INVALID_BY_WICK ? high>pattern.stop : close>pattern.stop;
     }

   bool CheckExpiration(const SPatternWindow &window,
                        const datetime bar_time,
                        const bool after_c2,
                        SCRTPattern &pattern) const
     {
      if(!after_c2 || window.expire_time<=0 || bar_time<window.expire_time)
         return false;

      // Expiration cuts off this bar; preserve CISD/TP milestones already reached.
      if(pattern.state==CRT_VALID)
        {
         pattern.state=CRT_EXPIRED;
         pattern.state_time=window.expire_time;
        }
      return true;
     }

   bool CheckInvalidation(const SCRTConfig &cfg,
                          const SCRTPattern &pattern,
                          const double high,
                          const double low,
                          const double close) const
     {
      if(pattern.state!=CRT_VALID && pattern.state!=CRT_CISD)
         return false;
      return IsInvalidated(cfg,pattern,high,low,close);
     }

   void UpdateTargets(SCRTPattern &pattern,
                      const datetime bar_time,
                      const bool after_c2,
                      const double high,
                      const double low) const
     {
      if(!after_c2)
         return;
      if(pattern.state==CRT_VALID || pattern.state==CRT_CISD)
        {
         bool tp1=pattern.bull ? high>=pattern.c1_mid : low<=pattern.c1_mid;
         if(tp1)
           {
            pattern.state=CRT_TP1;
            pattern.state_time=bar_time;
           }
        }
      if(pattern.state==CRT_TP1)
        {
         bool tp2=pattern.bull ? high>=pattern.c1_high : low<=pattern.c1_low;
         if(tp2)
           {
            pattern.state=CRT_TP2;
            pattern.state_time=bar_time;
           }
        }
     }
  };

//============== END MODULE 07: PATTERN LIFECYCLE =====================
//=============== BEGIN MODULE 08: LTF BAR PROCESSOR ==================
// Áp dụng thứ tự expiration -> invalidation -> CISD -> TP cho mỗi bar.
class CCRTPatternBarProcessor
  {
private:
   CCRTCISDDetector    m_cisd;
   CCRTLifecycle       m_lifecycle;

public:
   bool Process(const SCRTConfig &cfg,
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

      if(m_lifecycle.CheckExpiration(window,bar_time,after_c2,pattern))
         return true;
      if(after_c2 &&
         m_lifecycle.CheckInvalidation(cfg,pattern,high[i],low[i],close[i]))
        {
         pattern.state=CRT_INVALID;
         pattern.state_time=bar_time;
         return true;
        }

      bool cisd_triggered=m_cisd.Detect(cfg,pattern,window,i,bar_time,
                                        after_c2,open,high,low,close,
                                        time,search,cisd);
      if(cisd_triggered && pattern.state==CRT_VALID)
         pattern.state=CRT_CISD;

      m_lifecycle.UpdateTargets(pattern,bar_time,after_c2,high[i],low[i]);
      return pattern.state==CRT_TP2;
     }
  };

//============= END MODULE 08: LTF BAR PROCESSOR ======================
//================ BEGIN MODULE 09: PATTERN EVALUATION ================
// Tải LTF, chạy bar processor và trả kết quả của một pattern.
class CCRTEvaluationEngine
  {
private:
   ICRTDataProvider        *m_data;
   CCRTWindowResolver       m_windowResolver;
   CCRTPatternBarProcessor  m_barProcessor;
   CCRTCISDDetector         m_cisd;
   CCRTLifecycle            m_lifecycle;

   bool HasValidLTFData(const datetime &time[],
                        const double &open[],
                        const double &high[],
                        const double &low[],
                        const double &close[],
                        const int count) const
     {
      if(count<1 ||
         ArraySize(time)!=count ||
         ArraySize(open)!=count ||
         ArraySize(high)!=count ||
         ArraySize(low)!=count ||
         ArraySize(close)!=count)
         return false;

      for(int i=0;i<count;i++)
        {
         if(time[i]<=0 ||
            !MathIsValidNumber(open[i]) ||
            !MathIsValidNumber(high[i]) ||
            !MathIsValidNumber(low[i]) ||
            !MathIsValidNumber(close[i]))
            return false;
         if(high[i]<open[i] || high[i]<close[i] ||
            low[i]>open[i] || low[i]>close[i] ||
            high[i]<low[i])
            return false;
         if(i>0)
           {
            if(time[i]<=time[i-1])
               return false;
           }
        }
      return true;
     }

public:
   CCRTEvaluationEngine()
     {
      m_data=NULL;
     }

   bool Initialize(ICRTDataProvider *data)
     {
      if(CheckPointer(data)==POINTER_INVALID)
        {
         Print("CRTEvaluationEngine: data provider is not initialized");
         return false;
        }
      m_data=data;
      return true;
     }

   bool Evaluate(const SCRTConfig &cfg,
                 SCRTPattern &pattern,
                 SCISD &cisd,
                 bool &data_incomplete)
     {
      cisd.found=false;
      cisd.leg_time=0;
      cisd.trigger_time=0;
      cisd.level=0.0;

      SPatternWindow window;
      if(CheckPointer(m_data)==POINTER_INVALID)
         return false;

      if(!m_windowResolver.Resolve(m_data,cfg,pattern.c2_time,
                                   window,data_incomplete))
         return false;

      datetime current_time=m_data.Now();
      datetime stop_time=(window.expire_time>0 ? window.expire_time : current_time);
      if(stop_time>current_time)
         stop_time=current_time;

      datetime time[];
      double open[],high[],low[],close[];
      int count=m_data.LoadLTF(cfg,pattern.c2_time,stop_time,
                               time,open,high,low,close,data_incomplete);
      if(count<=0)
         return false;
      if(!HasValidLTFData(time,open,high,low,close,count))
         {
          data_incomplete=true;
          return false;
         }

      SCISDSearchState search;
      m_cisd.Initialize(pattern.bull,cfg.show_cisd,search);
      for(int i=0;i<count;i++)
        {
         if(m_barProcessor.Process(cfg,pattern,cisd,window,i,
                                   time,open,high,low,close,search))
            break;
        }

      m_lifecycle.FinalizeExpiration(window,m_data.BarTime(cfg.htf,0),pattern);
      return true;
     }
  };

//============= END MODULE 09: PATTERN EVALUATION =====================
//================= BEGIN MODULE 10: DRAWING ==========================
// Hợp đồng hiển thị để Runtime/Evaluation có thể dùng fake trong unit test.
class ICRTDrawingAdapter
  {
public:
   virtual void Clear(const SCRTConfig &cfg) const = 0;
   virtual void Redraw() const = 0;
   virtual void Draw(const SCRTConfig &cfg,
                     const SCRTPattern &pattern,
                     const SCISD &cisd,
                     const bool draw_range,
                     const bool draw_setup) const = 0;
  };

// Adapter MT5 chuyển kết quả domain thành chart objects.
string g_crtRenderedObjectNames[];
bool g_crtRenderedObjectActive[];

void MarkCRTRenderedObject(const string name)
  {
  int count=ArraySize(g_crtRenderedObjectNames);
  for(int i=0;i<count;i++)
    {
     if(g_crtRenderedObjectNames[i]==name)
       {
        g_crtRenderedObjectActive[i]=true;
        return;
       }
    }
  int index=ArrayResize(g_crtRenderedObjectNames,count+1);
  if(index!=count+1)
     return;
  if(ArrayResize(g_crtRenderedObjectActive,count+1)!=count+1)
     return;
  g_crtRenderedObjectNames[count]=name;
  g_crtRenderedObjectActive[count]=true;
  }

class CCRTDrawingAdapter : public ICRTDrawingAdapter
  {
private:
   void LogObjectCreateFailure(const string name,
                               const string object_type,
                               const int error) const
     {
      PrintFormat("[CRT MVP] ObjectCreate failed | type=%s | name=%s | error=%d",
                  object_type,name,error);
     }

   bool VerifyObjectCreated(const string name,
                            const string object_type) const
     {
      ResetLastError();
      if(ObjectFind(0,name)>=0)
         return true;
      LogObjectCreateFailure(name,object_type,GetLastError());
      return false;
     }

   void DeleteObject(const string name) const
     {
      if(ObjectFind(0,name)>=0)
         ObjectDelete(0,name);
     }

   void DrawLine(const string name,
                 const datetime t1,const datetime t2,
                 const double price,const color clr,
                 const ENUM_LINE_STYLE style,const int width) const
     {
      bool created=(ObjectFind(0,name)>=0);
      if(!created)
        {
         ResetLastError();
         if(!ObjectCreate(0,name,OBJ_TREND,0,t1,price,t2,price))
           {
            LogObjectCreateFailure(name,"OBJ_TREND",GetLastError());
            return;
           }
        }
      if(!VerifyObjectCreated(name,"OBJ_TREND"))
         return;
      MarkCRTRenderedObject(name);
      ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
      ObjectSetInteger(0,name,OBJPROP_STYLE,style);
      ObjectSetInteger(0,name,OBJPROP_WIDTH,width);
      ObjectSetInteger(0,name,OBJPROP_TIME,0,t1);
      ObjectSetInteger(0,name,OBJPROP_TIME,1,t2);
      ObjectSetDouble(0,name,OBJPROP_PRICE,0,price);
      ObjectSetDouble(0,name,OBJPROP_PRICE,1,price);
      ObjectSetInteger(0,name,OBJPROP_RAY_LEFT,false);
      ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_BACK,true);
     }

   void DrawLabel(const SCRTConfig &cfg,
                  const string name,
                  const datetime time,
                  const double price,
                  const string caption,
                  const color clr,
                  const ENUM_ANCHOR_POINT anchor) const
     {
      if(!cfg.show_labels)
         return;
      bool created=(ObjectFind(0,name)>=0);
      if(!created)
        {
         ResetLastError();
         if(!ObjectCreate(0,name,OBJ_TEXT,0,time,price))
           {
            LogObjectCreateFailure(name,"OBJ_TEXT",GetLastError());
            return;
           }
        }
      if(!VerifyObjectCreated(name,"OBJ_TEXT"))
         return;
      MarkCRTRenderedObject(name);
      ObjectSetString(0,name,OBJPROP_TEXT,caption);
      ObjectSetString(0,name,OBJPROP_FONT,"Consolas");
      ObjectSetInteger(0,name,OBJPROP_FONTSIZE,8);
      ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
      ObjectSetInteger(0,name,OBJPROP_ANCHOR,anchor);
      ObjectSetInteger(0,name,OBJPROP_TIME,time);
      ObjectSetDouble(0,name,OBJPROP_PRICE,price);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }

public:
   void Clear(const SCRTConfig &cfg) const
     {
      int object_count=ObjectsTotal(0,-1,-1);
      for(int i=0;i<object_count;i++)
        {
         string name=ObjectName(0,i,-1,-1);
         if(StringFind(name,cfg.prefix)==0)
            MarkCRTRenderedObject(name);
        }
      int count=ArraySize(g_crtRenderedObjectNames);
      if(ArrayResize(g_crtRenderedObjectActive,count)!=count)
         return;
      for(int i=0;i<count;i++)
         g_crtRenderedObjectActive[i]=false;
     }

   void Redraw() const
     {
      int count=ArraySize(g_crtRenderedObjectNames);
      for(int i=0;i<count;i++)
        {
         if(!g_crtRenderedObjectActive[i])
            ObjectDelete(0,g_crtRenderedObjectNames[i]);
        }
      ArrayResize(g_crtRenderedObjectNames,0);
      ArrayResize(g_crtRenderedObjectActive,0);
      ChartRedraw(0);
     }

   void Draw(const SCRTConfig &cfg,
             const SCRTPattern &pattern,
             const SCISD &cisd,
             const bool draw_range,
             const bool draw_setup) const
     {
      string id=IntegerToString((long)pattern.c1_time);
      datetime end_time=pattern.c2_time+(datetime)(2*PeriodSeconds(cfg.htf));
      bool finished=(pattern.state==CRT_INVALID || pattern.state==CRT_EXPIRED);
      color main_color=finished ? clrDimGray :
                       (pattern.bull ? clrDodgerBlue : clrTomato);

      if(draw_range || (draw_setup && cfg.show_c1h_on_ltf))
        {
         DrawLine(cfg.prefix+"C1H_"+id,pattern.c1_time,end_time,
                  pattern.c1_high,clrSilver,STYLE_DASH,1);
         if(draw_setup && cfg.show_level_labels)
            DrawLabel(cfg,cfg.prefix+"C1H_TXT_"+id,end_time,pattern.c1_high,
                      pattern.bull ? "C1H / TP2" : "C1H",
                      clrSilver,ANCHOR_LEFT);
        }
      if(draw_range || (draw_setup && cfg.show_c1l_on_ltf))
        {
         DrawLine(cfg.prefix+"C1L_"+id,pattern.c1_time,end_time,
                  pattern.c1_low,clrSilver,STYLE_DASH,1);
         if(draw_setup && cfg.show_level_labels)
            DrawLabel(cfg,cfg.prefix+"C1L_TXT_"+id,end_time,pattern.c1_low,
                      pattern.bull ? "C1L" : "C1L / TP2",
                      clrSilver,ANCHOR_LEFT);
        }
      if(!draw_setup)
         return;

      if(cfg.show_eq_on_ltf)
        {
         DrawLine(cfg.prefix+"EQ_"+id,pattern.c1_time,end_time,
                  pattern.c1_mid,clrSilver,STYLE_DOT,1);
         if(cfg.show_level_labels)
            DrawLabel(cfg,cfg.prefix+"EQ_TXT_"+id,end_time,pattern.c1_mid,
                      "EQ / TP1",clrSilver,ANCHOR_LEFT);
        }
      DrawLine(cfg.prefix+"SL_"+id,pattern.c2_time,end_time,
               pattern.stop,clrOrange,STYLE_DASHDOT,1);

      string state=(pattern.bull ? "CRT+ " : "CRT- ");
      switch(pattern.state)
        {
         case CRT_VALID: state+="VALID"; break;
         case CRT_CISD: state+="CISD"; break;
         case CRT_TP1: state+="TP1"; break;
         case CRT_TP2: state+="TP2"; break;
         case CRT_INVALID: state+="INVALID"; break;
         case CRT_EXPIRED: state+="EXPIRED"; break;
        }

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
  };

//=================== END MODULE 10: DRAWING ==========================
//================== BEGIN MODULE 11: RUNTIME =========================
// Quản lý vòng đời, quyết định lúc scan và phối hợp các service.
class CCRTRuntime
  {
private:
   CCRTConfigBuilder       m_config;
   ICRTDataProvider       *m_data;
   ICRTDrawingAdapter     *m_drawing;
   CCRTDetectionEngine     m_detection;
   CCRTEvaluationEngine    m_evaluation;
   SCRTConfig              m_configValue;
   string                  m_symbol;
   ENUM_TIMEFRAMES         m_chartPeriod;
   datetime                m_lastHTF;
   datetime                m_lastLTF;
   int                     m_lastRatesTotal;
   bool                    m_dataIncomplete;
   bool                    m_initialized;

   void Log(const string message) const
     {
      if(m_configValue.debug)
         Print("[CRT MVP] ",m_symbol," | ",message);
     }

   bool ShouldUpdate(const datetime current_htf,
                     const datetime current_ltf,
                     const int rates_total,
                     const int prev_calculated) const
     {
      if(current_htf<=0 || current_ltf<=0)
         return false;
      if(m_lastHTF==0 || m_lastLTF==0)
         return true;
      if(current_htf!=m_lastHTF || current_ltf!=m_lastLTF)
         return true;
      // Avoid clearing and rebuilding unchanged chart objects on forced recalculation.
      return prev_calculated<=0 && rates_total!=m_lastRatesTotal;
     }

public:
   CCRTRuntime()
     {
      m_lastHTF=0;
      m_lastLTF=0;
      m_lastRatesTotal=0;
      m_dataIncomplete=false;
      m_initialized=false;
      m_data=NULL;
      m_drawing=NULL;
      m_symbol="";
      m_chartPeriod=PERIOD_CURRENT;
     }

   bool Initialize(const string symbol,
                   const ENUM_TIMEFRAMES chart_period,
                   ICRTDataProvider *data,
                   ICRTDrawingAdapter *drawing,
                   const SCRTRawInputs &raw)
     {
      if(StringLen(symbol)==0 ||
         CheckPointer(data)==POINTER_INVALID ||
         CheckPointer(drawing)==POINTER_INVALID)
        {
         Print("[CRT MVP] Invalid runtime dependency.");
         return false;
        }

      if(!m_config.Build(raw,m_configValue))
        {
         Print("[CRT MVP] Invalid runtime configuration.");
         return false;
        }

      if(!m_evaluation.Initialize(data))
         return false;

      m_symbol=symbol;
      m_chartPeriod=chart_period;
      m_data=data;
      m_drawing=drawing;
      m_lastHTF=0;
      m_lastLTF=0;
      m_lastRatesTotal=0;
      m_dataIncomplete=false;
      m_initialized=true;
      Log("Initialized | HTF="+EnumToString(m_configValue.htf)+
          " | LTF="+EnumToString(m_configValue.ltf));
      return true;
     }

   void Deinitialize()
     {
      if(m_initialized && CheckPointer(m_drawing)!=POINTER_INVALID)
        {
         m_drawing.Clear(m_configValue);
         m_drawing.Redraw();
        }
      m_initialized=false;
     }

   bool Scan(SScanStats &stats)
     {
      stats.accepted=0;
      stats.evaluated=0;
      stats.hidden=0;
      stats.drawn=0;

      datetime htf_time[];
      double htf_open[],htf_high[],htf_low[],htf_close[];
      int available=0;
      if(!m_data.LoadHTF(m_configValue,htf_time,htf_open,htf_high,htf_low,
                         htf_close,available))
        {
         Log("Waiting for HTF history.");
         return false;
        }

      m_drawing.Clear(m_configValue);
      int first_c2=1;
      int max_c2=available-2;
      bool draw_range=m_chartPeriod==m_configValue.htf;
      bool draw_setup=m_chartPeriod==m_configValue.ltf;
      int valid_state_count=0;
      int confirmed_cisd_count=0;
      int expired_state_count=0;
      int invalid_state_count=0;
      int filter_match_count=0;

      for(int index=first_c2;
          (draw_range || draw_setup) &&
          index<=max_c2 &&
          (m_configValue.max_eval_patterns<=0 ||
           stats.evaluated<m_configValue.max_eval_patterns);
          index++)
        {
         SCRTPattern pattern;
         if(!m_detection.Detect(m_configValue,index,htf_time,htf_open,
                                htf_high,htf_low,htf_close,pattern))
            continue;

         stats.accepted++;
         SCISD cisd;
         bool pattern_incomplete=false;
         bool evaluated=m_evaluation.Evaluate(m_configValue,pattern,cisd,
                                              pattern_incomplete);
         stats.evaluated++;
         if(pattern_incomplete)
            m_dataIncomplete=true;
         if(!evaluated)
            continue;
         if(pattern.state==CRT_VALID)
            valid_state_count++;
         if(cisd.found)
            confirmed_cisd_count++;
         if(pattern.state==CRT_EXPIRED)
            expired_state_count++;
         if(pattern.state==CRT_INVALID)
            invalid_state_count++;
         bool filter_matches=MatchesCISDSetupFilter(
            m_configValue.cisd_setup_filter,pattern,cisd);
         if(filter_matches)
            filter_match_count++;
         else
            continue;
         if(m_configValue.bias_filter==UP && !pattern.bull)
            continue;
         if(m_configValue.bias_filter==DOWN && pattern.bull)
            continue;

         bool finished=(pattern.state==CRT_INVALID ||
                        pattern.state==CRT_EXPIRED ||
                        pattern.state==CRT_TP2);
         if(m_configValue.hide_finished && finished)
           {
            stats.hidden++;
            continue;
           }

         if(stats.drawn<m_configValue.max_draw_patterns)
           {
            m_drawing.Draw(m_configValue,pattern,cisd,draw_range,draw_setup);
            stats.drawn++;
           }
        }
      Log("CISD setup filter | mode="+
          CISDSetupFilterName(m_configValue.cisd_setup_filter)+
          " | valid="+IntegerToString(valid_state_count)+
          " | confirmed_cisd="+IntegerToString(confirmed_cisd_count)+
          " | expired="+IntegerToString(expired_state_count)+
          " | invalid="+IntegerToString(invalid_state_count)+
          " | matches="+IntegerToString(filter_match_count));
      return true;
     }

   int OnCalculate(const int rates_total,
                   const int prev_calculated,
                   const SCRTRawInputs &raw)
     {
      if(!m_initialized)
         return 0;
      if(!m_config.Build(raw,m_configValue))
         return 0;

      datetime current_htf=m_data.BarTime(m_configValue.htf,0);
      datetime current_ltf=m_data.BarTime(m_configValue.ltf,0);
      if(!ShouldUpdate(current_htf,current_ltf,rates_total,prev_calculated))
         return (current_htf>0 && current_ltf>0) ? rates_total : 0;

      m_dataIncomplete=false;
      SScanStats stats;
      if(!Scan(stats))
         return 0;

      Log("Scan complete | accepted="+IntegerToString(stats.accepted)+
          " | evaluated="+IntegerToString(stats.evaluated)+
          " | hidden="+IntegerToString(stats.hidden)+
          " | drawn="+IntegerToString(stats.drawn));

      if(m_dataIncomplete)
        {
         m_lastHTF=0;
         m_lastLTF=0;
         return rates_total;
        }

      m_lastHTF=current_htf;
      m_lastLTF=current_ltf;
      m_lastRatesTotal=rates_total;
      if(CheckPointer(m_drawing)!=POINTER_INVALID)
         m_drawing.Redraw();
      return rates_total;
     }
  };

CCRTRuntime g_crtRuntime;
CCRTDataProvider g_crtMT5DataProvider;
CCRTDrawingAdapter g_crtMT5DrawingAdapter;

//=================== END MODULE 11: RUNTIME ==========================
//================ BEGIN MODULE 12: MT5 ENTRYPOINTS ===================
// Giữ mỏng; chuyển tiếp callback của terminal tới CCRTRuntime.
#ifndef CRT_UNIT_TEST
void CaptureRawInputs(SCRTRawInputs &raw)
  {
   raw.timeframe_pair=InpTimeframePair;
   raw.lookback_bars=InpLookbackBars;
   raw.max_eval_patterns=InpMaxEvalPatterns;
   raw.max_draw_patterns=InpMaxDrawPatterns;
   raw.bias_filter=InpBiasFilter;
   raw.invalid_mode=InpInvalidMode;
   raw.expire_bars=InpExpireBars;
   raw.hide_finished=InpHideFinished;
   raw.show_cisd=InpShowCISD;
   raw.cisd_lookback=InpCISDLookback;
   raw.cisd_setup_filter=InpCISDSetupFilter;
   raw.show_labels=InpShowLabels;
   raw.show_level_labels=InpShowLevelLabels;
   raw.show_c1h_on_ltf=InpShowC1HOnLTF;
   raw.show_c1l_on_ltf=InpShowC1LOnLTF;
   raw.show_eq_on_ltf=InpShowEQOnLTF;
   raw.enable_debug_log=InpEnableDebugLog;
   raw.object_prefix=InpObjectPrefix;
  }


int OnInit()
  {
   SCRTRawInputs raw;
   CaptureRawInputs(raw);
   g_crtMT5DataProvider.Initialize(_Symbol);

   if(!g_crtRuntime.Initialize(_Symbol,(ENUM_TIMEFRAMES)_Period,
                               GetPointer(g_crtMT5DataProvider),
                               GetPointer(g_crtMT5DrawingAdapter),raw))
      return INIT_PARAMETERS_INCORRECT;
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   g_crtRuntime.Deinitialize();
  }

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const int begin,
                const double &price[])
  {
   SCRTRawInputs raw;
   CaptureRawInputs(raw);
   return g_crtRuntime.OnCalculate(rates_total,prev_calculated,raw);
  }

#endif
//================= END MODULE 12: MT5 ENTRYPOINTS =====================
//+------------------------------------------------------------------+
