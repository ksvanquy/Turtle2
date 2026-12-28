#ifndef TURTLE_ADAPTER_INDICATOR_REPLAY_CONTROLLER_MQH
#define TURTLE_ADAPTER_INDICATOR_REPLAY_CONTROLLER_MQH

#include <Turtle\Adapter\IndicatorReplay.mqh>
#include <Turtle\Adapter\IndicatorIntrabarReplay.mqh>
#include <Turtle\Adapter\DrawingManager.mqh>

struct TurtleReplayCheckpoint
{
   State beforeBar;
};

struct TurtleReplayOutputCounts
{
   int  entryCount;
   int  addCount;
   int  exitCount;
   bool assumed;
};

State g_state;
TurtleParams g_params;
int g_next = 1;
int g_replayStartIndex = 1;
datetime g_h1PendingTimes[];
datetime g_m1PendingTimes[];
TurtleReplayCheckpoint g_replayCheckpoints[];
TurtleReplayOutputCounts g_replayOutputCounts[];
string g_barReason = "Chưa có sự kiện";

void TurtleIndicatorMarkH1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_h1PendingTimes); i++)
      if(g_h1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_h1PendingTimes);
   if(ArrayResize(g_h1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending H1 replay date");
      return;
   }
   g_h1PendingTimes[count] = d1Time;
}

void TurtleIndicatorMarkM1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_m1PendingTimes); i++)
      if(g_m1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_m1PendingTimes);
   if(ArrayResize(g_m1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending M1 replay date");
      return;
   }
   g_m1PendingTimes[count] = d1Time;
}

bool TurtleIndicatorDropPendingTimesFrom(
   datetime &pendingTimes[],
   datetime replayFrom,
   const string timeframe)
{
   int kept = 0;
   for(int i = 0; i < ArraySize(pendingTimes); i++)
   {
      if(pendingTimes[i] >= replayFrom)
         continue;
      if(kept != i)
         pendingTimes[kept] = pendingTimes[i];
      kept++;
   }

   if(ArrayResize(pendingTimes, kept) != kept)
   {
      PrintFormat(
         "Turtle: unable to drop pending %s replay dates",
         timeframe);
      return false;
   }
   return true;
}

bool TurtleIndicatorDropPendingFrom(datetime replayFrom)
{
   bool h1Dropped = TurtleIndicatorDropPendingTimesFrom(
      g_h1PendingTimes, replayFrom, "H1");
   bool m1Dropped = TurtleIndicatorDropPendingTimesFrom(
      g_m1PendingTimes, replayFrom, "M1");
   return h1Dropped && m1Dropped;
}

bool TurtleIndicatorHasReadyPendingH1()
{
   return ArraySize(g_h1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_H1);
}

bool TurtleIndicatorHasReadyPendingM1()
{
   return ArraySize(g_m1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_M1);
}

int TurtleIndicatorFirstReadyPendingIndex(
   const datetime &time[],
   int rates_total)
{
   bool h1Ready = TurtleIndicatorHasReadyPendingH1();
   bool m1Ready = TurtleIndicatorHasReadyPendingM1();
   if(!h1Ready && !m1Ready)
      return -1;

   int earliest = rates_total;
   if(h1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_h1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_h1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   if(m1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_m1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_m1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   return earliest < rates_total ? earliest : -1;
}

void TurtleIndicatorStoreOutputCounts(int i, const TurtleBar &bar)
{
   g_replayOutputCounts[i].entryCount = bar.entryCount;
   g_replayOutputCounts[i].addCount = bar.addCount;
   g_replayOutputCounts[i].exitCount = bar.exitCount;
   g_replayOutputCounts[i].assumed = bar.assumed;
}

void TurtleIndicatorRemoveReplayLabelsFrom(
   int start,
   int rates_total,
   const datetime &time[])
{
   int end = MathMin(rates_total, ArraySize(g_replayOutputCounts));
   for(int i = start; i < end; i++)
   {
      TurtleReplayOutputCounts counts;
      counts = g_replayOutputCounts[i];
      if(counts.assumed)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ASSUMED", 0));
      for(int event = 0; event < counts.entryCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ENTRY", event));
      for(int event = 0; event < counts.addCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ADD", event));
      for(int event = 0; event < counts.exitCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "EXIT", event));
   }
}

void TurtleIndicatorReplayD1WithIntrabar(
   State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   string &barReason,
   TurtleBar &resultBar,
   TurtleIndicatorPresentation &presentation)
{
   State stateBefore;
   stateBefore = state;
   State d1State;
   d1State = stateBefore;
   TurtleBar d1Bar;
   TurtleIndicatorReplayStepD1(
      d1State, params, i, open, high, low, close, n, d1Bar);

   if(d1Bar.assumed && _Period == PERIOD_D1)
   {
      State h1State;
      h1State = stateBefore;
      TurtleBar h1Bar;
      int h1Result = TurtleIndicatorIntrabarReplay(
         PERIOD_H1,
         stateBefore, h1State, params, time[i],
         high[i], low[i], n[i - 1],
         HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
         d1Bar, h1Bar);
      if(h1Result == TURTLE_INTRABAR_REPLAY_USED)
      {
         d1State = h1State;
         d1Bar = h1Bar;
      }

      if(h1Result != TURTLE_INTRABAR_REPLAY_USED || h1Bar.assumed)
      {
         State m1State;
         m1State = stateBefore;
         TurtleBar m1Bar;
         int m1Result = TurtleIndicatorIntrabarReplay(
            PERIOD_M1,
            stateBefore, m1State, params, time[i],
            high[i], low[i], n[i - 1],
            HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
            d1Bar, m1Bar);
         if(m1Result == TURTLE_INTRABAR_REPLAY_USED)
         {
            d1State = m1State;
            d1Bar = m1Bar;
         }
         else
         {
            if(h1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkH1Pending(time[i]);
            if(m1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkM1Pending(time[i]);
         }
      }
   }

   state = d1State;
   resultBar = d1Bar;
   TurtleIndicatorReplayBuildPresentation(
      state, params, i, time, high, low, close, n,
      d1Bar, barReason, presentation);
}

#endif
