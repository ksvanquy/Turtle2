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

   int labelIndex = g_turtleDrawingLabelCount;
   datetime firstTime = (datetime)100;
   datetime updatedTime = (datetime)200;
   TurtleDrawingRegistryUpsert(
      "renderer_dedupe", firstTime, 10.0, true, "ENTRY", clrGreen);
   TurtleDrawingRegistryUpsert(
      "renderer_dedupe", updatedTime, 11.0, false, "UPDATED", clrRed);
   Check("TC241_renderer_updates_duplicate_label_key",
         g_turtleDrawingLabelCount == labelIndex + 1 &&
         g_turtleDrawingLabels[labelIndex].anchorTime == updatedTime &&
         g_turtleDrawingLabels[labelIndex].anchorPrice == 11.0 &&
         !g_turtleDrawingLabels[labelIndex].below &&
         g_turtleDrawingLabels[labelIndex].text == "UPDATED" &&
         g_turtleDrawingLabels[labelIndex].clr == clrRed);

   Check("TC242_renderer_places_labels_above_or_below_event",
         TurtleDrawingLayoutVerticalPosition(100, true, 10, 5) > 100 &&
         TurtleDrawingLayoutVerticalPosition(100, false, 10, 5) < 100);

   double boxLeft[], boxRight[], boxTop[], boxBottom[];
   ArrayResize(boxLeft, 1);
   ArrayResize(boxRight, 1);
   ArrayResize(boxTop, 1);
   ArrayResize(boxBottom, 1);
   boxLeft[0] = 20;
   boxRight[0] = 40;
   boxTop[0] = 30;
   boxBottom[0] = 45;
   Check("TC258_layout_detects_overlapping_boxes",
         TurtleDrawingLayoutHasCollision(
            25, 35, 10, 8,
            boxLeft, boxRight, boxTop, boxBottom, 1) &&
         !TurtleDrawingLayoutHasCollision(
            45, 50, 10, 8,
            boxLeft, boxRight, boxTop, boxBottom, 1));

   TurtleDrawingLabel invalidLabel[];
   TurtleDrawingPlacement invalidPlacement[];
   ArrayResize(invalidLabel, 1);
   invalidLabel[0].key = "invalid_placement";
   invalidLabel[0].anchorTime = (datetime)0;
   invalidLabel[0].anchorPrice = EMPTY_VALUE;
   invalidLabel[0].below = false;
   invalidLabel[0].text = "INVALID";
   invalidLabel[0].clr = clrGray;
   invalidLabel[0].isAdd = false;
   invalidLabel[0].rendered = false;
   invalidLabel[0].active = true;
   bool layoutComputed = TurtleDrawingLayoutCompute(
      invalidLabel, 1, TURTLE_DRAWING_FONT_NAME, 8, 6, true,
      invalidPlacement);
   Check("TC259_layout_marks_invalid_anchors_unrenderable",
         layoutComputed && !invalidPlacement[0].valid);

   string objectKey = "object_upsert";
   string objectName = TURTLE_DRAWING_OBJECT_PREFIX + objectKey;
   bool created = false;
   bool objectUpdated = TurtleDrawingObjectUpsert(
      objectKey, (datetime)175, 10.0, "FIRST", clrGreen,
      ANCHOR_LEFT, 8, created);
   Check("TC252_drawing_object_creates_chart_label",
         objectUpdated && created && ObjectFind(0, objectName) >= 0);
   objectUpdated = TurtleDrawingObjectUpsert(
      objectKey, (datetime)175, 10.0, "SECOND", clrRed,
      ANCHOR_LEFT, 9, created);
   Check("TC253_drawing_object_updates_existing_label",
         objectUpdated && !created &&
         ObjectGetString(0, objectName, OBJPROP_TEXT) == "SECOND");
   TurtleDrawingObjectDelete(objectKey);
   Check("TC254_drawing_object_deletes_chart_label",
         ObjectFind(0, objectName) < 0);

   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   TurtlePresentationAddLabel(
      presentation, "presentation_label", updatedTime, 12.0, true,
      "PRESENTATION", clrBlue);
   TurtlePresentationAddLabel(
      presentation, "presentation_add", updatedTime, 13.0, true,
      "ADD", TURTLE_CLR_ADD, true);
   TurtleDrawingManagerApplyPresentation(presentation);
   Check("TC247_drawing_manager_consumes_presentation_labels",
            g_turtleDrawingLabelCount == labelIndex + 3 &&
            g_turtleDrawingLabels[labelIndex + 1].key ==
            "presentation_label");
   Check("TC249_registry_tracks_add_label_kind",
         g_turtleDrawingLabels[labelIndex + 2].isAdd);

   bool lifecycleCreated = false;
   string lifecycleName =
      TURTLE_DRAWING_OBJECT_PREFIX + "presentation_add";
   TurtleDrawingObjectUpsert(
      "presentation_add", updatedTime, 13.0, "ADD", TURTLE_CLR_ADD,
      ANCHOR_LEFT, 8, lifecycleCreated);
   TurtleDrawingManagerSetOptions(false, true);
   Check("TC255_disabling_labels_deletes_objects_keeps_registry",
         lifecycleCreated &&
         !g_turtleDrawingEnabled &&
         g_turtleDrawingLabelCount == labelIndex + 3 &&
         ObjectFind(0, lifecycleName) < 0);
   TurtleDrawingManagerSetOptions(true, false);
   Check("TC256_enabling_labels_marks_registry_dirty",
         g_turtleDrawingEnabled &&
         !g_turtleDrawingAddLabelsEnabled &&
         TurtleDrawingManagerIsDirty());
   TurtleDrawingManagerSetOptions(true, true);
   Check("TC257_reenabling_add_labels_marks_registry_dirty",
         g_turtleDrawingAddLabelsEnabled &&
         TurtleDrawingManagerIsDirty());

   string oldObjectName =
      TURTLE_DRAWING_OBJECT_PREFIX + "renderer_old";
   ObjectDelete(0, oldObjectName);
   bool oldObjectCreated =
      ObjectCreate(0, oldObjectName, OBJ_TEXT, 0, (datetime)150, 10.0);
   TurtleDrawingRegistryUpsert(
      "renderer_old", (datetime)150, 10.0, true, "OLD", clrGray);
   TurtleDrawingRegistryUpsert(
      "renderer_new", (datetime)250, 10.0, true, "NEW", clrGray);
   TurtleDrawingManagerPrune((datetime)200);
   Check("TC243_renderer_prunes_labels_outside_lookback",
         oldObjectCreated &&
            g_turtleDrawingLabelCount == labelIndex + 4 &&
         ObjectFind(0, oldObjectName) < 0);

   TurtleDrawingManagerRemove("presentation_label");
   TurtleDrawingManagerRemove("presentation_add");
   Check("TC248_drawing_manager_removes_managed_label",
            g_turtleDrawingLabelCount == labelIndex + 2);

   PrintFormat("TestDrawingManager: %d passed, %d failed",
               g_passed, g_failed);
}
