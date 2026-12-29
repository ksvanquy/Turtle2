#ifndef DRAWING_ENGINE_V1_REGISTRY_MQH
#define DRAWING_ENGINE_V1_REGISTRY_MQH

#include <DrawingEngine\Core\DrawingTypes.mqh>

MT5DrawingRecord g_mt5DrawingRecords[];
int g_mt5DrawingRecordCount = 0;
int g_mt5DrawingCreatedObjectCount = 0;
bool g_mt5DrawingRegistryDirty = false;

bool MT5DrawingRequestChanged(
   const MT5DrawingRequest &left,
   const MT5DrawingRequest &right)
{
   return left.key != right.key ||
          left.kind != right.kind ||
          left.time1 != right.time1 ||
          left.price1 != right.price1 ||
          left.time2 != right.time2 ||
          left.price2 != right.price2 ||
          left.text != right.text ||
          left.tooltip != right.tooltip ||
          left.clr != right.clr ||
          left.anchor != right.anchor ||
          left.style != right.style ||
          left.width != right.width ||
          left.fontSize != right.fontSize ||
          left.fontName != right.fontName ||
          left.arrowCode != right.arrowCode ||
          left.tag != right.tag ||
          left.below != right.below ||
          left.filled != right.filled ||
          left.back != right.back ||
          left.rayRight != right.rayRight;
}

bool MT5DrawingRegistryUpsert(const MT5DrawingRequest &request)
{
   if(StringLen(request.key) == 0)
   {
      Print("MT5DrawingRegistry: empty object key");
      return false;
   }

   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key != request.key)
         continue;
      if(!MT5DrawingRequestChanged(
            g_mt5DrawingRecords[i].request, request) &&
         g_mt5DrawingRecords[i].active)
         return false;

      g_mt5DrawingRecords[i].request = request;
      g_mt5DrawingRecords[i].active = true;
      g_mt5DrawingRegistryDirty = true;
      return true;
   }

   int newCount = g_mt5DrawingRecordCount + 1;
   if(ArrayResize(g_mt5DrawingRecords, newCount, 64) != newCount)
   {
      Print("MT5DrawingRegistry: unable to allocate object record");
      return false;
   }

   g_mt5DrawingRecords[g_mt5DrawingRecordCount].request = request;
   g_mt5DrawingRecords[g_mt5DrawingRecordCount].active = true;
   g_mt5DrawingRecords[g_mt5DrawingRecordCount].rendered = false;
   g_mt5DrawingRecordCount = newCount;
   g_mt5DrawingRegistryDirty = true;
   return true;
}

int MT5DrawingRegistryCount()
{
   return g_mt5DrawingRecordCount;
}

bool MT5DrawingRegistryGet(int index, MT5DrawingRecord &record)
{
   if(index < 0 || index >= g_mt5DrawingRecordCount)
      return false;
   record = g_mt5DrawingRecords[index];
   return true;
}

bool MT5DrawingRegistryRemove(const string key)
{
   int kept = 0;
   bool removed = false;
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key == key)
      {
         removed = true;
         continue;
      }
      if(kept != i)
         g_mt5DrawingRecords[kept] = g_mt5DrawingRecords[i];
      kept++;
   }

   if(removed)
   {
      g_mt5DrawingRecordCount = kept;
      g_mt5DrawingRegistryDirty = true;
   }
   return removed;
}

bool MT5DrawingRegistryDeactivate(const string key)
{
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key != key)
         continue;
      if(g_mt5DrawingRecords[i].active)
      {
         g_mt5DrawingRecords[i].active = false;
         g_mt5DrawingRegistryDirty = true;
      }
      return true;
   }
   return false;
}

int MT5DrawingRegistryExpiredKeys(
   datetime oldestTime,
   string &expiredKeys[])
{
   if(ArrayResize(expiredKeys, 0) != 0)
   {
      Print("MT5DrawingRegistry: unable to clear expired-key list");
      return -1;
   }
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.time1 >= oldestTime)
         continue;
      int count = ArraySize(expiredKeys);
      if(ArrayResize(expiredKeys, count + 1) != count + 1)
      {
         Print("MT5DrawingRegistry: unable to allocate expired keys");
         return -1;
      }
      expiredKeys[count] = g_mt5DrawingRecords[i].request.key;
   }
   return ArraySize(expiredKeys);
}

void MT5DrawingRegistryMarkRendered(const string key, bool rendered)
{
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key == key)
      {
         g_mt5DrawingRecords[i].rendered = rendered;
         return;
      }
   }
}

void MT5DrawingRegistryMarkCreated()
{
   g_mt5DrawingCreatedObjectCount++;
}

void MT5DrawingRegistryResetCreatedCount()
{
   g_mt5DrawingCreatedObjectCount = 0;
}

int MT5DrawingRegistryCreatedCount()
{
   return g_mt5DrawingCreatedObjectCount;
}

void MT5DrawingRegistryMarkDirty()
{
   if(g_mt5DrawingRecordCount > 0)
      g_mt5DrawingRegistryDirty = true;
}

void MT5DrawingRegistryMarkClean()
{
   g_mt5DrawingRegistryDirty = false;
}

bool MT5DrawingRegistryIsDirty()
{
   return g_mt5DrawingRegistryDirty;
}

void MT5DrawingRegistryClear()
{
   g_mt5DrawingRecordCount = 0;
   if(ArrayResize(g_mt5DrawingRecords, 0) < 0)
      Print("MT5DrawingRegistry: unable to release object records");
   g_mt5DrawingCreatedObjectCount = 0;
   g_mt5DrawingRegistryDirty = false;
}

#endif
