#property script_show_inputs

#include "..\TestSupport.mqh"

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
   c[55] = 100.8;
   TurtleOHLCReplayStep(
      state, params, 55, 1.0, o, h, l, false, bar);
   Check("TC216_ohlc_replay_entry_and_add",
         bar.entryDir == 1 &&
         bar.addCount == 3 &&
         bar.adds[0].direction == 1 &&
         state.dir == 1 &&
         state.units == 4 &&
         !state.replayPaused);
   CheckNear("TC217_ohlc_replay_entry_price", bar.entryPx, 100.2);
   CheckNear("TC218_ohlc_replay_add_price", bar.adds[0].price, 100.7);
   CheckNear("TC236_ohlc_replay_keeps_last_add", bar.adds[2].price, 101.7);

   State ambiguousState;
   ZeroMemory(ambiguousState);
   h[55] = 101.0;
   l[55] = 89.0;
   o[55] = 95.0;
   TurtleOHLCReplayStep(
      ambiguousState, params, 55, 1.0, o, h, l, true, bar);
   Check("TC237_two_sided_breakout_pauses_without_entry",
         bar.ambiguous &&
         bar.replayPaused &&
         ambiguousState.replayPaused &&
         ambiguousState.replayPauseIndex == 55 &&
         ambiguousState.dir == 0 &&
         bar.entryDir == 0 &&
         bar.addCount == 0);

   State skippedState;
   ZeroMemory(skippedState);
   TurtleOHLCReplayStep(
      skippedState, params, 55, 1.0, o, h, l, false, bar);
   Check("TC247_two_sided_breakout_is_skipped_without_pausing",
         bar.ambiguous &&
         !bar.replayPaused &&
         !skippedState.replayPaused &&
         skippedState.dir == 0 &&
         bar.entryDir == 0);

   ArrayResize(h, 57);
   ArrayResize(l, 57);
   ArrayResize(c, 57);
   ArrayResize(o, 57);
   h[56] = 102.0;
   l[56] = 100.0;
   c[56] = 101.5;
   o[56] = 101.0;
   TurtleOHLCReplayStep(
      skippedState, params, 56, 1.0, o, h, l, false, bar);
   Check("TC248_replay_continues_and_finds_next_setup",
         !bar.ambiguous &&
         bar.entryDir == 1 &&
         bar.addCount == 1 &&
         skippedState.dir == 1 &&
         skippedState.units == 2 &&
         !skippedState.replayPaused);

   ZeroMemory(ambiguousState);
   h[55] = 100.5;
   l[55] = 98.0;
   o[55] = 100.2;
   TurtleOHLCReplayStep(
      ambiguousState, params, 55, 1.0, o, h, l, true, bar);
   Check("TC238_entry_and_initial_stop_same_bar_pauses",
         bar.ambiguous &&
         ambiguousState.replayPaused &&
         ambiguousState.dir == 0 &&
         ambiguousState.units == 0 &&
         bar.entryDir == 0);

   TurtleParams system1;
   InitParams(system1, SYSTEM_1);
   ZeroMemory(ambiguousState);
   h[55] = 100.5;
   l[55] = 98.0;
   o[55] = 100.2;
   TurtleOHLCReplayStep(
      ambiguousState, system1, 55, 1.0, o, h, l, true, bar);
   Check("TC239_virtual_entry_and_stop_same_bar_pauses",
         bar.ambiguous &&
         ambiguousState.replayPaused &&
         !ambiguousState.virt.active &&
         !ambiguousState.virt.hasHistory);

   for(int i = 0; i < 35; i++)
      l[i] = 80.0;
   h[55] = 100.0;
   l[55] = 89.0;
   o[55] = 95.0;
   ZeroMemory(ambiguousState);
   ambiguousState.dir = 1;
   ambiguousState.units = 1;
   ambiguousState.n = 1.0;
   ambiguousState.lastFill = 100.0;
   ambiguousState.stop[0] = 98.0;
   TurtleOHLCReplayStep(
      ambiguousState, params, 55, 1.0, o, h, l, true, bar);
   Check("TC240_stop_and_channel_exit_same_bar_pauses",
         bar.ambiguous &&
         ambiguousState.replayPaused &&
         ambiguousState.dir == 1 &&
         ambiguousState.units == 1);

   PrintFormat("TestOHLCReplay: %d passed, %d failed",
               g_passed, g_failed);
}
