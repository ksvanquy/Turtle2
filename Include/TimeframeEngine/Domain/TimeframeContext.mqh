#ifndef TIMEFRAME_ENGINE_CONTEXT_MQH
#define TIMEFRAME_ENGINE_CONTEXT_MQH

struct STimeframeContext
{
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   void Reset()
   {
      symbol    = "";
      timeframe = PERIOD_CURRENT;
   }

   bool Configure(
      const string          inSymbol,
      const ENUM_TIMEFRAMES inTimeframe
   )
   {
      if(inSymbol == "")
         return false;

      if(PeriodSeconds(inTimeframe) <= 0)
         return false;

      symbol    = inSymbol;
      timeframe = inTimeframe;

      return true;
   }

   bool IsValid() const
   {
      return (
         symbol != "" &&
         PeriodSeconds(timeframe) > 0
      );
   }

   bool IsSame(
      const string          inSymbol,
      const ENUM_TIMEFRAMES inTimeframe
   ) const
   {
      return (
         symbol == inSymbol &&
         timeframe == inTimeframe
      );
   }
};

#endif