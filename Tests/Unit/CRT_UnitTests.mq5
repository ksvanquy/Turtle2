#property script_show_inputs

#define CRT_UNIT_TEST
#include "..\..\..\Indicators\CRT\CRT.mq5"

int g_crtTestsPassed=0;
int g_crtTestsFailed=0;
int g_crtFakeLtfLoads=0;
int g_crtFakeDrawCalls=0;
int g_crtFakeClearCalls=0;
int g_crtFakeRedrawCalls=0;
int g_crtLogHandle=-1;
bool g_crtLastShowC1H=false;
bool g_crtLastShowC1L=false;
bool g_crtLastShowEQ=false;
bool g_crtLastShowLevelLabels=true;
ENUM_CRT_CISD_SETUP_FILTER g_crtLastCISDSetupFilter=CISD_SETUP_WITH_CISD;
ENUM_CRT_BIAS_FILTER g_crtLastBiasFilter=COMBINE;

void CheckCRT(const string name,const bool passed)
  {
   if(passed)
      g_crtTestsPassed++;
   else
      g_crtTestsFailed++;
   PrintFormat("%s %s",passed ? "PASS" : "FAIL",name);
   if(g_crtLogHandle>=0)
     {
      FileWrite(g_crtLogHandle,
                TimeToString(TimeLocal(),TIME_DATE|TIME_SECONDS),
                passed ? "PASS" : "FAIL",
                name);
      FileFlush(g_crtLogHandle);
     }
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
   raw.cisd_setup_filter=CISD_SETUP_COMBINE;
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

void RunCISDSetupFilterUnitTests()
  {
   SCRTPattern pattern;
   SCISD cisd;
   cisd.found=true;

   pattern.state=CRT_EXPIRED;
   CheckCRT("CRT_UnitTests_cisd_filter_with_cisd_uses_confirmation",
            MatchesCISDSetupFilter(CISD_SETUP_WITH_CISD,pattern,cisd));
   cisd.found=false;
   CheckCRT("CRT_UnitTests_cisd_filter_with_cisd_rejects_unconfirmed",
            !MatchesCISDSetupFilter(CISD_SETUP_WITH_CISD,pattern,cisd));

   pattern.state=CRT_VALID;
   CheckCRT("CRT_UnitTests_cisd_filter_valid_matches_exact_state",
            MatchesCISDSetupFilter(CISD_SETUP_VALID,pattern,cisd));
   pattern.state=CRT_CISD;
   CheckCRT("CRT_UnitTests_cisd_filter_valid_excludes_other_states",
            !MatchesCISDSetupFilter(CISD_SETUP_VALID,pattern,cisd));

   pattern.state=CRT_EXPIRED;
   CheckCRT("CRT_UnitTests_cisd_filter_expired_matches_exact_state",
            MatchesCISDSetupFilter(CISD_SETUP_EXPIRED,pattern,cisd));
   pattern.state=CRT_INVALID;
   CheckCRT("CRT_UnitTests_cisd_filter_expired_excludes_other_states",
            !MatchesCISDSetupFilter(CISD_SETUP_EXPIRED,pattern,cisd));
   CheckCRT("CRT_UnitTests_cisd_filter_invalid_matches_exact_state",
            MatchesCISDSetupFilter(CISD_SETUP_INVALID,pattern,cisd));
   pattern.state=CRT_EXPIRED;
   CheckCRT("CRT_UnitTests_cisd_filter_invalid_excludes_other_states",
            !MatchesCISDSetupFilter(CISD_SETUP_INVALID,pattern,cisd));

   ENUM_CRT_STATE states[6];
   states[0]=CRT_VALID;
   states[1]=CRT_CISD;
   states[2]=CRT_TP1;
   states[3]=CRT_TP2;
   states[4]=CRT_INVALID;
   states[5]=CRT_EXPIRED;
   bool combine_includes_all=true;
   for(int state_index=0;state_index<ArraySize(states);state_index++)
     {
      pattern.state=states[state_index];
      cisd.found=(state_index%2)==0;
      if(!MatchesCISDSetupFilter(CISD_SETUP_COMBINE,pattern,cisd))
         combine_includes_all=false;
     }
   CheckCRT("CRT_UnitTests_cisd_filter_combine_includes_all_states",
            combine_includes_all);

   CCRTConfigBuilder builder;
   SCRTRawInputs raw=MakeDefaultRawInputs();
   SCRTConfig cfg;
   ENUM_CRT_CISD_SETUP_FILTER modes[5];
   modes[0]=CISD_SETUP_WITH_CISD;
   modes[1]=CISD_SETUP_VALID;
   modes[2]=CISD_SETUP_EXPIRED;
   modes[3]=CISD_SETUP_INVALID;
   modes[4]=CISD_SETUP_COMBINE;
   bool all_modes_valid=true;
   for(int i=0;i<ArraySize(modes);i++)
     {
      raw.cisd_setup_filter=modes[i];
      if(!builder.Build(raw,cfg) || cfg.cisd_setup_filter!=modes[i])
         all_modes_valid=false;
     }
   CheckCRT("CRT_UnitTests_cisd_filter_five_modes_reach_config",
            all_modes_valid);

   raw.cisd_setup_filter=(ENUM_CRT_CISD_SETUP_FILTER)0;
   bool zero_mode_rejected=!builder.Build(raw,cfg);
   raw.cisd_setup_filter=(ENUM_CRT_CISD_SETUP_FILTER)99;
   CheckCRT("CRT_UnitTests_invalid_cisd_filter_mode_rejected",
            zero_mode_rejected && !builder.Build(raw,cfg));
  }

void RunCISDSetupFilterRuntimeTests()
  {
   ENUM_CRT_CISD_SETUP_FILTER modes[5];
   modes[0]=CISD_SETUP_WITH_CISD;
   modes[1]=CISD_SETUP_VALID;
   modes[2]=CISD_SETUP_EXPIRED;
   modes[3]=CISD_SETUP_INVALID;
   modes[4]=CISD_SETUP_COMBINE;
   int expected_draws[5];
   expected_draws[0]=0;
   expected_draws[1]=1;
   expected_draws[2]=0;
   expected_draws[3]=0;
   expected_draws[4]=3;

   int baseline_accepted=-1;
   int baseline_evaluated=-1;
   int baseline_hidden=-1;
   int baseline_ltf_loads=-1;
   string mode_names[5];
   mode_names[0]="with_cisd";
   mode_names[1]="valid";
   mode_names[2]="expired";
   mode_names[3]="invalid";
   mode_names[4]="combine";
   for(int i=0;i<ArraySize(modes);i++)
     {
      SCRTRawInputs raw=MakeDefaultRawInputs();
      raw.max_eval_patterns=3;
      raw.max_draw_patterns=10;
      raw.hide_finished=false;
      raw.show_cisd=false;
      raw.cisd_setup_filter=modes[i];

      g_crtFakeLtfLoads=0;
      g_crtFakeDrawCalls=0;
      CFakeCRTDataProvider data;
      data.Prepare();
      CFakeCRTDrawingAdapter drawing;
      CCRTRuntime runtime;
      bool initialized=runtime.Initialize(
         "CRT_FILTER_TEST",PERIOD_M15,GetPointer(data),GetPointer(drawing),raw);
      SScanStats stats;
      stats.accepted=-1;
      stats.evaluated=-1;
      stats.hidden=-1;
      stats.drawn=-1;
      bool scanned=initialized && runtime.Scan(stats);

      if(i==0)
        {
         baseline_accepted=stats.accepted;
         baseline_evaluated=stats.evaluated;
         baseline_hidden=stats.hidden;
         baseline_ltf_loads=g_crtFakeLtfLoads;
        }

      bool calculation_unchanged=scanned &&
         stats.accepted==baseline_accepted &&
         stats.evaluated==baseline_evaluated &&
         stats.hidden==baseline_hidden &&
         g_crtFakeLtfLoads==baseline_ltf_loads;
      CheckCRT(StringFormat("CRT_UnitTests_cisd_filter_%s_preserves_calculation",
                            mode_names[i]),
               calculation_unchanged &&
               stats.drawn==expected_draws[i] &&
               g_crtFakeDrawCalls==expected_draws[i]);
      if(initialized)
         runtime.Deinitialize();
     }
  }

void FinishCRTTests()
  {
   PrintFormat("CRT_CONFORMANCE_SUMMARY spec_revision=1.6 implementation_version=1.12 passed=%d failed=%d",
                g_crtTestsPassed,g_crtTestsFailed);
   if(g_crtLogHandle>=0)
      {
       FileWrite(g_crtLogHandle,
                 "SUMMARY",
                 g_crtTestsFailed==0 ? "PASS" : "FAIL",
                 "spec_revision=1.6",
                 "implementation_version=1.12",
                 "passed="+IntegerToString(g_crtTestsPassed),
                 "failed="+IntegerToString(g_crtTestsFailed));
       FileFlush(g_crtLogHandle);
       FileClose(g_crtLogHandle);
       g_crtLogHandle=-1;
      }
  }

void RunOHLCAndDetectionConformanceTests()
  {
   CCRTConfigBuilder config_builder;
   SCRTRawInputs raw;
   raw.timeframe_pair=PAIR_H4_M15;
   raw.lookback_bars=20;
   raw.max_eval_patterns=10;
   raw.max_draw_patterns=8;
   raw.bias_filter=COMBINE;
   raw.invalid_mode=INVALID_BY_CLOSE;
   raw.expire_bars=4;
   raw.hide_finished=false;
   raw.show_cisd=true;
   raw.cisd_lookback=48;
   raw.cisd_setup_filter=CISD_SETUP_WITH_CISD;
   raw.show_labels=true;
   raw.show_level_labels=false;
   raw.show_c1h_on_ltf=true;
   raw.show_c1l_on_ltf=true;
   raw.show_eq_on_ltf=true;
   raw.enable_debug_log=false;
   raw.object_prefix="CRT_Conformance_";
   SCRTConfig cfg;
   config_builder.Build(raw,cfg);

   CCRTDetectionEngine detector;
   SCRTPattern pattern;

   datetime mismatch_time[2];
   double mismatch_open[2],mismatch_high[3],mismatch_low[2],mismatch_close[2];
   mismatch_time[0]=D'2024.01.02 00:00';
   mismatch_time[1]=D'2024.01.01 20:00';
   mismatch_open[0]=104.0; mismatch_open[1]=103.0;
   mismatch_high[0]=110.0; mismatch_high[1]=108.0;
   mismatch_low[0]=100.0; mismatch_low[1]=99.0;
   mismatch_close[0]=105.0; mismatch_close[1]=106.0;
   mismatch_high[2]=111.0;
   bool mismatch_rejected=!detector.Detect(cfg,1,mismatch_time,
                                            mismatch_open,mismatch_high,
                                            mismatch_low,mismatch_close,pattern);
   CheckCRT("CRT-DATA-004__array_length_mismatch_rejected",mismatch_rejected);

   datetime invalid_time[3];
   double invalid_open[3],invalid_high[3],invalid_low[3],invalid_close[3];
   invalid_time[0]=D'2024.01.02 00:00';
   invalid_time[1]=D'2024.01.01 20:00';
   invalid_time[2]=D'2024.01.01 16:00';
   for(int i=0;i<3;i++)
      {
       invalid_open[i]=104.0;
       invalid_high[i]=110.0;
       invalid_low[i]=100.0;
       invalid_close[i]=105.0;
      }
   invalid_high[1]=90.0;
   invalid_low[1]=100.0;
   bool invalid_ohlc_rejected=!detector.Detect(cfg,1,invalid_time,
                                                 invalid_open,invalid_high,
                                                 invalid_low,invalid_close,pattern);
   CheckCRT("CRT-DATA-008__invalid_ohlc_rejected",invalid_ohlc_rejected);

   invalid_time[1]=invalid_time[0];
   invalid_high[1]=111.0;
   invalid_low[1]=99.0;
   bool duplicate_rejected=!detector.Detect(cfg,1,invalid_time,
                                              invalid_open,invalid_high,
                                              invalid_low,invalid_close,pattern);
   CheckCRT("CRT-DATA-010__duplicate_timestamp_rejected",duplicate_rejected);

   datetime reversed_time[3];
   reversed_time[0]=D'2024.01.01 16:00';
   reversed_time[1]=D'2024.01.01 20:00';
   reversed_time[2]=D'2024.01.02 00:00';
   bool reversed_rejected=!detector.Detect(cfg,1,reversed_time,
                                             invalid_open,invalid_high,
                                             invalid_low,invalid_close,pattern);
   CheckCRT("CRT-DATA-001__HTF_descending_order_enforced",reversed_rejected);

   datetime valid_time[3];
   double valid_open[3],valid_high[3],valid_low[3],valid_close[3];
   valid_time[0]=D'2024.01.02 00:00';
   valid_time[1]=D'2024.01.01 20:00';
   valid_time[2]=D'2024.01.01 16:00';
   valid_open[0]=104.0; valid_open[1]=103.0; valid_open[2]=102.0;
   valid_high[0]=110.0; valid_high[1]=107.0; valid_high[2]=108.0;
   valid_low[0]=100.0; valid_low[1]=97.0; valid_low[2]=98.0;
   valid_close[0]=105.0; valid_close[1]=106.0; valid_close[2]=103.0;
   bool valid_bull=detector.Detect(cfg,1,valid_time,
                                     valid_open,valid_high,
                                     valid_low,valid_close,pattern);
   CheckCRT("CRT-DET-001__valid_bullish_candidate_detected",
             valid_bull && pattern.bull && pattern.state==CRT_VALID);

   valid_high[1]=112.0;
   valid_low[1]=101.0;
   valid_close[1]=107.0;
   bool valid_bear=detector.Detect(cfg,1,valid_time,
                                     valid_open,valid_high,
                                     valid_low,valid_close,pattern);
   CheckCRT("CRT-DET-004__valid_bearish_candidate_detected",
             valid_bear && !pattern.bull && pattern.state==CRT_VALID);
  }

void RunCISDAndDeterminismConformanceTests()
  {
   SCRTConfig cfg;
   cfg.show_cisd=true;
   cfg.cisd_lookback=48;

   SCRTPattern bull_pattern;
   bull_pattern.bull=true;
   bull_pattern.c1_high=110.0;
   bull_pattern.c1_low=100.0;
   bull_pattern.c1_mid=105.0;
   bull_pattern.stop=90.0;
   bull_pattern.state=CRT_VALID;
   bull_pattern.state_time=0;

   SPatternWindow bull_window;
   bull_window.c2_close=D'2024.01.02 00:00';
   bull_window.c3_end=0;
   bull_window.expire_time=D'2024.01.03 00:00';

   datetime bull_time[4];
   double bull_open[4],bull_high[4],bull_low[4],bull_close[4];
   bull_time[0]=D'2024.01.01 23:45';
   bull_time[1]=D'2024.01.02 00:00';
   bull_time[2]=D'2024.01.02 00:15';
   bull_time[3]=D'2024.01.02 00:30';
   bull_open[0]=100.0; bull_open[1]=100.0; bull_open[2]=99.0; bull_open[3]=103.0;
   bull_high[0]=104.0; bull_high[1]=101.0; bull_high[2]=100.0; bull_high[3]=107.0;
   bull_low[0]=102.0; bull_low[1]=98.0; bull_low[2]=98.0; bull_low[3]=102.0;
   bull_close[0]=103.0; bull_close[1]=100.0; bull_close[2]=97.0; bull_close[3]=105.0;

   CCRTCISDDetector cisd_detector;
   SCISDSearchState bull_search;
   cisd_detector.Initialize(true,true,bull_search);
   SCISD bull_cisd;
   bull_cisd.found=false;
   bull_cisd.leg_time=0;
   bull_cisd.trigger_time=0;
   bull_cisd.level=0.0;

   for(int i=0;i<4;i++)
     {
      cisd_detector.Detect(cfg,bull_pattern,bull_window,i,bull_time[i],
                           bull_time[i]>=bull_window.c2_close,
                           bull_open,bull_high,bull_low,bull_close,
                           bull_time,bull_search,bull_cisd);
     }
   CheckCRT("CRT-CISD-010__bullish_trigger_after_c2",
            bull_cisd.found &&
            bull_cisd.trigger_time==bull_time[3] &&
            bull_cisd.level>0.0 &&
            bull_cisd.leg_time>0);
   CheckCRT("CRT-CISD-006__same_extreme_keeps_first_index",
            bull_search.done && bull_search.extreme_index==1);

   bool repeated_cisd_call=cisd_detector.Detect(cfg,bull_pattern,bull_window,3,
                                                bull_time[3],true,
                                                bull_open,bull_high,bull_low,bull_close,
                                                bull_time,bull_search,bull_cisd);
   CheckCRT("CRT-CISD-015__found_cisd_is_not_overwritten",
            !repeated_cisd_call &&
            bull_cisd.trigger_time==bull_time[3]);

   SCRTPattern bull_repeat;
   bull_repeat=bull_pattern;
   SCISDSearchState repeat_search;
   cisd_detector.Initialize(true,true,repeat_search);
   SCISD repeat_cisd;
   repeat_cisd.found=false;
   repeat_cisd.level=0.0;
   repeat_cisd.leg_time=0;
   repeat_cisd.trigger_time=0;
   for(int i=0;i<4;i++)
     {
      cisd_detector.Detect(cfg,bull_repeat,bull_window,i,bull_time[i],
                           bull_time[i]>=bull_window.c2_close,
                           bull_open,bull_high,bull_low,bull_close,
                           bull_time,repeat_search,repeat_cisd);
     }
   CheckCRT("CRT-DETERMINISM-001__repeat_cisd_run_matches",
            bull_cisd.found==repeat_cisd.found &&
            bull_cisd.leg_time==repeat_cisd.leg_time &&
            bull_cisd.trigger_time==repeat_cisd.trigger_time &&
            bull_cisd.level==repeat_cisd.level);

   SCRTPattern bear_pattern;
   bear_pattern.bull=false;
   bear_pattern.c1_high=110.0;
   bear_pattern.c1_low=100.0;
   bear_pattern.c1_mid=105.0;
   bear_pattern.stop=112.0;
   bear_pattern.state=CRT_VALID;
   bear_pattern.state_time=0;

   SPatternWindow bear_window;
   bear_window.c2_close=D'2024.01.02 00:00';
   bear_window.c3_end=0;
   bear_window.expire_time=D'2024.01.03 00:00';

   datetime bear_time[4];
   double bear_open[4],bear_high[4],bear_low[4],bear_close[4];
   bear_time[0]=D'2024.01.01 23:45';
   bear_time[1]=D'2024.01.02 00:00';
   bear_time[2]=D'2024.01.02 00:15';
   bear_time[3]=D'2024.01.02 00:30';
   bear_open[0]=112.0; bear_open[1]=110.0; bear_open[2]=112.0; bear_open[3]=111.0;
   bear_high[0]=113.0; bear_high[1]=112.0; bear_high[2]=113.0; bear_high[3]=112.0;
   bear_low[0]=108.0; bear_low[1]=109.0; bear_low[2]=109.0; bear_low[3]=107.0;
   bear_close[0]=113.0; bear_close[1]=112.0; bear_close[2]=113.0; bear_close[3]=108.0;

   SCISDSearchState bear_search;
   cisd_detector.Initialize(false,true,bear_search);
   SCISD bear_cisd;
   bear_cisd.found=false;
   bear_cisd.leg_time=0;
   bear_cisd.trigger_time=0;
   bear_cisd.level=0.0;
   for(int i=0;i<4;i++)
     {
      cisd_detector.Detect(cfg,bear_pattern,bear_window,i,bear_time[i],
                           bear_time[i]>=bear_window.c2_close,
                           bear_open,bear_high,bear_low,bear_close,
                           bear_time,bear_search,bear_cisd);
     }
   bool bearish_triggered_on_expected_bar=bear_cisd.found &&
      bear_cisd.trigger_time==bear_time[3] &&
      bear_cisd.level>0.0;
   if(!bearish_triggered_on_expected_bar)
      PrintFormat("CRT-CISD-011 diagnostics | found=%s | trigger=%s | expected=%s | level=%.8f | break_index=%d | extreme_index=%d | extreme=%.8f",
                  bear_cisd.found ? "true" : "false",
                  TimeToString(bear_cisd.trigger_time,TIME_DATE|TIME_MINUTES),
                  TimeToString(bear_time[3],TIME_DATE|TIME_MINUTES),
                  bear_cisd.level,
                  bear_search.break_index,
                  bear_search.extreme_index,
                  bear_search.extreme);
   CheckCRT("CRT-CISD-011__bearish_trigger_after_c2",
            bearish_triggered_on_expected_bar);

   SCRTConfig c3_cfg;
   c3_cfg.show_cisd=true;
   c3_cfg.cisd_lookback=48;
   SPatternWindow c3_window;
   c3_window.c2_close=bull_window.c2_close;
   c3_window.c3_end=bull_time[2];
   c3_window.expire_time=bull_window.expire_time;
   SCISDSearchState c3_search;
   cisd_detector.Initialize(true,true,c3_search);
   SCISD c3_cisd;
   c3_cisd.found=false;
   c3_cisd.level=0.0;
   c3_cisd.leg_time=0;
   c3_cisd.trigger_time=0;
   for(int i=0;i<4;i++)
     {
      cisd_detector.Detect(c3_cfg,bull_pattern,c3_window,i,bull_time[i],
                           bull_time[i]>=c3_window.c2_close,
                           bull_open,bull_high,bull_low,bull_close,
                           bull_time,c3_search,c3_cisd);
     }
   CheckCRT("CRT-CISD-012__C3_boundary_prevents_trigger",
            !c3_cisd.found);

   SCRTConfig lookback_cfg;
   lookback_cfg.show_cisd=true;
   lookback_cfg.cisd_lookback=1;
   SCISDSearchState lookback_search;
   cisd_detector.Initialize(true,true,lookback_search);
   SCISD lookback_cisd;
   lookback_cisd.found=false;
   lookback_cisd.level=0.0;
   lookback_cisd.leg_time=0;
   lookback_cisd.trigger_time=0;
   for(int i=0;i<4;i++)
     {
      cisd_detector.Detect(lookback_cfg,bull_pattern,bull_window,i,bull_time[i],
                           bull_time[i]>=bull_window.c2_close,
                           bull_open,bull_high,bull_low,bull_close,
                           bull_time,lookback_search,lookback_cisd);
     }
   CheckCRT("CRT-CISD-013__lookback_limit_prevents_trigger",
            !lookback_cisd.found && lookback_search.done);

   CCRTLifecycle lifecycle;
   SCRTPattern life1=bull_pattern;
   SCRTPattern life2=bull_pattern;
   lifecycle.UpdateTargets(life1,D'2024.01.02 00:15',true,106.0,102.0);
   lifecycle.UpdateTargets(life2,D'2024.01.02 00:15',true,106.0,102.0);
   CheckCRT("CRT-LIFE-I03__repeat_lifecycle_target_matches",
            life1.state==life2.state &&
            life1.state_time==life2.state_time);
  }

void OnStart()
  {
   g_crtLogHandle=FileOpen("CRT-Conformance.log",
                           FILE_WRITE|FILE_CSV|FILE_ANSI|FILE_REWRITE);
   if(g_crtLogHandle>=0)
     {
      FileWrite(g_crtLogHandle,"timestamp","result","test","details");
      FileFlush(g_crtLogHandle);
     }

   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   g_crtFakeClearCalls=0;
   g_crtFakeRedrawCalls=0;

   CheckCRT("CRT_UnitTests_indicator_ltf_display_defaults_are_enabled",
            InpShowC1HOnLTF && InpShowC1LOnLTF && InpShowEQOnLTF);
   CheckCRT("CRT_UnitTests_cisd_setup_filter_enum_defaults_to_with_cisd",
            InpCISDSetupFilter==CISD_SETUP_WITH_CISD);
   CheckCRT("CRT_UnitTests_bias_filter_defaults_to_combine",
            InpBiasFilter==COMBINE);
   CheckCRT("CRT_UnitTests_level_labels_default_to_disabled",
            !InpShowLevelLabels);
   RunCISDSetupFilterUnitTests();
   RunLifecycleTests();
   RunOHLCAndDetectionConformanceTests();
   RunCISDAndDeterminismConformanceTests();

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
      FinishCRTTests();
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
   CheckCRT("CRT_UnitTests_cisd_setup_filter_enum_reaches_runtime",
            g_crtLastCISDSetupFilter==CISD_SETUP_COMBINE);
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
   raw.cisd_setup_filter=CISD_SETUP_WITH_CISD;
   g_crtFakeLtfLoads=0;
   g_crtFakeDrawCalls=0;
   CFakeCRTDataProvider dataWithCisdFilter;
   dataWithCisdFilter.Prepare();
   CFakeCRTDrawingAdapter drawingWithCisdFilter;
   CCRTRuntime runtimeWithCisdFilter;
   bool initializedWithCisdFilter=runtimeWithCisdFilter.Initialize(
      "CRT_TEST",PERIOD_M15,GetPointer(dataWithCisdFilter),
      GetPointer(drawingWithCisdFilter),raw);
   CheckCRT("CRT_UnitTests_runtime_initializes_with_cisd_enum_filter",
            initializedWithCisdFilter);
   if(initializedWithCisdFilter)
     {
      SScanStats statsWithCisdFilter;
      bool scannedWithCisdFilter=runtimeWithCisdFilter.Scan(statsWithCisdFilter);
      CheckCRT("CRT_UnitTests_cisd_enum_filter_does_not_change_evaluation_quota",
               scannedWithCisdFilter &&
               statsWithCisdFilter.evaluated==evaluated_with_lines &&
               statsWithCisdFilter.drawn==0 &&
               g_crtFakeDrawCalls==0);
      runtimeWithCisdFilter.Deinitialize();
     }

   raw.cisd_setup_filter=CISD_SETUP_COMBINE;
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

   RunCISDSetupFilterRuntimeTests();
   FinishCRTTests();
  }
