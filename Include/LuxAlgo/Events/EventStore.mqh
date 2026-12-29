#ifndef LUXALGO_EVENT_STORE_MQH
#define LUXALGO_EVENT_STORE_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>
#include <LuxAlgo\Events\EventRecorder.mqh>

struct SLuxAlgoStoredEvent
{
   SEvent event;
   SLuxAlgoStructureEvent structure;
};

struct SLuxAlgoEventPayload
{
   ulong id;
   SLuxAlgoStructureEvent structure;
};

class CLuxAlgoEventStore
{
private:
   CEventEngine        *m_engine;
   CLuxAlgoEventRecorder m_recorder;
   SLuxAlgoEventPayload m_payloads[];

   bool EngineAvailable() const
   {
      if(CheckPointer(m_engine) == POINTER_DYNAMIC ||
         CheckPointer(m_engine) == POINTER_AUTOMATIC)
         return true;

      Print("LuxAlgoEventStore: EventEngine is not initialized");
      return false;
   }

   bool FindStructure(
      const SEvent &event,
      SLuxAlgoStructureEvent &structure) const
   {
      for(int i = 0; i < ArraySize(m_payloads); i++)
      {
         if(m_payloads[i].id == event.identity.id)
         {
            structure = m_payloads[i].structure;
            return true;
         }
      }

      return false;
   }

   bool Matches(
      const SLuxAlgoStructureEvent &event,
      const SLuxAlgoEventFilter &filter) const
   {
      if(filter.filterFrom && event.breakTime < filter.fromTime)
         return false;
      if(filter.filterTo && event.breakTime > filter.toTime)
         return false;
      if(filter.filterTimeframe && event.timeframe != filter.timeframe)
         return false;
      if(filter.filterType && event.type != filter.type)
         return false;
      if(filter.filterTag && event.tag != filter.tag)
         return false;
      if(filter.filterBias && event.bias != filter.bias)
         return false;
      return true;
   }

public:
   CLuxAlgoEventStore()
   {
      m_engine = NULL;
   }

   bool Initialize(CEventEngine *engine)
   {
      if(CheckPointer(engine) != POINTER_DYNAMIC &&
         CheckPointer(engine) != POINTER_AUTOMATIC)
      {
         Print("LuxAlgoEventStore: invalid EventEngine dependency");
         return false;
      }

      m_engine = engine;
      return true;
   }

   void SetCapacity(const int capacity)
   {
      if(!EngineAvailable())
         return;
      m_engine.SetCapacity(capacity);
   }

   int Count() const
   {
      if(!EngineAvailable())
         return -1;
      return m_engine.Count();
   }

   void Clear()
   {
      if(EngineAvailable())
         m_engine.Clear();
      if(ArrayResize(m_payloads, 0) < 0)
         Print("LuxAlgoEventStore: unable to clear structure payloads");
   }

   bool Record(
      const SLuxAlgoStructureEvent &structure,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      SEvent &event)
   {
      if(!EngineAvailable())
         return false;

      if(!m_recorder.CreateGeneric(
            m_engine, structure, symbol, timeframe, event))
         return false;

      return Add(event, structure);
   }

   bool Add(
      const SEvent &event,
      const SLuxAlgoStructureEvent &structure)
   {
      if(!EngineAvailable())
         return false;

      if(!event.IsValid() ||
         event.identity.source != LUXALGO_EVENT_SOURCE ||
         event.metadata.event_time != structure.breakTime ||
         !event.has_price ||
         event.price != structure.level)
      {
         Print("LuxAlgoEventStore: generic event and structure payload differ");
         return false;
      }

      int payloadCount = ArraySize(m_payloads);
      if(ArrayResize(m_payloads, payloadCount + 1) != payloadCount + 1)
      {
         Print("LuxAlgoEventStore: unable to allocate structure payload");
         return false;
      }

      m_payloads[payloadCount].id = event.identity.id;
      m_payloads[payloadCount].structure = structure;

      ENUM_EVENT_RESULT result = m_engine.Add(event);
      if(result != EVENT_RESULT_SUCCESS)
      {
         if(ArrayResize(m_payloads, payloadCount) != payloadCount)
            Print("LuxAlgoEventStore: unable to roll back structure payload");
         PrintFormat("LuxAlgoEventStore: generic store rejected event (%d)",
                     (int)result);
         return false;
      }

      return true;
   }

