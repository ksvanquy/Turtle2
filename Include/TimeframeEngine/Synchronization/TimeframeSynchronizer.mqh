#ifndef TIMEFRAME_SYNCHRONIZER_MQH
#define TIMEFRAME_SYNCHRONIZER_MQH

#include "../Domain/TimeframeTypes.mqh"
#include "../../DataEngine/Provider/IDataProvider.mqh"

class CTimeframeSynchronizer
{
public:
   ENUM_TIMEFRAME_SYNC_RESULT Check(
      IDataProvider *provider,
      const string symbol,
      const ENUM_TIMEFRAMES lowerTimeframe,
      const ENUM_TIMEFRAMES higherTimeframe
   )
   {
      if(CheckPointer(provider) == POINTER_INVALID)
         return TIMEFRAME_SYNC_UNKNOWN;

      if(symbol == "")
         return TIMEFRAME_SYNC_UNKNOWN;

      int lowerSeconds  = PeriodSeconds(lowerTimeframe);
      int higherSeconds = PeriodSeconds(higherTimeframe);

      if(lowerSeconds <= 0 || higherSeconds <= 0)
         return TIMEFRAME_SYNC_UNKNOWN;

      if(lowerSeconds >= higherSeconds)
         return TIMEFRAME_SYNC_UNKNOWN;

      datetime lowerBar = provider.GetBarTime(
         symbol,
         lowerTimeframe,
         0
      );

      datetime higherBar = provider.GetBarTime(
         symbol,
         higherTimeframe,
         0
      );

      if(lowerBar <= 0 || higherBar <= 0)
         return TIMEFRAME_SYNC_UNKNOWN;

      datetime higherEnd = higherBar + higherSeconds;

      if(lowerBar >= higherBar && lowerBar < higherEnd)
         return TIMEFRAME_SYNCED;

      return TIMEFRAME_NOT_SYNCED;
   }

   bool GetContainingHigherBar(
      IDataProvider *provider,
      const string symbol,
      const ENUM_TIMEFRAMES lowerTimeframe,
      const ENUM_TIMEFRAMES higherTimeframe,
      const int lowerShift,
      datetime &higherBarTime
   )
   {
      higherBarTime = 0;

      if(CheckPointer(provider) == POINTER_INVALID)
         return false;

      datetime lowerBarTime = provider.GetBarTime(
         symbol,
         lowerTimeframe,
         lowerShift
      );

      if(lowerBarTime <= 0)
         return false;

      int higherShift = iBarShift(
         symbol,
         higherTimeframe,
         lowerBarTime,
         false
      );

      if(higherShift < 0)
         return false;

      higherBarTime = provider.GetBarTime(
         symbol,
         higherTimeframe,
         higherShift
      );

      return (higherBarTime > 0);
   }
};

#endif