//+------------------------------------------------------------------+
//| Event.mqh                                                        |
//| Generic event model                                              |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_MQH
#define EVENT_ENGINE_EVENT_MQH

#include "../Domain/EventTypes.mqh"
#include "../Domain/EventIdentity.mqh"
#include "../Domain/EventMetadata.mqh"

struct SEvent
{
   SEventIdentity identity;
   SEventMetadata metadata;

   string type;

   ENUM_EVENT_ACTION action;

   bool   has_price;
   double price;

   void Reset()
   {
      identity.Reset();
      metadata.Reset();

      type   = "";
      action = EVENT_CREATED;

      has_price = false;
      price     = 0.0;
   }

   bool IsValid() const
   {
      return (
         identity.IsValid() &&
         metadata.IsValid() &&
         type != ""
      );
   }
};

#endif // EVENT_ENGINE_EVENT_MQH