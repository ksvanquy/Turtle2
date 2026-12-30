#property script_show_inputs

#include "..\TestSupport.mqh"

void InitReplayData(int direction,
                    double &o[], double &h[],
                    double &l[], double &c[])
{
   InitPrimary(h, l, c);
   ArrayResize(o, 56);
   for(int i = 0; i < 56; i++)
      o[i] = direction > 0 ? 95.0 : 100.0;
   if(direction < 0)
   {
      for(int i = 0; i < 56; i++)
      {
         h[i] = i < 35 ? 120.0 : 110.0;
         l[i] = 90.0;
         c[i] = 100.0;
      }
   }
   else
   {
      for(int i = 35; i < 56; i++)
         l[i] = 90.0;
   }
}

void CheckDirectionalRules(int direction, const string side,
                           const int firstTest,
                           const int stopBeforeAddTest)
{
   double o[], h[], l[], c[];
   InitReplayData(direction, o, h, l, c);
   if(direction > 0)
      l[0] = 80.0;
   TurtleParams params;
   InitParams(params, SYSTEM_2);
   TurtleBar bar;
   State state;

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = 100.0;
   state.stop[0] = direction > 0 ? 98.0 : 102.0;
   o[55] = direction > 0 ? 97.0 : 103.0;
   h[55] = direction > 0 ? 103.0 : 105.0;
   l[55] = direction > 0 ? 96.0 : 87.0;
   c[55] = direction > 0 ? 97.0 : 103.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest) + "_" + side +
         "_rule1_gap_exit_at_open_before_add",
         bar.exitCount == 1 &&
         bar.exits[0].byStop &&
         bar.exits[0].price == o[55] &&
         bar.addCount == 0 &&
         bar.entryCount == 0 &&
         state.dir == 0);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 2;
   state.n = 1.0;
   state.lastFill = direction > 0 ? 120.0 : 80.0;
   state.stop[0] = direction > 0 ? 85.0 : 115.0;
   state.stop[1] = direction > 0 ? 98.0 : 102.0;
   o[55] = 100.0;
   h[55] = direction > 0 ? 100.0 : 116.0;
   l[55] = direction > 0 ? 84.0 : 90.0;
   c[55] = direction > 0 ? 86.0 : 114.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 1) + "_" + side +
         "_rule2_nearest_exit_then_remaining_level",
         bar.exitCount == 2 &&
         bar.exits[0].byStop &&
         bar.exits[0].unitsLeft == 1 &&
         bar.exits[1].byChannel &&
         bar.exits[1].unitsLeft == 0 &&
         state.dir == 0);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = direction > 0 ? 120.0 : 80.0;
   state.stop[0] = direction > 0 ? 85.0 : 115.0;
   o[55] = direction > 0 ? 95.0 : 105.0;
   l[55] = direction > 0 ? 79.0 : 109.0;
   h[55] = direction > 0 ? 100.0 : 121.0;
   c[55] = direction > 0 ? 81.0 : 120.5;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 2) + "_" + side +
         "_rule3_reverse_breakout_enters_after_exit",
         bar.exitCount == 1 &&
         bar.exits[0].byChannel &&
         bar.entryCount == 1 &&
         bar.entries[0].direction == -direction &&
         state.dir == -direction);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = direction > 0 ? 120.0 : 80.0;
   state.stop[0] = direction > 0 ? 85.0 : 115.0;
   o[55] = direction > 0 ? 95.0 : 105.0;
   h[55] = direction > 0 ? 101.0 : 111.0;
   l[55] = direction > 0 ? 89.0 : 89.0;
   c[55] = direction > 0 ? 95.0 : 105.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 3) + "_" + side +
         "_rule4_same_direction_breakout_does_not_reenter",
         bar.exitCount == 1 &&
         bar.exits[0].byChannel &&
         bar.entryCount == 0 &&
         state.dir == 0);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = 100.0;
   state.stop[0] = direction > 0 ? 98.0 : 115.0;
   o[55] = direction > 0 ? 99.0 : 105.0;
   h[55] = direction > 0 ? 102.0 : 111.0;
   l[55] = direction > 0 ? 89.0 : 98.0;
   c[55] = direction > 0 ? 95.0 : 105.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 4) + "_" + side +
         "_rule5_add_before_exit",
         bar.assumed &&
         bar.addCount == 3 &&
         bar.exitCount > 0 &&
         bar.entryCount == 0 &&
         state.dir == 0);

   ZeroMemory(state);
   o[55] = direction > 0 ? 100.2 : 89.8;
   h[55] = direction > 0 ? 100.6 : 92.0;
   l[55] = direction > 0 ? 98.0 : 89.5;
   c[55] = direction > 0 ? 98.3 : 91.7;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 5) + "_" + side +
         "_rule6_entry_stop_safe_close_holds",
         bar.entryCount == 1 &&
         bar.assumed &&
         bar.exitCount == 0 &&
         state.dir == direction &&
         state.units == 1);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = 100.0;
   state.stop[0] = direction > 0 ? 98.0 : 102.0;
   o[55] = direction > 0 ? 100.0 : 100.0;
   h[55] = direction > 0 ? 100.6 : 101.6;
   l[55] = direction > 0 ? 98.4 : 99.4;
   c[55] = direction > 0 ? 98.6 : 101.4;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 6) + "_" + side +
         "_rule6_add_stop_safe_close_holds",
         bar.addCount == 1 &&
         bar.assumed &&
         bar.exitCount == 0 &&
         state.dir == direction &&
         state.units == 2);

   ZeroMemory(state);
   state.dir = direction;
   state.units = 1;
   state.n = 1.0;
   state.lastFill = 100.0;
   state.stop[0] = direction > 0 ? 98.0 : 102.0;
   o[55] = 100.0;
   h[55] = direction > 0 ? 100.6 : 102.2;
   l[55] = direction > 0 ? 97.8 : 99.4;
   c[55] = 100.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(stopBeforeAddTest) + "_" + side +
         "_rule6_not_applied_when_stop_hit_before_add",
         bar.addCount == 1 &&
         bar.assumed &&
         bar.exitCount == 2 &&
         bar.exits[0].byStop &&
         bar.exits[1].byStop &&
         bar.exits[1].unitsLeft == 0 &&
         state.dir == 0);

   ZeroMemory(state);
   o[55] = 100.0;
   h[55] = direction > 0 ? 101.0 : 121.0;
   l[55] = direction > 0 ? 79.0 : 89.0;
   c[55] = 100.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC" + IntegerToString(firstTest + 7) + "_" + side +
         "_rule7_two_sided_entry_has_no_position",
         bar.assumed &&
         bar.entryCount == 0 &&
         state.dir == 0 &&
         state.units == 0);
}

