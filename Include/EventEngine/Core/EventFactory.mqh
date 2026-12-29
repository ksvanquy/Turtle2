//+------------------------------------------------------------------+
//| EventFactory.mqh                                                 |
//| Event creation                                                   |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_FACTORY_MQH
#define EVENT_ENGINE_EVENT_FACTORY_MQH

#include "Event.mqh"
#include "EventIdGenerator.mqh"

class CEventFactory
{
private:
   CEventIdGenerator *m_generator;

public:
   CEventFactory()
   {
      m_generator = NULL;
   }

   void SetGenerator(CEventIdGenerator *generator)
   {
      m_generator = generator;
   }

   bool Create(
      SEvent &event,
      const string source,
      const string type,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const datetime event_time,
      const double price = 0.0,
      const bool has_price = false
   )
   {
      if(CheckPointer(m_generator) != POINTER_DYNAMIC &&
         CheckPointer(m_generator) != POINTER_AUTOMATIC)
      {
         return false;
      }

      if(source == "" || type == "" || symbol == "")
         return false;

      if(event_time <= 0)
         return false;

      event.Reset();

      event.identity.id     = m_generator.Next();
      event.identity.source = source;

      event.metadata.symbol     = symbol;
      event.metadata.timeframe  = timeframe;
      event.metadata.event_time = event_time;
      event.metadata.created_at = TimeCurrent();
      event.metadata.updated_at = event.metadata.created_at;

      event.type   = type;
      event.action = EVENT_CREATED;

      event.has_price = has_price;
      event.price     = has_price ? price : 0.0;

      return event.IsValid();
   }
};

#endif // EVENT_ENGINE_EVENT_FACTORY_MQH