#ifndef LUXALGO_DRAWING_ADAPTER_MQH
#define LUXALGO_DRAWING_ADAPTER_MQH

#include <DrawingEngine\DrawingEngine.mqh>
#include <LuxAlgo\Domain\StructureTypes.mqh>

class CLuxAlgoDrawingAdapter
{
private:
   CDrawingEngine *m_engine;
   bool            m_backgroundReadErrorLogged;

   bool UpsertZoneRectangle(
      const SLuxAlgoZone &zone,
      const string key,
      const double top,
      const double bottom,
      const color zoneColor,
      const ENUM_LINE_STYLE style,
      const string tooltip)
   {
      MT5DrawingRequest rectangle;
      MT5DrawingRequestInit(rectangle, key, MT5_DRAWING_RECTANGLE);
      rectangle.time1 = zone.startTime;
      rectangle.price1 = top;
      rectangle.time2 = zone.endTime;
      rectangle.price2 = bottom;
      rectangle.clr = zoneColor;
      rectangle.style = style;
      rectangle.width = zone.kind == LUXALGO_ZONE_OB ? 2 : 1;
      rectangle.filled = true;
      rectangle.back = true;
      rectangle.tooltip = tooltip;
      return m_engine.Upsert(rectangle);
   }

   bool RemoveZoneRectangle(const string key)
   {
      if(m_engine.Remove(key))
         return true;
      PrintFormat(
         "LuxAlgoDrawingAdapter: unable to remove zone %s",
         key);
      return false;
   }

   bool UpsertZoneOutline(
      const SLuxAlgoZone &zone,
      const string key,
      const double top,
      const double bottom,
      const color outlineColor,
      const string tooltip)
   {
      MT5DrawingRequest rectangle;
      MT5DrawingRequestInit(rectangle, key, MT5_DRAWING_RECTANGLE);
      rectangle.time1 = zone.startTime;
      rectangle.price1 = top;
      rectangle.time2 = zone.endTime;
      rectangle.price2 = bottom;
      rectangle.clr = outlineColor;
      rectangle.style = STYLE_SOLID;
      rectangle.width = 1;
      rectangle.filled = false;
      rectangle.back = false;
      rectangle.tooltip = tooltip;
      return m_engine.Upsert(rectangle);
   }

   color BlendColor(
      const color foreground,
      const color background,
      const int transparency) const
   {
      int opacity = 100 - MathMax(0, MathMin(100, transparency));
      uint foregroundRgb = (uint)foreground;
      uint backgroundRgb = (uint)background;
      int red =
         (int)((foregroundRgb & 0xFF) * opacity +
               (backgroundRgb & 0xFF) * (100 - opacity)) / 100;
      int green =
         (int)(((foregroundRgb >> 8) & 0xFF) * opacity +
               ((backgroundRgb >> 8) & 0xFF) * (100 - opacity)) / 100;
      int blue =
         (int)(((foregroundRgb >> 16) & 0xFF) * opacity +
               ((backgroundRgb >> 16) & 0xFF) * (100 - opacity)) / 100;
      return (color)(red | (green << 8) | (blue << 16));
   }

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
      m_backgroundReadErrorLogged = false;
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

      if(presentOnly &&
         !m_engine.RemovePrefix(
            event.timeframe + "_" + StructureName(event.type) + "_"))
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

   bool RemoveEqualLevels(const string timeframe)
   {
      if(!EngineAvailable())
         return false;
      bool removedHigh =
         m_engine.RemovePrefix(timeframe + "_EQH_");
      bool removedLow =
         m_engine.RemovePrefix(timeframe + "_EQL_");
      return removedHigh && removedLow;
   }

   bool SubmitEqualLevel(
      const SLuxAlgoEqualLevel &level,
      const string timeframe,
      const bool presentOnly,
      const int equalFontSize)
   {
      if(!EngineAvailable())
         return false;

      string typeName = level.isHigh ? "EQH" : "EQL";
      string keySuffix = presentOnly
                         ? "CURRENT"
                         : StringFormat("%04d", level.id);
      string stem = StringFormat(
         "%s_%s_%s", timeframe, typeName, keySuffix);
      color levelColor = level.isHigh
                         ? C'190,76,76'
                         : C'38,150,125';

      MT5DrawingRequest line;
      MT5DrawingRequestInit(
         line, stem + "_LN", MT5_DRAWING_LINE);
      line.time1 = level.olderPivotTime;
      line.price1 = level.level;
      line.time2 = level.newerPivotTime;
      line.price2 = level.level;
      line.clr = levelColor;
      line.style = STYLE_DOT;
      line.width = 1;
      line.back = true;
      line.rayRight = false;
      if(!m_engine.Upsert(line))
         return false;

      MT5DrawingRequest label;
      MT5DrawingRequestInit(
         label, stem + "_TX", MT5_DRAWING_TEXT);
      label.time1 = level.olderPivotTime +
         (datetime)((level.newerPivotTime - level.olderPivotTime) / 2);
      label.price1 = level.level;
      label.text = " " + typeName + " ";
      label.clr = levelColor;
      label.fontName = "Arial";
      label.fontSize = MathMax(7, MathMin(12, equalFontSize));
      label.anchor = ANCHOR_CENTER;
      label.below = !level.isHigh;
      label.back = false;
      return m_engine.Upsert(label);
   }

