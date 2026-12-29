//+------------------------------------------------------------------+
//| Independent market structure indicator                           |
//+------------------------------------------------------------------+
#property copyright "Independent Market Structure Indicator"
#property version   "2.30"
#property indicator_chart_window
#property indicator_buffers 2
#property indicator_plots   1

#property indicator_label1  "Swing Trend Bias"
#property indicator_type1   DRAW_NONE

#include <LuxAlgo\Runtime\LuxAlgoRuntime.mqh>

enum ENUM_MARKET_STRUCTURE_DISPLAY_MODE
{
   HISTORICAL,
   PRESENT
};

input int  InpSwingLength      = 50;    // Swing Length (bars)
input int  InpInternalLength   = 5;     // Internal Length (bars)
input bool InpShowSwing        = true;  // Show Swing BOS / CHoCH
input bool InpShowInternal     = false; // Show Internal BOS / CHoCH
input bool InpShowEqualHighLows = true; // Show Equal Highs / Lows
input int  InpEqualPivotLength  = 3;    // Equal Pivot Confirmation (bars)
input double InpEqualThresholdAtr = 0.1; // Equal Level Threshold (ATR 200 multiple)
input int  InpEqualFontSize     = 8;    // Equal High/Low Label Font Size
input bool InpShowFvg          = false;  // Show Fair Value Gaps
input bool InpShowOb           = false;  // Show Order Blocks
input bool InpShowSwingOb      = false;  // Show Swing Order Blocks
input int  InpInternalObCount  = 5;     // Maximum Internal Order Blocks
input int  InpSwingObCount     = 5;     // Maximum Swing Order Blocks
input int  InpFvgExtendBars    = 20;     // FVG Extension (bars)
input int  InpSwingWidth       = 1;     // Swing Line Width (1-3)
input int  InpSwingFontSize    = 8;     // Swing BOS / CHoCH Font Size
input int  InpInternalFontSize = 7;     // Internal BOS / CHoCH Font Size
input ENUM_MARKET_STRUCTURE_DISPLAY_MODE InpDisplayMode = HISTORICAL; // HISTORICAL / PRESENT

double SwingBiasBuffer[];
double InternalBiasBuffer[];

CLuxAlgoRuntime g_luxAlgoRuntime;
int g_luxAlgoEqualAtrHandle = INVALID_HANDLE;
uint g_luxAlgoLastDiagnosticsTick = 0;
bool g_luxAlgoWaitingForBarsLogged = false;
bool g_luxAlgoWaitingForAtrLogged = false;

