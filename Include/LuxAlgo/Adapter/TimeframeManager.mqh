#ifndef LUXALGO_TIMEFRAME_MANAGER_MQH
#define LUXALGO_TIMEFRAME_MANAGER_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>

bool LuxAlgoTimeframeManagerInitialize(
   SLuxAlgoTimeframeContext &context,
   ENUM_TIMEFRAMES timeframe)
{
   context.timeframe = timeframe;
   context.label = EnumToString(timeframe);
   StringReplace(context.label, "PERIOD_", "");
   if(StringLen(context.label) == 0)
   {
      Print("LuxAlgoTimeframeManager: unable to identify timeframe");
      return false;
   }
   return true;
}

#endif
