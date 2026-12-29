//+------------------------------------------------------------------+
//| EventQuery.mqh                                                   |
//| Event filtering criteria                                         |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_QUERY_MQH
#define EVENT_ENGINE_EVENT_QUERY_MQH

#include "../Core/Event.mqh"

struct SEventQuery
{
   bool   filter_source;
   string source;

   bool   filter_type;
   string type;

   bool   filter_symbol;
   string symbol;

   bool   filter_timeframe;
   ENUM_TIMEFRAMES timeframe;

   bool   filter_action;
   ENUM_EVENT_ACTION action;

   datetime from_time;
   datetime to_time;

   void Reset()
   {
      filter_source    = false;
      source           = "";

      filter_type      = false;
      type             = "";

      filter_symbol    = false;
      symbol           = "";

      filter_timeframe = false;
      timeframe        = PERIOD_CURRENT;

      filter_action    = false;
      action           = EVENT_CREATED;

      from_time = 0;
      to_time   = 0;
   }

   bool Matches(const SEvent &event) const
   {
      if(filter_source && event.identity.source != source)
         return false;

      if(filter_type && event.type != type)
         return false;

      if(filter_symbol && event.metadata.symbol != symbol)
         return false;

      if(filter_timeframe &&
         event.metadata.timeframe != timeframe)
         return false;

      if(filter_action && event.action != action)
         return false;

      if(from_time > 0 &&
         event.metadata.event_time < from_time)
         return false;

      if(to_time > 0 &&
         event.metadata.event_time > to_time)
         return false;

      return true;
   }
};

#endif // EVENT_ENGINE_EVENT_QUERY_MQH