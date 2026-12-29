#ifndef LUXALGO_TREND_CLASSIFIER_MQH
#define LUXALGO_TREND_CLASSIFIER_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>

ENUM_LUXALGO_STRUCTURE_TAG LuxAlgoClassifyTrend(
   int previousTrend,
   int newBias)
{
   return previousTrend == -newBias
          ? LUXALGO_TAG_CHOCH
          : LUXALGO_TAG_BOS;
}

#endif
