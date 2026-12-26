#ifndef TURTLE_ADAPTER_INDICATOR_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_REPLAY_MQH

#include <Turtle\Replay\TurtleOHLCReplay.mqh>
#include <Turtle\Adapter\IndicatorRenderer.mqh>
#include <Turtle\Market\Donchian.mqh>
#include <Turtle\Market\TurtleN.mqh>

void TurtleIndicatorReplayAppendReason(string &reason,
                                      const string detail)
{
   if(StringLen(reason) > 0) reason += "; ";
   reason += detail;
}

void TurtleIndicatorReplaySetBarReason(
   const State &state,
   const TurtleBar &bar,
   ENUM_TURTLE system,
   string &barReason)
{
   if(bar.replayPaused)
   {
      barReason = bar.ambiguous
                  ? "OHLC mơ hồ; replay dừng tại nến này"
                  : "Replay đã dừng sau nến OHLC mơ hồ";
      return;
   }
   if(bar.ambiguous)
   {
      barReason = "Nến OHLC mơ hồ; bỏ qua nến này";
      return;
   }

   string reason = "";
   for(int i = 0; i < bar.exitCount; i++)
   {
      string prefix = bar.exits[i].unitsLeft == 0 ? "FLAT do " : "";
      if(bar.exits[i].byStop)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    TurtleIndicatorStopCode(bar.exits[i].unitsLeft));
      if(bar.exits[i].byChannel)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    (system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D"));
   }
   if(bar.exitCount == 0 && state.dir == 0)
      TurtleIndicatorReplayAppendReason(
         reason, "Không có Entry đủ điều kiện");

   if(bar.entryDir != 0)
   {
      string entryReason =
         bar.entryDir > 0 ? "Entry LONG" : "Entry SHORT";
      if(bar.entryFailsafe) entryReason += " FS55";
      TurtleIndicatorReplayAppendReason(reason, entryReason);
   }
   for(int i = 0; i < bar.addCount; i++)
      TurtleIndicatorReplayAppendReason(
         reason, "Add " + IntegerToString(bar.adds[i].units) + "U");
   if(StringLen(reason) == 0)
      reason = "Không có sự kiện mới; giữ vị thế";
   barReason = reason;
}