   bool GetAt(const int index, SLuxAlgoStoredEvent &stored) const
   {
      if(!EngineAvailable())
         return false;

      if(!m_engine.GetAt(index, stored.event))
         return false;

      if(!FindStructure(stored.event, stored.structure))
      {
         Print("LuxAlgoEventStore: missing structure payload for stored event");
         return false;
      }

      return true;
   }

   bool FindById(
      const ulong id,
      SLuxAlgoStoredEvent &stored) const
   {
      if(!EngineAvailable())
         return false;

      if(!m_engine.FindById(LUXALGO_EVENT_SOURCE, id, stored.event))
         return false;

      if(!FindStructure(stored.event, stored.structure))
      {
         Print("LuxAlgoEventStore: missing structure payload for stored event");
         return false;
      }

      return true;
   }

   bool ApplyAction(
      const ulong id,
      const ENUM_EVENT_ACTION action,
      const datetime actionTime,
      SEvent &updatedEvent)
   {
      if(!EngineAvailable())
         return false;

      if(!m_engine.ApplyAction(
            LUXALGO_EVENT_SOURCE, id, action, actionTime))
         return false;

      return m_engine.FindById(
         LUXALGO_EVENT_SOURCE, id, updatedEvent);
   }

   int Query(
      const SLuxAlgoEventFilter &filter,
      SLuxAlgoStoredEvent &matches[])
   {
      if(!EngineAvailable())
         return -1;

      SEventQuery query;
      query.Reset();
      query.filter_source = true;
      query.source = LUXALGO_EVENT_SOURCE;
      if(filter.filterFrom)
         query.from_time = filter.fromTime;
      if(filter.filterTo)
         query.to_time = filter.toTime;

      SEvent genericEvents[];
      int count = m_engine.Query(query, genericEvents);
      if(ArrayResize(matches, 0) != 0)
      {
         Print("LuxAlgoEventStore: unable to clear query results");
         return -1;
      }

      int matched = 0;
      for(int i = 0; i < count; i++)
      {
         SLuxAlgoStructureEvent structure;
         if(!FindStructure(genericEvents[i], structure))
         {
            Print("LuxAlgoEventStore: missing structure payload in query");
            return -1;
         }
         if(!Matches(structure, filter))
            continue;

         if(ArrayResize(matches, matched + 1) != matched + 1)
         {
            Print("LuxAlgoEventStore: unable to allocate query results");
            return -1;
         }

         matches[matched].event = genericEvents[i];
         matches[matched].structure = structure;
         matched++;
      }

      return matched;
   }

   void GetStats(SLuxAlgoEventStats &stats) const
   {
      ZeroMemory(stats);
      if(!EngineAvailable())
         return;

      for(int i = 0; i < m_engine.Count(); i++)
      {
         SLuxAlgoStoredEvent stored;
         if(!GetAt(i, stored))
            return;

         stats.total++;
         if(stored.structure.type == LUXALGO_STRUCTURE_SWING)
            stats.swing++;
         else
            stats.internal++;
         if(stored.structure.bias > 0)
            stats.bullish++;
         else if(stored.structure.bias < 0)
            stats.bearish++;
         if(stored.structure.tag == LUXALGO_TAG_BOS)
            stats.bos++;
         else
            stats.choch++;
      }
   }

   bool Subscribe(IEventListener *listener)
   {
      if(!EngineAvailable())
         return false;
      return m_engine.Subscribe(listener);
   }

   bool Unsubscribe(IEventListener *listener)
   {
      if(!EngineAvailable())
         return false;
      return m_engine.Unsubscribe(listener);
   }
};

#endif
