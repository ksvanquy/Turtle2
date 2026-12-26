#ifndef TURTLE_ADAPTER_INDICATOR_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_REPLAY_MQH

#include <Turtle\Replay\TurtleOHLCReplay.mqh>
#include <Turtle\Adapter\IndicatorPresentation.mqh>
#include <Turtle\Market\Donchian.mqh>
#include <Turtle\Market\TurtleN.mqh>

void TurtleIndicatorReplayAppendReason(string &reason,
                                       const string detail)
{
   if(StringLen(reason) > 0) reason += "; ";
   reason += detail;
}

void TurtleIndicatorReplayAppendBarLabel(
   string &bucket,
   const string code)
{
   if(StringLen(bucket) == 0)
      bucket = code;
   else if(StringFind(bucket, code) < 0)
      bucket += "·" + code;
}

string TurtleIndicatorReplayEventKey(
   datetime eventTime,
   const string eventType,
   int sequence)
{
   return "OHLC_" + IntegerToString((long)eventTime) + "_" +
          eventType + "_" + IntegerToString(sequence);
}

void TurtleIndicatorReplaySetBarReason(
   const State &state,
   const TurtleBar &bar,
   ENUM_TURTLE system,
   string &barReason)
{
   string reason = "";
   for(int i = 0; i < bar.exitCount; i++)
   {
      string prefix = bar.exits[i].unitsLeft == 0 ? "FLAT do " : "";
      if(bar.exits[i].byStop)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    TurtlePresentationStopCode(bar.exits[i].unitsLeft));
      if(bar.exits[i].byChannel)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    (system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D"));
   }
   if(bar.exitCount == 0 && state.dir == 0)
      TurtleIndicatorReplayAppendReason(
         reason, "Không có Entry đủ điều kiện");

   for(int i = 0; i < bar.entryCount; i++)
   {
      string entryReason =
         bar.entries[i].direction > 0 ? "Entry LONG" : "Entry SHORT";
      if(bar.entries[i].failsafe) entryReason += " FS55";
      TurtleIndicatorReplayAppendReason(reason, entryReason);
   }
   for(int i = 0; i < bar.addCount; i++)
      TurtleIndicatorReplayAppendReason(
         reason, "Add " + IntegerToString(bar.adds[i].units) + "U");
   if(StringLen(reason) == 0)
      reason = "Không có sự kiện mới; giữ vị thế";
   if(bar.assumed)
      reason = "Giả định OHLC; " + reason;
   barReason = reason;
}

void TurtleIndicatorReplayDisplayOnly(
   int i,
   const double &high[],
   const double &low[],
   const double &close[],
   const TurtleParams &params,
   const double &n[],
   TurtleIndicatorPresentation &presentation)
{
   TurtlePresentationReset(presentation);
   presentation.n = TurtleN(
      i, i > N_PERIOD ? n[i - 1] : 0.0, high, low, close);
   if(i < FAILSAFE) return;
   presentation.enHi = HH(high, i, TurtleEntryLen(params.system));
   presentation.enLo = LL(low, i, TurtleEntryLen(params.system));
   presentation.entryMid =
      MID(high, low, i, TurtleEntryLen(params.system));
   presentation.exHi = HH(high, i, TurtleExitLen(params.system));
   presentation.exLo = LL(low, i, TurtleExitLen(params.system));
}

void TurtleIndicatorReplayMapEvents(
   const TurtleBar &bar,
   TurtleIndicatorPresentation &presentation)
{
   for(int event = 0; event < bar.entryCount; event++)
   {
      if(bar.entries[event].direction > 0)
         presentation.buy = bar.entries[event].price;
      else
         presentation.sell = bar.entries[event].price;
   }

   for(int event = 0; event < bar.addCount && event < 3; event++)
   {
      if(event == 0)
      {
         if(bar.adds[event].direction > 0)
            presentation.addBuy = bar.adds[event].price;
         else
            presentation.addSell = bar.adds[event].price;
      }
      else if(event == 1)
      {
         if(bar.adds[event].direction > 0)
            presentation.addBuy2 = bar.adds[event].price;
         else
            presentation.addSell2 = bar.adds[event].price;
      }
      else if(bar.adds[event].direction > 0)
         presentation.addBuy3 = bar.adds[event].price;
      else
         presentation.addSell3 = bar.adds[event].price;
   }

   for(int event = 0; event < bar.exitCount && event < MAX_UNITS; event++)
   {
      if(event == 0)
         presentation.exit = bar.exits[event].price;
      else if(event == 1)
         presentation.exit2 = bar.exits[event].price;
      else if(event == 2)
         presentation.exit3 = bar.exits[event].price;
      else
         presentation.exit4 = bar.exits[event].price;
   }
}

