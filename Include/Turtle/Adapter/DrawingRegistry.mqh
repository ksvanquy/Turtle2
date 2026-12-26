#ifndef TURTLE_ADAPTER_DRAWING_REGISTRY_MQH
#define TURTLE_ADAPTER_DRAWING_REGISTRY_MQH

#include <Turtle\Adapter\DrawingTypes.mqh>

TurtleDrawingLabel g_turtleDrawingLabels[];
int g_turtleDrawingLabelCount = 0;
int g_turtleDrawingCreatedObjects = 0;
bool g_turtleDrawingRegistryDirty = false;

bool TurtleDrawingRegistryUpsert(
   const string key,
   datetime anchorTime,
   double anchorPrice,
   bool below,
   const string text,
   color clr)
{
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(g_turtleDrawingLabels[i].key != key) continue;

      bool changed =
         g_turtleDrawingLabels[i].anchorTime != anchorTime ||
         g_turtleDrawingLabels[i].anchorPrice != anchorPrice ||
         g_turtleDrawingLabels[i].below != below ||
         g_turtleDrawingLabels[i].text != text ||
         g_turtleDrawingLabels[i].clr != clr;
      if(!changed) return false;

      g_turtleDrawingLabels[i].anchorTime = anchorTime;
      g_turtleDrawingLabels[i].anchorPrice = anchorPrice;
      g_turtleDrawingLabels[i].below = below;
      g_turtleDrawingLabels[i].text = text;
      g_turtleDrawingLabels[i].clr = clr;
      g_turtleDrawingRegistryDirty = true;
      return true;
   }

   ArrayResize(g_turtleDrawingLabels,
               g_turtleDrawingLabelCount + 1, 256);
   int index = g_turtleDrawingLabelCount++;
   g_turtleDrawingLabels[index].anchorTime = anchorTime;
   g_turtleDrawingLabels[index].anchorPrice = anchorPrice;
   g_turtleDrawingLabels[index].below = below;
   g_turtleDrawingLabels[index].key = key;
   g_turtleDrawingLabels[index].text = text;
   g_turtleDrawingLabels[index].clr = clr;
   g_turtleDrawingRegistryDirty = true;
   return true;
}

bool TurtleDrawingRegistryRemove(const string key)
{
   int kept = 0;
   bool removed = false;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(g_turtleDrawingLabels[i].key == key)
      {
         removed = true;
         continue;
      }

      if(kept != i)
         g_turtleDrawingLabels[kept] = g_turtleDrawingLabels[i];
      kept++;
   }

   if(removed)
   {
      g_turtleDrawingLabelCount = kept;
      g_turtleDrawingRegistryDirty = true;
   }
   return removed;
}

int TurtleDrawingRegistryPruneBefore(
   datetime oldestTime,
   string &removedKeys[])
{
   ArrayResize(removedKeys, 0);
   int kept = 0;
   for(int i = 0; i < g_turtleDrawingLabelCount; i++)
   {
      if(g_turtleDrawingLabels[i].anchorTime < oldestTime)
      {
         int removedCount = ArraySize(removedKeys);
         ArrayResize(removedKeys, removedCount + 1);
         removedKeys[removedCount] = g_turtleDrawingLabels[i].key;
         continue;
      }

      if(kept != i)
         g_turtleDrawingLabels[kept] = g_turtleDrawingLabels[i];
      kept++;
   }

   if(kept != g_turtleDrawingLabelCount)
   {
      g_turtleDrawingLabelCount = kept;
      g_turtleDrawingRegistryDirty = true;
   }
   return ArraySize(removedKeys);
}

void TurtleDrawingRegistryClear()
{
   g_turtleDrawingLabelCount = 0;
   ArrayResize(g_turtleDrawingLabels, 0);
   g_turtleDrawingCreatedObjects = 0;
   g_turtleDrawingRegistryDirty = false;
}

void TurtleDrawingRegistryMarkObjectCreated()
{
   g_turtleDrawingCreatedObjects++;
}

void TurtleDrawingRegistryMarkClean()
{
   g_turtleDrawingRegistryDirty = false;
}

bool TurtleDrawingRegistryIsDirty()
{
   return g_turtleDrawingRegistryDirty;
}

int TurtleDrawingRegistryCreatedObjectCount()
{
   return g_turtleDrawingCreatedObjects;
}

#endif