   bool SubmitZones(
      const SLuxAlgoZone &zones[],
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const bool showFvg,
      const bool showOb,
      const bool showSwingOb,
      const bool presentOnly,
      const int internalObCount,
      const int swingObCount)
   {
      if(!EngineAvailable())
         return false;

      int zoneCount = ArraySize(zones);
      bool selectedZones[];
      if(ArrayResize(selectedZones, zoneCount) != zoneCount)
      {
         Print("LuxAlgoDrawingAdapter: unable to allocate visible zone list");
         return false;
      }
      for(int i = 0; i < zoneCount; i++)
         selectedZones[i] = false;

      int fvgCount = 0;
      int internalCount = 0;
      int swingCount = 0;
      long chartBackgroundValue = 0;
      ResetLastError();
      if(!ChartGetInteger(
            0, CHART_COLOR_BACKGROUND, 0, chartBackgroundValue))
      {
         int error = GetLastError();
         if(!m_backgroundReadErrorLogged)
            PrintFormat(
               "LuxAlgoDrawingAdapter: background read failed symbol=%s timeframe=%s chartId=%I64d zones=%d error=%d",
               symbol, EnumToString(timeframe), ChartID(),
               zoneCount, error);
         m_backgroundReadErrorLogged = true;
         return false;
      }
      m_backgroundReadErrorLogged = false;
      color chartBackground = (color)chartBackgroundValue;
      int maxInternalOb = presentOnly
                          ? 1
                          : MathMax(1, MathMin(20, internalObCount));
      int maxSwingOb = presentOnly
                       ? 1
                       : MathMax(1, MathMin(20, swingObCount));
      for(int i = zoneCount - 1; i >= 0; i--)
      {
         if(zones[i].mitigated)
            continue;
         if(zones[i].kind == LUXALGO_ZONE_FVG)
         {
            if(showFvg && (!presentOnly || fvgCount == 0))
            {
               selectedZones[i] = true;
               fvgCount++;
            }
            continue;
         }
         if(!showOb)
            continue;

         bool isInternal =
            zones[i].structureType == LUXALGO_STRUCTURE_INTERNAL;
         if(isInternal)
         {
            if(internalCount < maxInternalOb)
            {
               selectedZones[i] = true;
               internalCount++;
            }
         }
         else if(showSwingOb &&
                 swingCount < maxSwingOb)
         {
            selectedZones[i] = true;
            swingCount++;
         }
      }

      for(int i = 0; i < ArraySize(zones); i++)
      {
         SLuxAlgoZone zone = zones[i];
         bool isFvg = zone.kind == LUXALGO_ZONE_FVG;
         string stem = StringFormat("%s_%04d", isFvg ? "FVG" : "OB", zone.id);
         bool hiddenSwingOb =
            !isFvg &&
            zone.structureType == LUXALGO_STRUCTURE_SWING &&
            !showSwingOb;
         bool shouldRemove = !selectedZones[i] || hiddenSwingOb;
         string labelKey = stem + "_LABEL";
         if(shouldRemove)
         {
            if(isFvg)
            {
               if(!RemoveZoneRectangle(stem + "_TOP") ||
                  !RemoveZoneRectangle(stem + "_BOTTOM") ||
                  !RemoveZoneRectangle(stem + "_TOP_EDGE") ||
                  !RemoveZoneRectangle(stem + "_BOTTOM_EDGE") ||
                  !RemoveZoneRectangle(labelKey))
                  return false;
            }
            else if(!RemoveZoneRectangle(stem + "_RECT") ||
                    !RemoveZoneRectangle(stem + "_EDGE") ||
                    !RemoveZoneRectangle(labelKey))
               return false;
            continue;
         }
         if(zone.startTime <= 0 || zone.endTime <= 0 ||
            zone.top <= zone.bottom)
            continue;

         color baseZoneColor;
         int transparency;
         if(isFvg)
         {
            baseZoneColor = zone.direction == LUXALGO_ZONE_BULLISH
                            ? C'0,255,104'
                            : C'255,0,8';
            transparency = 70;
         }
         else if(zone.structureType == LUXALGO_STRUCTURE_INTERNAL)
         {
            baseZoneColor = zone.direction == LUXALGO_ZONE_BULLISH
                            ? C'49,121,245'
                            : C'247,124,128';
            transparency = 80;
         }
         else
         {
            baseZoneColor = zone.direction == LUXALGO_ZONE_BULLISH
                            ? C'24,72,204'
                            : C'178,40,51';
            transparency = 80;
         }
         color zoneColor =
            BlendColor(baseZoneColor, chartBackground, transparency);

         string directionName = zone.direction == LUXALGO_ZONE_BULLISH
                                ? "BULLISH"
                                : "BEARISH";
         if(isFvg)
         {
            double midpoint = (zone.top + zone.bottom) * 0.5;
            if(!UpsertZoneRectangle(
                  zone, stem + "_TOP", zone.top, midpoint,
                  zoneColor, STYLE_SOLID, "FVG " + directionName) ||
               !UpsertZoneRectangle(
                  zone, stem + "_BOTTOM", midpoint, zone.bottom,
                  zoneColor, STYLE_SOLID, "FVG " + directionName))
            {
               PrintFormat(
                  "LuxAlgoDrawingAdapter: unable to upsert FVG zone %s",
                  stem);
               return false;
            }
         }
         else
         {
            string streamName =
               zone.structureType == LUXALGO_STRUCTURE_INTERNAL
               ? "INTERNAL"
               : "SWING";
            string key = stem + "_RECT";
            if(!UpsertZoneRectangle(
                  zone, key, zone.top, zone.bottom,
                  zoneColor, STYLE_SOLID,
                  streamName + " OB " + directionName) ||
               !UpsertZoneOutline(
                  zone, stem + "_EDGE", zone.top, zone.bottom,
                  baseZoneColor,
                  streamName + " OB " + directionName))
            {
               PrintFormat(
                  "LuxAlgoDrawingAdapter: unable to upsert OB zone %s",
                  key);
               return false;
            }
         }
      }
      return true;
   }
};

#endif
