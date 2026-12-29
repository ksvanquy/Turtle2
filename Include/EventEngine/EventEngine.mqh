#ifndef EVENT_ENGINE_FACADE_MQH
#define EVENT_ENGINE_FACADE_MQH

#include <EventEngine\Core\EventFactory.mqh>
#include <EventEngine\Store\EventStore.mqh>
#include <EventEngine\Dispatch\EventDispatcher.mqh>
#include <EventEngine\Lifecycle\EventLifecycle.mqh>

class CEventEngine
{
private:
   CEventIdGenerator m_idGenerator;
   CEventFactory     m_factory;
   CEventStore       m_store;
   CEventDispatcher  m_dispatcher;
   CEventLifecycle   m_lifecycle;

public:
   CEventEngine()
   {
      m_factory.SetGenerator(GetPointer(m_idGenerator));
   }

   void SetCapacity(const int capacity)
   {
      m_store.SetCapacity(capacity);
   }

   int Count() const
   {
      return m_store.Count();
   }

   void Clear()
   {
      m_store.Clear();
      m_idGenerator.Reset();
   }

   bool Create(
      SEvent &event,
      const string source,
      const string type,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const datetime eventTime,
      const double price = 0.0,
      const bool hasPrice = false)
   {
      return m_factory.Create(
         event,
         source,
         type,
         symbol,
         timeframe,
         eventTime,
         price,
         hasPrice);
   }

   ENUM_EVENT_RESULT Add(const SEvent &event)
   {
      ENUM_EVENT_RESULT result = m_store.Add(event);
      if(result == EVENT_RESULT_SUCCESS)
         m_dispatcher.Publish(event);
      return result;
   }

   bool GetAt(const int index, SEvent &event) const
   {
      return m_store.GetAt(index, event);
   }

   bool FindById(
      const string source,
      const ulong id,
      SEvent &event) const
   {
      return m_store.FindById(source, id, event);
   }

   int Query(const SEventQuery &query, SEvent &results[]) const
   {
      return m_store.Query(query, results);
   }

   bool ApplyAction(
      const string source,
      const ulong id,
      const ENUM_EVENT_ACTION action,
      const datetime actionTime = 0)
   {
      SEvent event;
      if(!m_store.FindById(source, id, event))
         return false;

      if(!m_lifecycle.Apply(event, action, actionTime))
         return false;

      if(!m_store.Update(event))
      {
         Print("EventEngine: unable to update event lifecycle");
         return false;
      }

      m_dispatcher.Publish(event);
      return true;
   }

   bool Remove(const string source, const ulong id)
   {
      return m_store.Remove(source, id);
   }

   bool Subscribe(IEventListener *listener)
   {
      return m_dispatcher.Subscribe(listener);
   }

   bool Unsubscribe(IEventListener *listener)
   {
      return m_dispatcher.Unsubscribe(listener);
   }
};

#endif
