//+------------------------------------------------------------------+
//| Turtle indicator - thin indicator adapter                         |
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

#include <Turtle\Risk\UnitSizing.mqh>
#include <Turtle\Adapter\IndicatorBuffers.mqh>
#include <Turtle\Adapter\DrawingManager.mqh>
#include <Turtle\Adapter\IndicatorReplay.mqh>
#include <Turtle\Adapter\IndicatorIntrabarReplay.mqh>

input ENUM_TURTLE InpSystem = SYSTEM_1;
input double InpRiskPercent = 1.0;
input bool InpAlerts = true;
input bool InpShowLabels = true;
input bool InpShowAddLabels = true;
input int InpLabelLookback = 300;
input int InpFontSize = 8;
input int InpLabelGapPx = 6;

double EnHi[], EnLo[], ExHi[], ExLo[], StopLine[];
double BuyA[], SellA[], AddBuyA[], AddSellA[], ExitA[], NBuf[];
double AddBuy2A[], AddSell2A[], AddBuy3A[], AddSell3A[];
double Exit2A[], Exit3A[], Exit4A[];
double AssumedA[];

struct TurtleReplayCheckpoint
{
   State beforeBar;
};

struct TurtleReplayOutputCounts
{
   int  entryCount;
   int  addCount;
   int  exitCount;
   bool assumed;
};

State g_state;
TurtleParams g_params;
int g_next = 1;
int g_replayStartIndex = 1;
datetime g_h1PendingTimes[];
datetime g_m1PendingTimes[];
TurtleReplayCheckpoint g_replayCheckpoints[];
TurtleReplayOutputCounts g_replayOutputCounts[];
string g_barReason = "Chưa có sự kiện";
string g_lastKey = "";
string g_alerted = "";
datetime g_alertBar = 0;

void TurtleIndicatorMarkH1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_h1PendingTimes); i++)
      if(g_h1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_h1PendingTimes);
   if(ArrayResize(g_h1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending H1 replay date");
      return;
   }
   g_h1PendingTimes[count] = d1Time;
}

void TurtleIndicatorMarkM1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_m1PendingTimes); i++)
      if(g_m1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_m1PendingTimes);
   if(ArrayResize(g_m1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending M1 replay date");
      return;
   }
   g_m1PendingTimes[count] = d1Time;
}

bool TurtleIndicatorHasReadyPendingH1()
{
   return ArraySize(g_h1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_H1);
}

bool TurtleIndicatorHasReadyPendingM1()
{
   return ArraySize(g_m1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_M1);
}

