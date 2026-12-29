//+------------------------------------------------------------------+
//| EventIdentity.mqh                                                |
//| Event identity                                                   |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_IDENTITY_MQH
#define EVENT_ENGINE_EVENT_IDENTITY_MQH

struct SEventIdentity
{
   ulong  id;
   string source;

   void Reset()
   {
      id     = 0;
      source = "";
   }

   bool IsValid() const
   {
      return (id > 0 && source != "");
   }
};

#endif // EVENT_ENGINE_EVENT_IDENTITY_MQH