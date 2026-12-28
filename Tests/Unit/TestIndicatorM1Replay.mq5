#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\IndicatorIntrabarReplay.mqh>

void OnStart()
{
   TurtleParams params;
   InitParams(params, SYSTEM_2);
   params.tick = 0.01;

   datetime day = D'2024.01.01 00:00';
   MqlRates rates[];
   ArrayResize(rates, 5);
   ArraySetAsSeries(rates, false);

   rates[0].time = day - 60;
   rates[0].high = 500.0;
   rates[0].low = 1.0;
   rates[1].time = day;
   rates[1].open = 95.0;
   rates[1].high = 101.0;
   rates[1].low = 95.0;
   rates[1].close = 100.0;
   rates[2].time = day + 60;
   rates[2].open = 100.0;
   rates[2].high = 105.0;
   rates[2].low = 95.0;
   rates[2].close = 102.0;
   rates[3].time = day + 120;
   rates[3].open = 102.0;
   rates[3].high = 102.0;
   rates[3].low = 89.0;
   rates[3].close = 100.0;
   rates[4].time = day + PeriodSeconds(PERIOD_D1);
   rates[4].high = 500.0;
   rates[4].low = 1.0;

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
   int status = TurtleIndicatorIntrabarReplayRates(
      before, after, params, day, 105.0, 89.0,
      10.0, 120.0, 80.0, d1Bar,
      rates, ArraySize(rates), result);
   Check("TC302_m1_replay_uses_sequential_bars_and_d1_levels",
         status == TURTLE_INTRABAR_REPLAY_USED &&
         after.dir == 1 &&
         after.units == 1 &&
         result.entryCount == 1 &&
         result.entries[0].direction == 1 &&
         !result.assumed);

   State unchanged;
   unchanged = before;
   TurtleBar fallbackBar;
   status = TurtleIndicatorIntrabarReplayRates(
      before, unchanged, params, day, 105.02, 89.0,
      10.0, 120.0, 80.0, d1Bar,
      rates, ArraySize(rates), fallbackBar);
   Check("TC303_m1_replay_falls_back_when_daily_high_differs",
         status == TURTLE_INTRABAR_REPLAY_FALLBACK &&
         unchanged.dir == before.dir &&
         unchanged.units == before.units);

   PrintFormat("TestIndicatorM1Replay: %d passed, %d failed",
               g_passed, g_failed);
}
