#ifndef TURTLE_ADAPTER_INDICATOR_H1_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_H1_REPLAY_MQH

#include <Turtle\Replay\TurtleOHLCReplay.mqh>

#define TURTLE_H1_REPLAY_PENDING -1
#define TURTLE_H1_REPLAY_FALLBACK 0
#define TURTLE_H1_REPLAY_USED 1

bool TurtleIndicatorH1SeriesSynchronized()
{
   long synchronized = 0;
   if(!SeriesInfoInteger(
         _Symbol, PERIOD_H1, SERIES_SYNCHRONIZED, synchronized))
      return false;
   return synchronized != 0;
}

bool TurtleIndicatorH1ReplayIsReady()
{
   return TurtleIndicatorH1SeriesSynchronized();
}

int TurtleIndicatorH1ReplayRates(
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
   TurtleBar &dayBar);

void TurtleIndicatorH1AppendEvents(
   const TurtleBar &hourBar,
   TurtleBar &dayBar)
{
   dayBar.assumed = dayBar.assumed || hourBar.assumed;

   for(int i = 0; i < hourBar.entryCount; i++)
   {
      if(dayBar.entryCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("IndicatorH1Replay: daily entry event capacity exceeded");
         break;
      }
      int index = dayBar.entryCount++;
      dayBar.entries[index] = hourBar.entries[i];
      dayBar.entryDir = hourBar.entries[i].direction;
      dayBar.entryPx = hourBar.entries[i].price;
      dayBar.entryFailsafe = hourBar.entries[i].failsafe;
   }

   for(int i = 0; i < hourBar.addCount; i++)
   {
      if(dayBar.addCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("IndicatorH1Replay: daily Add event capacity exceeded");
         break;
      }
      dayBar.adds[dayBar.addCount++] = hourBar.adds[i];
   }

   for(int i = 0; i < hourBar.exitCount; i++)
   {
      if(dayBar.exitCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("IndicatorH1Replay: daily exit event capacity exceeded");
         break;
      }
      dayBar.exits[dayBar.exitCount++] = hourBar.exits[i];
   }
}

int TurtleIndicatorH1Replay(
   const State &stateBefore,
   State &stateAfter,
   const TurtleParams &params,
   datetime d1Time,
   double d1High, double d1Low,
   double n,
   double failsafeHi, double failsafeLo,
   const TurtleBar &d1Bar,
   TurtleBar &dayBar)
{
   datetime endTime =
      d1Time + PeriodSeconds(PERIOD_D1) - 1;
   MqlRates rates[];
   int copied = CopyRates(
      _Symbol, PERIOD_H1, d1Time, endTime, rates);

   if(!TurtleIndicatorH1SeriesSynchronized())
      return TURTLE_H1_REPLAY_PENDING;
   if(copied <= 0)
      return TURTLE_H1_REPLAY_FALLBACK;
   ArraySetAsSeries(rates, false);

   return TurtleIndicatorH1ReplayRates(
      stateBefore, stateAfter, params, d1Time,
      d1High, d1Low, n, failsafeHi, failsafeLo,
      d1Bar, rates, copied, dayBar);
}

int TurtleIndicatorH1ReplayRates(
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
      return TURTLE_H1_REPLAY_FALLBACK;
   if(MathAbs(aggregateHigh - d1High) > params.tick + 1e-10 ||
      MathAbs(aggregateLow - d1Low) > params.tick + 1e-10)
      return TURTLE_H1_REPLAY_FALLBACK;

   double open[], high[], low[], close[];
   if(ArrayResize(open, count) != count ||
      ArrayResize(high, count) != count ||
      ArrayResize(low, count) != count ||
      ArrayResize(close, count) != count)
   {
      Print("IndicatorH1Replay: unable to allocate hourly price arrays");
      return TURTLE_H1_REPLAY_FALLBACK;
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
   for(int i = 0; i < count; i++)
   {
      TurtleBar hourBar;
      TurtleOHLCReplayStepWithLevels(
         replayState, params, i, n, open, high, low, close,
         d1Bar.enHi, d1Bar.enLo, d1Bar.exHi, d1Bar.exLo,
         failsafeHi, failsafeLo, hourBar);
      TurtleIndicatorH1AppendEvents(hourBar, dayBar);
   }

   stateAfter = replayState;
   return TURTLE_H1_REPLAY_USED;
}

#endif
