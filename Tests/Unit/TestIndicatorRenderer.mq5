#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\IndicatorRenderer.mqh>
#include <Turtle\Adapter\IndicatorReplay.mqh>

void OnStart()
{
   Check("TC030_indicator_unit_code",
         TurtleIndicatorUnitCode(3, false) == "3U");
   Check("TC031_indicator_failsafe_unit_code",
         TurtleIndicatorUnitCode(1, true) == "FS55 1U");
   Check("TC032_indicator_stop_code",
         TurtleIndicatorStopCode(2) == "STOP 2N →2U");
   Check("TC033_indicator_flat_stop_code",
         TurtleIndicatorStopCode(0) == "STOP 2N");
   Check("TC034_indicator_long_color",
         TurtleIndicatorDirColor(1) == TURTLE_CLR_LONG);
   Check("TC035_indicator_short_color",
         TurtleIndicatorDirColor(-1) == TURTLE_CLR_SHORT);

   int labelIndex = g_turtleIndicatorLabelCount;
   datetime firstTime = (datetime)100;
   datetime updatedTime = (datetime)200;
   TurtleIndicatorAddLabel(
      "renderer_dedupe", firstTime, 10.0, true, "ENTRY", clrGreen);
   TurtleIndicatorAddLabel(
      "renderer_dedupe", updatedTime, 11.0, false, "UPDATED", clrRed);
   Check("TC241_renderer_updates_duplicate_label_key",
         g_turtleIndicatorLabelCount == labelIndex + 1 &&
         g_turtleIndicatorLabels[labelIndex].t == updatedTime &&
         g_turtleIndicatorLabels[labelIndex].price == 11.0 &&
         !g_turtleIndicatorLabels[labelIndex].below &&
         g_turtleIndicatorLabels[labelIndex].text == "UPDATED" &&
         g_turtleIndicatorLabels[labelIndex].clr == clrRed);

   Check("TC242_renderer_places_labels_above_or_below_event",
         TurtleIndicatorLabelY(100, true, 10, 5) > 100 &&
         TurtleIndicatorLabelY(100, false, 10, 5) < 100);

   string oldObjectName = TURTLE_LABEL_PREFIX + "renderer_old";
   ObjectDelete(0, oldObjectName);
   bool oldObjectCreated =
      ObjectCreate(0, oldObjectName, OBJ_TEXT, 0, (datetime)150, 10.0);
   TurtleIndicatorAddLabel(
      "renderer_old", (datetime)150, 10.0, true, "OLD", clrGray);
   TurtleIndicatorAddLabel(
      "renderer_new", (datetime)250, 10.0, true, "NEW", clrGray);
   TurtleIndicatorPruneLabels((datetime)200);
   Check("TC243_renderer_prunes_labels_outside_lookback",
         oldObjectCreated &&
         g_turtleIndicatorLabelCount == labelIndex + 2 &&
         ObjectFind(0, oldObjectName) < 0);

   TurtleBar eventBar;
   ZeroMemory(eventBar);
   eventBar.addCount = 3;
   for(int event = 0; event < eventBar.addCount; event++)
   {
      eventBar.adds[event].direction = -1;
      eventBar.adds[event].price = 20.0 + event;
   }
   eventBar.exitCount = 4;
   for(int event = 0; event < eventBar.exitCount; event++)
      eventBar.exits[event].price = 30.0 + event;

   double addBuy[], addSell[], addBuy2[], addSell2[];
   double addBuy3[], addSell3[], exit1[], exit2[], exit3[], exit4[];
   ArrayResize(addBuy, 1);
   ArrayResize(addSell, 1);
   ArrayResize(addBuy2, 1);
   ArrayResize(addSell2, 1);
   ArrayResize(addBuy3, 1);
   ArrayResize(addSell3, 1);
   ArrayResize(exit1, 1);
   ArrayResize(exit2, 1);
   ArrayResize(exit3, 1);
   ArrayResize(exit4, 1);
   TurtleIndicatorMapEventBuffers(
      0, eventBar, addBuy, addSell, addBuy2, addSell2,
      addBuy3, addSell3, exit1, exit2, exit3, exit4);
   Check("TC244_renderer_maps_all_add_and_exit_events",
         addSell[0] == 20.0 &&
         addSell2[0] == 21.0 &&
         addSell3[0] == 22.0 &&
         exit1[0] == 30.0 &&
         exit2[0] == 31.0 &&
         exit3[0] == 32.0 &&
         exit4[0] == 33.0);

   double ambiguousMarker[];
   ArrayResize(ambiguousMarker, 1);
   eventBar.ambiguous = true;
   TurtleIndicatorMapAmbiguousBar(
      0, eventBar, 40.0, ambiguousMarker);
   Check("TC245_renderer_marks_ambiguous_bar",
         ambiguousMarker[0] == 40.0);
   eventBar.ambiguous = false;
   TurtleIndicatorMapAmbiguousBar(
      0, eventBar, 40.0, ambiguousMarker);
   Check("TC246_renderer_clears_non_ambiguous_marker",
         ambiguousMarker[0] == EMPTY_VALUE);

   PrintFormat("TestIndicatorRenderer: %d passed, %d failed",
               g_passed, g_failed);
}
