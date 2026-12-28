#ifndef TURTLE_ADAPTER_INDICATOR_INTRABAR_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_INTRABAR_REPLAY_MQH

#include <Turtle\Replay\TurtleIntrabarReplay.mqh>

#define TURTLE_INTRABAR_REPLAY_PENDING -1

bool TurtleIndicatorIntrabarSeriesSynchronized(
   ENUM_TIMEFRAMES timeframe)
{
   long synchronized = 0;
   if(!SeriesInfoInteger(
         _Symbol, timeframe, SERIES_SYNCHRONIZED, synchronized))
      return false;
   return synchronized != 0;
}

bool TurtleIndicatorIntrabarReplayIsReady(
   ENUM_TIMEFRAMES timeframe)
{
   return TurtleIndicatorIntrabarSeriesSynchronized(timeframe);
}

int TurtleIndicatorIntrabarReplay(
   ENUM_TIMEFRAMES timeframe,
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
      _Symbol, timeframe, d1Time, endTime, rates);

   if(!TurtleIndicatorIntrabarSeriesSynchronized(timeframe))
      return TURTLE_INTRABAR_REPLAY_PENDING;
   if(copied <= 0)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   ArraySetAsSeries(rates, false);

   return TurtleIntrabarReplayRates(
      stateBefore, stateAfter, params, d1Time,
      d1High, d1Low, n, failsafeHi, failsafeLo,
      d1Bar, rates, copied, dayBar);
}

#endif
