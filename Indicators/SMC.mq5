//+------------------------------------------------------------------+
//| Independent market structure indicator                           |
//+------------------------------------------------------------------+
#property copyright "Independent Market Structure Indicator"
#property version   "2.30"
#ifndef SMC_UNIT_TEST
#property indicator_chart_window
#property indicator_buffers 2
#property indicator_plots   1
#endif

#ifndef SMC_UNIT_TEST
#property indicator_label1  "Swing Trend Bias"
#property indicator_type1   DRAW_NONE
#endif

//==================== BEGIN SMC SINGLE-FILE MODULES ========================

//==================== BEGIN MODULE: StructureTypes ========================
enum ENUM_SMC_STRUCTURE_KIND
{
   SMC_STRUCTURE_SWING = 0,
   SMC_STRUCTURE_INTERNAL
};

enum ENUM_SMC_STRUCTURE_TAG
{
   SMC_TAG_BOS = 0,
   SMC_TAG_CHOCH
};

struct SSMCPivot
{
   double currentLevel;
   double lastLevel;
   bool crossed;
   datetime barTime;
};

struct SSMCStream
{
   SSMCPivot high;
   SSMCPivot low;
   int trend;
   int leg;
   int previousLeg;
   bool legInitialized;
};

struct SSMCTimeframeContext
{
   ENUM_TIMEFRAMES timeframe;
   string label;
};

struct SSMCEngineState
{
   SSMCStream swing;
   SSMCStream internal;
   int eventSequence;
};

struct SSMCTimeframeState
{
   SSMCEngineState structure;
   SSMCTimeframeContext context;
};

struct SSMCBreak
{
   bool detected;
   bool bullish;
   datetime pivotTime;
   datetime breakTime;
   double level;
};

struct SSMCStructureEvent
{
   int id;
   string timeframe;
   ENUM_SMC_STRUCTURE_KIND type;
   ENUM_SMC_STRUCTURE_TAG tag;
   int bias;
   double level;
   datetime pivotTime;
   datetime breakTime;
};

//==================== BEGIN MODULE: PivotDetector ========================
#define SMC_BULLISH_LEG 1
#define SMC_BEARISH_LEG 0

double SMCMaxHigh(
   const double &high[],
   int startIndex,
   int count,
   int ratesTotal)
{
   if(count <= 0 || startIndex < 0 || startIndex >= ratesTotal)
      return -DBL_MAX;
   int endIndex = MathMin(ratesTotal - 1, startIndex + count - 1);
   double value = high[startIndex];
   for(int i = startIndex + 1; i <= endIndex; i++)
      if(high[i] > value)
         value = high[i];
   return value;
}

double SMCMinLow(
   const double &low[],
   int startIndex,
   int count,
   int ratesTotal)
{
   if(count <= 0 || startIndex < 0 || startIndex >= ratesTotal)
      return DBL_MAX;
   int endIndex = MathMin(ratesTotal - 1, startIndex + count - 1);
   double value = low[startIndex];
   for(int i = startIndex + 1; i <= endIndex; i++)
      if(low[i] < value)
         value = low[i];
   return value;
}

int SMCCalculateLeg(
   int size,
   int index,
   const double &high[],
   const double &low[],
   int ratesTotal,
   int &leg)
{
   if(size < 1 || index < 0 || index + size >= ratesTotal)
      return leg;

   double highestAfter =
      SMCMaxHigh(high, index, size, ratesTotal);
   double lowestAfter =
      SMCMinLow(low, index, size, ratesTotal);

   if(high[index + size] > highestAfter)
      leg = SMC_BEARISH_LEG;
   else if(low[index + size] < lowestAfter)
      leg = SMC_BULLISH_LEG;
   return leg;
}

