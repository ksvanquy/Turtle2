#ifndef DATA_ENGINE_MT5_PROVIDER_MQH
#define DATA_ENGINE_MT5_PROVIDER_MQH

#include "IDataProvider.mqh"

class CMT5DataProvider : public IDataProvider
{
public:
   virtual int CopyRatesData(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             startPosition,
      const int             count,
      MqlRates             &rates[]
   )
   {
      if(symbol == "" || count <= 0)
         return -1;

      ArrayFree(rates);
      ArraySetAsSeries(rates, true);

      ResetLastError();

      int copied = CopyRates(
         symbol,
         timeframe,
         startPosition,
         count,
         rates
      );

      if(copied < 0)
         return -1;

      ArraySetAsSeries(rates, true);

      return copied;
   }

   virtual int CopyTicksData(
      const string   symbol,
      const datetime fromTime,
      const datetime toTime,
      MqlTick       &ticks[]
   )
   {
      if(symbol == "" || fromTime <= 0 || toTime <= fromTime)
         return -1;

      ArrayFree(ticks);

      ResetLastError();

      int copied = CopyTicksRange(
         symbol,
         ticks,
         COPY_TICKS_ALL,
         (ulong)fromTime * 1000,
         (ulong)toTime * 1000
      );

      if(copied < 0)
         return -1;

      return copied;
   }

   virtual datetime GetBarTime(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             shift
   )
   {
      if(symbol == "" || shift < 0)
         return 0;

      return iTime(symbol, timeframe, shift);
   }

   virtual int GetBars(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      if(symbol == "")
         return 0;

      return Bars(symbol, timeframe);
   }
};

#endif