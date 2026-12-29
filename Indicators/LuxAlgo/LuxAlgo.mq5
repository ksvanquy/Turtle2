//+------------------------------------------------------------------+
//| LuxAlgo market structure indicator                               |
//+------------------------------------------------------------------+
#property copyright "LuxAlgo SMC Trend Logic for MT5"
#property version   "2.30"
#property indicator_chart_window
#property indicator_buffers 2
#property indicator_plots   1

#property indicator_label1  "Swing Trend Bias"
#property indicator_type1   DRAW_NONE

#include <LuxAlgo\Runtime\LuxAlgoRuntime.mqh>

input int  InpSwingLength      = 50;    // Swing Length (nến)
input int  InpInternalLength   = 5;     // Internal Length (nến)
input bool InpShowSwing        = true;  // Hiện Swing BOS / CHoCH
input bool InpShowInternal     = false; // Hiện Internal BOS / CHoCH
input int  InpSwingWidth       = 1;     // Độ dày nét Swing (1-3)
input int  InpSwingFontSize    = 8;     // Cỡ chữ Swing BOS / CHoCH
input int  InpInternalFontSize = 7;     // Cỡ chữ Internal BOS / CHoCH
input bool InpPresentOnly      = false; // Chỉ giữ tín hiệu mới nhất

double SwingBiasBuffer[];
double InternalBiasBuffer[];

CLuxAlgoRuntime g_luxAlgoRuntime;

int OnInit()
{
   SetIndexBuffer(0, SwingBiasBuffer, INDICATOR_DATA);
   SetIndexBuffer(1, InternalBiasBuffer, INDICATOR_DATA);
   if(!g_luxAlgoRuntime.Initialize(
         _Symbol, (ENUM_TIMEFRAMES)_Period, "SMC_"))
      return INIT_FAILED;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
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
   int need = MathMax(InpSwingLength, InpInternalLength) + 3;
   if(rates_total <= need)
      return 0;

   ArraySetAsSeries(time, true);
   ArraySetAsSeries(open, true);
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   ArraySetAsSeries(SwingBiasBuffer, true);
   ArraySetAsSeries(InternalBiasBuffer, true);

   int startIndex;
   if(prev_calculated <= 0 || prev_calculated > rates_total)
   {
      if(!g_luxAlgoRuntime.Reset())
         return 0;
      startIndex = rates_total - 2;
   }
   else
   {
      startIndex =
         MathMin(rates_total - prev_calculated + 1, rates_total - 2);
      if(startIndex < 0)
         startIndex = 0;
   }

   for(int index = startIndex; index >= 0; index--)
   {
      int swingBias = 0;
      int internalBias = 0;
      if(!g_luxAlgoRuntime.ProcessBar(
            index, rates_total,
            InpSwingLength, InpInternalLength,
            time, high, low, close,
            InpShowSwing, InpShowInternal, InpPresentOnly,
            InpSwingWidth, InpSwingFontSize, InpInternalFontSize,
            swingBias, internalBias))
      {
         return 0;
      }

      SwingBiasBuffer[index] = (double)swingBias;
      InternalBiasBuffer[index] = (double)internalBias;
   }

   g_luxAlgoRuntime.RefreshDrawing(InpSwingFontSize, 6);
   return rates_total;
}
