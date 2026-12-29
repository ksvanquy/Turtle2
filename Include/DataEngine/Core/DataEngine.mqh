#ifndef DATA_ENGINE_CORE_MQH
#define DATA_ENGINE_CORE_MQH

#include "../Domain/DataTypes.mqh"
#include "../Domain/DataRequest.mqh"
#include "../Domain/DataMetadata.mqh"

#include "../Provider/IDataProvider.mqh"
#include "../Provider/MT5DataProvider.mqh"

#include "../Series/RatesSeries.mqh"
#include "../Series/TickSeries.mqh"

#include "../Cache/DataCache.mqh"
#include "../Cache/CachePolicy.mqh"

#include "../Validation/DataValidator.mqh"

class CDataEngine : public IDataProvider
{
private:
   CMT5DataProvider m_provider;

   CRatesSeries    m_ratesSeries;
   CTickSeries     m_tickSeries;

   CDataCache      m_cache;
   SDataCachePolicy m_cachePolicy;

   CDataValidator  m_validator;

   SDataMetadata   m_metadata;

public:
   CDataEngine()
   {
      Reset();
   }

   void Reset()
   {
      m_ratesSeries.Reset();
      m_tickSeries.Reset();

      m_cache.Reset();

      m_cachePolicy.Reset();
      m_metadata.Reset();
   }

   void SetCachePolicy(const SDataCachePolicy &policy)
   {
      m_cachePolicy = policy;

      m_cache.Reset();

      if(m_cachePolicy.IsEnabled())
         m_cache.Configure(m_cachePolicy.ttlMilliseconds);
   }

   virtual int CopyRatesData(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             startPosition,
      const int             count,
      MqlRates             &rates[]
   )
   {
      if(symbol == "" || startPosition < 0 || count <= 0)
         return -1;

      ArrayFree(rates);
      ArraySetAsSeries(rates, true);

      if(m_cachePolicy.IsEnabled() &&
         m_cache.IsValid(
            symbol,
            timeframe,
            startPosition,
            count
         ))
      {
         if(m_cache.Get(rates))
            return ArraySize(rates);
      }

      int copied = m_provider.CopyRatesData(
         symbol,
         timeframe,
         startPosition,
         count,
         rates
      );

      if(copied <= 0)
         return copied;

      if(!m_validator.ValidateRates(rates, 1))
         return -1;

      m_ratesSeries.Set(rates);

      if(m_cachePolicy.IsEnabled() && copied == count)
      {
         m_cache.Set(
            symbol,
            timeframe,
            startPosition,
            count,
            rates
         );
      }

      UpdateRatesMetadata(
         symbol,
         timeframe,
         count,
         rates
      );

      return copied;
   }

   virtual int CopyTicksData(
      const string   symbol,
      const datetime fromTime,
      const datetime toTime,
      MqlTick       &ticks[]
   )
   {
      int copied = m_provider.CopyTicksData(
         symbol,
         fromTime,
         toTime,
         ticks
      );

      if(copied <= 0)
         return copied;

      if(!m_validator.ValidateTicks(ticks, 1))
         return -1;

      m_tickSeries.Set(ticks);

      return copied;
   }

   virtual datetime GetBarTime(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             shift
   )
   {
      return m_provider.GetBarTime(
         symbol,
         timeframe,
         shift
      );
   }

   virtual int GetBars(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      return m_provider.GetBars(
         symbol,
         timeframe
      );
   }

   bool LoadRates(const SDataRequest &request)
   {
      if(request.type != DATA_TYPE_RATES || !request.IsValid())
         return false;

      MqlRates rates[];

      int copied = CopyRatesData(
         request.symbol,
         request.timeframe,
         request.startPosition,
         request.count,
         rates
      );

      return (copied > 0);
   }

   bool GetRate(
      const int shift,
      MqlRates &rate
   ) const
   {
      return m_ratesSeries.Get(shift, rate);
   }

   bool GetTick(
      const int index,
      MqlTick &tick
   ) const
   {
      return m_tickSeries.Get(index, tick);
   }

   int RatesCount() const
   {
      return m_ratesSeries.Size();
   }

   int TicksCount() const
   {
      return m_tickSeries.Size();
   }

   SDataMetadata Metadata() const
   {
      return m_metadata;
   }

   void InvalidateCache()
   {
      m_cache.Invalidate();
   }

private:
   void UpdateRatesMetadata(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             requestedCount,
      const MqlRates        &rates[]
   )
   {
      int count = ArraySize(rates);

      m_metadata.symbol         = symbol;
      m_metadata.timeframe      = timeframe;
      m_metadata.requestedCount = requestedCount;
      m_metadata.receivedCount  = count;

      m_metadata.status = (
         count >= requestedCount
         ? DATA_STATUS_READY
         : DATA_STATUS_PARTIAL
      );

      m_metadata.firstTime = rates[count - 1].time;
      m_metadata.lastTime  = rates[0].time;
      m_metadata.updatedAt = TimeCurrent();
      m_metadata.lastError = 0;
   }
};

#endif