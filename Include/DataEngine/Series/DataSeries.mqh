#ifndef DATA_ENGINE_SERIES_MQH
#define DATA_ENGINE_SERIES_MQH

class CDataSeries
{
protected:
   int m_count;

public:
   CDataSeries()
   {
      m_count = 0;
   }

   virtual void Reset()
   {
      m_count = 0;
   }

   int Size() const
   {
      return m_count;
   }

   bool IsEmpty() const
   {
      return (m_count <= 0);
   }
};

#endif