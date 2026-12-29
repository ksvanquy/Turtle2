//+------------------------------------------------------------------+
//| EventTypes.mqh                                                   |
//| Shared event types                                               |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_TYPES_MQH
#define EVENT_ENGINE_EVENT_TYPES_MQH

enum ENUM_EVENT_ACTION
{
   EVENT_CREATED = 0,
   EVENT_UPDATED,
   EVENT_CONFIRMED,
   EVENT_INVALIDATED,
   EVENT_REMOVED
};

enum ENUM_EVENT_RESULT
{
   EVENT_RESULT_SUCCESS = 0,
   EVENT_RESULT_INVALID,
   EVENT_RESULT_DUPLICATE,
   EVENT_RESULT_NOT_FOUND,
   EVENT_RESULT_CAPACITY_REACHED
};

#endif // EVENT_ENGINE_EVENT_TYPES_MQH