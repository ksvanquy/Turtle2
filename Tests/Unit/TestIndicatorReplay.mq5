#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\IndicatorReplay.mqh>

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

   PrintFormat("TestIndicatorReplay: %d passed, %d failed",
               g_passed, g_failed);
}