void TurtleIndicatorMapEventBuffers(
   int i,
   const TurtleBar &bar,
   double &addBuy[], double &addSell[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit[], double &exit2[],
   double &exit3[], double &exit4[])
{
   addBuy[i] = addSell[i] = EMPTY_VALUE;
   addBuy2[i] = addSell2[i] = EMPTY_VALUE;
   addBuy3[i] = addSell3[i] = EMPTY_VALUE;
   exit[i] = exit2[i] = exit3[i] = exit4[i] = EMPTY_VALUE;

   for(int event = 0; event < bar.addCount && event < 3; event++)
   {
      if(event == 0)
      {
         if(bar.adds[event].direction > 0)
            addBuy[i] = bar.adds[event].price;
         else
            addSell[i] = bar.adds[event].price;
      }
      else if(event == 1)
      {
         if(bar.adds[event].direction > 0)
            addBuy2[i] = bar.adds[event].price;
         else
            addSell2[i] = bar.adds[event].price;
      }
      else if(bar.adds[event].direction > 0)
         addBuy3[i] = bar.adds[event].price;
      else
         addSell3[i] = bar.adds[event].price;
   }

   for(int event = 0; event < bar.exitCount && event < MAX_UNITS; event++)
   {
      if(event == 0)
         exit[i] = bar.exits[event].price;
      else if(event == 1)
         exit2[i] = bar.exits[event].price;
      else if(event == 2)
         exit3[i] = bar.exits[event].price;
      else
         exit4[i] = bar.exits[event].price;
   }
}

void TurtleIndicatorMapAmbiguousBar(
   int i, const TurtleBar &bar, double markerPrice,
   double &ambiguous[])
{
   ambiguous[i] = bar.ambiguous ? markerPrice : EMPTY_VALUE;
}

void TurtleIndicatorReplayDisplayOnly(
   int i,
   const double &high[],
   const double &low[],
   const double &close[],
   const TurtleParams &params,
   double &enHi[], double &enLo[],
   double &exHi[], double &exLo[],
   double &stopLine[], double &buy[],
   double &sell[], double &addBuy[],
   double &addSell[], double &exit[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit2[], double &exit3[], double &exit4[],
   double &ambiguous[], double &n[], double &entryMid[])
{
   enHi[i] = enLo[i] = exHi[i] = exLo[i] = entryMid[i] = EMPTY_VALUE;
   buy[i] = sell[i] = addBuy[i] = addSell[i] = EMPTY_VALUE;
   addBuy2[i] = addSell2[i] = addBuy3[i] = addSell3[i] = EMPTY_VALUE;
   exit[i] = exit2[i] = exit3[i] = exit4[i] = EMPTY_VALUE;
   ambiguous[i] = EMPTY_VALUE;
   stopLine[i] = EMPTY_VALUE;
   n[i] = TurtleN(i, i > N_PERIOD ? n[i - 1] : 0.0,
                  high, low, close);
   if(i < FAILSAFE) return;
   enHi[i] = HH(high, i, TurtleEntryLen(params.system));
   enLo[i] = LL(low, i, TurtleEntryLen(params.system));
   entryMid[i] = MID(high, low, i, TurtleEntryLen(params.system));
   exHi[i] = HH(high, i, TurtleExitLen(params.system));
   exLo[i] = LL(low, i, TurtleExitLen(params.system));
}

void TurtleIndicatorReplayOHLC(
   State &state,
   const TurtleParams &params,
   int i,
   int total,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   double &enHi[], double &enLo[],
   double &exHi[], double &exLo[],
   double &stopLine[], double &buy[],
   double &sell[], double &addBuy[],
   double &addSell[], double &exit[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit2[], double &exit3[], double &exit4[],
   double &ambiguous[], double &n[], double &entryMid[],
   string &barReason,
   bool showLabels,
   bool showAddLabels,
   int labelLookback,
   bool pauseOnAmbiguous)
{
   enHi[i] = enLo[i] = exHi[i] = exLo[i] = entryMid[i] = EMPTY_VALUE;
   stopLine[i] = EMPTY_VALUE;
   buy[i] = sell[i] = addBuy[i] = addSell[i] = EMPTY_VALUE;
   TurtleBar emptyBar;
   ZeroMemory(emptyBar);
   TurtleIndicatorMapEventBuffers(
      i, emptyBar, addBuy, addSell, addBuy2, addSell2,
      addBuy3, addSell3, exit, exit2, exit3, exit4);
   ambiguous[i] = EMPTY_VALUE;
   n[i] = TurtleN(i, i > N_PERIOD ? n[i - 1] : 0.0,
                  high, low, close);
   if(i < FAILSAFE) return;

   TurtleBar bar;
   TurtleOHLCReplayStep(
      state, params, i, n[i - 1],
      open, high, low, pauseOnAmbiguous, bar);
   TurtleIndicatorReplaySetBarReason(
      state, bar, params.system, barReason);

   enHi[i] = bar.enHi;
   enLo[i] = bar.enLo;
   entryMid[i] = bar.enHi > 0.0 && bar.enLo > 0.0
                 ? (bar.enHi + bar.enLo) * 0.5 : EMPTY_VALUE;
   exHi[i] = bar.exHi;
   exLo[i] = bar.exLo;
   if(bar.entryDir > 0) buy[i] = bar.entryPx;
   else if(bar.entryDir < 0) sell[i] = bar.entryPx;
   TurtleIndicatorMapEventBuffers(
      i, bar, addBuy, addSell, addBuy2, addSell2,
      addBuy3, addSell3, exit, exit2, exit3, exit4);
   TurtleIndicatorMapAmbiguousBar(i, bar, close[i], ambiguous);
   if(state.dir != 0 && !bar.replayPaused)
      stopLine[i] = state.stop[state.units - 1];

   bool inLookback =
      labelLookback <= 0 || i >= total - labelLookback;
   if(showLabels && inLookback)
   {
      string id = "OHLC_" + IntegerToString(i);
      if(bar.ambiguous)
         TurtleIndicatorAddLabel(
            "AMB_" + id, time[i], close[i], true,
            "OHLC AMBIGUOUS - replay paused", clrOrangeRed);
      for(int event = 0; event < bar.exitCount; event++)
      {
         if(bar.exits[event].price <= 0) continue;
         string label = "";
         if(bar.exits[event].byStop)
            TurtleIndicatorAppendBarLabel(
               label, TurtleIndicatorStopCode(
                  bar.exits[event].unitsLeft));
         if(bar.exits[event].byChannel)
            TurtleIndicatorAppendBarLabel(
               label, params.system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D");
         TurtleIndicatorAddLabel(
            "EX_" + id + "_" + IntegerToString(event),
            time[i], bar.exits[event].price,
            bar.exits[event].direction < 0, label,
            TurtleIndicatorDirColor(bar.exits[event].direction));
      }
      if(bar.entryDir != 0 && bar.entryPx > 0)
         TurtleIndicatorAddLabel(
            "EN_" + id, time[i], bar.entryPx,
            bar.entryDir > 0,
            TurtleIndicatorUnitCode(1, bar.entryFailsafe),
            TurtleIndicatorDirColor(bar.entryDir));
      for(int event = 0; showAddLabels && event < bar.addCount; event++)
      {
         if(bar.adds[event].price <= 0) continue;
         TurtleIndicatorAddLabel(
            "ADD_" + id + "_" + IntegerToString(event),
            time[i], bar.adds[event].price,
            bar.adds[event].direction > 0,
            TurtleIndicatorUnitCode(bar.adds[event].units, false),
            TurtleIndicatorDirColor(bar.adds[event].direction));
      }
   }
}

#endif
