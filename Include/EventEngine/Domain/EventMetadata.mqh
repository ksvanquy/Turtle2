//+------------------------------------------------------------------+
//| EventMetadata.mqh                                                |
//| Event metadata                                                   |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_METADATA_MQH
#define EVENT_ENGINE_EVENT_METADATA_MQH

struct SEventMetadata
{
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   datetime        event_time;
   datetime        created_at;
   datetime        updated_at;

   void Reset()
   {
      symbol     = "";
      timeframe  = PERIOD_CURRENT;

      event_time = 0;
      created_at = 0;
      updated_at = 0;
   }

   bool IsValid() const
   {
      return (
         symbol != "" &&
         event_time > 0
      );
   }
};

#endif // EVENT_ENGINE_EVENT_METADATA_MQH