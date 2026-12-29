#ifndef LUXALGO_STRUCTURE_ENGINE_MQH
#define LUXALGO_STRUCTURE_ENGINE_MQH

#include <LuxAlgo\Structure\PivotDetector.mqh>
#include <LuxAlgo\Structure\BreakDetector.mqh>
#include <LuxAlgo\Structure\TrendClassifier.mqh>
#include <LuxAlgo\Events\EventRecorder.mqh>

void LuxAlgoStructureEngineReset(
   SLuxAlgoTimeframeState &state)
{
   ZeroMemory(state.structure);
}

bool LuxAlgoAppendStructureEvent(
   const SLuxAlgoStructureEvent &event,
   SLuxAlgoStructureEvent &events[])
{
   int size = ArraySize(events);
   if(ArrayResize(events, size + 1) != size + 1)
   {
      Print("LuxAlgoStructureEngine: unable to allocate event batch");
      return false;
   }
   events[size] = event;
   return true;
}

bool LuxAlgoApplyBreak(
   SLuxAlgoStream &stream,
   ENUM_LUXALGO_STRUCTURE_KIND type,
   const string timeframe,
   int &eventSequence,
   const SLuxAlgoBreak &breakSignal,
   SLuxAlgoStructureEvent &events[])
{
   if(!breakSignal.detected)
      return true;

   int previousTrend = stream.trend;
   int newBias = breakSignal.bullish ? 1 : -1;
   if(breakSignal.bullish)
      stream.high.crossed = true;
   else
      stream.low.crossed = true;
   stream.trend = newBias;

   ENUM_LUXALGO_STRUCTURE_TAG tag =
      LuxAlgoClassifyTrend(previousTrend, newBias);
   SLuxAlgoStructureEvent event;
   if(!LuxAlgoEventRecorderCreateStructure(
         eventSequence, timeframe, type, tag, newBias,
         breakSignal, event))
      return true;
   return LuxAlgoAppendStructureEvent(event, events);
}

bool LuxAlgoApplyBreaks(
   SLuxAlgoStream &stream,
   ENUM_LUXALGO_STRUCTURE_KIND type,
   const string timeframe,
   int &eventSequence,
   const SLuxAlgoBreak &bullishBreak,
   const SLuxAlgoBreak &bearishBreak,
   SLuxAlgoStructureEvent &events[])
{
   if(!LuxAlgoApplyBreak(
         stream, type, timeframe, eventSequence, bullishBreak, events))
      return false;
   return LuxAlgoApplyBreak(
      stream, type, timeframe, eventSequence, bearishBreak, events);
}

bool LuxAlgoStructureEngineStep(
   SLuxAlgoTimeframeState &state,
   int index,
   int ratesTotal,
   int swingLength,
   int internalLength,
   const datetime &time[],
   const double &high[],
   const double &low[],
   const double &close[],
   int &swingBias,
   int &internalBias,
   SLuxAlgoStructureEvent &events[])
{
   if(ArrayResize(events, 0) != 0)
   {
      Print("LuxAlgoStructureEngine: unable to clear event batch");
      return false;
   }

   LuxAlgoStepPivot(
      state.structure.swing,
      swingLength, index, time, high, low, ratesTotal);
   LuxAlgoStepPivot(
      state.structure.internal,
      internalLength, index, time, high, low, ratesTotal);

   SLuxAlgoBreak swingBullish, swingBearish;
   LuxAlgoDetectBreaks(
      state.structure.swing, state.structure.swing, false,
      index, time, close, ratesTotal,
      swingBullish, swingBearish);
   if(!LuxAlgoApplyBreaks(
         state.structure.swing,
         LUXALGO_STRUCTURE_SWING,
         state.context.label,
         state.structure.eventSequence,
         swingBullish, swingBearish, events))
      return false;

   SLuxAlgoBreak internalBullish, internalBearish;
   LuxAlgoDetectBreaks(
      state.structure.internal, state.structure.swing, true,
      index, time, close, ratesTotal,
      internalBullish, internalBearish);
   if(!LuxAlgoApplyBreaks(
         state.structure.internal,
         LUXALGO_STRUCTURE_INTERNAL,
         state.context.label,
         state.structure.eventSequence,
         internalBullish, internalBearish, events))
      return false;

   swingBias = state.structure.swing.trend;
   internalBias = state.structure.internal.trend;
   return true;
}

#endif
