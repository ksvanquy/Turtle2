#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Replay\TurtleIntrabarReplay.mqh>

void OnStart()
{
   TurtleParams params;
   InitParams(params, SYSTEM_2);
   params.tick = 0.01;

   datetime day = D'2024.01.01 00:00';
   MqlRates rates[];
   ArrayResize(rates, 2);
   ArraySetAsSeries(rates, false);
   rates[0].time = day;
   rates[0].open = 95.0;
   rates[0].high = 101.0;
   rates[0].low = 95.0;
   rates[0].close = 100.0;
   rates[1].time = day + 3600;
   rates[1].open = 100.0;
   rates[1].high = 105.0;
   rates[1].low = 89.0;
   rates[1].close = 100.0;

   State before;
   ZeroMemory(before);
   State after;
   after = before;
   TurtleBar d1Bar;
   ZeroMemory(d1Bar);
   d1Bar.assumed = true;
   d1Bar.enHi = 100.0;
   d1Bar.enLo = 90.0;
   d1Bar.exHi = 120.0;
   d1Bar.exLo = 80.0;

   TurtleBar result;
   int status = TurtleIntrabarReplayRates(
      before, after, params, day, 105.01, 89.0,
      10.0, 120.0, 80.0, d1Bar,
      rates, ArraySize(rates), result);
   Check("TC300_h1_replay_uses_sequential_bars_and_d1_levels",
         status == TURTLE_INTRABAR_REPLAY_USED &&
         after.dir == 1 &&
         after.units == 1 &&
         result.entryCount == 1 &&
         result.entries[0].direction == 1 &&
         !result.assumed);

   State unchanged;
   unchanged = before;
   TurtleBar fallbackBar;
   status = TurtleIntrabarReplayRates(
      before, unchanged, params, day, 105.02, 89.0,
      10.0, 120.0, 80.0, d1Bar,
      rates, ArraySize(rates), fallbackBar);
   Check("TC301_h1_replay_falls_back_when_daily_high_differs",
         status == TURTLE_INTRABAR_REPLAY_FALLBACK &&
         unchanged.dir == before.dir &&
         unchanged.units == before.units);

   MqlRates reentryRates[];
   ArrayResize(reentryRates, 3);
   ArraySetAsSeries(reentryRates, false);
   reentryRates[0].time = day;
   reentryRates[0].open = 100.0;
   reentryRates[0].high = 101.0;
   reentryRates[0].low = 98.0;
   reentryRates[0].close = 100.5;
   reentryRates[1].time = day + 60;
   reentryRates[1].open = 99.8;
   reentryRates[1].high = 100.0;
   reentryRates[1].low = 95.0;
   reentryRates[1].close = 95.5;
   reentryRates[2].time = day + 120;
   reentryRates[2].open = 100.0;
   reentryRates[2].high = 101.0;
   reentryRates[2].low = 98.0;
   reentryRates[2].close = 100.5;

   State reentryBefore;
   ZeroMemory(reentryBefore);
   State reentryAfter;
   reentryAfter = reentryBefore;
   TurtleBar reentryD1Bar;
   ZeroMemory(reentryD1Bar);
   reentryD1Bar.enHi = 100.0;
   reentryD1Bar.enLo = 90.0;
   reentryD1Bar.exHi = 120.0;
   reentryD1Bar.exLo = 80.0;
   TurtleBar reentryResult;
   status = TurtleIntrabarReplayRates(
      reentryBefore, reentryAfter, params, day, 101.0, 95.0,
      2.0, 120.0, 80.0, reentryD1Bar,
      reentryRates, ArraySize(reentryRates), reentryResult);
   Check("TC307_intrabar_replay_blocks_same_direction_reentry_after_exit",
         status == TURTLE_INTRABAR_REPLAY_USED &&
         reentryResult.entryCount == 1 &&
         reentryResult.exitCount == 1 &&
         reentryResult.exits[0].byStop &&
         reentryAfter.dir == 0 &&
         reentryAfter.units == 0);

   MqlRates bothDirectionRates[];
   ArrayResize(bothDirectionRates, 5);
   ArraySetAsSeries(bothDirectionRates, false);
   bothDirectionRates[0].time = day;
   bothDirectionRates[0].open = 100.0;
   bothDirectionRates[0].high = 101.0;
   bothDirectionRates[0].low = 98.0;
   bothDirectionRates[0].close = 100.5;
   bothDirectionRates[1].time = day + 60;
   bothDirectionRates[1].open = 99.8;
   bothDirectionRates[1].high = 100.0;
   bothDirectionRates[1].low = 95.0;
   bothDirectionRates[1].close = 95.5;
   bothDirectionRates[2].time = day + 120;
   bothDirectionRates[2].open = 89.5;
   bothDirectionRates[2].high = 90.0;
   bothDirectionRates[2].low = 89.0;
   bothDirectionRates[2].close = 89.5;
   bothDirectionRates[3].time = day + 180;
   bothDirectionRates[3].open = 89.5;
   bothDirectionRates[3].high = 94.0;
   bothDirectionRates[3].low = 89.0;
   bothDirectionRates[3].close = 94.0;
   bothDirectionRates[4].time = day + 240;
   bothDirectionRates[4].open = 100.0;
   bothDirectionRates[4].high = 101.0;
   bothDirectionRates[4].low = 95.0;
   bothDirectionRates[4].close = 100.5;

   State bothDirectionAfter;
   bothDirectionAfter = reentryBefore;
   TurtleBar bothDirectionResult;
   status = TurtleIntrabarReplayRates(
      reentryBefore, bothDirectionAfter, params, day, 101.0, 89.0,
      2.0, 120.0, 80.0, reentryD1Bar,
      bothDirectionRates, ArraySize(bothDirectionRates),
      bothDirectionResult);
   Check("TC308_intrabar_replay_remembers_both_exited_directions",
         status == TURTLE_INTRABAR_REPLAY_USED &&
         bothDirectionResult.entryCount == 2 &&
         bothDirectionResult.entries[0].direction == 1 &&
         bothDirectionResult.entries[1].direction == -1 &&
         bothDirectionResult.exitCount == 2 &&
         bothDirectionAfter.dir == 0 &&
         bothDirectionAfter.units == 0);

   TurtleParams virtualParams;
   InitParams(virtualParams, SYSTEM_1);
   virtualParams.tick = 0.01;
   MqlRates virtualRates[];
   ArrayResize(virtualRates, 2);
   ArraySetAsSeries(virtualRates, false);
   virtualRates[0].time = day;
   virtualRates[0].open = 96.0;
   virtualRates[0].high = 99.0;
   virtualRates[0].low = 94.0;
   virtualRates[0].close = 96.0;
   virtualRates[1].time = day + 60;
   virtualRates[1].open = 99.0;
   virtualRates[1].high = 101.0;
   virtualRates[1].low = 96.0;
   virtualRates[1].close = 100.0;

   State virtualBefore;
   ZeroMemory(virtualBefore);
   virtualBefore.virt.active = true;
   virtualBefore.virt.dir = 1;
   virtualBefore.virt.entry = 90.0;
   virtualBefore.virt.stop = 80.0;
   State virtualAfter;
   virtualAfter = virtualBefore;
   TurtleBar virtualD1Bar;
   ZeroMemory(virtualD1Bar);
   virtualD1Bar.enHi = 100.0;
   virtualD1Bar.enLo = 80.0;
   virtualD1Bar.exHi = 120.0;
   virtualD1Bar.exLo = 95.0;
   TurtleBar virtualResult;
   status = TurtleIntrabarReplayRates(
      virtualBefore, virtualAfter, virtualParams, day,
      101.0, 94.0, 1.0, 150.0, 50.0,
      virtualD1Bar, virtualRates, ArraySize(virtualRates),
      virtualResult);
   Check("TC309_intrabar_replay_blocks_same_direction_virtual_reentry",
         status == TURTLE_INTRABAR_REPLAY_USED &&
         virtualAfter.virt.hasHistory &&
         virtualAfter.virt.lastWin &&
         !virtualAfter.virt.active);

   PrintFormat("TestIndicatorH1Replay: %d passed, %d failed",
               g_passed, g_failed);
}