void TurtleIndicatorReplayStepD1(
   State &state,
   const TurtleParams &params,
   int i,
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   TurtleBar &bar)
{
   ZeroMemory(bar);
   if(i < FAILSAFE) return;
   TurtleOHLCReplayStep(
      state, params, i, n[i - 1],
      open, high, low, close, bar);
}

void TurtleIndicatorReplayBuildPresentation(
   const State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   const TurtleBar &bar,
   string &barReason,
   TurtleIndicatorPresentation &presentation)
{
   TurtlePresentationReset(presentation);
   presentation.n = TurtleN(
      i, i > N_PERIOD ? n[i - 1] : 0.0, high, low, close);
   if(i < FAILSAFE) return;

   TurtleIndicatorReplaySetBarReason(
      state, bar, params.system, barReason);

   presentation.enHi = bar.enHi;
   presentation.enLo = bar.enLo;
   presentation.entryMid =
      bar.enHi > 0.0 && bar.enLo > 0.0
      ? (bar.enHi + bar.enLo) * 0.5 : EMPTY_VALUE;
   presentation.exHi = bar.exHi;
   presentation.exLo = bar.exLo;
   TurtleIndicatorReplayMapEvents(bar, presentation);

   if(bar.assumed)
   {
      presentation.assumed = close[i];
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ASSUMED", 0),
         time[i], close[i], true,
         "OHLC ASSUMPTION", clrOrangeRed);
   }

   for(int event = 0; event < bar.exitCount; event++)
   {
      if(bar.exits[event].price <= 0) continue;
      string label = "";
      string tooltip = "";
      color labelColor =
         TurtlePresentationDirColor(bar.exits[event].direction);
      if(bar.exits[event].byStop)
      {
         int matchingStops = 0;
         bool alreadyDisplayed = false;
         for(int candidate = 0; candidate < bar.exitCount; candidate++)
         {
            if(!bar.exits[candidate].byStop ||
               bar.exits[candidate].byChannel !=
                  bar.exits[event].byChannel ||
               bar.exits[candidate].price != bar.exits[event].price)
               continue;

            matchingStops++;
            if(candidate < event)
               alreadyDisplayed = true;
         }
         if(!alreadyDisplayed)
         {
            tooltip = matchingStops > 1
                      ? "STOP 2N ×" +
                        IntegerToString(matchingStops)
                      : TurtlePresentationStopCode(
                           bar.exits[event].unitsLeft);
            label = "×";
            labelColor = clrRed;
         }
      }
      if(bar.exits[event].byChannel)
         TurtleIndicatorReplayAppendBarLabel(
            label, params.system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D");
      if(bar.exits[event].byStop && bar.exits[event].byChannel)
         TurtleIndicatorReplayAppendBarLabel(
            tooltip,
            params.system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D");
      if(StringLen(label) == 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "EXIT", event),
         time[i], bar.exits[event].price,
         bar.exits[event].direction < 0, label,
         labelColor, false, tooltip);
   }

   for(int event = 0; event < bar.entryCount; event++)
   {
      if(bar.entries[event].price <= 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ENTRY", event),
         time[i], bar.entries[event].price,
         bar.entries[event].direction > 0,
         TurtlePresentationUnitCode(1, bar.entries[event].failsafe),
         TurtlePresentationDirColor(bar.entries[event].direction));
   }

   for(int event = 0; event < bar.addCount; event++)
   {
      if(bar.adds[event].price <= 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ADD", event),
         time[i], bar.adds[event].price,
         bar.adds[event].direction > 0,
         TurtlePresentationUnitCode(bar.adds[event].units, false),
         TurtlePresentationDirColor(bar.adds[event].direction),
         true);
   }

   if(state.dir != 0)
      presentation.stopLine = state.stop[state.units - 1];
}

void TurtleIndicatorReplayOHLC(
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
   TurtleBar &bar,
   TurtleIndicatorPresentation &presentation)
{
   TurtleIndicatorReplayStepD1(
      state, params, i, open, high, low, close, n, bar);
   TurtleIndicatorReplayBuildPresentation(
      state, params, i, time, high, low, close, n,
      bar, barReason, presentation);
}

#endif
