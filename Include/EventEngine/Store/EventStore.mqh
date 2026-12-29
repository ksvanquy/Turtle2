//+------------------------------------------------------------------+
//| EventStore.mqh                                                   |
//| In-memory event repository                                       |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_STORE_MQH
#define EVENT_ENGINE_EVENT_STORE_MQH

#include "../Core/Event.mqh"
#include "EventQuery.mqh"

class CEventStore
{
private:
   SEvent m_events[];

   int m_capacity;

   bool Contains(const SEventIdentity &identity) const
   {
      for(int i = 0; i < ArraySize(m_events); i++)
      {
         if(m_events[i].identity.id == identity.id &&
            m_events[i].identity.source == identity.source)
         {
            return true;
         }
      }

      return false;
   }

public:
   CEventStore()
   {
      m_capacity = 10000;
   }

   void SetCapacity(const int capacity)
   {
      if(capacity > 0)
         m_capacity = capacity;
   }

   int Count() const
   {
      return ArraySize(m_events);
   }

   ENUM_EVENT_RESULT Add(const SEvent &event)
   {
      if(!event.IsValid())
         return EVENT_RESULT_INVALID;

      if(Contains(event.identity))
         return EVENT_RESULT_DUPLICATE;

      int size = ArraySize(m_events);

      if(size >= m_capacity)
         return EVENT_RESULT_CAPACITY_REACHED;

      if(ArrayResize(m_events, size + 1) != size + 1)
         return EVENT_RESULT_CAPACITY_REACHED;

      m_events[size] = event;

      return EVENT_RESULT_SUCCESS;
   }

   bool GetAt(const int index, SEvent &event) const
   {
      if(index < 0 || index >= ArraySize(m_events))
         return false;

      event = m_events[index];

      return true;
   }

   bool FindById(
      const string source,
      const ulong id,
      SEvent &event
   ) const
   {
      for(int i = 0; i < ArraySize(m_events); i++)
      {
         if(m_events[i].identity.source == source &&
            m_events[i].identity.id == id)
         {
            event = m_events[i];

            return true;
         }
      }

      return false;
   }

   bool Update(const SEvent &event)
   {
      if(!event.IsValid())
         return false;

      for(int i = 0; i < ArraySize(m_events); i++)
      {
         if(m_events[i].identity.id == event.identity.id &&
            m_events[i].identity.source == event.identity.source)
         {
            m_events[i] = event;

            return true;
         }
      }

      return false;
   }

   bool Remove(
      const string source,
      const ulong id
   )
   {
      int size = ArraySize(m_events);

      for(int i = 0; i < size; i++)
      {
         if(m_events[i].identity.source == source &&
            m_events[i].identity.id == id)
         {
            for(int j = i; j < size - 1; j++)
               m_events[j] = m_events[j + 1];

            ArrayResize(m_events, size - 1);

            return true;
         }
      }

      return false;
   }

   int Query(
      const SEventQuery &query,
      SEvent &results[]
   ) const
   {
      ArrayResize(results, 0);

      int count = 0;

      for(int i = 0; i < ArraySize(m_events); i++)
      {
         if(!query.Matches(m_events[i]))
            continue;

         if(ArrayResize(results, count + 1) != count + 1)
            break;

         results[count] = m_events[i];

         count++;
      }

      return count;
   }

   void Clear()
   {
      ArrayResize(m_events, 0);
   }
};

#endif // EVENT_ENGINE_EVENT_STORE_MQH