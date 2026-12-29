#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\DrawingManager.mqh>
#include <Turtle\Adapter\IndicatorStatus.mqh>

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
   Check("TC306_live_exit_label_text",
         TurtleIndicatorLiveExitText(SYSTEM_1, 123.456) ==
            "EXIT 10D " + DoubleToString(123.456, _Digits));

   int labelIndex = TurtleDrawingRegistryCount();
   datetime firstTime = (datetime)100;
   datetime updatedTime = (datetime)200;
   TurtleDrawingRegistryUpsert(
      "renderer_dedupe", firstTime, 10.0, true, "ENTRY", clrGreen);
   TurtleDrawingRegistryUpsert(
      "renderer_dedupe", updatedTime, 11.0, false, "UPDATED", clrRed);
   TurtleDrawingLabel deduplicatedLabel;
   bool foundDeduplicatedLabel =
      TurtleDrawingRegistryGet(labelIndex, deduplicatedLabel);
   Check("TC241_renderer_updates_duplicate_label_key",
         TurtleDrawingRegistryCount() == labelIndex + 1 &&
         foundDeduplicatedLabel &&
         deduplicatedLabel.anchorTime == updatedTime &&
         deduplicatedLabel.anchorPrice == 11.0 &&
         !deduplicatedLabel.below &&
         deduplicatedLabel.text == "UPDATED" &&
         deduplicatedLabel.clr == clrRed);

   Check("TC242_renderer_places_labels_above_or_below_event",
         MT5DrawingLayoutVerticalPosition(100, true, 10, 5) > 100 &&
         MT5DrawingLayoutVerticalPosition(100, false, 10, 5) < 100);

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
         MT5DrawingLayoutHasCollision(
            25, 35, 10, 8,
            boxLeft, boxRight, boxTop, boxBottom, 1) &&
         !MT5DrawingLayoutHasCollision(
            45, 50, 10, 8,
            boxLeft, boxRight, boxTop, boxBottom, 1));

   MT5DrawingRecord invalidRecord[];
   MT5DrawingPlacement invalidPlacement[];
   ArrayResize(invalidRecord, 1);
   ZeroMemory(invalidRecord[0]);
   MT5DrawingRequestInit(
      invalidRecord[0].request, "invalid_placement", MT5_DRAWING_TEXT);
   invalidRecord[0].request.time1 = (datetime)0;
   invalidRecord[0].request.price1 = EMPTY_VALUE;
   invalidRecord[0].request.text = "INVALID";
   invalidRecord[0].active = true;
   bool layoutComputed = MT5DrawingLayoutCompute(
      invalidRecord, 1, 8, 6, invalidPlacement);
   Check("TC259_layout_marks_invalid_anchors_unrenderable",
         layoutComputed && !invalidPlacement[0].valid);

   string objectKey = "object_upsert";
   string objectName = TURTLE_DRAWING_OBJECT_PREFIX + objectKey;
   MT5DrawingRequest textRequest;
   MT5DrawingRequestInit(textRequest, objectKey, MT5_DRAWING_TEXT);
   textRequest.time1 = (datetime)175;
   textRequest.price1 = 10.0;
   textRequest.text = "FIRST";
   textRequest.tooltip = "FIRST TOOLTIP";
   textRequest.clr = clrGreen;
   textRequest.fontSize = 8;
   textRequest.fontName = TURTLE_DRAWING_FONT_NAME;
   MT5DrawingPlacement textPlacement;
   textPlacement.key = objectKey;
   textPlacement.valid = true;
   textPlacement.time = textRequest.time1;
   textPlacement.price = textRequest.price1;
   textPlacement.anchor = ANCHOR_LEFT;
   bool created = false;
   bool objectUpdated = MT5DrawingObjectUpsert(
      TURTLE_DRAWING_OBJECT_PREFIX, textRequest,
      textPlacement, created);
   Check("TC252_drawing_object_creates_chart_label",
         objectUpdated && created &&
         ObjectFind(0, objectName) >= 0 &&
         ObjectGetString(0, objectName, OBJPROP_TOOLTIP) ==
            "FIRST TOOLTIP");
   textRequest.text = "SECOND";
   textRequest.tooltip = "SECOND TOOLTIP";
   textRequest.clr = clrRed;
   textRequest.fontSize = 9;
   objectUpdated = MT5DrawingObjectUpsert(
      TURTLE_DRAWING_OBJECT_PREFIX, textRequest,
      textPlacement, created);
   Check("TC253_drawing_object_updates_existing_label",
         objectUpdated && !created &&
         ObjectGetString(0, objectName, OBJPROP_TEXT) == "SECOND" &&
         ObjectGetString(0, objectName, OBJPROP_TOOLTIP) ==
            "SECOND TOOLTIP");
   MT5DrawingObjectDelete(TURTLE_DRAWING_OBJECT_PREFIX, objectKey);
   Check("TC254_drawing_object_deletes_chart_label",
         ObjectFind(0, objectName) < 0);

   MT5DrawingRequest genericRequest;
   MT5DrawingPlacement genericPlacement;
   ZeroMemory(genericRequest);
   genericRequest.key = "generic_line";
   genericRequest.kind = MT5_DRAWING_LINE;
   genericRequest.time1 = (datetime)175;
   genericRequest.price1 = 10.0;
   genericRequest.time2 = (datetime)180;
   genericRequest.price2 = 11.0;
   genericRequest.clr = clrBlue;
   genericRequest.style = STYLE_SOLID;
   genericRequest.width = 1;
   genericRequest.back = true;
   genericRequest.rayRight = false;
   genericPlacement.key = genericRequest.key;
   genericPlacement.valid = true;
   genericPlacement.time = genericRequest.time1;
   genericPlacement.price = genericRequest.price1;
   genericPlacement.anchor = ANCHOR_LEFT;
   string genericPrefix = "DRAWING_ENGINE_TEST_";
   bool genericCreated = false;
   bool genericUpdated = MT5DrawingObjectUpsert(
      genericPrefix, genericRequest, genericPlacement, genericCreated);
   Check("TC272_engine_creates_native_line",
         genericUpdated && genericCreated &&
         MT5DrawingObjectExists(genericPrefix, genericRequest.key) &&
         ObjectGetInteger(
            0, genericPrefix + genericRequest.key, OBJPROP_BACK) != 0 &&
         ObjectGetInteger(
            0, genericPrefix + genericRequest.key, OBJPROP_RAY_RIGHT) == 0);
   MT5DrawingObjectDelete(genericPrefix, genericRequest.key);

   genericRequest.key = "generic_rectangle";
   genericRequest.kind = MT5_DRAWING_RECTANGLE;
   genericUpdated = MT5DrawingObjectUpsert(
      genericPrefix, genericRequest, genericPlacement, genericCreated);
   Check("TC273_engine_creates_native_rectangle",
         genericUpdated && genericCreated &&
         MT5DrawingObjectExists(genericPrefix, genericRequest.key));
   MT5DrawingObjectDelete(genericPrefix, genericRequest.key);

   genericRequest.key = "generic_arrow";
   genericRequest.kind = MT5_DRAWING_ARROW;
   genericRequest.arrowCode = 233;
   genericUpdated = MT5DrawingObjectUpsert(
      genericPrefix, genericRequest, genericPlacement, genericCreated);
   Check("TC274_engine_creates_native_arrow",
         genericUpdated && genericCreated &&
         MT5DrawingObjectExists(genericPrefix, genericRequest.key));
   MT5DrawingObjectDelete(genericPrefix, genericRequest.key);

   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   TurtlePresentationAddLabel(
      presentation, "presentation_label", updatedTime, 12.0, true,
      "PRESENTATION", clrBlue, false, "PRESENTATION TOOLTIP");
   TurtlePresentationAddLabel(
      presentation, "presentation_add", updatedTime, 13.0, true,
      "ADD", TURTLE_CLR_ADD, true);
   TurtleDrawingManagerApplyPresentation(presentation);
   TurtleDrawingLabel presentationLabel;
   TurtleDrawingLabel addLabel;
   bool foundPresentationLabel =
      TurtleDrawingRegistryGet(labelIndex + 1, presentationLabel);
   bool foundAddLabel =
      TurtleDrawingRegistryGet(labelIndex + 2, addLabel);
   Check("TC270_drawing_manager_consumes_presentation_labels",
            TurtleDrawingRegistryCount() == labelIndex + 3 &&
            foundPresentationLabel &&
            presentationLabel.key == "presentation_label" &&
            presentationLabel.tooltip == "PRESENTATION TOOLTIP");
   Check("TC249_registry_tracks_add_label_kind",
         foundAddLabel && addLabel.isAdd);

   bool lifecycleCreated = false;
   string lifecycleName =
      TURTLE_DRAWING_OBJECT_PREFIX + "presentation_add";
   MT5DrawingRequest lifecycleRequest;
   MT5DrawingRequestInit(
      lifecycleRequest, "presentation_add", MT5_DRAWING_TEXT);
   lifecycleRequest.time1 = updatedTime;
   lifecycleRequest.price1 = 13.0;
   lifecycleRequest.text = "ADD";
   lifecycleRequest.clr = TURTLE_CLR_ADD;
   lifecycleRequest.fontSize = 8;
   lifecycleRequest.fontName = TURTLE_DRAWING_FONT_NAME;
   MT5DrawingPlacement lifecyclePlacement;
   lifecyclePlacement.key = lifecycleRequest.key;
   lifecyclePlacement.valid = true;
   lifecyclePlacement.time = lifecycleRequest.time1;
   lifecyclePlacement.price = lifecycleRequest.price1;
   lifecyclePlacement.anchor = ANCHOR_LEFT;
   MT5DrawingObjectUpsert(
      TURTLE_DRAWING_OBJECT_PREFIX,
      lifecycleRequest,
      lifecyclePlacement,
      lifecycleCreated);
   TurtleDrawingManagerSetOptions(false, true);
   Check("TC255_disabling_labels_deletes_objects_keeps_registry",
         lifecycleCreated &&
         !g_turtleDrawingEnabled &&
         TurtleDrawingRegistryCount() == labelIndex + 3 &&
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
            TurtleDrawingRegistryCount() == labelIndex + 4 &&
         ObjectFind(0, oldObjectName) < 0);

   TurtleDrawingManagerRemove("presentation_label");
   TurtleDrawingManagerRemove("presentation_add");
   Check("TC271_drawing_manager_removes_managed_label",
            TurtleDrawingRegistryCount() == labelIndex + 2);

   TurtleDrawingRegistryUpsert(
      "running_candle_event", (datetime)300, 10.0, true,
      "RUNNING", clrGreen);
   TurtleDrawingRegistryUpsert(
      "other_candle_event", (datetime)400, 10.0, true,
      "OTHER", clrGray);
   bool runningLabelsRemoved =
      TurtleDrawingManagerRemoveAtTime((datetime)300);
   TurtleDrawingLabel remainingLabel;
   bool foundRemainingLabel =
      TurtleDrawingRegistryGet(labelIndex + 2, remainingLabel);
   Check("TC305_drawing_manager_removes_labels_at_anchor_time",
         runningLabelsRemoved &&
         TurtleDrawingRegistryCount() == labelIndex + 3 &&
         foundRemainingLabel &&
         remainingLabel.key == "other_candle_event");

   PrintFormat("TestDrawingManager: %d passed, %d failed",
               g_passed, g_failed);
}
