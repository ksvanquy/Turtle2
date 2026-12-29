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
   SLuxAlgoZone           m_zones[];
   SLuxAlgoEqualLevel     m_equalLevels[];
   SLuxAlgoStructureEvent m_pendingEvents[];
   string                 m_symbol;
   bool                   m_initialized;
   bool                   m_zoneSummaryLogged;
   bool                   m_equalDisplayInitialized;
   bool                   m_equalDisplayEnabled;
   bool                   m_equalPresentOnly;
   bool                   m_showFvg;
   bool                   m_showOb;
   bool                   m_showSwingOb;
   ulong                  m_diagStructureUs;
   ulong                  m_diagEventRecordUs;
   ulong                  m_diagEventDrawingUs;
   ulong                  m_diagZoneDrawingUs;
   int                    m_diagBarsProcessed;

public:
   CLuxAlgoRuntime()
   {
      m_initialized = false;
      m_zoneSummaryLogged = false;
      m_equalDisplayInitialized = false;
      m_equalDisplayEnabled = false;
      m_equalPresentOnly = false;
      m_showFvg = false;
      m_showOb = false;
      m_showSwingOb = false;
      ResetDiagnostics();
   }

   void ResetDiagnostics()
   {
      m_diagStructureUs = 0;
      m_diagEventRecordUs = 0;
      m_diagEventDrawingUs = 0;
      m_diagZoneDrawingUs = 0;
      m_diagBarsProcessed = 0;
   }

   void LogDiagnostics(
      const int ratesTotal,
      const int prevCalculated,
      const int startIndex,
      const bool seriesInfoRead,
      const bool seriesSynchronized,
      const int seriesInfoError,
      const ulong calculationUs,
      const ulong refreshUs,
      const bool zonesSubmitted,
      const bool refreshSucceeded)
   {
      PrintFormat(
         "LuxAlgoDiagnostics: symbol=%s timeframe=%s chartId=%I64d syncRead=%d synchronized=%d syncError=%d rates=%d prev=%d start=%d processed=%d calculationMs=%.3f structureMs=%.3f eventRecordMs=%.3f eventDrawingMs=%.3f zoneDrawingMs=%.3f refreshMs=%.3f zoneDrawOk=%d refreshOk=%d events=%d zones=%d objects=%d",
         m_symbol,
         m_state.context.label,
         ChartID(),
         seriesInfoRead,
         seriesSynchronized,
         seriesInfoError,
         ratesTotal,
         prevCalculated,
         startIndex,
         m_diagBarsProcessed,
         (double)calculationUs / 1000.0,
         (double)m_diagStructureUs / 1000.0,
         (double)m_diagEventRecordUs / 1000.0,
         (double)m_diagEventDrawingUs / 1000.0,
         (double)m_diagZoneDrawingUs / 1000.0,
         (double)refreshUs / 1000.0,
         zonesSubmitted,
         refreshSucceeded,
         m_events.Count(),
         ArraySize(m_zones),
         m_drawingEngine.CreatedObjectCount());
   }

   void LogCalculationComplete(
      const int ratesTotal,
      const int prevCalculated,
      const int startIndex,
      const ulong calculationUs,
      const bool zonesSubmitted)
   {
      PrintFormat(
         "LuxAlgoDiagnostics: calculation-complete symbol=%s timeframe=%s rates=%d prev=%d start=%d processed=%d calculationMs=%.3f structureMs=%.3f eventRecordMs=%.3f eventDrawingMs=%.3f zoneDrawingMs=%.3f zoneDrawOk=%d events=%d zones=%d",
         m_symbol,
         m_state.context.label,
         ratesTotal,
         prevCalculated,
         startIndex,
         m_diagBarsProcessed,
         (double)calculationUs / 1000.0,
         (double)m_diagStructureUs / 1000.0,
         (double)m_diagEventRecordUs / 1000.0,
         (double)m_diagEventDrawingUs / 1000.0,
         (double)m_diagZoneDrawingUs / 1000.0,
         zonesSubmitted,
         m_events.Count(),
         ArraySize(m_zones));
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
      ArrayResize(m_zones, 0);
      ArrayResize(m_equalLevels, 0);
      ArrayResize(m_pendingEvents, 0);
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
      ArrayResize(m_zones, 0);
      ArrayResize(m_equalLevels, 0);
      ArrayResize(m_pendingEvents, 0);
      m_events.Clear();
      m_zoneSummaryLogged = false;
      m_equalDisplayInitialized = false;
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
      const int equalPivotLength,
      const double equalTolerance,
      const int fvgExtendBars,
      const datetime &time[],
      const double &high[],
      const double &low[],
      const double &close[],
      int &swingBias,
      int &internalBias)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot process bars before initialization");
         return false;
      }
      m_diagBarsProcessed++;

      SLuxAlgoStructureEvent events[];
      SLuxAlgoEqualLevel equalLevels[];
      SLuxAlgoZone newZones[];
      ulong phaseStart = GetMicrosecondCount();
      bool structureSucceeded = LuxAlgoStructureEngineStep(
            m_state, index, ratesTotal,
            swingLength, internalLength,
            equalPivotLength, equalTolerance, fvgExtendBars,
            time, high, low, close,
            swingBias, internalBias, events,
            equalLevels, m_zones, newZones);
      m_diagStructureUs += GetMicrosecondCount() - phaseStart;
      if(!structureSucceeded)
      {
         Print("LuxAlgoRuntime: structure engine failed");
         return false;
      }

      for(int equalIndex = 0;
          equalIndex < ArraySize(equalLevels);
          equalIndex++)
      {
         if(!LuxAlgoAppendEqualLevel(
               equalLevels[equalIndex], m_equalLevels))
            return false;
      }

      for(int eventIndex = 0; eventIndex < ArraySize(events); eventIndex++)
      {
         SEvent recordedEvent;
         phaseStart = GetMicrosecondCount();
         bool eventRecorded = m_events.Record(
               events[eventIndex],
               m_symbol,
               m_state.context.timeframe,
               recordedEvent);
         m_diagEventRecordUs += GetMicrosecondCount() - phaseStart;
         if(!eventRecorded)
         {
            Print("LuxAlgoRuntime: unable to record structure event");
            return false;
         }

         int pendingSize = ArraySize(m_pendingEvents);
         if(ArrayResize(m_pendingEvents, pendingSize + 1) != pendingSize + 1)
         {
            Print("LuxAlgoRuntime: unable to queue structure event drawing");
            return false;
         }
         m_pendingEvents[pendingSize] = events[eventIndex];
      }

      return true;
   }

   bool RefreshEvents(
      const bool showSwing,
      const bool showInternal,
      const bool presentOnly,
      const int swingWidth,
      const int swingFontSize,
      const int internalFontSize)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot refresh events before initialization");
         return false;
      }

      for(int i = 0; i < ArraySize(m_pendingEvents); i++)
      {
         ulong phaseStart = GetMicrosecondCount();
         bool submitted = m_drawing.SubmitEvent(
            m_pendingEvents[i], showSwing, showInternal, presentOnly,
            swingWidth, swingFontSize, internalFontSize);
         m_diagEventDrawingUs += GetMicrosecondCount() - phaseStart;
         if(!submitted)
         {
            Print("LuxAlgoRuntime: unable to register structure event drawing");
            return false;
         }
      }
      if(ArrayResize(m_pendingEvents, 0) != 0)
      {
         Print("LuxAlgoRuntime: unable to clear pending structure drawings");
         return false;
      }
      return true;
   }

   bool RefreshEqualLevels(
      const bool showEqualHighLows,
      const bool presentOnly,
      const int equalFontSize)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot refresh equal levels before initialization");
         return false;
      }
      string timeframe = m_state.context.label;
      bool displayModeChanged =
         m_equalDisplayInitialized &&
         m_equalDisplayEnabled &&
         showEqualHighLows &&
         m_equalPresentOnly != presentOnly;
      bool displayDisabled =
         m_equalDisplayInitialized &&
         m_equalDisplayEnabled &&
         !showEqualHighLows;
      if((displayModeChanged || displayDisabled) &&
         !m_drawing.RemoveEqualLevels(timeframe))
         return false;
      m_equalDisplayInitialized = true;
      m_equalDisplayEnabled = showEqualHighLows;
      m_equalPresentOnly = presentOnly;
      if(!showEqualHighLows)
         return true;

      if(presentOnly)
      {
         int latestHigh = -1;
         int latestLow = -1;
         for(int i = 0; i < ArraySize(m_equalLevels); i++)
         {
            if(m_equalLevels[i].isHigh)
               latestHigh = i;
            else
               latestLow = i;
         }
         if(latestHigh >= 0 &&
            !m_drawing.SubmitEqualLevel(
               m_equalLevels[latestHigh],
               m_state.context.label, true, equalFontSize))
            return false;
         if(latestLow >= 0 &&
            !m_drawing.SubmitEqualLevel(
               m_equalLevels[latestLow],
               m_state.context.label, true, equalFontSize))
            return false;
         return true;
      }

      for(int i = 0; i < ArraySize(m_equalLevels); i++)
      {
         if(!m_drawing.SubmitEqualLevel(
               m_equalLevels[i], m_state.context.label, false, equalFontSize))
            return false;
      }
      return true;
   }

   bool RefreshZones(
      const bool showFvg,
      const bool showOb,
      const bool showSwingOb,
      const bool presentOnly,
      const int internalObCount,
      const int swingObCount)
   {
      if(!m_initialized)
      {
         Print("LuxAlgoRuntime: cannot refresh zones before initialization");
         return false;
      }

      m_showFvg = showFvg;
      m_showOb = showOb;
      m_showSwingOb = showSwingOb;
      ulong phaseStart = GetMicrosecondCount();
      bool zonesSubmitted = m_drawing.SubmitZones(
            m_zones, m_symbol, m_state.context.timeframe,
            showFvg, showOb, showSwingOb, presentOnly,
            internalObCount, swingObCount);
      m_diagZoneDrawingUs += GetMicrosecondCount() - phaseStart;
      if(!zonesSubmitted)
         Print("LuxAlgoRuntime: unable to register LuxAlgo zone drawings");
      return zonesSubmitted;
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

      bool redraw = m_drawingEngine.IsDirty();
      if(!m_drawing.Refresh(defaultFontSize, labelGapPx))
      {
         Print("LuxAlgoRuntime: unable to refresh drawing engine");
         return false;
      }
      if(redraw)
         ChartRedraw(0);

      if(!m_zoneSummaryLogged)
      {
         int activeFvg = 0;
         int activeInternalOb = 0;
         int activeSwingOb = 0;
         for(int i = 0; i < ArraySize(m_zones); i++)
         {
            if(m_zones[i].mitigated)
               continue;
            if(m_zones[i].kind == LUXALGO_ZONE_FVG)
               activeFvg++;
            else if(m_zones[i].structureType ==
                    LUXALGO_STRUCTURE_INTERNAL)
               activeInternalOb++;
            else
               activeSwingOb++;
         }
         PrintFormat(
            "LuxAlgoRuntime: drawing summary showFVG=%d showOB=%d showSwingOB=%d events=%d activeFVG=%d activeInternalOB=%d activeSwingOB=%d createdObjects=%d",
            m_showFvg,
            m_showOb,
            m_showSwingOb,
            m_events.Count(),
            activeFvg,
            activeInternalOb,
            activeSwingOb,
            m_drawingEngine.CreatedObjectCount());
         m_zoneSummaryLogged = true;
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
      ArrayResize(m_zones, 0);
      ArrayResize(m_equalLevels, 0);
      ArrayResize(m_pendingEvents, 0);
      m_symbol = "";
      m_initialized = false;
      return drawingsCleared;
   }
};

#endif
