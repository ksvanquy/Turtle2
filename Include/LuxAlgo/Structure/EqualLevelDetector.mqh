#ifndef LUXALGO_EQUAL_LEVEL_DETECTOR_MQH
#define LUXALGO_EQUAL_LEVEL_DETECTOR_MQH

#include <LuxAlgo\Structure\PivotDetector.mqh>

bool LuxAlgoAppendEqualLevel(
   const SLuxAlgoEqualLevel &level,
   SLuxAlgoEqualLevel &levels[])
{
   int size = ArraySize(levels);
   if(ArrayResize(levels, size + 1) != size + 1)
   {
      Print("EqualLevelDetector: unable to allocate equal-level event");
      return false;
   }
   levels[size] = level;
   return true;
}

bool LuxAlgoRecordEqualPivot(
   const bool isHigh,
   const double previousLevel,
   const datetime previousTime,
   const double currentLevel,
   const datetime currentTime,
   const double tolerance,
   int &sequence,
   SLuxAlgoEqualLevel &levels[])
{
   if(previousTime <= 0 || currentTime <= previousTime ||
      MathAbs(currentLevel - previousLevel) >= MathMax(0.0, tolerance))
      return true;

   SLuxAlgoEqualLevel level;
   ZeroMemory(level);
   level.id = ++sequence;
   level.isHigh = isHigh;
   level.level = (previousLevel + currentLevel) * 0.5;
   level.olderPivotTime = previousTime;
   level.newerPivotTime = currentTime;
   return LuxAlgoAppendEqualLevel(level, levels);
}

bool LuxAlgoDetectEqualPivots(
   SLuxAlgoStream &stream,
   const int pivotLength,
   const double tolerance,
   const int index,
   const datetime &time[],
   const double &high[],
   const double &low[],
   const int ratesTotal,
   int &sequence,
   SLuxAlgoEqualLevel &levels[])
{
   if(ArrayResize(levels, 0) != 0)
   {
      Print("EqualLevelDetector: unable to clear equal-level batch");
      return false;
   }

   double previousHigh = stream.high.currentLevel;
   datetime previousHighTime = stream.high.barTime;
   double previousLow = stream.low.currentLevel;
   datetime previousLowTime = stream.low.barTime;

   LuxAlgoStepPivot(
      stream, pivotLength, index, time, high, low, ratesTotal);

   if(stream.high.barTime != previousHighTime &&
      !LuxAlgoRecordEqualPivot(
         true, previousHigh, previousHighTime,
         stream.high.currentLevel, stream.high.barTime,
         tolerance, sequence, levels))
      return false;

   if(stream.low.barTime != previousLowTime &&
      !LuxAlgoRecordEqualPivot(
         false, previousLow, previousLowTime,
         stream.low.currentLevel, stream.low.barTime,
         tolerance, sequence, levels))
      return false;

   return true;
}

#endif
