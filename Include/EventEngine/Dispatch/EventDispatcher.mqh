//+------------------------------------------------------------------+
//| EventDispatcher.mqh                                              |
//| Event publisher / subscriber                                     |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_DISPATCHER_MQH
#define EVENT_ENGINE_EVENT_DISPATCHER_MQH

#include "EventListener.mqh"

class CEventDispatcher
{
private:
   IEventListener *m_listeners[];

public:
   int ListenerCount() const
   {
      return ArraySize(m_listeners);
   }

   bool Subscribe(IEventListener *listener)
   {
      if(CheckPointer(listener) != POINTER_DYNAMIC &&
         CheckPointer(listener) != POINTER_AUTOMATIC)
      {
         return false;
      }

      for(int i = 0; i < ArraySize(m_listeners); i++)
      {
         if(m_listeners[i] == listener)
            return false;
      }

      int size = ArraySize(m_listeners);

      if(ArrayResize(m_listeners, size + 1) != size + 1)
         return false;

      m_listeners[size] = listener;

      return true;
   }

   bool Unsubscribe(IEventListener *listener)
   {
      int size = ArraySize(m_listeners);

      for(int i = 0; i < size; i++)
      {
         if(m_listeners[i] == listener)
         {
            for(int j = i; j < size - 1; j++)
               m_listeners[j] = m_listeners[j + 1];

            ArrayResize(m_listeners, size - 1);

            return true;
         }
      }

      return false;
   }

   void Publish(const SEvent &event)
   {
      if(!event.IsValid())
         return;

      // Snapshot listener list to avoid iteration issues
      // if listeners are modified during notification.
      IEventListener *snapshot[];

      int size = ArraySize(m_listeners);

      if(ArrayResize(snapshot, size) != size)
         return;

      for(int i = 0; i < size; i++)
         snapshot[i] = m_listeners[i];

      for(int i = 0; i < size; i++)
      {
         if(CheckPointer(snapshot[i]) == POINTER_DYNAMIC ||
            CheckPointer(snapshot[i]) == POINTER_AUTOMATIC)
         {
            snapshot[i].OnEvent(event);
         }
      }
   }

   void Clear()
   {
      ArrayResize(m_listeners, 0);
   }
};

#endif // EVENT_ENGINE_EVENT_DISPATCHER_MQH