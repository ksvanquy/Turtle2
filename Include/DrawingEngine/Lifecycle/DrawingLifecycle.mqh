#ifndef DRAWING_ENGINE_V1_LIFECYCLE_MQH
#define DRAWING_ENGINE_V1_LIFECYCLE_MQH

#include <DrawingEngine\Core\DrawingRegistry.mqh>
#include <DrawingEngine\Objects\DrawingObject.mqh>
#include <DrawingEngine\Layout\DrawingLayout.mqh>

bool MT5DrawingLifecycleDeleteAllObjects(const string prefix)
{
   bool complete = MT5DrawingObjectDeleteAll(prefix);
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(MT5DrawingObjectExists(prefix, record.request.key))
      {
         complete = false;
         MT5DrawingRegistryMarkRendered(record.request.key, true);
      }
      else
         MT5DrawingRegistryMarkRendered(record.request.key, false);
   }
   if(complete)
   {
      MT5DrawingRegistryResetCreatedCount();
      MT5DrawingRegistryMarkClean();
   }
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleRefresh(
   const string prefix,
   int defaultFontSize,
   int labelGapPx,
   bool hideTagged,
   int hiddenTag)
{
   int count = MT5DrawingRegistryCount();
   if(count == 0)
   {
      MT5DrawingRegistryMarkClean();
      return true;
   }

   MT5DrawingRecord records[];
   if(ArrayResize(records, count) != count)
   {
      Print("MT5DrawingLifecycle: unable to allocate record snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
      if(!MT5DrawingRegistryGet(i, records[i]))
         return false;

   MT5DrawingRecord layoutRecords[];
   if(ArrayResize(layoutRecords, count) != count)
   {
      Print("MT5DrawingLifecycle: unable to allocate layout snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
   {
      layoutRecords[i] = records[i];
      if(hideTagged &&
         layoutRecords[i].request.tag == hiddenTag)
         layoutRecords[i].active = false;
   }

   MT5DrawingPlacement placements[];
   if(!MT5DrawingLayoutCompute(
         layoutRecords, count, defaultFontSize, labelGapPx, placements))
      return false;

   bool complete = true;
   string removedKeys[];
   int removedCount = 0;
   for(int i = 0; i < count; i++)
   {
      MT5DrawingRequest request;
      request = records[i].request;
      bool hidden =
         hideTagged && request.tag == hiddenTag && records[i].active;
      if(!records[i].active || hidden || !placements[i].valid)
      {
         bool deleted =
            MT5DrawingObjectDelete(prefix, request.key);
         if(!deleted)
         {
            complete = false;
            continue;
         }
         MT5DrawingRegistryMarkRendered(request.key, false);
         if(!records[i].active)
         {
            int newSize = removedCount + 1;
            if(ArrayResize(removedKeys, newSize) != newSize)
            {
               Print("MT5DrawingLifecycle: unable to allocate removed keys");
               complete = false;
               continue;
            }
            removedKeys[removedCount++] = request.key;
         }
         continue;
      }

      bool created = false;
      if(!MT5DrawingObjectUpsert(
            prefix, request, placements[i], created))
      {
         complete = false;
         continue;
      }
      if(created)
         MT5DrawingRegistryMarkCreated();
      MT5DrawingRegistryMarkRendered(request.key, true);
   }

   for(int i = 0; i < removedCount; i++)
      MT5DrawingRegistryRemove(removedKeys[i]);

   if(complete)
      MT5DrawingRegistryMarkClean();
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleRemove(
   const string prefix,
   const string key)
{
   MT5DrawingRegistryDeactivate(key);
   if(!MT5DrawingObjectDelete(prefix, key))
   {
      MT5DrawingRegistryMarkDirty();
      return false;
   }
   MT5DrawingRegistryRemove(key);
   return true;
}

bool MT5DrawingLifecycleRemovePrefix(
   const string prefix,
   const string keyPrefix)
{
   string matchingKeys[];
   int matchingCount = 0;
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(StringFind(record.request.key, keyPrefix) != 0)
         continue;
      int newSize = matchingCount + 1;
      if(ArrayResize(matchingKeys, newSize) != newSize)
      {
         Print("DrawingLifecycle: unable to allocate matching drawing keys");
         return false;
      }
      matchingKeys[matchingCount++] = record.request.key;
   }

   bool complete = true;
   for(int i = 0; i < matchingCount; i++)
   {
      if(!MT5DrawingLifecycleRemove(prefix, matchingKeys[i]))
         complete = false;
   }
   if(!complete)
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecyclePrune(
   const string prefix,
   datetime oldestTime)
{
   string expiredKeys[];
   int count =
      MT5DrawingRegistryExpiredKeys(oldestTime, expiredKeys);
   if(count < 0)
      return false;

   bool complete = true;
   for(int i = 0; i < count; i++)
   {
      MT5DrawingRegistryDeactivate(expiredKeys[i]);
      if(MT5DrawingObjectDelete(prefix, expiredKeys[i]))
         MT5DrawingRegistryRemove(expiredKeys[i]);
      else
         complete = false;
   }
   if(complete)
      MT5DrawingRegistryMarkClean();
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleClear(const string prefix)
{
   if(!MT5DrawingObjectDeleteAll(prefix))
   {
      MT5DrawingRegistryMarkDirty();
      return false;
   }
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(MT5DrawingObjectExists(prefix, record.request.key))
      {
         MT5DrawingRegistryMarkDirty();
         return false;
      }
   }
   MT5DrawingRegistryClear();
   return true;
}

#endif
