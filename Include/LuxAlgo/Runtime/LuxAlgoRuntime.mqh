#ifndef LUXALGO_RUNTIME_MQH
#define LUXALGO_RUNTIME_MQH

#include <LuxAlgo\Structure\StructureEngine.mqh>
#include <LuxAlgo\Adapter\TimeframeManager.mqh>
#include <LuxAlgo\Events\Events.mqh>
#include <LuxAlgo\Adapter\DrawingAdapter.mqh>
#include <EventEngine\EventEngine.mqh>
#include <DrawingEngine\DrawingEngine.mqh>

class CLuxAlgoRuntime
{
private:
   CEventEngine           m_eventEngine;
   CDrawingEngine         m_drawingEngine;
   SLuxAlgoTimeframeState m_state;
   CLuxAlgoEvents         m_events;
   CLuxAlgoDrawingAdapter m_drawing;
   string                 m_symbol;
   bool                   m_initialized;

public:
   CLuxAlgoRuntime()
   {
      m_initialized = false;
   }

   bool Initialize(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const string drawingPrefix)
   {
      if(m_initialized)
      {
         Print("LuxAlgoRuntime: runtime is already initialized");
         return false;
      }

      if(StringLen(symbol) == 0)
      {
         Print("LuxAlgoRuntime: symbol cannot be empty");
         return false;
      }

      if(!LuxAlgoTimeframeManagerInitialize(m_state.context, timeframe))
         return false;

      if(!m_events.Initialize(GetPointer(m_eventEngine)))
         return false;

      if(!m_drawing.Initialize(
            GetPointer(m_drawingEngine), drawingPrefix))
         return false;

      m_symbol = symbol;
      m_initialized = true;
      if(Reset())
         return true;

      if(!m_drawing.Clear())
         Print("LuxAlgoRuntime: unable to clean up after initialization failure");
      m_events.Clear();
      LuxAlgoStructureEngineReset(m_state);
      m_symbol = "";
      m_initialized = false;
      return false;
   }

   bool Reset()
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot reset before initialization");
         return false;
      }

      LuxAlgoStructureEngineReset(m_state);
      m_events.Clear();
      if(!m_drawing.Clear())
      {
         Print("LuxAlgoRuntime: unable to clear drawings during reset");
         return false;
      }

      return true;
   }

   bool ProcessBar(
      const int index,
      const int ratesTotal,
      const int swingLength,
      const int internalLength,
      const datetime &time[],
      const double &high[],
      const double &low[],
      const double &close[],
      const bool showSwing,
      const bool showInternal,
      const bool presentOnly,
      const int swingWidth,
      const int swingFontSize,
      const int internalFontSize,
      int &swingBias,
      int &internalBias)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot process bars before initialization");
         return false;
      }

      SLuxAlgoStructureEvent events[];
      if(!LuxAlgoStructureEngineStep(
            m_state, index, ratesTotal,
            swingLength, internalLength,
            time, high, low, close,
            swingBias, internalBias, events))
      {
         Print("LuxAlgoRuntime: structure engine failed");
         return false;
      }

      for(int eventIndex = 0; eventIndex < ArraySize(events); eventIndex++)
      {
         SEvent recordedEvent;
         if(!m_events.Record(
               events[eventIndex],
               m_symbol,
               m_state.context.timeframe,
               recordedEvent))
         {
            Print("LuxAlgoRuntime: unable to record structure event");
            return false;
         }

         if(!m_drawing.SubmitEvent(
               events[eventIndex],
               showSwing,
               showInternal,
               presentOnly,
               swingWidth,
               swingFontSize,
               internalFontSize))
            Print("LuxAlgoRuntime: unable to register structure event drawing");
      }

      return true;
   }

   bool RefreshDrawing(
      const int defaultFontSize,
      const int labelGapPx)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot refresh before initialization");
         return false;
      }

      if(!m_drawing.Refresh(defaultFontSize, labelGapPx))
      {
         Print("LuxAlgoRuntime: unable to refresh drawing engine");
         return false;
      }

      return true;
   }

   bool Deinitialize()
   {
      if(!m_initialized)
         return true;

      bool drawingsCleared = m_drawing.Clear();
      if(!drawingsCleared)
         Print("LuxAlgoRuntime: unable to clear drawings during deinitialization");

      m_events.Clear();
      LuxAlgoStructureEngineReset(m_state);
      m_symbol = "";
      m_initialized = false;
      return drawingsCleared;
   }
};

#endif
