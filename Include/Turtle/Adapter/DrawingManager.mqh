#ifndef TURTLE_ADAPTER_DRAWING_MANAGER_MQH
#define TURTLE_ADAPTER_DRAWING_MANAGER_MQH

#include <Turtle\Adapter\IndicatorPresentation.mqh>
#include <Turtle\Adapter\DrawingRegistry.mqh>
#include <MT5DrawingEngine\Lifecycle\DrawingLifecycle.mqh>

bool g_turtleDrawingEnabled = true;
bool g_turtleDrawingAddLabelsEnabled = true;

bool TurtleDrawingManagerDeleteRegisteredObjects()
{
   return MT5DrawingLifecycleDeleteAllObjects(
      TURTLE_DRAWING_OBJECT_PREFIX);
}

void TurtleDrawingManagerSetOptions(
   bool showLabels,
   bool showAddLabels)
{
   bool wasEnabled = g_turtleDrawingEnabled;
   bool addOptionChanged =
      g_turtleDrawingAddLabelsEnabled != showAddLabels;
   if(wasEnabled == showLabels && !addOptionChanged) return;

   g_turtleDrawingEnabled = showLabels;
   g_turtleDrawingAddLabelsEnabled = showAddLabels;
   if(wasEnabled && !showLabels)
   {
      TurtleDrawingManagerDeleteRegisteredObjects();
      return;
   }
   if(showLabels)
      TurtleDrawingRegistryMarkAllDirty();
}

void TurtleDrawingManagerApplyPresentation(
   const TurtleIndicatorPresentation &data)
{
   for(int i = 0; i < data.labelCount; i++)
   {
      TurtleDrawingRegistryUpsert(
         data.labels[i].key,
         data.labels[i].t,
         data.labels[i].price,
         data.labels[i].below,
         data.labels[i].text,
         data.labels[i].clr,
         data.labels[i].isAdd,
         data.labels[i].tooltip);
   }
}

void TurtleDrawingManagerLayout(
   int fontSize,
   int labelGapPx)
{
   if(!g_turtleDrawingEnabled)
   {
      bool hasRenderedLabels = false;
      int count = TurtleDrawingRegistryCount();
      for(int i = 0; i < count; i++)
      {
         TurtleDrawingLabel label;
         if(TurtleDrawingRegistryGet(i, label) && label.rendered)
         {
            hasRenderedLabels = true;
            break;
         }
      }
      if(!hasRenderedLabels)
      {
         TurtleDrawingRegistryMarkClean();
         return;
      }
      TurtleDrawingManagerDeleteRegisteredObjects();
      return;
   }

   MT5DrawingLifecycleRefresh(
      TURTLE_DRAWING_OBJECT_PREFIX,
      fontSize,
      labelGapPx,
      !g_turtleDrawingAddLabelsEnabled,
      TURTLE_DRAWING_TAG_ADD);
}

void TurtleDrawingManagerPrune(datetime oldestTime)
{
   MT5DrawingLifecyclePrune(
      TURTLE_DRAWING_OBJECT_PREFIX, oldestTime);
}

void TurtleDrawingManagerRemove(const string key)
{
   MT5DrawingLifecycleRemove(
      TURTLE_DRAWING_OBJECT_PREFIX, key);
}

bool TurtleDrawingManagerRemoveAtTime(datetime anchorTime)
{
   TurtleDrawingLabel labels[];
   if(!TurtleDrawingRegistrySnapshot(labels))
      return false;

   bool complete = true;
   for(int i = 0; i < ArraySize(labels); i++)
   {
      if(labels[i].anchorTime != anchorTime)
         continue;
      if(!MT5DrawingLifecycleRemove(
            TURTLE_DRAWING_OBJECT_PREFIX, labels[i].key))
         complete = false;
   }
   return complete;
}

void TurtleDrawingManagerClear()
{
   MT5DrawingLifecycleClear(TURTLE_DRAWING_OBJECT_PREFIX);
}

bool TurtleDrawingManagerIsDirty()
{
   return TurtleDrawingRegistryIsDirty();
}

bool TurtleDrawingManagerBlinkLabel(
   const string key,
   bool bright,
   color brightColor,
   color dimColor)
{
   string name = TURTLE_DRAWING_OBJECT_PREFIX + key;
   if(ObjectFind(0, name) < 0)
      return false;
   return ObjectSetInteger(
      0, name, OBJPROP_COLOR,
      bright ? brightColor : dimColor);
}

int TurtleDrawingManagerCreatedObjectCount()
{
   return TurtleDrawingRegistryCreatedObjectCount();
}

#endif