int OnInit()
{
   IndicatorSetString(INDICATOR_SHORTNAME, "Market Structure");
   SetIndexBuffer(0, SwingBiasBuffer, INDICATOR_DATA);
   SetIndexBuffer(1, InternalBiasBuffer, INDICATOR_DATA);
   PrintFormat(
      "LuxAlgoDiagnostics: init symbol=%s timeframe=%s chartId=%I64d",
      _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period), ChartID());
   if(!g_luxAlgoRuntime.Initialize(
         _Symbol, (ENUM_TIMEFRAMES)_Period, "SMC_"))
      return INIT_FAILED;
   ResetLastError();
   g_luxAlgoEqualAtrHandle = iATR(
      _Symbol, (ENUM_TIMEFRAMES)_Period, 200);
   if(g_luxAlgoEqualAtrHandle == INVALID_HANDLE)
   {
      PrintFormat(
         "LuxAlgo: unable to create Equal High/Low ATR handle (error %d)",
         GetLastError());
      g_luxAlgoRuntime.Deinitialize();
      return INIT_FAILED;
   }
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   PrintFormat(
      "LuxAlgoDiagnostics: deinit symbol=%s timeframe=%s chartId=%I64d reason=%d",
      _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period), ChartID(), reason);
   if(g_luxAlgoEqualAtrHandle != INVALID_HANDLE)
   {
      IndicatorRelease(g_luxAlgoEqualAtrHandle);
      g_luxAlgoEqualAtrHandle = INVALID_HANDLE;
   }
   if(!g_luxAlgoRuntime.Deinitialize())
      Print("LuxAlgo: runtime deinitialization failed");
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
   ulong calculationStarted = GetMicrosecondCount();
   long synchronizedValue = 0;
   ResetLastError();
   bool seriesInfoRead = SeriesInfoInteger(
      _Symbol, (ENUM_TIMEFRAMES)_Period,
      SERIES_SYNCHRONIZED, synchronizedValue);
   int seriesInfoError = GetLastError();
   bool seriesSynchronized = seriesInfoRead && synchronizedValue != 0;

   int need = MathMax(
      MathMax(
         MathMax(InpSwingLength, InpInternalLength),
         InpEqualPivotLength),
      200) + 3;
   if(rates_total <= need)
   {
      if(!g_luxAlgoWaitingForBarsLogged)
      {
         PrintFormat(
            "LuxAlgoDiagnostics: waiting-for-bars symbol=%s timeframe=%s chartId=%I64d syncRead=%d synchronized=%d syncError=%d rates=%d required=%d",
            _Symbol,
            EnumToString((ENUM_TIMEFRAMES)_Period),
            ChartID(),
            seriesInfoRead,
            seriesSynchronized,
            seriesInfoError,
            rates_total,
            need + 1);
         g_luxAlgoWaitingForBarsLogged = true;
      }
      return 0;
   }
   g_luxAlgoWaitingForBarsLogged = false;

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
      if(!g_luxAlgoRuntime.Reset())
         return 0;
      startIndex = rates_total - 2;
      PrintFormat(
         "LuxAlgoDiagnostics: calculation-start symbol=%s timeframe=%s chartId=%I64d syncRead=%d synchronized=%d syncError=%d rates=%d prev=%d start=%d",
         _Symbol,
         EnumToString((ENUM_TIMEFRAMES)_Period),
         ChartID(),
         seriesInfoRead,
         seriesSynchronized,
         seriesInfoError,
         rates_total,
         prev_calculated,
         startIndex);
   }
   else
   {
      startIndex =
         MathMin(rates_total - prev_calculated + 1, rates_total - 2);
      if(startIndex < 0)
         startIndex = 0;
   }

   double equalAtr[];
   int atrCount = startIndex + 1;
   if(ArrayResize(equalAtr, atrCount) != atrCount)
   {
      Print("LuxAlgo: unable to allocate Equal High/Low ATR buffer");
      return 0;
   }
   ArraySetAsSeries(equalAtr, true);
   ResetLastError();
   int atrCopied = CopyBuffer(
      g_luxAlgoEqualAtrHandle, 0, 0, atrCount, equalAtr);
   if(atrCopied != atrCount)
   {
      if(!g_luxAlgoWaitingForAtrLogged)
      {
         PrintFormat(
            "LuxAlgo: Equal High/Low ATR data unavailable copied=%d required=%d error=%d",
            atrCopied, atrCount, GetLastError());
         g_luxAlgoWaitingForAtrLogged = true;
      }
      return 0;
   }
   g_luxAlgoWaitingForAtrLogged = false;

   g_luxAlgoRuntime.ResetDiagnostics();
   uint lastProgressLogTick = GetTickCount();
   int barsProcessed = 0;
   bool presentOnly = InpDisplayMode == PRESENT;
   for(int index = startIndex; index >= 0; index--)
   {
      int swingBias = 0;
      int internalBias = 0;
      if(!g_luxAlgoRuntime.ProcessBar(
            index, rates_total,
            InpSwingLength, InpInternalLength,
            InpEqualPivotLength,
            MathMax(0.0, MathMin(0.5, InpEqualThresholdAtr)) *
               equalAtr[index],
            InpFvgExtendBars,
            time, high, low, close,
            swingBias, internalBias))
      {
         g_luxAlgoRuntime.LogDiagnostics(
            rates_total, prev_calculated, startIndex,
            seriesInfoRead, seriesSynchronized, seriesInfoError,
            GetMicrosecondCount() - calculationStarted,
            0, false, false);
         return 0;
      }

      SwingBiasBuffer[index] = (double)swingBias;
      InternalBiasBuffer[index] = (double)internalBias;
      barsProcessed++;

      uint progressTick = GetTickCount();
      if(fullRecalculation &&
         progressTick - lastProgressLogTick >= 5000)
      {
         PrintFormat(
            "LuxAlgoDiagnostics: calculation-progress symbol=%s timeframe=%s processed=%d remaining=%d currentIndex=%d elapsedMs=%.3f",
            _Symbol,
            EnumToString((ENUM_TIMEFRAMES)_Period),
            barsProcessed,
            startIndex - barsProcessed + 1,
            index,
            (double)(GetMicrosecondCount() - calculationStarted) /
            1000.0);
         lastProgressLogTick = progressTick;
      }
   }

   ulong calculationUs = GetMicrosecondCount() - calculationStarted;
   bool eventsSubmitted = g_luxAlgoRuntime.RefreshEvents(
      InpShowSwing, InpShowInternal, presentOnly,
      InpSwingWidth, InpSwingFontSize, InpInternalFontSize);
   if(!eventsSubmitted)
      Print("MarketStructure: unable to register structure drawings");
   if(!g_luxAlgoRuntime.RefreshEqualLevels(
         InpShowEqualHighLows, presentOnly, InpEqualFontSize))
      Print("MarketStructure: unable to register equal-high/low drawings");
   bool zonesSubmitted = g_luxAlgoRuntime.RefreshZones(
      InpShowFvg, InpShowOb, InpShowSwingOb, presentOnly,
      InpInternalObCount, InpSwingObCount);
   if(fullRecalculation)
      g_luxAlgoRuntime.LogCalculationComplete(
         rates_total, prev_calculated, startIndex, calculationUs,
         zonesSubmitted);

   ulong refreshStarted = GetMicrosecondCount();
   if(fullRecalculation)
      PrintFormat(
         "LuxAlgoDiagnostics: drawing-refresh-start symbol=%s timeframe=%s chartId=%I64d",
         _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period), ChartID());
   bool refreshSucceeded =
      g_luxAlgoRuntime.RefreshDrawing(InpSwingFontSize, 6);
   ulong refreshUs = GetMicrosecondCount() - refreshStarted;

   uint diagnosticsTick = GetTickCount();
   if(fullRecalculation ||
      !seriesSynchronized ||
      diagnosticsTick - g_luxAlgoLastDiagnosticsTick >= 10000)
   {
      g_luxAlgoRuntime.LogDiagnostics(
         rates_total, prev_calculated, startIndex,
         seriesInfoRead, seriesSynchronized, seriesInfoError,
         calculationUs, refreshUs,
         zonesSubmitted, refreshSucceeded);
      g_luxAlgoLastDiagnosticsTick = diagnosticsTick;
   }
   return rates_total;
}
