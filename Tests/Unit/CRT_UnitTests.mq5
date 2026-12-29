#property script_show_inputs

#define CRT_UNIT_TEST
#include "..\..\..\Indicators\CRT\CRT.mq5"

int g_crtTestsPassed=0;
int g_crtTestsFailed=0;
int g_crtFakeLtfLoads=0;
int g_crtFakeDrawCalls=0;
int g_crtFakeClearCalls=0;
int g_crtFakeRedrawCalls=0;
bool g_crtLastShowC1H=false;
bool g_crtLastShowC1L=false;
bool g_crtLastShowEQ=false;
bool g_crtLastShowLevelLabels=true;
bool g_crtLastCISDSetupFilter=true;
ENUM_CRT_BIAS_FILTER g_crtLastBiasFilter=COMBINE;

void CheckCRT(const string name,const bool passed)
  {
   if(passed)
      g_crtTestsPassed++;
   else
      g_crtTestsFailed++;
   PrintFormat("%s %s",passed ? "PASS" : "FAIL",name);
  }

SCRTRawInputs MakeDefaultRawInputs()
  {
   SCRTRawInputs raw;
   raw.timeframe_pair=PAIR_H4_M15;
   raw.lookback_bars=20;
   raw.max_eval_patterns=10;
   raw.max_draw_patterns=1;
   raw.bias_filter=COMBINE;
   raw.invalid_mode=INVALID_BY_CLOSE;
   raw.expire_bars=20;
   raw.hide_finished=false;
   raw.show_cisd=false;
   raw.cisd_lookback=48;
   raw.cisd_setup_filter=false;
   raw.show_labels=false;
   raw.show_level_labels=false;
   raw.show_c1h_on_ltf=true;
   raw.show_c1l_on_ltf=true;
   raw.show_eq_on_ltf=true;
   raw.enable_debug_log=false;
   raw.object_prefix="CRT_UnitTest_";
   return raw;
  }

void RunLifecycleTests()
  {
   CCRTLifecycle lifecycle;
   SPatternWindow window;
   window.c2_close=D'2024.01.01 00:00';
   window.c3_end=0;
   window.expire_time=D'2024.01.01 04:00';

   SCRTPattern pattern;
   pattern.state=CRT_VALID;
   pattern.state_time=0;
   bool before_expiration=lifecycle.CheckExpiration(
      window,D'2024.01.01 03:59',true,pattern);
   CheckCRT("CRT_UnitTests_expiration_does_not_trigger_before_boundary",
            !before_expiration && pattern.state==CRT_VALID);

   pattern.state=CRT_VALID;
   pattern.state_time=0;
   bool at_expiration=lifecycle.CheckExpiration(
      window,window.expire_time,true,pattern);
   CheckCRT("CRT_UnitTests_valid_pattern_expires_at_boundary",
            at_expiration && pattern.state==CRT_EXPIRED &&
            pattern.state_time==window.expire_time);

   pattern.state=CRT_VALID;
   pattern.state_time=0;
   bool before_c2=lifecycle.CheckExpiration(
      window,window.expire_time,false,pattern);
   CheckCRT("CRT_UnitTests_expiration_requires_after_c2",
            !before_c2 && pattern.state==CRT_VALID);

   datetime milestone_time=D'2024.01.01 02:00';
   pattern.state=CRT_CISD;
   pattern.state_time=milestone_time;
   bool cisd_expiration=lifecycle.CheckExpiration(
      window,window.expire_time,true,pattern);
   CheckCRT("CRT_UnitTests_expiration_preserves_cisd",
            cisd_expiration && pattern.state==CRT_CISD &&
            pattern.state_time==milestone_time);

   pattern.state=CRT_TP1;
   pattern.state_time=milestone_time;
   bool tp1_expiration=lifecycle.CheckExpiration(
      window,window.expire_time,true,pattern);
   CheckCRT("CRT_UnitTests_expiration_preserves_tp1",
            tp1_expiration && pattern.state==CRT_TP1 &&
            pattern.state_time==milestone_time);

   pattern.state=CRT_TP2;
   pattern.state_time=milestone_time;
   bool tp2_expiration=lifecycle.CheckExpiration(
      window,window.expire_time,true,pattern);
   CheckCRT("CRT_UnitTests_expiration_preserves_tp2",
            tp2_expiration && pattern.state==CRT_TP2 &&
            pattern.state_time==milestone_time);

   SCRTConfig cfg;
   cfg.invalid_mode=INVALID_BY_CLOSE;
   cfg.show_cisd=false;
   cfg.cisd_lookback=10;
   pattern.bull=true;
   pattern.stop=90.0;
   pattern.c1_mid=105.0;
   pattern.c1_high=110.0;
   pattern.c1_low=100.0;
   pattern.state=CRT_VALID;
   pattern.state_time=0;
   datetime bar_times[1];
   double open[1],high[1],low[1],close[1];
   bar_times[0]=window.expire_time;
   open[0]=100.0;
   high[0]=111.0;
   low[0]=89.0;
   close[0]=89.0;
   SCISD cisd;
   cisd.found=false;
   SCISDSearchState search;
   CCRTCISDDetector cisd_detector;
   cisd_detector.Initialize(true,false,search);
   CCRTPatternBarProcessor processor;
   bool processing_stopped=processor.Process(
      cfg,pattern,cisd,window,0,bar_times,open,high,low,close,search);
   CheckCRT("CRT_UnitTests_expiration_precedes_same_bar_invalidation_and_targets",
            processing_stopped && pattern.state==CRT_EXPIRED);

   pattern.bull=true;
   pattern.c1_mid=105.0;
   pattern.c1_high=110.0;
   pattern.c1_low=100.0;
   pattern.state=CRT_CISD;
   pattern.state_time=0;
   lifecycle.UpdateTargets(pattern,D'2024.01.01 01:00',true,106.0,102.0);
   bool reached_tp1=pattern.state==CRT_TP1;
   lifecycle.UpdateTargets(pattern,D'2024.01.01 02:00',true,111.0,102.0);
   CheckCRT("CRT_UnitTests_targets_advance_cisd_to_tp1_to_tp2",
            reached_tp1 && pattern.state==CRT_TP2 &&
            pattern.state_time==D'2024.01.01 02:00');
  }

