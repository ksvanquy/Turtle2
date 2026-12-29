#ifndef DRAWING_ENGINE_V1_MQH
#define DRAWING_ENGINE_V1_MQH

#include <DrawingEngine\Core\DrawingConfig.mqh>
#include <DrawingEngine\Core\DrawingTypes.mqh>
#include <DrawingEngine\Core\DrawingRegistry.mqh>
#include <DrawingEngine\Objects\DrawingObject.mqh>
#include <DrawingEngine\Layout\DrawingLayout.mqh>
#include <DrawingEngine\Lifecycle\DrawingLifecycle.mqh>

class CDrawingEngine
{
private:
   string m_prefix;
   bool m_initialized;

   bool RequireInitialized()
   {
      if(m_initialized)
         return true;
      Print("DrawingEngine: initialize with an object prefix first");
      return false;
   }

public:
   CDrawingEngine()
   {
      m_prefix = "";
      m_initialized = false;
   }

   bool Initialize(const string prefix)
   {
      if(StringLen(prefix) == 0)
      {
         Print("DrawingEngine: object prefix is empty");
         return false;
      }
      if(m_initialized)
      {
         if(m_prefix == prefix)
            return true;
         Print("DrawingEngine: object prefix cannot be changed");
         return false;
      }

      m_prefix = prefix;
      m_initialized = true;
      return true;
   }

   bool Upsert(const MT5DrawingRequest &request)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingRegistryUpsert(request);
   }

   bool Refresh(
      int defaultFontSize = 8,
      int labelGapPx = 6,
      bool hideTagged = false,
      int hiddenTag = 0)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRefresh(
         m_prefix, defaultFontSize, labelGapPx, hideTagged, hiddenTag);
   }

   bool DeleteAllObjects()
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleDeleteAllObjects(m_prefix);
   }

   bool Remove(const string key)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRemove(m_prefix, key);
   }

   bool RemovePrefix(const string keyPrefix)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRemovePrefix(m_prefix, keyPrefix);
   }

   bool Prune(datetime oldestTime)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecyclePrune(m_prefix, oldestTime);
   }

   bool Clear()
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleClear(m_prefix);
   }

   bool IsDirty()
   {
      return MT5DrawingRegistryIsDirty();
   }

   int CreatedObjectCount()
   {
      return MT5DrawingRegistryCreatedCount();
   }
};

#endif