void SMCStepPivot(
   SSMCStream &stream,
   int size,
   int index,
   const datetime &time[],
   const double &high[],
   const double &low[],
   int ratesTotal)
{
   if(size < 1 || index < 0 || index + size >= ratesTotal)
      return;

   int currentLeg = SMCCalculateLeg(
      size, index, high, low, ratesTotal, stream.leg);
   if(!stream.legInitialized)
   {
      stream.previousLeg = currentLeg;
      stream.legInitialized = true;
      return;
   }

   int delta = currentLeg - stream.previousLeg;
   stream.previousLeg = currentLeg;
   if(delta == 1)
   {
      stream.low.lastLevel = stream.low.currentLevel;
      stream.low.currentLevel = low[index + size];
      stream.low.crossed = false;
      stream.low.barTime = time[index + size];
   }
   else if(delta == -1)
   {
      stream.high.lastLevel = stream.high.currentLevel;
      stream.high.currentLevel = high[index + size];
      stream.high.crossed = false;
      stream.high.barTime = time[index + size];
   }
}

//==================== BEGIN MODULE: BreakDetector ========================
void SMCResetBreak(SSMCBreak &breakSignal, bool bullish)
{
   breakSignal.detected = false;
   breakSignal.bullish = bullish;
   breakSignal.pivotTime = 0;
   breakSignal.breakTime = 0;
   breakSignal.level = 0.0;
}

void SMCDetectBreaks(
   const SSMCStream &stream,
   const SSMCStream &swing,
   bool isInternal,
   int index,
   const datetime &time[],
   const double &close[],
   int ratesTotal,
   SSMCBreak &bullishBreak,
   SSMCBreak &bearishBreak)
{
   SMCResetBreak(bullishBreak, true);
   SMCResetBreak(bearishBreak, false);
   if(index < 0 || index + 1 >= ratesTotal)
      return;

   bool extraBull =
      !isInternal ||
      stream.high.currentLevel != swing.high.currentLevel;
   if(stream.high.currentLevel > 0.0 &&
      !stream.high.crossed &&
      extraBull &&
      close[index + 1] <= stream.high.currentLevel &&
      close[index] > stream.high.currentLevel)
   {
      bullishBreak.detected = true;
      bullishBreak.pivotTime = stream.high.barTime;
      bullishBreak.breakTime = time[index];
      bullishBreak.level = stream.high.currentLevel;
   }

   bool extraBear =
      !isInternal ||
      stream.low.currentLevel != swing.low.currentLevel;
   if(stream.low.currentLevel > 0.0 &&
      !stream.low.crossed &&
      extraBear &&
      close[index + 1] >= stream.low.currentLevel &&
      close[index] < stream.low.currentLevel)
   {
      bearishBreak.detected = true;
      bearishBreak.pivotTime = stream.low.barTime;
      bearishBreak.breakTime = time[index];
      bearishBreak.level = stream.low.currentLevel;
   }
}

//==================== BEGIN MODULE: TrendClassifier ========================
ENUM_SMC_STRUCTURE_TAG SMCClassifyTrend(
   int previousTrend,
   int newBias)
{
   return previousTrend == -newBias
          ? SMC_TAG_CHOCH
          : SMC_TAG_BOS;
}

//==================== BEGIN MODULE: TimeframeManager ========================
bool SMCTimeframeManagerInitialize(
   SSMCTimeframeContext &context,
   ENUM_TIMEFRAMES timeframe)
{
   context.timeframe = timeframe;
   context.label = EnumToString(timeframe);
   StringReplace(context.label, "PERIOD_", "");
   if(StringLen(context.label) == 0)
   {
      Print("SMCTimeframeManager: unable to identify timeframe");
      return false;
   }
   return true;
}

//==================== BEGIN MODULE: StandaloneDrawing ========================
string SMCObjectName(
   const string prefix,
   const string stem)
{
   return prefix + stem;
}

bool SMCClearObjects(const string prefix)
{
   ObjectsDeleteAll(0, prefix);
   return true;
}

