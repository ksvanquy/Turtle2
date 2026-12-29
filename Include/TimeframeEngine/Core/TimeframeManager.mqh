#ifndef TIMEFRAME_MANAGER_MQH
#define TIMEFRAME_MANAGER_MQH

#include "TimeframeEngine.mqh"

class CTimeframeManager
{
private:
   CTimeframeEngine *m_engines[];

   int m_count;

   int FindIndex(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      for(int i = 0; i < m_count; i++)
      {
         if(CheckPointer(m_engines[i]) == POINTER_INVALID)
            continue;

         STimeframeContext context = m_engines[i].Context();

         if(context.IsSame(symbol, timeframe))
            return i;
      }

      return -1;
   }

public:
   CTimeframeManager()
   {
      m_count = 0;
      ArrayResize(m_engines, 0);
   }

   ~CTimeframeManager()
   {
      Clear();
   }

   bool Add(
      IDataProvider *provider,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int minimumBars = 2
   )
   {
      if(FindIndex(symbol, timeframe) >= 0)
         return false;

      CTimeframeEngine *engine = new CTimeframeEngine;

      if(CheckPointer(engine) == POINTER_INVALID)
         return false;

      if(!engine.Initialize(
         provider,
         symbol,
         timeframe,
         minimumBars
      ))
      {
         delete engine;
         return false;
      }

      int newSize = ArrayResize(m_engines, m_count + 1);

      if(newSize != m_count + 1)
      {
         delete engine;
         return false;
      }

      m_engines[m_count] = engine;
      m_count++;

      return true;
   }

   bool Remove(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      int index = FindIndex(symbol, timeframe);

      if(index < 0)
         return false;

      if(CheckPointer(m_engines[index]) != POINTER_INVALID)
         delete m_engines[index];

      for(int i = index; i < m_count - 1; i++)
         m_engines[i] = m_engines[i + 1];

      m_count--;

      ArrayResize(m_engines, m_count);

      return true;
   }

   CTimeframeEngine *Get(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      int index = FindIndex(symbol, timeframe);

      if(index < 0)
         return NULL;

      return m_engines[index];
   }

   ENUM_TIMEFRAME_UPDATE_RESULT Update(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      CTimeframeEngine *engine = Get(symbol, timeframe);

      if(CheckPointer(engine) == POINTER_INVALID)
         return TIMEFRAME_UPDATE_FAILED;

      return engine.Update();
   }

   void UpdateAll()
   {
      for(int i = 0; i < m_count; i++)
      {
         if(CheckPointer(m_engines[i]) == POINTER_INVALID)
            continue;

         m_engines[i].Update();
      }
   }

   bool RefreshAll()
   {
      bool success = true;

      for(int i = 0; i < m_count; i++)
      {
         if(CheckPointer(m_engines[i]) == POINTER_INVALID)
         {
            success = false;
            continue;
         }

         if(!m_engines[i].Refresh())
            success = false;
      }

      return success;
   }

   int Count() const
   {
      return m_count;
   }

   void Clear()
   {
      for(int i = 0; i < m_count; i++)
      {
         if(CheckPointer(m_engines[i]) != POINTER_INVALID)
            delete m_engines[i];
      }

      ArrayFree(m_engines);

      m_count = 0;
   }
};

#endif