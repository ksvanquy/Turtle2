#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\IndicatorReplay.mqh>
#include <Turtle\Adapter\IndicatorReplayController.mqh>

void OnStart()
{
   datetime eventTime = D'2024.01.01 00:00';
   string firstAddKey =
      TurtleIndicatorReplayEventKey(eventTime, "ADD", 0);
   Check("TC250_event_key_uses_timestamp_and_sequence",
         firstAddKey ==
         "OHLC_" + IntegerToString((long)eventTime) + "_ADD_0");
   Check("TC251_event_key_distinguishes_same_bar_events",
         firstAddKey !=
            TurtleIndicatorReplayEventKey(eventTime, "ADD", 1) &&
         firstAddKey !=
            TurtleIndicatorReplayEventKey(eventTime, "EXIT", 0) &&
         firstAddKey !=
            TurtleIndicatorReplayEventKey(
               eventTime + 86400, "ADD", 0));

   datetime replayFrom = D'2024.01.03 00:00';
   ArrayResize(g_h1PendingTimes, 3);
   g_h1PendingTimes[0] = replayFrom - 86400;
   g_h1PendingTimes[1] = replayFrom;
   g_h1PendingTimes[2] = replayFrom + 86400;
   ArrayResize(g_m1PendingTimes, 2);
   g_m1PendingTimes[0] = replayFrom - 86400;
   g_m1PendingTimes[1] = replayFrom + 86400;
   Check("TC310_pending_drop_keeps_dates_before_replay_and_drops_later",
         TurtleIndicatorDropPendingFrom(replayFrom) &&
         ArraySize(g_h1PendingTimes) == 1 &&
         g_h1PendingTimes[0] == replayFrom - 86400 &&
         ArraySize(g_m1PendingTimes) == 1 &&
         g_m1PendingTimes[0] == replayFrom - 86400);

   TurtleBar eventBar;
   ZeroMemory(eventBar);
   eventBar.addCount = 3;
   for(int event = 0; event < eventBar.addCount; event++)
   {
      eventBar.adds[event].direction = event == 2 ? 1 : -1;
      eventBar.adds[event].price = 20.0 + event;
   }
   eventBar.exitCount = 4;
   for(int event = 0; event < eventBar.exitCount; event++)
      eventBar.exits[event].price = 30.0 + event;

   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   TurtleIndicatorReplayMapEvents(eventBar, presentation);
   Check("TC244_replay_maps_all_add_and_exit_events_to_presentation",
         presentation.addSell == 20.0 &&
         presentation.addSell2 == 21.0 &&
         presentation.addBuy3 == 22.0 &&
         presentation.exit == 30.0 &&
         presentation.exit2 == 31.0 &&
         presentation.exit3 == 32.0 &&
         presentation.exit4 == 33.0);

   TurtleParams params;
   InitParams(params, SYSTEM_2);
   double high[], low[], close[], n[];
   datetime time[];
   InitPrimary(high, low, close);
   ArrayResize(n, 56);
   ArrayResize(time, 56);
   ArrayInitialize(n, 0.0);
   for(int i = 0; i < 56; i++)
      time[i] = D'2024.01.01 00:00' + i * PeriodSeconds(PERIOD_D1);

   State state;
   ZeroMemory(state);
   TurtleBar stopBar;
   ZeroMemory(stopBar);
   stopBar.enHi = 100.0;
   stopBar.enLo = 80.0;
   stopBar.exHi = 110.0;
   stopBar.exLo = 90.0;
   stopBar.exitCount = 4;
   stopBar.exits[0].direction = 1;
   stopBar.exits[0].price = 98.0;
   stopBar.exits[0].byStop = true;
   stopBar.exits[0].unitsLeft = 3;
   stopBar.exits[1].direction = 1;
   stopBar.exits[1].price = 98.0;
   stopBar.exits[1].byStop = true;
   stopBar.exits[1].unitsLeft = 2;
   stopBar.exits[2].direction = 1;
   stopBar.exits[2].price = 97.0;
   stopBar.exits[2].byStop = true;
   stopBar.exits[2].unitsLeft = 1;
   stopBar.exits[3].direction = 1;
   stopBar.exits[3].price = 98.0;
   stopBar.exits[3].byChannel = true;
   stopBar.exits[3].unitsLeft = 0;
   string reason = "";
   TurtleIndicatorReplayBuildPresentation(
      state, params, 55, time, high, low, close, n,
      stopBar, reason, presentation);
   Check("TC306_display_groups_same_price_stop_exits_with_stop_label",
         stopBar.exitCount == 4 &&
         presentation.exit == 98.0 &&
         presentation.exit2 == 98.0 &&
         presentation.exit3 == 97.0 &&
         presentation.exit4 == 98.0 &&
         presentation.labelCount == 3 &&
         presentation.labels[0].text == "× STOP 2N" &&
         presentation.labels[0].tooltip == "STOP 2N ×2" &&
         presentation.labels[0].clr == clrRed &&
         presentation.labels[1].text == "× STOP 2N" &&
         presentation.labels[1].tooltip == "STOP 2N →1U" &&
         presentation.labels[2].text == "EXIT 20D");

   PrintFormat("TestIndicatorReplay: %d passed, %d failed",
               g_passed, g_failed);
}
