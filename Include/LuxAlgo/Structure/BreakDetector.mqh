#ifndef LUXALGO_BREAK_DETECTOR_MQH
#define LUXALGO_BREAK_DETECTOR_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>

void LuxAlgoResetBreak(SLuxAlgoBreak &breakSignal, bool bullish)
{
   breakSignal.detected = false;
   breakSignal.bullish = bullish;
   breakSignal.pivotTime = 0;
   breakSignal.breakTime = 0;
   breakSignal.level = 0.0;
}

void LuxAlgoDetectBreaks(
   const SLuxAlgoStream &stream,
   const SLuxAlgoStream &swing,
   bool isInternal,
   int index,
   const datetime &time[],
   const double &close[],
   int ratesTotal,
   SLuxAlgoBreak &bullishBreak,
   SLuxAlgoBreak &bearishBreak)
{
   LuxAlgoResetBreak(bullishBreak, true);
   LuxAlgoResetBreak(bearishBreak, false);
   if(index < 0 || index + 1 >= ratesTotal)
      return;

   bool extraBull =
      !isInternal ||
      stream.high.currentLevel != swing.high.currentLevel;
   if(stream.high.currentLevel > 0.0 &&
      !stream.high.crossed &&
      extraBull &&
      close[index + 1] <= stream.high.currentLevel &&
      close[index] > stream.high.currentLevel)
   {
      bullishBreak.detected = true;
      bullishBreak.pivotTime = stream.high.barTime;
      bullishBreak.breakTime = time[index];
      bullishBreak.level = stream.high.currentLevel;
   }

   bool extraBear =
      !isInternal ||
      stream.low.currentLevel != swing.low.currentLevel;
   if(stream.low.currentLevel > 0.0 &&
      !stream.low.crossed &&
      extraBear &&
      close[index + 1] >= stream.low.currentLevel &&
      close[index] < stream.low.currentLevel)
   {
      bearishBreak.detected = true;
      bearishBreak.pivotTime = stream.low.barTime;
      bearishBreak.breakTime = time[index];
      bearishBreak.level = stream.low.currentLevel;
   }
}

#endif
