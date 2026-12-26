#ifndef TURTLE_ADAPTER_DRAWING_REGISTRY_MQH
#define TURTLE_ADAPTER_DRAWING_REGISTRY_MQH

#include <Turtle\Adapter\DrawingTypes.mqh>
#include <MT5DrawingEngine\MT5DrawingEngine.mqh>

#define TURTLE_DRAWING_TAG_ADD 1

bool TurtleDrawingRegistryUpsert(
   const string key,
   datetime anchorTime,
   double anchorPrice,
   bool below,
   const string text,
   color clr,
   bool isAdd = false,
   const string tooltip = "")
{
   MT5DrawingRequest request;
   MT5DrawingRequestInit(request, key, MT5_DRAWING_TEXT);
   request.time1 = anchorTime;
   request.price1 = anchorPrice;
   request.text = text;
   request.tooltip = tooltip;
   request.clr = clr;
   request.fontName = TURTLE_DRAWING_FONT_NAME;
   request.tag = isAdd ? TURTLE_DRAWING_TAG_ADD : 0;
   request.below = below;
   return MT5DrawingRegistryUpsert(request);
}

bool TurtleDrawingRegistryGet(
   int index,
   TurtleDrawingLabel &label)
{
   MT5DrawingRecord record;
   if(!MT5DrawingRegistryGet(index, record))
      return false;

   label.anchorTime = record.request.time1;
   label.anchorPrice = record.request.price1;
   label.below = record.request.below;
   label.isAdd = record.request.tag == TURTLE_DRAWING_TAG_ADD;
   label.rendered = record.rendered;
   label.active = record.active;
   label.key = record.request.key;
   label.text = record.request.text;
   label.tooltip = record.request.tooltip;
   label.clr = record.request.clr;
   return true;
}

bool TurtleDrawingRegistrySnapshot(TurtleDrawingLabel &labels[])
{
   int count = MT5DrawingRegistryCount();
   if(ArrayResize(labels, count) != count)
   {
      Print("TurtleDrawingRegistry: unable to allocate label snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
      if(!TurtleDrawingRegistryGet(i, labels[i]))
         return false;
   return true;
}

int TurtleDrawingRegistryCount()
{
   return MT5DrawingRegistryCount();
}

bool TurtleDrawingRegistryRemove(const string key)
{
   return MT5DrawingRegistryRemove(key);
}

bool TurtleDrawingRegistryDeactivate(const string key)
{
   return MT5DrawingRegistryDeactivate(key);
}

int TurtleDrawingRegistryExpiredKeys(
   datetime oldestTime,
   string &expiredKeys[])
{
   return MT5DrawingRegistryExpiredKeys(oldestTime, expiredKeys);
}

void TurtleDrawingRegistryClear()
{
   MT5DrawingRegistryClear();
}

void TurtleDrawingRegistryMarkRendered(const string key, bool rendered)
{
   MT5DrawingRegistryMarkRendered(key, rendered);
}

void TurtleDrawingRegistryMarkObjectCreated()
{
   MT5DrawingRegistryMarkCreated();
}

void TurtleDrawingRegistryMarkAllDirty()
{
   MT5DrawingRegistryMarkDirty();
}

void TurtleDrawingRegistryResetCreatedObjectCount()
{
   MT5DrawingRegistryResetCreatedCount();
}

void TurtleDrawingRegistryMarkClean()
{
   MT5DrawingRegistryMarkClean();
}

bool TurtleDrawingRegistryIsDirty()
{
   return MT5DrawingRegistryIsDirty();
}

int TurtleDrawingRegistryCreatedObjectCount()
{
   return MT5DrawingRegistryCreatedCount();
}

#endif
