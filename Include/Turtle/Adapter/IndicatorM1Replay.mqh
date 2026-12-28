#ifndef TURTLE_ADAPTER_INDICATOR_M1_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_M1_REPLAY_MQH

#include <Turtle\Adapter\IndicatorH1Replay.mqh>

#define TURTLE_M1_REPLAY_PENDING TURTLE_H1_REPLAY_PENDING
#define TURTLE_M1_REPLAY_FALLBACK TURTLE_H1_REPLAY_FALLBACK
#define TURTLE_M1_REPLAY_USED TURTLE_H1_REPLAY_USED

bool TurtleIndicatorM1SeriesSynchronized()
{
   long synchronized = 0;
   if(!SeriesInfoInteger(
         _Symbol, PERIOD_M1, SERIES_SYNCHRONIZED, synchronized))
      return false;
   return synchronized != 0;
}

bool TurtleIndicatorM1ReplayIsReady()
{
   return TurtleIndicatorM1SeriesSynchronized();
}

int TurtleIndicatorM1ReplayRates(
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

int TurtleIndicatorM1Replay(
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
      _Symbol, PERIOD_M1, d1Time, endTime, rates);

   if(!TurtleIndicatorM1SeriesSynchronized())
      return TURTLE_M1_REPLAY_PENDING;
   if(copied <= 0)
      return TURTLE_M1_REPLAY_FALLBACK;
   ArraySetAsSeries(rates, false);

   return TurtleIndicatorM1ReplayRates(
      stateBefore, stateAfter, params, d1Time,
      d1High, d1Low, n, failsafeHi, failsafeLo,
      d1Bar, rates, copied, dayBar);
}

int TurtleIndicatorM1ReplayRates(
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
   return TurtleIndicatorIntrabarReplayRates(
      stateBefore, stateAfter, params, d1Time,
      d1High, d1Low, n, failsafeHi, failsafeLo,
      d1Bar, rates, ratesCount, dayBar);
}

#endif
