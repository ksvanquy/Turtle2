#ifndef DATA_ENGINE_RATES_SERIES_MQH
#define DATA_ENGINE_RATES_SERIES_MQH

#include "DataSeries.mqh"

class CRatesSeries : public CDataSeries
{
private:
   MqlRates m_rates[];

public:
   CRatesSeries()
   {
      Reset();
   }

   virtual void Reset()
   {
      ArrayFree(m_rates);
      m_count = 0;
   }

   bool Set(const MqlRates &source[])
   {
      int count = ArraySize(source);

      if(count <= 0)
         return false;

      if(ArrayResize(m_rates, count) != count)
         return false;

      ArraySetAsSeries(m_rates, true);

      for(int i = 0; i < count; i++)
         m_rates[i] = source[i];

      m_count = count;

      return true;
   }

   bool Get(
      const int shift,
      MqlRates &rate
   ) const
   {
      if(shift < 0 || shift >= m_count)
         return false;

      rate = m_rates[shift];

      return true;
   }

   datetime Time(const int shift) const
   {
      if(shift < 0 || shift >= m_count)
         return 0;

      return m_rates[shift].time;
   }

   double Open(const int shift) const
   {
      if(shift < 0 || shift >= m_count)
         return 0.0;

      return m_rates[shift].open;
   }

   double High(const int shift) const
   {
      if(shift < 0 || shift >= m_count)
         return 0.0;

      return m_rates[shift].high;
   }

   double Low(const int shift) const
   {
      if(shift < 0 || shift >= m_count)
         return 0.0;

      return m_rates[shift].low;
   }

   double Close(const int shift) const
   {
      if(shift < 0 || shift >= m_count)
         return 0.0;

      return m_rates[shift].close;
   }
};

#endif