bool SMCSubmitStructureEvent(
   const string prefix,
   const SSMCStructureEvent &event,
   const bool showSwing,
   const bool showInternal,
   const bool presentOnly,
   const int swingWidth,
   const int swingFontSize,
   const int internalFontSize)
{
   bool isInternal = event.type == SMC_STRUCTURE_INTERNAL;
   if(isInternal ? !showInternal : !showSwing)
      return true;

   string kind = isInternal ? "INTERNAL" : "SWING";
   string tag = event.tag == SMC_TAG_CHOCH ? "CHOCH" : "BOS";
   string stem = presentOnly
                 ? StringFormat("%s_%s_PRESENT", prefix, kind)
                 : StringFormat("%s_%s_%04d_%s", prefix,
                                kind, event.id, tag);
   color eventColor = event.bias > 0 ? C'8,153,129' : C'242,54,69';

   string lineName = stem + "_LN";
   if(ObjectFind(0, lineName) >= 0)
      ObjectDelete(0, lineName);
   if(!ObjectCreate(0, lineName, OBJ_TREND, 0,
                    event.pivotTime, event.level,
                    event.breakTime, event.level))
      return false;
   ObjectSetInteger(0, lineName, OBJPROP_COLOR, eventColor);
   ObjectSetInteger(0, lineName, OBJPROP_STYLE,
                    isInternal ? STYLE_DOT : STYLE_SOLID);
   ObjectSetInteger(0, lineName, OBJPROP_WIDTH,
                    isInternal ? 1 : MathMax(1, MathMin(3, swingWidth)));
   ObjectSetInteger(0, lineName, OBJPROP_BACK, true);
   ObjectSetInteger(0, lineName, OBJPROP_RAY_RIGHT, false);

   datetime midpoint = event.pivotTime +
      (datetime)((event.breakTime - event.pivotTime) / 2);
   string labelName = stem + "_TX";
   if(ObjectFind(0, labelName) >= 0)
      ObjectDelete(0, labelName);
   if(!ObjectCreate(0, labelName, OBJ_TEXT, 0, midpoint, event.level))
      return false;
   ObjectSetString(0, labelName, OBJPROP_TEXT, " " + tag + " ");
   ObjectSetInteger(0, labelName, OBJPROP_COLOR, eventColor);
   ObjectSetString(0, labelName, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE,
                    isInternal ? internalFontSize : swingFontSize);
   ObjectSetInteger(0, labelName, OBJPROP_ANCHOR,
                    event.bias > 0 ? ANCHOR_LOWER : ANCHOR_UPPER);
   return true;
}

//==================== BEGIN MODULE: StructureEngine ========================
void SMCStructureEngineReset(
   SSMCTimeframeState &state)
{
   ZeroMemory(state.structure);
}

bool SMCAppendStructureEvent(
   const SSMCStructureEvent &event,
   SSMCStructureEvent &events[])
{
   int size = ArraySize(events);
   if(ArrayResize(events, size + 1) != size + 1)
   {
      Print("SMCStructureEngine: unable to allocate event batch");
      return false;
   }
   events[size] = event;
   return true;
}

bool SMCApplyBreak(
   SSMCStream &stream,
   ENUM_SMC_STRUCTURE_KIND type,
   const string timeframe,
   int &eventSequence,
   const SSMCBreak &breakSignal,
   SSMCStructureEvent &events[])
{
   if(!breakSignal.detected)
      return true;

   int previousTrend = stream.trend;
   int newBias = breakSignal.bullish ? 1 : -1;
   if(breakSignal.bullish)
      stream.high.crossed = true;
   else
      stream.low.crossed = true;
   stream.trend = newBias;

   ENUM_SMC_STRUCTURE_TAG tag =
      SMCClassifyTrend(previousTrend, newBias);
   SSMCStructureEvent event;
   if(breakSignal.pivotTime <= 0 ||
      breakSignal.breakTime <= 0 ||
      timeframe == "")
      return true;

   eventSequence++;
   event.id = eventSequence;
   event.timeframe = timeframe;
   event.type = type;
   event.tag = tag;
   event.bias = newBias;
   event.level = breakSignal.level;
   event.pivotTime = breakSignal.pivotTime;
   event.breakTime = breakSignal.breakTime;
   return SMCAppendStructureEvent(event, events);
}

