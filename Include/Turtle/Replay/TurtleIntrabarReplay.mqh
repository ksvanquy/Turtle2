#ifndef TURTLE_REPLAY_TURTLE_INTRABAR_REPLAY_MQH
#define TURTLE_REPLAY_TURTLE_INTRABAR_REPLAY_MQH

#include <Turtle\Replay\TurtleOHLCReplay.mqh>

#define TURTLE_INTRABAR_REPLAY_FALLBACK 0
#define TURTLE_INTRABAR_REPLAY_USED 1

void TurtleIntrabarAppendEvents(
   const TurtleBar &subBar,
   TurtleBar &dayBar)
{
   dayBar.assumed = dayBar.assumed || subBar.assumed;

   for(int i = 0; i < subBar.entryCount; i++)
   {
      if(dayBar.entryCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily entry event capacity exceeded");
         break;
      }
      int index = dayBar.entryCount++;
      dayBar.entries[index] = subBar.entries[i];
      dayBar.entryDir = subBar.entries[i].direction;
      dayBar.entryPx = subBar.entries[i].price;
      dayBar.entryFailsafe = subBar.entries[i].failsafe;
   }

   for(int i = 0; i < subBar.addCount; i++)
   {
      if(dayBar.addCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily Add event capacity exceeded");
         break;
      }
      dayBar.adds[dayBar.addCount++] = subBar.adds[i];
   }

   for(int i = 0; i < subBar.exitCount; i++)
   {
      if(dayBar.exitCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily exit event capacity exceeded");
         break;
      }
      dayBar.exits[dayBar.exitCount++] = subBar.exits[i];
   }
}

int TurtleIntrabarReplayRates(
   const State &stateBefore,
   State &stateAfter,
   const TurtleParams &params,
   datetime d1Time,
   double d1High, double d1Low,
   double n,
   double failsafeHi, double failsafeLo,
   const TurtleBar &d1Bar,
   const MqlRates &rates[],
   int ratesCount,
   TurtleBar &dayBar)
{
   datetime exclusiveEnd =
      d1Time + PeriodSeconds(PERIOD_D1);
   int count = 0;
   double aggregateHigh = -DBL_MAX;
   double aggregateLow = DBL_MAX;
   for(int i = 0; i < ratesCount; i++)
   {
      if(rates[i].time < d1Time || rates[i].time >= exclusiveEnd)
         continue;
      aggregateHigh = MathMax(aggregateHigh, rates[i].high);
      aggregateLow = MathMin(aggregateLow, rates[i].low);
      count++;
   }

   if(count == 0)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   if(MathAbs(aggregateHigh - d1High) > params.tick + 1e-10 ||
      MathAbs(aggregateLow - d1Low) > params.tick + 1e-10)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;

   double open[], high[], low[], close[];
   if(ArrayResize(open, count) != count ||
      ArrayResize(high, count) != count ||
      ArrayResize(low, count) != count ||
      ArrayResize(close, count) != count)
   {
      Print("TurtleIntrabarReplay: unable to allocate sub-bar price arrays");
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   }

   int target = 0;
   for(int i = 0; i < ratesCount; i++)
   {
      if(rates[i].time < d1Time || rates[i].time >= exclusiveEnd)
         continue;
      open[target] = rates[i].open;
      high[target] = rates[i].high;
      low[target] = rates[i].low;
      close[target] = rates[i].close;
      target++;
   }

   State replayState;
   replayState = stateBefore;
   ZeroMemory(dayBar);
   dayBar.enHi = d1Bar.enHi;
   dayBar.enLo = d1Bar.enLo;
   dayBar.exHi = d1Bar.exHi;
   dayBar.exLo = d1Bar.exLo;
   TurtleReplayDayContext dayContext;
   ZeroMemory(dayContext);
   for(int i = 0; i < count; i++)
   {
      TurtleBar subBar;
      TurtleOHLCReplayStepWithLevels(
         replayState, params, i, n, open, high, low, close,
         d1Bar.enHi, d1Bar.enLo, d1Bar.exHi, d1Bar.exLo,
         failsafeHi, failsafeLo, dayContext, subBar);
      TurtleIntrabarAppendEvents(subBar, dayBar);
   }

   stateAfter = replayState;
   return TURTLE_INTRABAR_REPLAY_USED;
}

#endif
