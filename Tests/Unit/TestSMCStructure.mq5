#property script_show_inputs
#property strict

#define SMC_UNIT_TEST
#include "..\..\Indicators\SMC.mq5"





int g_passed = 0;
int g_failed = 0;

void Check(const string name, bool condition)
{
   if(condition)
   {
      g_passed++;
      Print("PASS ", name);
   }
   else
   {
      g_failed++;
      Print("FAIL ", name);
   }
}

void OnStart()
{
   SSMCTimeframeContext timeframeContext;
   bool timeframeInitialized =
      SMCTimeframeManagerInitialize(timeframeContext, PERIOD_H1);
   Check("TC404_timeframe_manager_context",
         timeframeInitialized &&
         timeframeContext.timeframe == PERIOD_H1 &&
         timeframeContext.label == "H1");

   SSMCTimeframeState timeframeState;
   timeframeState.context = timeframeContext;
   timeframeState.structure.eventSequence = 3;
   timeframeState.structure.swing.trend = 1;
   SMCStructureEngineReset(timeframeState);
   Check("TC407_timeframe_state_reset_preserves_context",
         timeframeState.context.timeframe == PERIOD_H1 &&
         timeframeState.context.label == "H1" &&
         timeframeState.structure.eventSequence == 0 &&
         timeframeState.structure.swing.trend == 0);

   datetime time[4];
   double high[4], low[4], close[4];
   time[0] = (datetime)50;
   time[1] = (datetime)20;
   time[2] = (datetime)30;
   time[3] = (datetime)40;
   high[0] = 10.0;
   high[1] = 9.0;
   high[2] = 11.0;
   high[3] = 8.0;
   low[0] = 5.0;
   low[1] = 6.0;
   low[2] = 4.0;
   low[3] = 3.0;
   close[0] = 9.0;
   close[1] = 8.0;
   close[2] = 7.0;
   close[3] = 6.0;

   SSMCStream stream;
   ZeroMemory(stream);
   SMCStepPivot(stream, 2, 0, time, high, low, 4);
   SMCStepPivot(stream, 2, 1, time, high, low, 4);
   Check("TC401_pivot_detection_updates_confirmed_low",
         stream.low.currentLevel == 3.0 &&
         stream.low.barTime == time[3] &&
         !stream.low.crossed);

   stream.high.currentLevel = 8.0;
   stream.high.barTime = time[1];
   SSMCStream swing;
   ZeroMemory(swing);
   SSMCBreak bullishBreak, bearishBreak;
   SMCDetectBreaks(
      stream, swing, false, 0, time, close, 4,
      bullishBreak, bearishBreak);
   int eventSequence = 0;
   stream.trend = -1;
   SSMCStructureEvent emitted[];
   bool applied = SMCApplyBreak(
      stream, SMC_STRUCTURE_SWING, "H1",
      eventSequence, bullishBreak, emitted);
   bool eventEmitted = ArraySize(emitted) == 1;
   SSMCStructureEvent event;
   if(eventEmitted)
      event = emitted[0];
   Check("TC402_break_detection_and_trend_transition",
         applied &&
         eventEmitted &&
         stream.trend == 1 &&
         stream.high.crossed &&
         event.tag == SMC_TAG_CHOCH &&
         event.bias == 1 &&
         event.breakTime == time[0]);
   PrintFormat("TestSMCStructure: %d passed, %d failed",
               g_passed, g_failed);
}
