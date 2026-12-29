//+------------------------------------------------------------------+
//| EventIdGenerator.mqh                                             |
//| Sequential event ID generator                                    |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_ID_GENERATOR_MQH
#define EVENT_ENGINE_ID_GENERATOR_MQH

class CEventIdGenerator
{
private:
   ulong m_next_id;

public:
   CEventIdGenerator()
   {
      m_next_id = 1;
   }

   void Reset(const ulong start_id = 1)
   {
      m_next_id = (start_id > 0) ? start_id : 1;
   }

   ulong Next()
   {
      if(m_next_id == 0)
         m_next_id = 1;

      ulong result = m_next_id;

      m_next_id++;

      return result;
   }

   ulong Peek() const
   {
      return m_next_id;
   }
};

#endif // EVENT_ENGINE_ID_GENERATOR_MQH