#ifndef LUXALGO_EVENTS_MQH
#define LUXALGO_EVENTS_MQH

#include <LuxAlgo\Events\EventRecorder.mqh>
#include <LuxAlgo\Events\EventStore.mqh>

class CLuxAlgoEvents
{
private:
   CLuxAlgoEventStore    m_store;

public:
   bool Initialize(CEventEngine *engine)
   {
      return m_store.Initialize(engine);
   }

   void Clear()
   {
      m_store.Clear();
   }

   void SetCapacity(const int capacity)
   {
      m_store.SetCapacity(capacity);
   }

   int Count() const
   {
      return m_store.Count();
   }

   bool Record(
      const SLuxAlgoStructureEvent &structure,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      SEvent &event)
   {
      return m_store.Record(structure, symbol, timeframe, event);
   }

   bool GetAt(const int index, SLuxAlgoStoredEvent &event) const
   {
      return m_store.GetAt(index, event);
   }

   bool FindById(const ulong id, SLuxAlgoStoredEvent &event) const
   {
      return m_store.FindById(id, event);
   }

   int Query(
      const SLuxAlgoEventFilter &filter,
      SLuxAlgoStoredEvent &matches[])
   {
      return m_store.Query(filter, matches);
   }

   void GetStats(SLuxAlgoEventStats &stats) const
   {
      m_store.GetStats(stats);
   }

   bool ApplyAction(
      const ulong id,
      const ENUM_EVENT_ACTION action,
      const datetime actionTime = 0)
   {
      SEvent event;
      return m_store.ApplyAction(id, action, actionTime, event);
   }

   bool Subscribe(IEventListener *listener)
   {
      return m_store.Subscribe(listener);
   }

   bool Unsubscribe(IEventListener *listener)
   {
      return m_store.Unsubscribe(listener);
   }
};

#endif
