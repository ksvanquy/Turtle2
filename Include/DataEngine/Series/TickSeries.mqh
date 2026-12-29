#ifndef DATA_ENGINE_TICK_SERIES_MQH
#define DATA_ENGINE_TICK_SERIES_MQH

#include "DataSeries.mqh"

class CTickSeries : public CDataSeries
{
private:
   MqlTick m_ticks[];

public:
   CTickSeries()
   {
      Reset();
   }

   virtual void Reset()
   {
      ArrayFree(m_ticks);
      m_count = 0;
   }

   bool Set(const MqlTick &source[])
   {
      int count = ArraySize(source);

      if(count <= 0)
         return false;

      if(ArrayResize(m_ticks, count) != count)
         return false;

      for(int i = 0; i < count; i++)
         m_ticks[i] = source[i];

      m_count = count;

      return true;
   }

   bool Get(
      const int index,
      MqlTick &tick
   ) const
   {
      if(index < 0 || index >= m_count)
         return false;

      tick = m_ticks[index];

      return true;
   }
};

#endif