void OnStart()
{
   double h[], l[], c[], o[];
   InitPrimary(h, l, c);
   ArrayResize(o, 56);
   for(int i = 0; i < 56; i++)
      o[i] = 95.0;

   State state;
   TurtleParams params;
   TurtleBar bar;
   InitParams(params, SYSTEM_2);
   ZeroMemory(state);

   h[55] = 102.0;
   l[55] = 100.0;
   o[55] = 100.2;
   c[55] = 101.5;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC216_ohlc_replay_entry_and_add",
         bar.entryCount == 1 &&
         bar.entries[0].direction == 1 &&
         bar.addCount == 3 &&
         bar.adds[0].direction == 1 &&
         state.dir == 1 &&
         state.units == 4);
   CheckNear(
      "TC217_ohlc_replay_entry_price", bar.entries[0].price, 100.2);
   CheckNear("TC218_ohlc_replay_add_price", bar.adds[0].price, 100.7);
   CheckNear("TC236_ohlc_replay_keeps_last_add", bar.adds[2].price, 101.7);

   ZeroMemory(state);
   h[55] = 100.5;
   l[55] = 98.0;
   o[55] = 100.2;
   c[55] = 97.9;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC238_entry_and_initial_stop_close_beyond_stop_executes",
         !bar.assumed &&
         bar.entryCount == 1 &&
         bar.exitCount == 1 &&
         bar.exits[0].byStop &&
         state.dir == 0 &&
         state.units == 0);

   TurtleParams system1;
   InitParams(system1, SYSTEM_1);
   ZeroMemory(state);
   h[55] = 100.5;
   l[55] = 98.0;
   o[55] = 100.2;
   c[55] = 97.9;
   TurtleOHLCReplayStep(
      state, system1, 55, 1.0, o, h, l, c, bar);
   Check("TC239_virtual_entry_stop_uses_close_and_records_loss",
         !bar.assumed &&
         !state.virt.active &&
         state.virt.hasHistory &&
         !state.virt.lastWin &&
         state.dir == 0);

   ZeroMemory(state);
   state.virt.active = true;
   state.virt.dir = 1;
   state.virt.entry = 80.0;
   state.virt.stop = 60.0;
   h[55] = 100.0;
   l[55] = 89.0;
   o[55] = 95.0;
   c[55] = 91.0;
   TurtleOHLCReplayStep(
      state, system1, 55, 10.0, o, h, l, c, bar);
   Check("TC303_virtual_win_then_reverse_breakout_allows_failsafe",
         state.virt.active &&
         state.virt.dir == -1 &&
         state.virt.hasHistory &&
         state.virt.lastWin &&
         state.dir == -1 &&
         state.isFailsafe &&
         bar.entryCount == 1 &&
         bar.entries[0].failsafe);

   ZeroMemory(state);
   state.virt.active = true;
   state.virt.dir = 1;
   state.virt.entry = 100.0;
   state.virt.stop = 95.0;
   h[55] = 100.0;
   l[55] = 89.0;
   o[55] = 95.0;
   c[55] = 91.0;
   TurtleOHLCReplayStep(
      state, system1, 55, 10.0, o, h, l, c, bar);
   Check("TC304_virtual_loss_then_reverse_breakout_allows_system1",
         state.virt.active &&
         state.virt.dir == -1 &&
         state.virt.hasHistory &&
         !state.virt.lastWin &&
         state.dir == -1 &&
         !state.isFailsafe &&
         bar.entryCount == 1 &&
         !bar.entries[0].failsafe);

   ZeroMemory(state);
   state.dir = 1;
   state.units = 2;
   state.n = 1.0;
   state.lastFill = 120.0;
   state.stop[0] = 85.0;
   state.stop[1] = 98.0;
   l[0] = 80.0;
   h[55] = 100.0;
   l[55] = 84.0;
   o[55] = 100.0;
   c[55] = 86.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC240_nearest_stop_then_channel_closes_remaining_units",
         !bar.assumed &&
         bar.exitCount == 2 &&
         bar.exits[0].byStop &&
         bar.exits[0].unitsLeft == 1 &&
         bar.exits[1].byChannel &&
         bar.exits[1].unitsLeft == 0 &&
         state.dir == 0);

   l[0] = 90.0;
   ZeroMemory(state);
   h[55] = 101.0;
   l[55] = 89.0;
   o[55] = 95.0;
   c[55] = 95.0;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, c, bar);
   Check("TC247_two_sided_breakout_is_assumed_without_entry",
         bar.assumed &&
         state.dir == 0 &&
         bar.entryCount == 0);

   ArrayResize(h, 57);
   ArrayResize(l, 57);
   ArrayResize(c, 57);
   ArrayResize(o, 57);
   h[56] = 101.8;
   l[56] = 100.0;
   c[56] = 101.6;
   o[56] = 101.0;
   TurtleOHLCReplayStep(
      state, params, 56, 1.0, o, h, l, c, bar);
   Check("TC248_replay_continues_after_assumed_bar",
         !bar.assumed &&
         bar.entryCount == 1 &&
         bar.entries[0].direction == 1 &&
         bar.addCount == 1 &&
         state.dir == 1 &&
         state.units == 2);

   CheckDirectionalRules(1, "long", 280, 296);
   CheckDirectionalRules(-1, "short", 288, 297);

   for(int direction = 1; direction >= -1; direction -= 2)
   {
      InitReplayData(direction, o, h, l, c);
      ArrayResize(o, 57);
      ArrayResize(h, 57);
      ArrayResize(l, 57);
      ArrayResize(c, 57);
      ZeroMemory(state);
      state.dir = direction;
      state.units = 2;
      state.n = 1.0;
      state.lastFill = 100.0;
      state.stop[0] = direction > 0 ? 95.0 : 105.0;
      state.stop[1] = direction > 0 ? 98.0 : 102.0;
      o[55] = direction > 0 ? 99.0 : 101.0;
      h[55] = direction > 0 ? 99.5 : 103.0;
      l[55] = direction > 0 ? 97.0 : 100.5;
      c[55] = direction > 0 ? 97.5 : 102.5;
      TurtleOHLCReplayStep(
         state, params, 55, 1.0, o, h, l, c, bar);
      bool partialStopApplied =
         bar.exitCount == 1 &&
         bar.exits[0].byStop &&
         bar.exits[0].unitsLeft == 1 &&
         state.units == 1;

      o[56] = 100.0;
      h[56] = direction > 0 ? 100.6 : 100.1;
      l[56] = direction > 0 ? 99.5 : 99.4;
      c[56] = direction > 0 ? 100.4 : 99.6;
      TurtleOHLCReplayStep(
         state, params, 56, 1.0, o, h, l, c, bar);
      Check(direction > 0
            ? "TC311_long_can_add_after_partial_stop"
            : "TC312_short_can_add_after_partial_stop",
            partialStopApplied &&
            bar.addCount == 1 &&
            bar.adds[0].price == (direction > 0 ? 100.5 : 99.5) &&
            state.units == 2);
   }

   PrintFormat("TestOHLCReplay: %d passed, %d failed",
               g_passed, g_failed);
}
