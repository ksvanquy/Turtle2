#ifndef DATA_ENGINE_CACHE_MQH
#define DATA_ENGINE_CACHE_MQH

#include "../Series/RatesSeries.mqh"

class CDataCache
{
private:
   CRatesSeries m_rates;

   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;

   int             m_startPosition;
   int             m_requestedCount;

   uint            m_cachedAt;
   uint            m_ttl;

   bool            m_valid;

public:
   CDataCache()
   {
      Reset();
   }

   void Reset()
   {
      m_rates.Reset();

      m_symbol          = "";
      m_timeframe       = PERIOD_CURRENT;

      m_startPosition   = 0;
      m_requestedCount  = 0;

      m_cachedAt        = 0;
      m_ttl             = 0;

      m_valid           = false;
   }

   void Configure(const uint ttlMilliseconds)
   {
      m_ttl = ttlMilliseconds;
   }

   bool IsValid(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             startPosition,
      const int             count
   ) const
   {
      if(!m_valid || m_ttl == 0)
         return false;

      if(m_symbol != symbol ||
         m_timeframe != timeframe ||
         m_startPosition != startPosition ||
         m_requestedCount != count)
      {
         return false;
      }

      uint elapsed = GetTickCount() - m_cachedAt;

      return (elapsed <= m_ttl);
   }

   bool Get(MqlRates &rates[]) const
   {
      if(!m_valid)
         return false;

      int count = m_rates.Size();

      if(count <= 0)
         return false;

      if(ArrayResize(rates, count) != count)
         return false;

      ArraySetAsSeries(rates, true);

      for(int i = 0; i < count; i++)
      {
         if(!m_rates.Get(i, rates[i]))
            return false;
      }

      return true;
   }

   bool Set(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             startPosition,
      const int             requestedCount,
      const MqlRates        &rates[]
   )
   {
      if(m_ttl == 0 || symbol == "")
         return false;

      if(!m_rates.Set(rates))
         return false;

      m_symbol         = symbol;
      m_timeframe      = timeframe;
      m_startPosition  = startPosition;
      m_requestedCount = requestedCount;

      m_cachedAt       = GetTickCount();
      m_valid          = true;

      return true;
   }

   void Invalidate()
   {
      m_valid = false;
      m_rates.Reset();
   }
};

#endif