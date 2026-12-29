#property script_show_inputs
#property strict

#include <LuxAlgo\Structure\StructureEngine.mqh>
#include <LuxAlgo\Structure\ZoneDetector.mqh>
#include <LuxAlgo\Adapter\TimeframeManager.mqh>
#include <LuxAlgo\Events\Events.mqh>

int g_passed = 0;
int g_failed = 0;

void Check(const string name, bool condition)
{
   if(condition)
   {
      g_passed++;
      Print("PASS ", name);
   }
   else
   {
      g_failed++;
      Print("FAIL ", name);
   }
}

void OnStart()
{
   SLuxAlgoTimeframeContext timeframeContext;
   bool timeframeInitialized =
      LuxAlgoTimeframeManagerInitialize(timeframeContext, PERIOD_H1);
   Check("TC404_timeframe_manager_context",
         timeframeInitialized &&
         timeframeContext.timeframe == PERIOD_H1 &&
         timeframeContext.label == "H1");

   SLuxAlgoTimeframeState timeframeState;
   timeframeState.context = timeframeContext;
   timeframeState.structure.eventSequence = 3;
   timeframeState.structure.swing.trend = 1;
   LuxAlgoStructureEngineReset(timeframeState);
   Check("TC407_timeframe_state_reset_preserves_context",
         timeframeState.context.timeframe == PERIOD_H1 &&
         timeframeState.context.label == "H1" &&
         timeframeState.structure.eventSequence == 0 &&
         timeframeState.structure.swing.trend == 0);

   datetime time[4];
   double high[4], low[4], close[4];
   time[0] = (datetime)50;
   time[1] = (datetime)20;
   time[2] = (datetime)30;
   time[3] = (datetime)40;
   high[0] = 10.0;
   high[1] = 9.0;
   high[2] = 11.0;
   high[3] = 8.0;
   low[0] = 5.0;
   low[1] = 6.0;
   low[2] = 4.0;
   low[3] = 3.0;
   close[0] = 9.0;
   close[1] = 8.0;
   close[2] = 7.0;
   close[3] = 6.0;

   SLuxAlgoStream stream;
   ZeroMemory(stream);
   LuxAlgoStepPivot(stream, 2, 0, time, high, low, 4);
   LuxAlgoStepPivot(stream, 2, 1, time, high, low, 4);
   Check("TC401_pivot_detection_updates_confirmed_low",
         stream.low.currentLevel == 3.0 &&
         stream.low.barTime == time[3] &&
         !stream.low.crossed);

   stream.high.currentLevel = 8.0;
   stream.high.barTime = time[1];
   SLuxAlgoStream swing;
   ZeroMemory(swing);
   SLuxAlgoBreak bullishBreak, bearishBreak;
   LuxAlgoDetectBreaks(
      stream, swing, false, 0, time, close, 4,
      bullishBreak, bearishBreak);
   int eventSequence = 0;
   stream.trend = -1;
   SLuxAlgoStructureEvent emitted[];
   bool applied = LuxAlgoApplyBreak(
      stream, LUXALGO_STRUCTURE_SWING, "H1",
      eventSequence, bullishBreak, emitted);
   bool eventEmitted = ArraySize(emitted) == 1;
   SLuxAlgoStructureEvent event;
   if(eventEmitted)
      event = emitted[0];
   Check("TC402_break_detection_and_trend_transition",
         applied &&
         eventEmitted &&
         stream.trend == 1 &&
         stream.high.crossed &&
         event.tag == LUXALGO_TAG_CHOCH &&
         event.bias == 1 &&
         event.breakTime == time[0]);

   CEventEngine eventEngine;
   CLuxAlgoEvents eventModule;
   bool eventModuleInitialized =
      eventModule.Initialize(GetPointer(eventEngine));
   eventModule.Clear();
   SEvent genericEvent;
   bool firstStored = eventModuleInitialized && eventModule.Record(
      event, _Symbol, timeframeContext.timeframe, genericEvent);
   SLuxAlgoStructureEvent secondEvent;
   secondEvent.id = 2;
   secondEvent.timeframe = "H1";
   secondEvent.type = LUXALGO_STRUCTURE_INTERNAL;
   secondEvent.tag = LUXALGO_TAG_BOS;
   secondEvent.bias = -1;
   secondEvent.level = 7.0;
   secondEvent.pivotTime = time[2];
   secondEvent.breakTime = time[1];
   SEvent genericSecondEvent;
   bool secondStored = eventModuleInitialized && eventModule.Record(
      secondEvent, _Symbol, timeframeContext.timeframe, genericSecondEvent);

   SLuxAlgoEventFilter filter;
   LuxAlgoEventFilterInit(filter);
   filter.filterTimeframe = true;
   filter.timeframe = "H1";
   filter.filterType = true;
   filter.type = LUXALGO_STRUCTURE_SWING;
   filter.filterTag = true;
   filter.tag = LUXALGO_TAG_CHOCH;
   filter.filterBias = true;
   filter.bias = 1;
   SLuxAlgoStoredEvent matches[];
   int matchCount = eventModule.Query(filter, matches);
   SLuxAlgoEventStats stats;
   eventModule.GetStats(stats);
   Check("TC403_event_store_query_and_statistics",
         firstStored && secondStored &&
         matchCount == 1 &&
         matches[0].structure.id == event.id &&
         matches[0].event.identity.source == LUXALGO_EVENT_SOURCE &&
         genericEvent.identity.id != genericSecondEvent.identity.id &&
         matches[0].event.type == "SWING_CHOCH" &&
         matches[0].event.metadata.timeframe == PERIOD_H1 &&
         matches[0].event.metadata.event_time == event.breakTime &&
         matches[0].event.has_price &&
         matches[0].event.price == event.level &&
         stats.total == 2 &&
         stats.swing == 1 &&
         stats.internal == 1 &&
         stats.bullish == 1 &&
         stats.bearish == 1 &&
         stats.bos == 1 &&
         stats.choch == 1);

   bool confirmed = eventModule.ApplyAction(
      genericEvent.identity.id, EVENT_CONFIRMED, event.breakTime + 1);
   SLuxAlgoStoredEvent confirmedEvent;
   bool confirmedStored = eventModule.FindById(
      genericEvent.identity.id, confirmedEvent);
   Check("TC405_shared_event_lifecycle",
         confirmed &&
         confirmedStored &&
         confirmedEvent.event.action == EVENT_CONFIRMED &&
         confirmedEvent.structure.id == event.id);
   eventModule.Clear();

   CEventEngine genericEngine;
   SEvent genericSignal;
   bool genericCreated = genericEngine.Create(
      genericSignal,
      "MEAN_REVERSION",
      "ENTRY",
      _Symbol,
      PERIOD_H1,
      (datetime)60,
      1.234,
      true);
   ENUM_EVENT_RESULT genericAdded = genericEngine.Add(genericSignal);
   SEventQuery genericQuery;
   genericQuery.Reset();
   genericQuery.filter_source = true;
   genericQuery.source = "MEAN_REVERSION";
   SEvent genericMatches[];
   int genericMatchCount = genericEngine.Query(
      genericQuery, genericMatches);
   Check("TC406_generic_event_source_and_type",
         genericCreated &&
         genericAdded == EVENT_RESULT_SUCCESS &&
         genericMatchCount == 1 &&
         genericMatches[0].identity.source == "MEAN_REVERSION" &&
         genericMatches[0].type == "ENTRY");

   datetime zoneTime[3];
   double zoneHigh[3], zoneLow[3];
   zoneTime[0] = (datetime)30;
   zoneTime[1] = (datetime)20;
   zoneTime[2] = (datetime)10;
   zoneHigh[0] = 13.0;
   zoneHigh[1] = 10.0;
   zoneHigh[2] = 10.0;
   zoneLow[0] = 12.0;
   zoneLow[1] = 8.0;
   zoneLow[2] = 6.0;
   SLuxAlgoZone zoneBatch[];
   int zoneSequence = 0;
   bool fvgDetected = LuxAlgoDetectFvg(
      0, 3, 1, 10, zoneTime, zoneHigh, zoneLow,
      zoneSequence, zoneBatch);
   Check("TC408_fvg_detection_and_projection",
         fvgDetected &&
         ArraySize(zoneBatch) == 1 &&
         zoneBatch[0].kind == LUXALGO_ZONE_FVG &&
         zoneBatch[0].direction == LUXALGO_ZONE_BULLISH &&
         zoneBatch[0].bottom == 10.0 &&
         zoneBatch[0].top == 12.0 &&
         zoneBatch[0].formationTime == zoneTime[0] &&
         zoneBatch[0].endTime == zoneTime[0] + 10);

   SLuxAlgoStructureEvent orderBlockBreak;
   ZeroMemory(orderBlockBreak);
   orderBlockBreak.type = LUXALGO_STRUCTURE_SWING;
   orderBlockBreak.bias = 1;
   orderBlockBreak.pivotTime = zoneTime[2];
   orderBlockBreak.breakTime = zoneTime[0];
   SLuxAlgoZone orderBlock;
   bool orderBlockDetected = LuxAlgoCreateOrderBlock(
      orderBlockBreak, 0, 3, zoneTime, zoneHigh, zoneLow,
      zoneSequence, orderBlock);
   Check("TC411_ob_uses_extreme_candle_between_pivot_and_break",
         orderBlockDetected &&
         orderBlock.kind == LUXALGO_ZONE_OB &&
         orderBlock.direction == LUXALGO_ZONE_BULLISH &&
         orderBlock.structureType == LUXALGO_STRUCTURE_SWING &&
         orderBlock.bottom == 6.0 &&
         orderBlock.top == 10.0 &&
         orderBlock.startTime == zoneTime[2] &&
         orderBlock.formationTime == zoneTime[0]);

   SLuxAlgoZone zoneBatchForMitigation[];
   LuxAlgoAppendZoneUnique(zoneBatch[0], zoneBatchForMitigation);
   LuxAlgoUpdateZoneMitigation(
      zoneBatchForMitigation, 0, zoneTime,
      zoneHigh, zoneLow);
   Check("TC409_zone_mitigation_starts_after_formation",
         ArraySize(zoneBatchForMitigation) == 1 &&
         !zoneBatchForMitigation[0].mitigated);

   datetime mitigationTime[3];
   double mitigationHigh[3], mitigationLow[3];
   mitigationTime[0] = (datetime)40;
   mitigationTime[1] = (datetime)20;
   mitigationTime[2] = (datetime)10;
   mitigationHigh[0] = 13.0;
   mitigationHigh[1] = 10.0;
   mitigationHigh[2] = 10.0;
   mitigationLow[0] = 10.0;
   mitigationLow[1] = 8.0;
   mitigationLow[2] = 6.0;
   LuxAlgoUpdateZoneMitigation(
      zoneBatchForMitigation, 0, mitigationTime,
      mitigationHigh, mitigationLow);
   bool touchPreservesZone = !zoneBatchForMitigation[0].mitigated;
   mitigationLow[0] = 9.0;
   LuxAlgoUpdateZoneMitigation(
      zoneBatchForMitigation, 0, mitigationTime,
      mitigationHigh, mitigationLow);
   Check("TC412_zone_requires_full_mitigation",
         touchPreservesZone && zoneBatchForMitigation[0].mitigated);

   SLuxAlgoZone orderBlockZones[];
   LuxAlgoAppendZone(orderBlock, orderBlockZones);
   LuxAlgoExtendZones(orderBlockZones, (datetime)40);
   Check("TC410_zone_extends_to_current_bar",
         orderBlockZones[0].endTime == (datetime)40 &&
         orderBlockZones[0].formationTime == zoneTime[0]);

   SLuxAlgoEqualLevel equalLevels[];
   int equalSequence = 0;
   bool nearHighRecorded = LuxAlgoRecordEqualPivot(
      true, 100.0, (datetime)10,
      100.05, (datetime)20, 0.1,
      equalSequence, equalLevels);
   bool distantHighHandled = LuxAlgoRecordEqualPivot(
      true, 100.0, (datetime)20,
      100.2, (datetime)30, 0.1,
      equalSequence, equalLevels);
   bool nearLowRecorded = LuxAlgoRecordEqualPivot(
      false, 90.0, (datetime)30,
      90.05, (datetime)40, 0.1,
      equalSequence, equalLevels);
   bool thresholdBoundaryHandled = LuxAlgoRecordEqualPivot(
      true, 100.0, (datetime)50,
      100.125, (datetime)60, 0.125,
      equalSequence, equalLevels);
   Check("TC413_equal_high_low_tolerance_and_direction",
         nearHighRecorded &&
         distantHighHandled &&
         nearLowRecorded &&
         thresholdBoundaryHandled &&
         ArraySize(equalLevels) == 2 &&
         equalLevels[0].isHigh &&
         !equalLevels[1].isHigh &&
         equalLevels[0].olderPivotTime == (datetime)10 &&
         equalLevels[0].newerPivotTime == (datetime)20 &&
         MathAbs(equalLevels[0].level - 100.025) < 0.0000001 &&
         equalSequence == 2);

   PrintFormat("TestLuxAlgoStructure: %d passed, %d failed",
               g_passed, g_failed);
}
