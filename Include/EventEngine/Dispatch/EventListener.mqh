//+------------------------------------------------------------------+
//| EventListener.mqh                                                |
//| Event listener interface                                         |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_LISTENER_MQH
#define EVENT_ENGINE_EVENT_LISTENER_MQH

#include "../Core/Event.mqh"

class IEventListener
{
public:
   virtual void OnEvent(const SEvent &event) = 0;
};

#endif // EVENT_ENGINE_EVENT_LISTENER_MQH