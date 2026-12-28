//+------------------------------------------------------------------+
//| Turtle indicator - MT5 entry point                                 |
//+------------------------------------------------------------------+
#property version "1.92"
#property indicator_chart_window
#property indicator_buffers 19
#property indicator_plots 19

#property indicator_label1 "Entry High"
#property indicator_type1 DRAW_LINE
#property indicator_color1 C'41,98,255'
#property indicator_style1 STYLE_SOLID
#property indicator_width1 1
#property indicator_label2 "Entry Low"
#property indicator_type2 DRAW_LINE
#property indicator_color2 C'41,98,255'
#property indicator_style2 STYLE_SOLID
#property indicator_width2 1
#property indicator_label3 "Exit High"
#property indicator_type3 DRAW_LINE
#property indicator_color3 C'255,152,0'
#property indicator_style3 STYLE_DOT
#property indicator_width3 1
#property indicator_label4 "Exit Low"
#property indicator_type4 DRAW_LINE
#property indicator_color4 C'255,152,0'
#property indicator_style4 STYLE_DOT
#property indicator_width4 1
#property indicator_label5 "Stop 2N"
#property indicator_type5 DRAW_LINE
#property indicator_color5 C'255,0,0'
#property indicator_style5 STYLE_SOLID
#property indicator_width5 1
#property indicator_label6 "Buy"
#property indicator_type6 DRAW_ARROW
#property indicator_color6 C'38,166,154'
#property indicator_width6 2
#property indicator_label7 "Sell"
#property indicator_type7 DRAW_ARROW
#property indicator_color7 C'239,83,80'
#property indicator_width7 2
#property indicator_label8 "Add Buy"
#property indicator_type8 DRAW_ARROW
#property indicator_color8 C'38,166,154'
#property indicator_width8 2
#property indicator_label9 "Add Sell"
#property indicator_type9 DRAW_ARROW
#property indicator_color9 C'239,83,80'
#property indicator_width9 2
#property indicator_label10 "Exit/Stop"
#property indicator_type10 DRAW_ARROW
#property indicator_color10 C'255,152,0'
#property indicator_width10 2
#property indicator_label11 "N"
#property indicator_type11 DRAW_NONE
#property indicator_label12 "Add Buy 2"
#property indicator_type12 DRAW_ARROW
#property indicator_color12 C'38,166,154'
#property indicator_width12 2
#property indicator_label13 "Add Sell 2"
#property indicator_type13 DRAW_ARROW
#property indicator_color13 C'239,83,80'
#property indicator_width13 2
#property indicator_label14 "Add Buy 3"
#property indicator_type14 DRAW_ARROW
#property indicator_color14 C'38,166,154'
#property indicator_width14 2
#property indicator_label15 "Add Sell 3"
#property indicator_type15 DRAW_ARROW
#property indicator_color15 C'239,83,80'
#property indicator_width15 2
#property indicator_label16 "Exit/Stop 2"
#property indicator_type16 DRAW_ARROW
#property indicator_color16 C'255,152,0'
#property indicator_width16 2
#property indicator_label17 "Exit/Stop 3"
#property indicator_type17 DRAW_ARROW
#property indicator_color17 C'255,152,0'
#property indicator_width17 2
#property indicator_label18 "Exit/Stop 4"
#property indicator_type18 DRAW_ARROW
#property indicator_color18 C'255,152,0'
#property indicator_width18 2
#property indicator_label19 "OHLC Assumption"
#property indicator_type19 DRAW_ARROW
#property indicator_color19 C'255,69,0'
#property indicator_width19 3

#include <Turtle\Adapter\IndicatorBuffers.mqh>
#include <Turtle\Adapter\DrawingManager.mqh>
#include <Turtle\Adapter\IndicatorReplay.mqh>
#include <Turtle\Adapter\IndicatorReplayController.mqh>
#include <Turtle\Adapter\IndicatorStatus.mqh>

input ENUM_TURTLE InpSystem = SYSTEM_1;
input double InpRiskPercent = 1.0;
input bool InpAlerts = false;
input bool InpShowHigh = false;
input bool InpShowLow = false;
input bool InpShowExit = false;
input bool InpShowStopLoss = false;
input bool InpShowLabels = false;
input bool InpShowAddLabels = false;
input int InpLabelLookback = 300;
input int InpFontSize = 8;
input int InpLabelGapPx = 6;

double EnHi[], EnLo[], ExHi[], ExLo[], StopLine[];
double BuyA[], SellA[], AddBuyA[], AddSellA[], ExitA[], NBuf[];
double AddBuy2A[], AddSell2A[], AddBuy3A[], AddSell3A[];
double Exit2A[], Exit3A[], Exit4A[];
double AssumedA[];

void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   if(id != CHARTEVENT_CHART_CHANGE) return;
   TurtleDrawingManagerLayout(InpFontSize, InpLabelGapPx);
   ChartRedraw();
}