bool SMCApplyBreaks(
   SSMCStream &stream,
   ENUM_SMC_STRUCTURE_KIND type,
   const string timeframe,
   int &eventSequence,
   const SSMCBreak &bullishBreak,
   const SSMCBreak &bearishBreak,
   SSMCStructureEvent &events[])
{
   if(!SMCApplyBreak(
         stream, type, timeframe, eventSequence, bullishBreak, events))
      return false;
   return SMCApplyBreak(
      stream, type, timeframe, eventSequence, bearishBreak, events);
}

bool SMCStructureEngineStep(
   SSMCTimeframeState &state,
   int index,
   int ratesTotal,
   int swingLength,
   int internalLength,
   const datetime &time[],
   const double &high[],
   const double &low[],
   const double &close[],
   int &swingBias,
   int &internalBias,
   SSMCStructureEvent &events[])
{
   if(ArrayResize(events, 0) != 0)
   {
      Print("SMCStructureEngine: unable to clear event batch");
      return false;
   }

   SMCStepPivot(
      state.structure.swing,
      swingLength, index, time, high, low, ratesTotal);
   SMCStepPivot(
      state.structure.internal,
      internalLength, index, time, high, low, ratesTotal);

   SSMCBreak swingBullish, swingBearish;
   SMCDetectBreaks(
      state.structure.swing, state.structure.swing, false,
      index, time, close, ratesTotal,
      swingBullish, swingBearish);
   if(!SMCApplyBreaks(
         state.structure.swing,
         SMC_STRUCTURE_SWING,
         state.context.label,
         state.structure.eventSequence,
         swingBullish, swingBearish, events))
      return false;

   SSMCBreak internalBullish, internalBearish;
   SMCDetectBreaks(
      state.structure.internal, state.structure.swing, true,
      index, time, close, ratesTotal,
      internalBullish, internalBearish);
   if(!SMCApplyBreaks(
         state.structure.internal,
         SMC_STRUCTURE_INTERNAL,
         state.context.label,
         state.structure.eventSequence,
         internalBullish, internalBearish, events))
      return false;

   swingBias = state.structure.swing.trend;
   internalBias = state.structure.internal.trend;
   return true;
}

//==================== BEGIN MODULE: StandaloneRuntime ========================
class CSMCRuntime
{
private:
   SSMCTimeframeState m_state;
   SSMCStructureEvent m_pendingEvents[];
   SSMCStructureEvent m_historicalEvents[];
   string m_drawingPrefix;
   bool m_initialized;
   bool m_renderAllHistorical;
   int m_historicalEventLimit;

public:
   CSMCRuntime()
   {
      m_initialized=false;
      m_drawingPrefix="SMC_";
      m_renderAllHistorical=false;
      m_historicalEventLimit=50;
   }

   bool Initialize(const string symbol,
                   const ENUM_TIMEFRAMES timeframe,
                   const string drawingPrefix)
   {
      if(m_initialized)
         return false;
      if(StringLen(symbol)==0)
         return false;
      if(!SMCTimeframeManagerInitialize(m_state.context,timeframe))
         return false;
      m_drawingPrefix=drawingPrefix;
      m_initialized=true;
      return Reset();
   }

   bool Reset()
   {
      if(!m_initialized)
         return false;
      SMCStructureEngineReset(m_state);
      ArrayResize(m_pendingEvents,0);
      ArrayResize(m_historicalEvents,0);
      m_renderAllHistorical=true;
      return SMCClearObjects(m_drawingPrefix);
   }

   void SetHistoricalLimits(const int eventLimit)
   {
      m_historicalEventLimit = MathMax(10, MathMin(500, eventLimit));
   }

