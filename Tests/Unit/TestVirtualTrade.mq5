#property script_show_inputs

#include "..\TestSupport.mqh"

void OnStart()
{
   TurtleParams params;
   InitParams(params, SYSTEM_1);

   VirtualState state;
   ZeroMemory(state);
   state.active = true;
   state.dir = 1;
   state.entry = 100.0;
   state.stop = 98.0;
   bool won = true;
   bool ambiguous = true;
   bool shouldClose = TurtleVirtualResolveExit(
      state, params, 120.0, 90.0, 99.0, 101.0, 98.0,
      won, ambiguous);
   Check("TC235_virtual_exit_resolution_does_not_mutate_state",
         shouldClose &&
         !won &&
         !ambiguous &&
         state.active &&
         !state.hasHistory);
   if(shouldClose)
      TurtleVirtualRecordClose(state, won);
   Check("TC231_virtual_stop_closes_losing_trade",
         !state.active &&
         state.dir == 0 &&
         state.hasHistory &&
         !state.lastWin &&
         !TurtleVirtualShouldSkipBreakout(state));

   ZeroMemory(state);
   state.active = true;
   state.dir = 1;
   state.entry = 90.0;
   state.stop = 70.0;
   shouldClose = TurtleVirtualResolveExit(
      state, params, 120.0, 95.0, 99.0, 101.0, 94.0,
      won, ambiguous);
   if(shouldClose)
      TurtleVirtualRecordClose(state, won);
   Check("TC232_virtual_channel_close_records_winner",
         !state.active &&
         state.hasHistory &&
         state.lastWin &&
         !ambiguous &&
         TurtleVirtualShouldSkipBreakout(state));

   TurtleVirtualOpen(state, 1, 100.0, 2.0);
   Check("TC233_virtual_breakout_starts_after_close",
         state.active &&
         state.dir == 1 &&
         state.entry == 100.0 &&
         state.stop == 96.0);

   InitParams(params, SYSTEM_1);
   ZeroMemory(state);
   TurtleVirtualOpen(state, 1, 100.0, 2.0);
   bool stopHit = TurtleVirtualEntryStopHit(state, 103.0, 95.0);
   Check("TC234_entry_bar_stop_is_detected_without_guessing_order",
         stopHit &&
         state.active &&
         state.dir == 1 &&
         !state.hasHistory);

   PrintFormat("TestVirtualTrade: %d passed, %d failed",
               g_passed, g_failed);
}
