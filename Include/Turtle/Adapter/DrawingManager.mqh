#ifndef TURTLE_ADAPTER_DRAWING_MANAGER_MQH
#define TURTLE_ADAPTER_DRAWING_MANAGER_MQH

#include <Turtle\Adapter\IndicatorPresentation.mqh>
#include <Turtle\Adapter\DrawingRegistry.mqh>
#include <Turtle\Adapter\DrawingObject.mqh>
#include <Turtle\Adapter\DrawingLayout.mqh>

void TurtleDrawingManagerApplyPresentation(
   const TurtleIndicatorPresentation &data,
   bool showLabels,
   bool showAddLabels)
{
   if(!showLabels) return;
   for(int i = 0; i < data.labelCount; i++)
   {
      if(data.labels[i].isAdd && !showAddLabels) continue;
      TurtleDrawingRegistryUpsert(
         data.labels[i].key,
         data.labels[i].t,
         data.labels[i].price,
         data.labels[i].below,
         data.labels[i].text,
         data.labels[i].clr);
   }
}

void TurtleDrawingManagerLayout(
   bool showLabels,
   int fontSize,
   int labelGapPx)
{
   if(!showLabels) return;
   if(g_turtleDrawingLabelCount == 0)
   {
      TurtleDrawingRegistryMarkClean();
      return;
   }

   TurtleDrawingPlacement placements[];
   TurtleDrawingLayoutCompute(
      g_turtleDrawingLabels,
      g_turtleDrawingLabelCount,
      TURTLE_DRAWING_FONT_NAME,
      fontSize,
      labelGapPx,
      placements);

   bool layoutSucceeded = true;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      bool created = false;
      bool updated = TurtleDrawingObjectUpsert(
         g_turtleDrawingLabels[i].key,
         placements[i].time,
         placements[i].price,
         g_turtleDrawingLabels[i].text,
         g_turtleDrawingLabels[i].clr,
         placements[i].anchor,
         fontSize,
         created);
      if(!updated) layoutSucceeded = false;
      if(created)
         TurtleDrawingRegistryMarkObjectCreated();
   }
   if(layoutSucceeded)
      TurtleDrawingRegistryMarkClean();
}

void TurtleDrawingManagerPrune(datetime oldestTime)
{
   string removedKeys[];
   int removedCount =
      TurtleDrawingRegistryPruneBefore(oldestTime, removedKeys);
   for(int i = 0; i < removedCount; i++)
      TurtleDrawingObjectDelete(removedKeys[i]);
}

void TurtleDrawingManagerRemove(const string key)
{
   if(!TurtleDrawingRegistryRemove(key)) return;
   TurtleDrawingObjectDelete(key);
}

void TurtleDrawingManagerClear()
{
   TurtleDrawingObjectDeleteAll();
   TurtleDrawingRegistryClear();
}

bool TurtleDrawingManagerIsDirty()
{
   return TurtleDrawingRegistryIsDirty();
}

int TurtleDrawingManagerCreatedObjectCount()
{
   return TurtleDrawingRegistryCreatedObjectCount();
}

#endif
