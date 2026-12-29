//+------------------------------------------------------------------+
//| EventLifecycle.mqh                                               |
//| Event lifecycle management                                       |
//+------------------------------------------------------------------+
#ifndef EVENT_ENGINE_EVENT_LIFECYCLE_MQH
#define EVENT_ENGINE_EVENT_LIFECYCLE_MQH

#include "../Core/Event.mqh"

class CEventLifecycle
{
public:
   bool Apply(
      SEvent &event,
      const ENUM_EVENT_ACTION action,
      const datetime action_time = 0
   )
   {
      if(!event.IsValid())
         return false;

      if(action < EVENT_CREATED ||
         action > EVENT_REMOVED)
      {
         return false;
      }

      if(event.action == EVENT_REMOVED)
         return false;

      // An existing event cannot return to CREATED.
      if(action == EVENT_CREATED &&
         event.action != EVENT_CREATED)
      {
         return false;
      }

      event.action = action;

      if(action_time > 0)
         event.metadata.updated_at = action_time;
      else
         event.metadata.updated_at = TimeCurrent();

      return true;
   }

   bool IsActive(const SEvent &event) const
   {
      return (
         event.action != EVENT_INVALIDATED &&
         event.action != EVENT_REMOVED
      );
   }

   bool IsConfirmed(const SEvent &event) const
   {
      return event.action == EVENT_CONFIRMED;
   }

   bool IsInvalidated(const SEvent &event) const
   {
      return event.action == EVENT_INVALIDATED;
   }

   bool IsRemoved(const SEvent &event) const
   {
      return event.action == EVENT_REMOVED;
   }
};

#endif // EVENT_ENGINE_EVENT_LIFECYCLE_MQH