int TurtleIndicatorFirstReadyPendingIndex(
   const datetime &time[],
   int rates_total)
{
   bool h1Ready = TurtleIndicatorHasReadyPendingH1();
   bool m1Ready = TurtleIndicatorHasReadyPendingM1();
   if(!h1Ready && !m1Ready)
      return -1;

   int earliest = rates_total;
   if(h1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_h1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_h1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   if(m1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_m1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_m1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   return earliest < rates_total ? earliest : -1;
}

void TurtleIndicatorStoreOutputCounts(int i, const TurtleBar &bar)
{
   g_replayOutputCounts[i].entryCount = bar.entryCount;
   g_replayOutputCounts[i].addCount = bar.addCount;
   g_replayOutputCounts[i].exitCount = bar.exitCount;
   g_replayOutputCounts[i].assumed = bar.assumed;
}

void TurtleIndicatorRemoveReplayLabelsFrom(
   int start,
   int rates_total,
   const datetime &time[])
{
   int end = MathMin(rates_total, ArraySize(g_replayOutputCounts));
   for(int i = start; i < end; i++)
   {
      TurtleReplayOutputCounts counts;
      counts = g_replayOutputCounts[i];
      if(counts.assumed)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ASSUMED", 0));
      for(int event = 0; event < counts.entryCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ENTRY", event));
      for(int event = 0; event < counts.addCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ADD", event));
      for(int event = 0; event < counts.exitCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "EXIT", event));
   }
}

void TurtleIndicatorReplayD1WithIntrabar(
   State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   string &barReason,
   TurtleBar &resultBar,
   TurtleIndicatorPresentation &presentation)
{
   State stateBefore;
   stateBefore = state;
   State d1State;
   d1State = stateBefore;
   TurtleBar d1Bar;
   TurtleIndicatorReplayStepD1(
      d1State, params, i, open, high, low, close, n, d1Bar);

   if(d1Bar.assumed && _Period == PERIOD_D1)
   {
      State h1State;
      h1State = stateBefore;
      TurtleBar h1Bar;
      int h1Result = TurtleIndicatorIntrabarReplay(
         PERIOD_H1,
         stateBefore, h1State, params, time[i],
         high[i], low[i], n[i - 1],
         HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
         d1Bar, h1Bar);
      if(h1Result == TURTLE_INTRABAR_REPLAY_USED)
      {
         d1State = h1State;
         d1Bar = h1Bar;
      }

      if(h1Result != TURTLE_INTRABAR_REPLAY_USED || h1Bar.assumed)
      {
         State m1State;
         m1State = stateBefore;
         TurtleBar m1Bar;
         int m1Result = TurtleIndicatorIntrabarReplay(
            PERIOD_M1,
            stateBefore, m1State, params, time[i],
            high[i], low[i], n[i - 1],
            HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
            d1Bar, m1Bar);
         if(m1Result == TURTLE_INTRABAR_REPLAY_USED)
         {
            d1State = m1State;
            d1Bar = m1Bar;
         }
         else
         {
            if(h1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkH1Pending(time[i]);
            if(m1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkM1Pending(time[i]);
         }
      }
   }

   state = d1State;
   resultBar = d1Bar;
   TurtleIndicatorReplayBuildPresentation(
      state, params, i, time, high, low, close, n,
      d1Bar, barReason, presentation);
}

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

   SetIndexBuffer(0, EnHi);
   SetIndexBuffer(1, EnLo);
   SetIndexBuffer(2, ExHi);
   SetIndexBuffer(3, ExLo);
   SetIndexBuffer(4, StopLine);
   SetIndexBuffer(5, BuyA);
   SetIndexBuffer(6, SellA);
   SetIndexBuffer(7, AddBuyA);
   SetIndexBuffer(8, AddSellA);
   SetIndexBuffer(9, ExitA);
   SetIndexBuffer(10, NBuf);
   SetIndexBuffer(11, AddBuy2A);
   SetIndexBuffer(12, AddSell2A);
   SetIndexBuffer(13, AddBuy3A);
   SetIndexBuffer(14, AddSell3A);
   SetIndexBuffer(15, Exit2A);
   SetIndexBuffer(16, Exit3A);
   SetIndexBuffer(17, Exit4A);
   SetIndexBuffer(18, AssumedA);
   TurtleIndicatorBuffersConfigurePlots();

   IndicatorSetString(
      INDICATOR_SHORTNAME,
      "Turtle S" + IntegerToString((int)InpSystem) + " v1.92");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   TurtleDrawingManagerClear();
   Comment("");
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
      TurtleIndicatorRemoveReplayLabelsFrom(
         refinementReplayIndex, rates_total, time);
      g_state =
         g_replayCheckpoints[refinementReplayIndex].beforeBar;
      g_next = refinementReplayIndex;
      ArrayResize(g_h1PendingTimes, 0);
      ArrayResize(g_m1PendingTimes, 0);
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

   if(InpLabelLookback > 0)
      TurtleDrawingManagerPrune(
         time[MathMax(0, last - InpLabelLookback + 1)]);

   TurtlePresentationReset(presentation);
   if(InpShowLabels)
   {
      string channelName =
         InpSystem == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D";
      double channelPrice =
         live.dir < 0 ? ExHi[last] : ExLo[last];
      if(channelPrice != EMPTY_VALUE && channelPrice > 0)
         TurtlePresentationAddLabel(
            presentation, "LIVE_CH", time[last], channelPrice,
            false,
            channelName + " " +
            DoubleToString(channelPrice, _Digits),
            live.dir != 0
            ? TurtlePresentationDirColor(live.dir)
            : TURTLE_CLR_EXIT);
      if(live.dir != 0)
         TurtlePresentationAddLabel(
            presentation, "LIVE_SL", time[last],
            live.stop[live.units - 1],
            false,
            "STOP 2N " +
            DoubleToString(live.stop[live.units - 1], _Digits),
            TurtlePresentationDirColor(live.dir));
      else
         TurtleDrawingManagerRemove("LIVE_SL");
      TurtleDrawingManagerApplyPresentation(
         presentation);
   }
   else
   {
      TurtleDrawingManagerRemove("LIVE_CH");
      TurtleDrawingManagerRemove("LIVE_SL");
   }
   if(first || TurtleDrawingManagerIsDirty())
      TurtleDrawingManagerLayout(InpFontSize, InpLabelGapPx);

   double n = NBuf[last - 1];
   string side =
      live.dir > 0 ? "LONG" :
      (live.dir < 0 ? "SHORT" : "FLAT");
   string stateSummary =
      side + " " + IntegerToString(live.units) + " Unit";
   string info = StringFormat(
      "Turtle S%d | %s | N=%s | 1 Unit=%.2f lot | Lbl=%d",
      (int)InpSystem, stateSummary,
      DoubleToString(n, _Digits),
      TurtleUnitLots(
         _Symbol, live.dir != 0 ? live.n : n,
         AccountInfoDouble(ACCOUNT_EQUITY),
         InpRiskPercent),
      TurtleDrawingManagerCreatedObjectCount());
   info += "\nVisualization: OHLC D1; refinement H1/M1 tùy dữ liệu";
   info += "\n" + g_barReason;
   if(live.dir != 0)
      info += " | STP=" +
              DoubleToString(live.stop[live.units - 1], _Digits);
   if(_Period != PERIOD_D1)
      info += "\nLưu ý: luật gốc dùng khung D1";
   Comment(info);

   string key = side + IntegerToString(live.units);
   if(time[last] != g_alertBar)
   {
      g_alertBar = time[last];
      g_alerted = "|";
   }
   if(InpAlerts &&
      !first &&
      !refinementReplay &&
      key != g_lastKey &&
      StringFind(g_alerted, "|" + key + "|") < 0)
   {
      Alert(_Symbol, ": Turtle ", side, " ", live.units,
            " Unit | ", g_barReason);
      g_alerted += key + "|";
   }
   g_lastKey = key;
   return rates_total;
}
