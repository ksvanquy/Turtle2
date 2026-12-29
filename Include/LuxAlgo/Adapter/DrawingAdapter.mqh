#ifndef LUXALGO_DRAWING_ADAPTER_MQH
#define LUXALGO_DRAWING_ADAPTER_MQH

#include <DrawingEngine\DrawingEngine.mqh>
#include <LuxAlgo\Domain\StructureTypes.mqh>

class CLuxAlgoDrawingAdapter
{
private:
   CDrawingEngine *m_engine;

   bool EngineAvailable() const
   {
      if(CheckPointer(m_engine) == POINTER_DYNAMIC ||
         CheckPointer(m_engine) == POINTER_AUTOMATIC)
         return true;

      Print("LuxAlgoDrawingAdapter: DrawingEngine is not initialized");
      return false;
   }

   string StructureName(const ENUM_LUXALGO_STRUCTURE_KIND type) const
   {
      return type == LUXALGO_STRUCTURE_INTERNAL ? "INTERNAL" : "SWING";
   }

   string TagName(const ENUM_LUXALGO_STRUCTURE_TAG tag) const
   {
      return tag == LUXALGO_TAG_CHOCH ? "CHoCH" : "BOS";
   }

public:
   CLuxAlgoDrawingAdapter()
   {
      m_engine = NULL;
   }

   bool Initialize(CDrawingEngine *engine, const string prefix)
   {
      if(CheckPointer(engine) != POINTER_DYNAMIC &&
         CheckPointer(engine) != POINTER_AUTOMATIC)
      {
         Print("LuxAlgoDrawingAdapter: invalid DrawingEngine dependency");
         return false;
      }

      m_engine = engine;
      return m_engine.Initialize(prefix);
   }

   bool Clear()
   {
      if(!EngineAvailable())
         return false;
      return m_engine.Clear();
   }

   bool Refresh(const int defaultFontSize, const int labelGapPx)
   {
      if(!EngineAvailable())
         return false;
      return m_engine.Refresh(defaultFontSize, labelGapPx);
   }

   bool SubmitEvent(
      const SLuxAlgoStructureEvent &event,
      const bool showSwing,
      const bool showInternal,
      const bool presentOnly,
      const int swingWidth,
      const int swingFontSize,
      const int internalFontSize)
   {
      if(!EngineAvailable())
         return false;

      bool isInternal = event.type == LUXALGO_STRUCTURE_INTERNAL;
      if(isInternal ? !showInternal : !showSwing)
         return true;

      if(presentOnly && !m_engine.Clear())
         return false;

      string stem = StringFormat(
         "%s_%s_%04d_%s",
         event.timeframe,
         StructureName(event.type),
         event.id,
         TagName(event.tag));
      color eventColor = event.bias > 0 ? C'8,153,129' : C'242,54,69';

      MT5DrawingRequest line;
      MT5DrawingRequestInit(
         line, stem + "_LN", MT5_DRAWING_LINE);
      line.time1 = event.pivotTime;
      line.price1 = event.level;
      line.time2 = event.breakTime;
      line.price2 = event.level;
      line.clr = eventColor;
      line.style = isInternal ? STYLE_DOT : STYLE_SOLID;
      line.width = isInternal
                   ? 1
                   : MathMax(1, MathMin(3, swingWidth));
      line.back = true;
      line.rayRight = false;
      if(!m_engine.Upsert(line))
         return false;

      datetime midpoint =
         event.pivotTime +
         (datetime)((event.breakTime - event.pivotTime) / 2);
      MT5DrawingRequest label;
      MT5DrawingRequestInit(
         label, stem + "_TX", MT5_DRAWING_TEXT);
      label.time1 = midpoint;
      label.price1 = event.level;
      label.text = " " + TagName(event.tag) + " ";
      label.clr = eventColor;
      label.fontName = "Arial";
      label.fontSize = isInternal ? internalFontSize : swingFontSize;
      label.anchor = event.bias > 0 ? ANCHOR_LOWER : ANCHOR_UPPER;
      label.below = event.bias < 0;
      return m_engine.Upsert(label);
   }
};

#endif
