//+------------------------------------------------------------------+
//| Turtle indicator - thin indicator adapter                         |
//+------------------------------------------------------------------+
#property version "1.92"
#property indicator_chart_window
#property indicator_buffers 20
#property indicator_plots 20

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
#property indicator_label12 "Entry Mid"
#property indicator_type12 DRAW_LINE
#property indicator_color12 C'180,180,180'
#property indicator_style12 STYLE_SOLID
#property indicator_width12 1
#property indicator_label13 "Add Buy 2"
#property indicator_type13 DRAW_ARROW
#property indicator_color13 C'38,166,154'
#property indicator_width13 2
#property indicator_label14 "Add Sell 2"
#property indicator_type14 DRAW_ARROW
#property indicator_color14 C'239,83,80'
#property indicator_width14 2
#property indicator_label15 "Add Buy 3"
#property indicator_type15 DRAW_ARROW
#property indicator_color15 C'38,166,154'
#property indicator_width15 2
#property indicator_label16 "Add Sell 3"
#property indicator_type16 DRAW_ARROW
#property indicator_color16 C'239,83,80'
#property indicator_width16 2
#property indicator_label17 "Exit/Stop 2"
#property indicator_type17 DRAW_ARROW
#property indicator_color17 C'255,152,0'
#property indicator_width17 2
#property indicator_label18 "Exit/Stop 3"
#property indicator_type18 DRAW_ARROW
#property indicator_color18 C'255,152,0'
#property indicator_width18 2
#property indicator_label19 "Exit/Stop 4"
#property indicator_type19 DRAW_ARROW
#property indicator_color19 C'255,152,0'
#property indicator_width19 2
#property indicator_label20 "OHLC Ambiguous"
#property indicator_type20 DRAW_ARROW
#property indicator_color20 C'255,69,0'
#property indicator_width20 3

#include <Turtle\Risk\UnitSizing.mqh>
#include <Turtle\Adapter\IndicatorBuffers.mqh>
#include <Turtle\Adapter\DrawingManager.mqh>
#include <Turtle\Adapter\IndicatorReplay.mqh>

input ENUM_TURTLE InpSystem = SYSTEM_1;
input double InpRiskPercent = 1.0;
input bool InpAlerts = true;
input bool InpPauseOnAmbiguousOHLC = false;
input bool InpShowLabels = true;
input bool InpShowAddLabels = true;
input int InpLabelLookback = 300;
input int InpFontSize = 8;
input int InpLabelGapPx = 6;

double EnHi[], EnLo[], ExHi[], ExLo[], StopLine[];
double BuyA[], SellA[], AddBuyA[], AddSellA[], ExitA[], NBuf[];
double EntryMid[];
double AddBuy2A[], AddSell2A[], AddBuy3A[], AddSell3A[];
double Exit2A[], Exit3A[], Exit4A[];
double AmbiguousA[];

State g_state;
TurtleParams g_params;
int g_next = 1;
int g_replayStartIndex = 1;
string g_barReason = "Chưa có sự kiện";
string g_lastKey = "";
string g_alerted = "";
datetime g_alertBar = 0;