int OnInit()
{
   g_params.system = InpSystem;
   g_params.tick =
      SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);

   TurtleIndicatorBuffersBind(
      EnHi, EnLo, ExHi, ExLo, StopLine,
      BuyA, SellA, AddBuyA, AddSellA, ExitA, NBuf,
      AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
      Exit2A, Exit3A, Exit4A, AssumedA);
   if(!TurtleIndicatorBuffersSetChannelVisibility(
         InpShowHigh, InpShowLow, InpShowExit, InpShowStopLoss))
      return INIT_FAILED;

   IndicatorSetString(
      INDICATOR_SHORTNAME,
      "Turtle S" + IntegerToString((int)InpSystem) + " v1.92");
   if(!EventSetMillisecondTimer(500))
      Print("Turtle: unable to start live exit blink timer");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   TurtleDrawingManagerClear();
   Comment("");
}

void OnTimer()
{
   TurtleIndicatorBlinkLiveExit();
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
   if(rates_total < FAILSAFE + 2) return 0;
   ArraySetAsSeries(time, false);
   ArraySetAsSeries(open, false);
   ArraySetAsSeries(high, false);
   ArraySetAsSeries(low, false);
   ArraySetAsSeries(close, false);

   int refinementReplayIndex =
      prev_calculated == 0
      ? -1
      : TurtleIndicatorFirstReadyPendingIndex(time, rates_total);
   bool first = prev_calculated == 0;
   bool refinementReplay = refinementReplayIndex >= 0;
   if(ArrayResize(g_replayCheckpoints, rates_total) != rates_total ||
      ArrayResize(g_replayOutputCounts, rates_total) != rates_total)
   {
      Print("Turtle: unable to allocate replay checkpoints");
      return 0;
   }

   if(first)
   {
      TurtleDrawingManagerClear();
      ZeroMemory(g_state);
      g_replayStartIndex = MathMax(1, FAILSAFE);
      g_next = g_replayStartIndex;
      g_barReason = "Chưa có sự kiện";
      ArrayResize(g_h1PendingTimes, 0);
      ArrayResize(g_m1PendingTimes, 0);
      NBuf[0] = EMPTY_VALUE;
   }
   else if(refinementReplay)
   {
      if(!TurtleIndicatorDropPendingFrom(
            time[refinementReplayIndex]))
         return 0;
      TurtleIndicatorRemoveReplayLabelsFrom(
         refinementReplayIndex, rates_total, time);
      g_state =
         g_replayCheckpoints[refinementReplayIndex].beforeBar;
      g_next = refinementReplayIndex;
   }
   TurtleDrawingManagerSetOptions(
      InpShowLabels, InpShowAddLabels);

   TurtleIndicatorPresentation presentation;
   for(int i = 1; i < rates_total - 1; i++)
      NBuf[i] = TurtleN(
         i, i > N_PERIOD ? NBuf[i - 1] : 0.0,
         high, low, close);

   if(first)
   {
      for(int i = 1; i < g_replayStartIndex; i++)
      {
         TurtleIndicatorReplayDisplayOnly(
            i, high, low, close, g_params,
            NBuf, presentation);
         TurtleIndicatorBuffersMap(
            i, presentation,
            EnHi, EnLo, ExHi, ExLo, StopLine,
            BuyA, SellA, AddBuyA, AddSellA, ExitA,
            AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
            Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
      }
   }

   while(g_next < rates_total - 1)
   {
      bool closingLiveBar =
         !first &&
         !refinementReplay &&
         g_next == prev_calculated - 1;
      if(closingLiveBar &&
         !TurtleDrawingManagerRemoveAtTime(time[g_next]))
         Print("Turtle: unable to remove labels from the closed candle");

      g_replayCheckpoints[g_next].beforeBar = g_state;
      TurtleBar replayBar;
      TurtleIndicatorReplayD1WithIntrabar(
         g_state, g_params, g_next,
         time, open, high, low, close,
         NBuf, g_barReason, replayBar, presentation);
      TurtleIndicatorStoreOutputCounts(g_next, replayBar);
      TurtleIndicatorBuffersMap(
         g_next, presentation,
         EnHi, EnLo, ExHi, ExLo, StopLine,
         BuyA, SellA, AddBuyA, AddSellA, ExitA,
         AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
         Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
      bool inLookback =
         InpLabelLookback <= 0 ||
         g_next >= rates_total - InpLabelLookback;
      if(inLookback)
         TurtleDrawingManagerApplyPresentation(presentation);
      g_next++;
   }

   int last = rates_total - 1;
   if(!TurtleDrawingManagerRemoveAtTime(time[last]))
      Print("Turtle: unable to remove live-candle labels");
   State live = g_state;
   TurtleBar liveBar;
   TurtleIndicatorReplayOHLC(
      live, g_params, last,
      time, open, high, low, close,
      NBuf, g_barReason, liveBar, presentation);
   TurtleIndicatorStoreOutputCounts(last, liveBar);
   TurtleIndicatorBuffersMap(
      last, presentation,
      EnHi, EnLo, ExHi, ExLo, StopLine,
      BuyA, SellA, AddBuyA, AddSellA, ExitA,
      AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
      Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
   TurtleDrawingManagerApplyPresentation(presentation);

   TurtleIndicatorUpdateLiveStatus(
      live, last, time, ExHi, ExLo, NBuf,
      InpSystem, InpShowLabels, InpLabelLookback,
      InpFontSize, InpLabelGapPx, first, refinementReplay,
      InpAlerts, InpRiskPercent, g_barReason);
   return rates_total;
}
