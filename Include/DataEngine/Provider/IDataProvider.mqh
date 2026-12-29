#ifndef DATA_ENGINE_PROVIDER_INTERFACE_MQH
#define DATA_ENGINE_PROVIDER_INTERFACE_MQH

class IDataProvider
{
public:
   virtual int CopyRatesData(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             startPosition,
      const int             count,
      MqlRates             &rates[]
   ) = 0;

   virtual int CopyTicksData(
      const string          symbol,
      const datetime        fromTime,
      const datetime        toTime,
      MqlTick              &ticks[]
   ) = 0;

   virtual datetime GetBarTime(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             shift
   ) = 0;

   virtual int GetBars(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe
   ) = 0;
};

#endif