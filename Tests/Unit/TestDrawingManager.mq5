#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\DrawingManager.mqh>

void OnStart()
{
   Check("TC030_indicator_unit_code",
         TurtlePresentationUnitCode(3, false) == "3U");
   Check("TC031_indicator_failsafe_unit_code",
         TurtlePresentationUnitCode(1, true) == "FS55 1U");
   Check("TC032_indicator_stop_code",
         TurtlePresentationStopCode(2) == "STOP 2N →2U");
   Check("TC033_indicator_flat_stop_code",
         TurtlePresentationStopCode(0) == "STOP 2N");
   Check("TC034_indicator_long_color",
         TurtlePresentationDirColor(1) == TURTLE_CLR_LONG);
   Check("TC035_indicator_short_color",
         TurtlePresentationDirColor(-1) == TURTLE_CLR_SHORT);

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

   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   TurtlePresentationAddLabel(
      presentation, "presentation_label", updatedTime, 12.0, true,
      "PRESENTATION", clrBlue);
   TurtlePresentationAddLabel(
      presentation, "presentation_add", updatedTime, 13.0, true,
      "ADD", TURTLE_CLR_ADD, true);
   TurtleDrawingManagerApplyPresentation(presentation, true, false);
   Check("TC247_drawing_manager_consumes_presentation_labels",
         g_turtleIndicatorLabelCount == labelIndex + 2 &&
         g_turtleIndicatorLabels[labelIndex + 1].key ==
            "presentation_label");
   TurtleDrawingManagerApplyPresentation(presentation, true, true);
   Check("TC249_drawing_manager_filters_add_labels_by_option",
         g_turtleIndicatorLabelCount == labelIndex + 3);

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
            g_turtleIndicatorLabelCount == labelIndex + 4 &&
         ObjectFind(0, oldObjectName) < 0);

   TurtleDrawingManagerRemoveLabel("presentation_label");
   TurtleDrawingManagerRemoveLabel("presentation_add");
   Check("TC248_drawing_manager_removes_managed_label",
            g_turtleIndicatorLabelCount == labelIndex + 2);

   PrintFormat("TestDrawingManager: %d passed, %d failed",
               g_passed, g_failed);
}