void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   if(id != CHARTEVENT_CHART_CHANGE) return;
   TurtleIndicatorLayoutLabels(
      InpShowLabels, InpFontSize, InpLabelGapPx);
   TurtleIndicatorLayoutLiveLabels(
      InpShowLabels, InpFontSize, InpLabelGapPx);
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
   SetIndexBuffer(11, EntryMid);
   SetIndexBuffer(12, AddBuy2A);
   SetIndexBuffer(13, AddSell2A);
   SetIndexBuffer(14, AddBuy3A);
   SetIndexBuffer(15, AddSell3A);
   SetIndexBuffer(16, Exit2A);
   SetIndexBuffer(17, Exit3A);
   SetIndexBuffer(18, Exit4A);
   SetIndexBuffer(19, AmbiguousA);
   TurtleIndicatorBuffersConfigurePlots();

   IndicatorSetString(
      INDICATOR_SHORTNAME,
      "Turtle S" + IntegerToString((int)InpSystem) + " v1.92");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   TurtleIndicatorClearLabels();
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

   bool first = prev_calculated == 0;
   if(first)
   {
      TurtleIndicatorClearLabels();
      ZeroMemory(g_state);
      g_replayStartIndex = MathMax(1, FAILSAFE);
      g_next = g_replayStartIndex;
      g_barReason = "Chưa có sự kiện";
      NBuf[0] = EMPTY_VALUE;
   }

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
            Exit2A, Exit3A, Exit4A, AmbiguousA, NBuf, EntryMid);
      }
   }

   while(g_next < rates_total - 1)
   {
      TurtleIndicatorReplayOHLC(
         g_state, g_params, g_next,
         time, open, high, low, close,
         NBuf, g_barReason, InpPauseOnAmbiguousOHLC,
         presentation);
      TurtleIndicatorBuffersMap(
         g_next, presentation,
         EnHi, EnLo, ExHi, ExLo, StopLine,
         BuyA, SellA, AddBuyA, AddSellA, ExitA,
         AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
         Exit2A, Exit3A, Exit4A, AmbiguousA, NBuf, EntryMid);
      bool inLookback =
         InpLabelLookback <= 0 ||
         g_next >= rates_total - InpLabelLookback;
      if(inLookback)
         TurtleDrawingManagerApplyPresentation(
            presentation, InpShowLabels, InpShowAddLabels);
      g_next++;
   }

   int last = rates_total - 1;
   State live = g_state;
   TurtleIndicatorReplayOHLC(
      live, g_params, last,
      time, open, high, low, close,
      NBuf, g_barReason, InpPauseOnAmbiguousOHLC,
      presentation);
   TurtleIndicatorBuffersMap(
      last, presentation,
      EnHi, EnLo, ExHi, ExLo, StopLine,
      BuyA, SellA, AddBuyA, AddSellA, ExitA,
      AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
      Exit2A, Exit3A, Exit4A, AmbiguousA, NBuf, EntryMid);
   TurtleDrawingManagerApplyPresentation(
      presentation, InpShowLabels, InpShowAddLabels);

   if(InpLabelLookback > 0)
      TurtleIndicatorPruneLabels(
         time[MathMax(0, last - InpLabelLookback + 1)]);

   if(first || g_turtleIndicatorLabelsDirty)
      TurtleIndicatorLayoutLabels(
         InpShowLabels, InpFontSize, InpLabelGapPx);

   TurtlePresentationReset(presentation);
   if(InpShowLabels && !live.replayPaused)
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
      TurtleDrawingManagerApplyPresentation(
         presentation, true, false);
   }
   else
   {
      TurtleDrawingManagerRemoveLabel("LIVE_CH");
      TurtleDrawingManagerRemoveLabel("LIVE_SL");
   }
   TurtleIndicatorLayoutLiveLabels(
      InpShowLabels, InpFontSize, InpLabelGapPx);

   double n = NBuf[last - 1];
   string side =
      live.dir > 0 ? "LONG" :
      (live.dir < 0 ? "SHORT" : "FLAT");
   string stateSummary =
      live.replayPaused
      ? "REPLAY PAUSED | last " + side + " " +
        IntegerToString(live.units) + " Unit"
      : side + " " + IntegerToString(live.units) + " Unit";
   string info = StringFormat(
      "Turtle S%d | %s | N=%s | 1 Unit=%.2f lot | Lbl=%d",
      (int)InpSystem, stateSummary,
      DoubleToString(n, _Digits),
      TurtleUnitLots(
         _Symbol, live.dir != 0 ? live.n : n,
         AccountInfoDouble(ACCOUNT_EQUITY),
         InpRiskPercent),
      g_turtleIndicatorCreatedLabels);
   info += "\nVisualization: OHLC-only, không xác nhận fill";
   if(live.replayPaused)
   {
      string pauseDate = "unknown";
      if(live.replayPauseIndex >= 0 &&
         live.replayPauseIndex < rates_total)
         pauseDate = TimeToString(
            time[live.replayPauseIndex], TIME_DATE);
      info += "\nReplay dừng do OHLC mơ hồ tại " + pauseDate +
              "; state cuối chỉ là state trước nến này.";
   }
   else
      info += "\n" + g_barReason;
   if(live.dir != 0 && !live.replayPaused)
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
