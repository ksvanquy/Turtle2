#ifndef TURTLE_ADAPTER_DRAWING_MANAGER_MQH
#define TURTLE_ADAPTER_DRAWING_MANAGER_MQH

#include <Turtle\Adapter\IndicatorPresentation.mqh>
#include <Turtle\Adapter\DrawingRegistry.mqh>
#include <Turtle\Adapter\DrawingObject.mqh>
#include <Turtle\Adapter\DrawingLayout.mqh>

bool g_turtleDrawingEnabled = true;
bool g_turtleDrawingAddLabelsEnabled = true;

bool TurtleDrawingManagerDeleteRegisteredObjects()
{
   bool complete = true;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(TurtleDrawingObjectDelete(g_turtleDrawingLabels[i].key))
         TurtleDrawingRegistryMarkRendered(
            g_turtleDrawingLabels[i].key, false);
      else
         complete = false;
   }
   TurtleDrawingObjectDeleteAll();
   complete = true;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(TurtleDrawingObjectExists(g_turtleDrawingLabels[i].key))
      {
         complete = false;
         TurtleDrawingRegistryMarkRendered(
            g_turtleDrawingLabels[i].key, true);
      }
      else
         TurtleDrawingRegistryMarkRendered(
            g_turtleDrawingLabels[i].key, false);
   }
   return complete;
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
      if(TurtleDrawingManagerDeleteRegisteredObjects())
      {
         TurtleDrawingRegistryResetCreatedObjectCount();
         TurtleDrawingRegistryMarkClean();
      }
      else
         TurtleDrawingRegistryMarkAllDirty();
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
         data.labels[i].isAdd);
   }
}

void TurtleDrawingManagerLayout(
   int fontSize,
   int labelGapPx)
{
   if(!g_turtleDrawingEnabled)
   {
      bool hasRenderedLabels = false;
      for(int i = 0; i < g_turtleDrawingLabelCount; i++)
      {
         if(g_turtleDrawingLabels[i].rendered)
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
      if(TurtleDrawingManagerDeleteRegisteredObjects())
      {
         TurtleDrawingRegistryResetCreatedObjectCount();
         TurtleDrawingRegistryMarkClean();
      }
      else
         TurtleDrawingRegistryMarkAllDirty();
      return;
   }
   if(g_turtleDrawingLabelCount == 0)
   {
      TurtleDrawingRegistryMarkClean();
      return;
   }

   TurtleDrawingPlacement placements[];
   if(!TurtleDrawingLayoutCompute(
      g_turtleDrawingLabels,
      g_turtleDrawingLabelCount,
      TURTLE_DRAWING_FONT_NAME,
      fontSize,
      labelGapPx,
      g_turtleDrawingAddLabelsEnabled,
      placements))
      return;

   bool layoutSucceeded = true;
   string removedKeys[];
   int removedCount = 0;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(!g_turtleDrawingLabels[i].active)
      {
         bool deleted =
            TurtleDrawingObjectDelete(g_turtleDrawingLabels[i].key);
         if(!deleted)
         {
            layoutSucceeded = false;
            continue;
         }
         TurtleDrawingRegistryMarkRendered(
            g_turtleDrawingLabels[i].key, false);
         int newSize = removedCount + 1;
         if(ArrayResize(removedKeys, newSize) != newSize)
         {
            Print("DrawingManager: unable to allocate removed label keys");
            layoutSucceeded = false;
            continue;
         }
         removedKeys[removedCount++] = g_turtleDrawingLabels[i].key;
         continue;
      }

      if((g_turtleDrawingLabels[i].isAdd &&
          !g_turtleDrawingAddLabelsEnabled) ||
         !placements[i].valid)
      {
         bool deleted =
            TurtleDrawingObjectDelete(g_turtleDrawingLabels[i].key);
         if(deleted)
            TurtleDrawingRegistryMarkRendered(
               g_turtleDrawingLabels[i].key, false);
         else
            layoutSucceeded = false;
         continue;
      }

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
      if(updated)
         TurtleDrawingRegistryMarkRendered(
            g_turtleDrawingLabels[i].key, true);
   }
   for(int i = 0; i < removedCount; i++)
      TurtleDrawingRegistryRemove(removedKeys[i]);
   if(layoutSucceeded)
      TurtleDrawingRegistryMarkClean();
   else
      TurtleDrawingRegistryMarkAllDirty();
}

void TurtleDrawingManagerPrune(datetime oldestTime)
{
   string expiredKeys[];
   int expiredCount =
      TurtleDrawingRegistryExpiredKeys(oldestTime, expiredKeys);
   for(int i = 0; i < expiredCount; i++)
   {
      TurtleDrawingRegistryDeactivate(expiredKeys[i]);
      if(TurtleDrawingObjectDelete(expiredKeys[i]))
         TurtleDrawingRegistryRemove(expiredKeys[i]);
   }
}

void TurtleDrawingManagerRemove(const string key)
{
   TurtleDrawingRegistryDeactivate(key);
   if(TurtleDrawingObjectDelete(key))
      TurtleDrawingRegistryRemove(key);
   else
      TurtleDrawingRegistryMarkAllDirty();
}

void TurtleDrawingManagerClear()
{
   if(TurtleDrawingManagerDeleteRegisteredObjects())
      TurtleDrawingRegistryClear();
   else
      TurtleDrawingRegistryMarkAllDirty();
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
