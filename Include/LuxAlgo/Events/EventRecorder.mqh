#ifndef LUXALGO_EVENT_RECORDER_MQH
#define LUXALGO_EVENT_RECORDER_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>
#include <EventEngine\EventEngine.mqh>

#define LUXALGO_EVENT_SOURCE "LUXALGO"

bool LuxAlgoEventRecorderCreateStructure(
   int &eventSequence,
   const string timeframe,
   const ENUM_LUXALGO_STRUCTURE_KIND type,
   const ENUM_LUXALGO_STRUCTURE_TAG tag,
   const int bias,
   const SLuxAlgoBreak &breakSignal,
   SLuxAlgoStructureEvent &event)
{
   if(!breakSignal.detected ||
      breakSignal.pivotTime <= 0 ||
      breakSignal.breakTime <= 0 ||
      timeframe == "" ||
      type < LUXALGO_STRUCTURE_SWING ||
      type > LUXALGO_STRUCTURE_INTERNAL ||
      tag < LUXALGO_TAG_BOS ||
      tag > LUXALGO_TAG_CHOCH ||
      (bias != -1 && bias != 1))
      return false;

   eventSequence++;
   event.id = eventSequence;
   event.timeframe = timeframe;
   event.type = type;
   event.tag = tag;
   event.bias = bias;
   event.level = breakSignal.level;
   event.pivotTime = breakSignal.pivotTime;
   event.breakTime = breakSignal.breakTime;
   return true;
}

class CLuxAlgoEventRecorder
{
private:
   string EventType(const SLuxAlgoStructureEvent &structure) const
   {
      string kind = structure.type == LUXALGO_STRUCTURE_SWING
         ? "SWING"
         : "INTERNAL";
      string tag = structure.tag == LUXALGO_TAG_BOS
         ? "BOS"
         : "CHOCH";
      return kind + "_" + tag;
   }

public:
   bool CreateGeneric(
      CEventEngine *engine,
      const SLuxAlgoStructureEvent &structure,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      SEvent &event)
   {
      if(CheckPointer(engine) != POINTER_DYNAMIC &&
         CheckPointer(engine) != POINTER_AUTOMATIC)
      {
         Print("LuxAlgoEventRecorder: EventEngine is not initialized");
         return false;
      }

      if(structure.breakTime <= 0 ||
         structure.pivotTime <= 0 ||
         structure.timeframe == "" ||
         structure.id <= 0 ||
         structure.type < LUXALGO_STRUCTURE_SWING ||
         structure.type > LUXALGO_STRUCTURE_INTERNAL ||
         structure.tag < LUXALGO_TAG_BOS ||
         structure.tag > LUXALGO_TAG_CHOCH ||
         (structure.bias != -1 && structure.bias != 1))
      {
         Print("LuxAlgoEventRecorder: invalid structure event");
         return false;
      }

      if(!engine.Create(
            event,
            LUXALGO_EVENT_SOURCE,
            EventType(structure),
            symbol,
            timeframe,
            structure.breakTime,
            structure.level,
            true))
      {
         Print("LuxAlgoEventRecorder: unable to create generic event");
         return false;
      }

      return true;
   }
};

#endif
