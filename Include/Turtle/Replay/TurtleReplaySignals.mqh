#ifndef TURTLE_REPLAY_SIGNALS_MQH
#define TURTLE_REPLAY_SIGNALS_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Replay\TurtleReplayTypes.mqh>
#include <Turtle\Market\Donchian.mqh>

void TurtleOHLCReplayCalculateChannels(const TurtleParams &p, int i,
                                       const double &h[],
                                       const double &l[],
                                       TurtleBar &bar)
{
   bar.enHi = HH(h, i, TurtleEntryLen(p.system));
   bar.enLo = LL(l, i, TurtleEntryLen(p.system));
   bar.exHi = HH(h, i, TurtleExitLen(p.system));
   bar.exLo = LL(l, i, TurtleExitLen(p.system));
}

void TurtleOHLCReplayResolveBreakout(const TurtleParams &p,
                                     double o, double h, double l,
                                     double enHi, double enLo,
                                     TurtleOHLCBreakout &breakout)
{
   bool up = h > enHi;
   bool down = l < enLo;
   breakout.bothSides = up && down;
   breakout.direction = breakout.bothSides ? 0 : (up ? 1 : (down ? -1 : 0));
   breakout.price = up && !down
                    ? MathMax(o, enHi + p.tick)
                    : (down && !up ? MathMin(o, enLo - p.tick) : 0.0);
}

bool TurtleOHLCReplayOpenBeyondStop(int direction,
                                    double open,
                                    double stop)
{
   return direction > 0 ? open <= stop : open >= stop;
}

bool TurtleOHLCReplayOpenBeyondChannel(int direction,
                                       double open,
                                       double channel)
{
   return direction > 0 ? open < channel : open > channel;
}

bool TurtleOHLCReplayStopTouched(int direction,
                                 double low, double high,
                                 double stop)
{
   return direction > 0 ? low <= stop : high >= stop;
}

bool TurtleOHLCReplayChannelTouched(int direction,
                                    double low, double high,
                                    double channel)
{
   return direction > 0 ? low < channel : high > channel;
}

bool TurtleOHLCReplayCloseBeyondStop(int direction,
                                     double close,
                                     double stop)
{
   return direction > 0 ? close <= stop : close >= stop;
}

bool TurtleOHLCReplayResolveNextAdd(const State &s,
                                    double open, double high, double low,
                                    TurtleOHLCAddSignal &signal)
{
   if(s.dir == 0 || s.reduced || s.units >= MAX_UNITS)
      return false;

   double level = s.lastFill + s.dir * 0.5 * s.n;
   if(!(s.dir > 0 ? high >= level : low <= level))
      return false;

   signal.direction = s.dir;
   signal.price = s.dir > 0
                  ? MathMax(open, level)
                  : MathMin(open, level);
   return true;
}

void TurtleOHLCReplayResolveEntrySignal(
   const TurtleParams &p, const TurtleOHLCBreakout &breakout,
   bool skipS1,
   double open, double high, double low,
   double failsafeHi, double failsafeLo,
   int &direction, double &price, bool &failsafe)
{
   direction = 0;
   price = 0.0;
   failsafe = false;
   if(breakout.direction == 0 || breakout.bothSides)
      return;

   if(p.system != SYSTEM_1 || !skipS1)
   {
      direction = breakout.direction;
      price = breakout.price;
      return;
   }

   if(breakout.direction > 0 && high > failsafeHi)
   {
      direction = 1;
      price = MathMax(open, failsafeHi + p.tick);
      failsafe = true;
   }
   else if(breakout.direction < 0 && low < failsafeLo)
   {
      direction = -1;
      price = MathMin(open, failsafeLo - p.tick);
      failsafe = true;
   }
}

#endif