class CFakeCRTDataProvider : public ICRTDataProvider
  {
private:
   datetime m_htfTimes[];
   datetime m_now;

public:
   CFakeCRTDataProvider()
     {
      m_now=0;
     }

   void Prepare()
     {
      int count=12;
      ArrayResize(m_htfTimes,count);
      datetime latest=D'2024.01.01 00:00'+(datetime)(count*PeriodSeconds(PERIOD_H4));
      for(int i=0;i<count;i++)
         m_htfTimes[i]=latest-(datetime)(i*PeriodSeconds(PERIOD_H4));
      m_now=m_htfTimes[0]+PeriodSeconds(PERIOD_M15);
     }

   bool LoadHTF(const SCRTConfig &cfg,
                datetime &time[],
                double &open[],
                double &high[],
                double &low[],
                double &close[],
                int &available) const
     {
      available=MathMin(cfg.lookback+2,ArraySize(m_htfTimes));
      ArrayResize(time,available);
      ArrayResize(open,available);
      ArrayResize(high,available);
      ArrayResize(low,available);
      ArrayResize(close,available);
      ArraySetAsSeries(time,true);
      ArraySetAsSeries(open,true);
      ArraySetAsSeries(high,true);
      ArraySetAsSeries(low,true);
      ArraySetAsSeries(close,true);

      for(int i=0;i<available;i++)
        {
         time[i]=m_htfTimes[i];
         open[i]=104.0;
         high[i]=110.0;
         low[i]=100.0;
         close[i]=105.0;
        }

      for(int i=1;i<available;i+=3)
        {
         high[i]=110.0;
         low[i]=99.0;
         close[i]=106.0;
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
      g_crtFakeLtfLoads++;
      ArrayResize(time,1);
      ArrayResize(open,1);
      ArrayResize(high,1);
      ArrayResize(low,1);
      ArrayResize(close,1);
      ArraySetAsSeries(time,false);
      ArraySetAsSeries(open,false);
      ArraySetAsSeries(high,false);
      ArraySetAsSeries(low,false);
      ArraySetAsSeries(close,false);

      time[0]=m_now;
      open[0]=103.0;
      low[0]=102.0;
      close[0]=103.0;
      high[0]=104.0;
      if(g_crtFakeLtfLoads>1)
        {
         high[0]=111.0;
         low[0]=103.0;
         close[0]=106.0;
        }
      return 1;
     }

   int BarShift(const ENUM_TIMEFRAMES timeframe,
                const datetime time) const
     {
      for(int i=0;i<ArraySize(m_htfTimes);i++)
         if(m_htfTimes[i]==time)
            return i;
      return -1;
     }

   datetime BarTime(const ENUM_TIMEFRAMES timeframe,
                    const int shift) const
     {
      if(shift<0 || shift>=ArraySize(m_htfTimes))
         return 0;
      return m_htfTimes[shift];
     }

   datetime Now() const
     {
      return m_now;
     }
  };

class CFakeCRTDrawingAdapter : public ICRTDrawingAdapter
  {
public:
   void Clear(const SCRTConfig &cfg) const
     {
      g_crtFakeClearCalls++;
     }

   void Redraw() const
     {
      g_crtFakeRedrawCalls++;
     }

   void Draw(const SCRTConfig &cfg,
             const SCRTPattern &pattern,
             const SCISD &cisd,
             const bool draw_range,
             const bool draw_setup) const
     {
      g_crtFakeDrawCalls++;
      g_crtLastShowC1H=cfg.show_c1h_on_ltf;
      g_crtLastShowC1L=cfg.show_c1l_on_ltf;
      g_crtLastShowEQ=cfg.show_eq_on_ltf;
      g_crtLastShowLevelLabels=cfg.show_level_labels;
      g_crtLastCISDSetupFilter=cfg.cisd_setup_filter;
      g_crtLastBiasFilter=cfg.bias_filter;
     }
  };

void OnStart()
  {
   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   g_crtFakeClearCalls=0;
   g_crtFakeRedrawCalls=0;

   CheckCRT("CRT_UnitTests_indicator_ltf_display_defaults_are_enabled",
            InpShowC1HOnLTF && InpShowC1LOnLTF && InpShowEQOnLTF);
   CheckCRT("CRT_UnitTests_cisd_setup_filter_defaults_to_with_cisd",
            InpCISDSetupFilter);
   CheckCRT("CRT_UnitTests_bias_filter_defaults_to_combine",
            InpBiasFilter==COMBINE);
   CheckCRT("CRT_UnitTests_level_labels_default_to_disabled",
            !InpShowLevelLabels);
   RunLifecycleTests();

   SCRTRawInputs raw=MakeDefaultRawInputs();
   raw.max_eval_patterns=3;
   raw.max_draw_patterns=1;
   raw.hide_finished=true;

   CFakeCRTDataProvider data;
   data.Prepare();
   CFakeCRTDrawingAdapter drawing;
   CCRTRuntime runtime;

   bool initialized=runtime.Initialize(
      "CRT_TEST",PERIOD_M15,GetPointer(data),GetPointer(drawing),raw);
   CheckCRT("CRT_UnitTests_runtime_initializes_with_fake_dependencies",initialized);
   if(!initialized)
     {
      PrintFormat("CRT_UnitTests: %d passed, %d failed",
                  g_crtTestsPassed,g_crtTestsFailed);
      return;
     }

   SScanStats stats;
   bool scanned=runtime.Scan(stats);
   CheckCRT("CRT_UnitTests_scan_succeeds",scanned);
   CheckCRT("CRT_UnitTests_eval_quota_exceeds_draw_quota",
            raw.max_eval_patterns>raw.max_draw_patterns &&
            stats.accepted==3 && stats.evaluated==3);
   CheckCRT("CRT_UnitTests_hide_finished_does_not_stop_evaluation",
            raw.hide_finished && stats.hidden==2 && stats.drawn==1);
   CheckCRT("CRT_UnitTests_draw_count_respects_limit",
            g_crtFakeDrawCalls==1 && stats.drawn<=raw.max_draw_patterns);
   CheckCRT("CRT_UnitTests_evaluated_patterns_reach_fake_provider",
            g_crtFakeLtfLoads==stats.evaluated);
   CheckCRT("CRT_UnitTests_default_ltf_display_flags_are_enabled",
            g_crtLastShowC1H && g_crtLastShowC1L && g_crtLastShowEQ);
   CheckCRT("CRT_UnitTests_level_label_setting_reaches_runtime",
            !g_crtLastShowLevelLabels);
   CheckCRT("CRT_UnitTests_cisd_setup_filter_reaches_runtime",
            !g_crtLastCISDSetupFilter);
   CheckCRT("CRT_UnitTests_bias_filter_reaches_runtime",
            g_crtLastBiasFilter==COMBINE);

   runtime.Deinitialize();
   CheckCRT("CRT_UnitTests_runtime_redraw_uses_drawing_adapter",
            g_crtFakeRedrawCalls==1);

   int evaluated_with_lines=stats.evaluated;
   int drawn_with_lines=stats.drawn;
   raw.show_c1h_on_ltf=false;
   raw.show_c1l_on_ltf=false;
   raw.show_eq_on_ltf=false;
   raw.show_level_labels=true;

   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   g_crtLastShowC1H=true;
   g_crtLastShowC1L=true;
   g_crtLastShowEQ=true;
   g_crtLastShowLevelLabels=false;
   CFakeCRTDataProvider dataWithoutLtfLines;
   dataWithoutLtfLines.Prepare();
   CFakeCRTDrawingAdapter drawingWithoutLtfLines;
   CCRTRuntime runtimeWithoutLtfLines;
   bool initializedWithoutLtfLines=runtimeWithoutLtfLines.Initialize(
      "CRT_TEST",PERIOD_M15,GetPointer(dataWithoutLtfLines),
      GetPointer(drawingWithoutLtfLines),raw);
   CheckCRT("CRT_UnitTests_runtime_initializes_with_ltf_lines_disabled",
            initializedWithoutLtfLines);
   if(initializedWithoutLtfLines)
     {
      SScanStats statsWithoutLtfLines;
      bool scannedWithoutLtfLines=runtimeWithoutLtfLines.Scan(statsWithoutLtfLines);
      CheckCRT("CRT_UnitTests_ltf_display_flags_do_not_change_eval_or_draw_quota",
               scannedWithoutLtfLines &&
               statsWithoutLtfLines.evaluated==evaluated_with_lines &&
               statsWithoutLtfLines.drawn==drawn_with_lines &&
               statsWithoutLtfLines.hidden==2);
      CheckCRT("CRT_UnitTests_disabled_ltf_flags_reach_drawing_adapter",
               !g_crtLastShowC1H && !g_crtLastShowC1L && !g_crtLastShowEQ);
      CheckCRT("CRT_UnitTests_level_labels_can_be_enabled",
               g_crtLastShowLevelLabels);
      runtimeWithoutLtfLines.Deinitialize();
     }

   raw.show_c1h_on_ltf=true;
   raw.show_c1l_on_ltf=true;
   raw.show_eq_on_ltf=true;
   raw.show_level_labels=false;
   raw.cisd_setup_filter=true;
   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   CFakeCRTDataProvider dataWithCisdFilter;
   dataWithCisdFilter.Prepare();
   CFakeCRTDrawingAdapter drawingWithCisdFilter;
   CCRTRuntime runtimeWithCisdFilter;
   bool initializedWithCisdFilter=runtimeWithCisdFilter.Initialize(
      "CRT_TEST",PERIOD_M15,GetPointer(dataWithCisdFilter),
      GetPointer(drawingWithCisdFilter),raw);
   CheckCRT("CRT_UnitTests_runtime_initializes_with_cisd_draw_filter",
            initializedWithCisdFilter);
   if(initializedWithCisdFilter)
     {
      SScanStats statsWithCisdFilter;
      bool scannedWithCisdFilter=runtimeWithCisdFilter.Scan(statsWithCisdFilter);
      CheckCRT("CRT_UnitTests_cisd_filter_does_not_change_evaluation_quota",
               scannedWithCisdFilter &&
               statsWithCisdFilter.evaluated==evaluated_with_lines &&
               statsWithCisdFilter.drawn==0 &&
               g_crtFakeDrawCalls==0);
      runtimeWithCisdFilter.Deinitialize();
     }

   raw.cisd_setup_filter=false;
   raw.bias_filter=DOWN;
   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   CFakeCRTDataProvider dataWithDownBias;
   dataWithDownBias.Prepare();
   CFakeCRTDrawingAdapter drawingWithDownBias;
   CCRTRuntime runtimeWithDownBias;
   bool initializedWithDownBias=runtimeWithDownBias.Initialize(
      "CRT_TEST",PERIOD_M15,GetPointer(dataWithDownBias),
      GetPointer(drawingWithDownBias),raw);
   CheckCRT("CRT_UnitTests_runtime_initializes_with_down_bias",
            initializedWithDownBias);
   if(initializedWithDownBias)
     {
      SScanStats statsWithDownBias;
      bool scannedWithDownBias=runtimeWithDownBias.Scan(statsWithDownBias);
      CheckCRT("CRT_UnitTests_down_bias_excludes_bullish_draws_only",
               scannedWithDownBias &&
               statsWithDownBias.evaluated==evaluated_with_lines &&
               statsWithDownBias.drawn==0 &&
               g_crtFakeDrawCalls==0);
      runtimeWithDownBias.Deinitialize();
     }

   PrintFormat("CRT_UnitTests: %d passed, %d failed",
               g_crtTestsPassed,g_crtTestsFailed);
  }
