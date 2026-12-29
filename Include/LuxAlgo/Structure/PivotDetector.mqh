#ifndef LUXALGO_PIVOT_DETECTOR_MQH
#define LUXALGO_PIVOT_DETECTOR_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>

#define LUXALGO_BULLISH_LEG 1
#define LUXALGO_BEARISH_LEG 0

double LuxAlgoMaxHigh(
   const double &high[],
   int startIndex,
   int count,
   int ratesTotal)
{
   if(count <= 0 || startIndex < 0 || startIndex >= ratesTotal)
      return -DBL_MAX;
   int endIndex = MathMin(ratesTotal - 1, startIndex + count - 1);
   double value = high[startIndex];
   for(int i = startIndex + 1; i <= endIndex; i++)
      if(high[i] > value)
         value = high[i];
   return value;
}

double LuxAlgoMinLow(
   const double &low[],
   int startIndex,
   int count,
   int ratesTotal)
{
   if(count <= 0 || startIndex < 0 || startIndex >= ratesTotal)
      return DBL_MAX;
   int endIndex = MathMin(ratesTotal - 1, startIndex + count - 1);
   double value = low[startIndex];
   for(int i = startIndex + 1; i <= endIndex; i++)
      if(low[i] < value)
         value = low[i];
   return value;
}

int LuxAlgoCalculateLeg(
   int size,
   int index,
   const double &high[],
   const double &low[],
   int ratesTotal,
   int &leg)
{
   if(size < 1 || index < 0 || index + size >= ratesTotal)
      return leg;

   double highestAfter =
      LuxAlgoMaxHigh(high, index, size, ratesTotal);
   double lowestAfter =
      LuxAlgoMinLow(low, index, size, ratesTotal);

   if(high[index + size] > highestAfter)
      leg = LUXALGO_BEARISH_LEG;
   else if(low[index + size] < lowestAfter)
      leg = LUXALGO_BULLISH_LEG;
   return leg;
}

void LuxAlgoStepPivot(
   SLuxAlgoStream &stream,
   int size,
   int index,
   const datetime &time[],
   const double &high[],
   const double &low[],
   int ratesTotal)
{
   if(size < 1 || index < 0 || index + size >= ratesTotal)
      return;

   int currentLeg = LuxAlgoCalculateLeg(
      size, index, high, low, ratesTotal, stream.leg);
   if(!stream.legInitialized)
   {
      stream.previousLeg = currentLeg;
      stream.legInitialized = true;
      return;
   }

   int delta = currentLeg - stream.previousLeg;
   stream.previousLeg = currentLeg;
   if(delta == 1)
   {
      stream.low.lastLevel = stream.low.currentLevel;
      stream.low.currentLevel = low[index + size];
      stream.low.crossed = false;
      stream.low.barTime = time[index + size];
   }
   else if(delta == -1)
   {
      stream.high.lastLevel = stream.high.currentLevel;
      stream.high.currentLevel = high[index + size];
      stream.high.crossed = false;
      stream.high.barTime = time[index + size];
   }
}

#endif