   bool ProcessBar(const int index,
                   const int ratesTotal,
                   const int swingLength,
                   const int internalLength,
                   const datetime &time[],
                   const double &high[],
                   const double &low[],
                   const double &close[],
                   int &swingBias,
                   int &internalBias)
   {
      if(!m_initialized)
         return false;

      SSMCStructureEvent events[];
      bool ok=SMCStructureEngineStep(m_state,index,ratesTotal,
         swingLength,internalLength,time,high,low,close,
         swingBias,internalBias,events);
      if(!ok)
         return false;

      for(int i=0;i<ArraySize(events);i++)
      {
         int pendingSize=ArraySize(m_pendingEvents);
         if(ArrayResize(m_pendingEvents,pendingSize+1)!=pendingSize+1)
            return false;
         m_pendingEvents[pendingSize]=events[i];

         int historicalSize=ArraySize(m_historicalEvents);
         if(historicalSize>=m_historicalEventLimit)
         {
            SSMCStructureEvent oldest=m_historicalEvents[0];
            string kind=oldest.type==SMC_STRUCTURE_INTERNAL
                        ? "INTERNAL" : "SWING";
            string tag=oldest.tag==SMC_TAG_CHOCH ? "CHOCH" : "BOS";
            string stem=StringFormat("%s_%s_%04d_%s",m_drawingPrefix,
                                    kind,oldest.id,tag);
            ObjectDelete(0,stem+"_LN");
            ObjectDelete(0,stem+"_TX");
            for(int j=0;j<historicalSize-1;j++)
               m_historicalEvents[j]=m_historicalEvents[j+1];
            m_historicalEvents[historicalSize-1]=events[i];
         }
         else
         {
            if(ArrayResize(m_historicalEvents,historicalSize+1)!=historicalSize+1)
               return false;
            m_historicalEvents[historicalSize]=events[i];
         }
      }
      return true;
   }

   bool RefreshEvents(const bool showSwing,
                      const bool showInternal,
                      const bool presentOnly,
                      const int swingWidth,
                      const int swingFontSize,
                      const int internalFontSize)
   {
      if(!m_initialized)
         return false;
      int pendingCount=ArraySize(m_pendingEvents);
      if(presentOnly)
      {
         for(int i=0;i<pendingCount;i++)
         {
            if(!SMCSubmitStructureEvent(m_drawingPrefix,m_pendingEvents[i],
                  showSwing,showInternal,true,
                  swingWidth,swingFontSize,internalFontSize))
               return false;
         }
      }
      else
      {
         int eventCount=ArraySize(m_historicalEvents);
         int startIndex=m_renderAllHistorical
                        ? MathMax(0,eventCount-m_historicalEventLimit)
                        : pendingCount>0 ? 0 : eventCount;
         if(m_renderAllHistorical)
         {
            for(int i=startIndex;i<eventCount;i++)
            {
               if(!SMCSubmitStructureEvent(m_drawingPrefix,
                     m_historicalEvents[i],
                     showSwing,showInternal,false,
                     swingWidth,swingFontSize,internalFontSize))
                  return false;
            }
         }
         else
         {
            for(int i=0;i<pendingCount;i++)
            {
               if(!SMCSubmitStructureEvent(m_drawingPrefix,
                     m_pendingEvents[i],
                     showSwing,showInternal,false,
                     swingWidth,swingFontSize,internalFontSize))
                  return false;
            }
         }

      }
      m_renderAllHistorical=false;
      return ArrayResize(m_pendingEvents,0)==0;
   }
   bool RefreshDrawing(const int defaultFontSize,
                       const int labelGapPx)
   {
      ChartRedraw(0);
      return m_initialized;
   }

   bool Deinitialize()
   {
      if(!m_initialized)
         return true;
      bool cleared=SMCClearObjects(m_drawingPrefix);
      SMCStructureEngineReset(m_state);
      ArrayResize(m_pendingEvents,0);
      ArrayResize(m_historicalEvents,0);
      m_initialized=false;
      return cleared;
   }

};

