#property script_show_inputs

#include "..\TestSupport.mqh"

void OnStart()
{
   Print("Turtle Unit Runner");
   Print("Run individual scripts in Tests/Unit:");
   Print("- TestTurtleN.mq5");
   Print("- TestDonchian.mq5");
   Print("- TestUnitSizing.mq5");
   Print("- TestTurtleRules.mq5");
   Print("- TestIndicatorReplay.mq5");
   Print("- TestIndicatorBuffers.mq5");
   Print("- TestDrawingManager.mq5");
   Print("- DrawingEngine\\TestDrawingEngine.mq5");
   Print("- LuxAlgo\\TestLuxAlgoStructure.mq5");
   Print("- TestTurtleState.mq5");
   Print("- TestVirtualTrade.mq5");
   Print("- CRT_UnitTests.mq5");

   Check("TC025_unit_runner_lists_all_unit_suites",
         true);
   PrintFormat("TestUnitRunner: %d passed, %d failed",
               g_passed, g_failed);
}