enum ENUM_MARKET_STRUCTURE_DISPLAY_MODE
{
   HISTORICAL,
   PRESENT
};

input int  InpSwingLength      = 50;    // Swing Length (bars)
input int  InpInternalLength   = 5;     // Internal Length (bars)
input bool InpShowSwing        = true;  // Show Swing BOS / CHoCH
input bool InpShowInternal     = true; // Show Internal BOS / CHoCH
input int  InpSwingWidth       = 1;     // Swing Line Width (1-3)
input int  InpSwingFontSize    = 8;     // Swing BOS / CHoCH Font Size
input int  InpInternalFontSize = 7;     // Internal BOS / CHoCH Font Size
input ENUM_MARKET_STRUCTURE_DISPLAY_MODE InpDisplayMode = HISTORICAL; // HISTORICAL / PRESENT
input int  InpMaxHistoricalEvents = 50; // Max historical BOS/CHoCH objects
input int  InpMaxFullRecalcBars = 5000; // Limit full recalculation work

#ifndef SMC_UNIT_TEST
double SwingBiasBuffer[];
double InternalBiasBuffer[];

CSMCRuntime g_smcRuntime;

int OnInit()
{
   IndicatorSetString(INDICATOR_SHORTNAME, "Market Structure");
   SetIndexBuffer(0, SwingBiasBuffer, INDICATOR_DATA);
   SetIndexBuffer(1, InternalBiasBuffer, INDICATOR_DATA);
   g_smcRuntime.SetHistoricalLimits(InpMaxHistoricalEvents);
   string drawingPrefix =
      "SMC_" + EnumToString((ENUM_TIMEFRAMES)_Period);
   StringReplace(drawingPrefix, "PERIOD_", "");
   drawingPrefix += "_";
   if(!g_smcRuntime.Initialize(
         _Symbol, (ENUM_TIMEFRAMES)_Period, drawingPrefix))
      return INIT_FAILED;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(!g_smcRuntime.Deinitialize())
      Print("SMC: runtime deinitialization failed");
}

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   int need = MathMax(
      InpSwingLength, InpInternalLength) + 3;
   if(rates_total <= need)
   {
      return 0;
   }

   ArraySetAsSeries(time, true);
   ArraySetAsSeries(open, true);
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   ArraySetAsSeries(SwingBiasBuffer, true);
   ArraySetAsSeries(InternalBiasBuffer, true);

   bool fullRecalculation =
      prev_calculated <= 0 || prev_calculated > rates_total;
   int startIndex;
   if(fullRecalculation)
   {
      if(!g_smcRuntime.Reset())
         return 0;
      startIndex = rates_total - 2;
      int maxRecalc = MathMax(500,
         MathMin(50000, InpMaxFullRecalcBars));
      startIndex = MathMin(startIndex, maxRecalc - 1);
   }
   else
   {
      startIndex =
         MathMin(rates_total - prev_calculated + 1, rates_total - 2);
      if(startIndex < 0)
         startIndex = 0;
   }

   bool presentOnly = InpDisplayMode == PRESENT;
   for(int index = startIndex; index >= 0; index--)
   {
      int swingBias = 0;
      int internalBias = 0;
      if(!g_smcRuntime.ProcessBar(
            index, rates_total,
            InpSwingLength, InpInternalLength,
            time, high, low, close,
            swingBias, internalBias))
      {
         return 0;
      }

      SwingBiasBuffer[index] = (double)swingBias;
      InternalBiasBuffer[index] = (double)internalBias;
   }

   bool eventsSubmitted = g_smcRuntime.RefreshEvents(
      InpShowSwing, InpShowInternal, presentOnly,
      InpSwingWidth, InpSwingFontSize, InpInternalFontSize);
   if(!eventsSubmitted)
      Print("MarketStructure: unable to register structure drawings");
   g_smcRuntime.RefreshDrawing(InpSwingFontSize, 6);
   return rates_total;
}
#endif
