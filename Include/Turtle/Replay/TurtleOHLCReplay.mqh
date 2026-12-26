#ifndef TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH
#define TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Replay\VirtualTrade.mqh>
#include <Turtle\Market\Donchian.mqh>

struct TurtleOHLCBreakout
{
   int    direction;
   double price;
   bool   ambiguous;
};

struct TurtleOHLCExitSignal
{
   int    direction;
   double price;
   bool   byStop;
   bool   ambiguous;
};

struct TurtleOHLCAddSignal
{
   int    direction;
   double price;
};

// OHLC replay is visualization only and cannot verify fill sequencing.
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

void TurtleOHLCReplayResolveBreakout(const TurtleParams &p, int i,
                                     const double &o[],
                                     const double &h[],
                                     const double &l[],
                                     const TurtleBar &bar,
                                     TurtleOHLCBreakout &breakout)
{
   bool up = h[i] > bar.enHi;
   bool down = l[i] < bar.enLo;
   breakout.ambiguous = false;
   if(up && down)
   {
      breakout.direction = 0;
      breakout.price = 0.0;
      breakout.ambiguous = true;
      return;
   }

   breakout.direction = up ? 1 : (down ? -1 : 0);
   breakout.price = up
                    ? MathMax(o[i], bar.enHi + p.tick)
                    : MathMin(o[i], bar.enLo - p.tick);
}

bool TurtleOHLCReplayResolvePositionExit(
   const State &s, int i,
   const double &o[], const double &h[], const double &l[],
   double exHi, double exLo, double tick,
   TurtleOHLCExitSignal &signal)
{
   if(s.dir == 0 || s.units <= 0) return false;

   double channel = s.dir > 0 ? exLo : exHi;
   bool channelHit = s.dir > 0 ? l[i] < channel : h[i] > channel;
   double stop = s.stop[s.units - 1];
   bool stopHit = s.dir > 0 ? l[i] <= stop : h[i] >= stop;
   if(!stopHit && !channelHit) return false;
   signal.ambiguous = stopHit && channelHit;
   if(signal.ambiguous) return true;

   if(!s.reduced && s.units < MAX_UNITS)
   {
      double addLevel = s.lastFill + s.dir * 0.5 * s.n;
      bool addHit =
         s.dir > 0 ? h[i] >= addLevel : l[i] <= addLevel;
      if(addHit)
      {
         signal.ambiguous = true;
         return true;
      }
   }

   signal.direction = s.dir;
   signal.byStop =
      stopHit &&
      (!channelHit || s.dir * (stop - channel) >= 0);
   double level = signal.byStop ? stop : channel - s.dir * tick;
   signal.price = s.dir > 0
                  ? MathMin(o[i], level)
                  : MathMax(o[i], level);
   return true;
}

void TurtleOHLCReplayApplyPositionExit(State &s,
                                       const TurtleOHLCExitSignal &signal,
                                       bool &exitedThisBar,
                                       TurtleBar &result)
{
   if(result.exitCount >= MAX_UNITS)
   {
      result.ambiguous = true;
      return;
   }

   int index = result.exitCount++;
   result.exits[index].direction = signal.direction;
   result.exits[index].price = signal.price;
   result.exits[index].byStop = signal.byStop;
   result.exits[index].byChannel = !signal.byStop;
   if(signal.byStop)
   {
      s.units--;
      s.reduced = true;
   }
   else
   {
      s.units = 0;
   }

   result.exits[index].unitsLeft = s.units;
   if(s.units == 0)
   {
      s.dir = 0;
      s.isFailsafe = false;
      exitedThisBar = true;
   }
}

void TurtleOHLCReplayExitPosition(State &s, const TurtleParams &p,
                                  int i,
                                  const double &o[],
                                  const double &h[],
                                  const double &l[],
                                  double exHi, double exLo,
                                  bool &exitedThisBar,
                                  TurtleBar &result)
{
   result.exitCount = 0;
   TurtleOHLCExitSignal signal;
   while(TurtleOHLCReplayResolvePositionExit(
            s, i, o, h, l, exHi, exLo, p.tick, signal))
   {
      if(signal.ambiguous)
      {
         result.ambiguous = true;
         return;
      }
      TurtleOHLCReplayApplyPositionExit(
         s, signal, exitedThisBar, result);
      if(result.ambiguous) return;
   }
}

void TurtleOHLCReplayResolveEntrySignal(
   const TurtleParams &p, const TurtleOHLCBreakout &breakout,
   bool skipS1, int i, const double &o[],
   const double &h[], const double &low[],
   int &direction, double &price, bool &failsafe)
{
   direction = 0;
   price = 0.0;
   failsafe = false;

   if(p.system == SYSTEM_1)
   {
      if(breakout.direction != 0 && !skipS1)
      {
         direction = breakout.direction;
         price = breakout.price;
      }
      else if(breakout.direction != 0 && skipS1)
      {
         double failsafeHigh = HH(h, i, FAILSAFE);
         double failsafeLow = LL(low, i, FAILSAFE);
         if(breakout.direction > 0 && h[i] > failsafeHigh)
         {
            direction = 1;
            price = MathMax(o[i], failsafeHigh + p.tick);
            failsafe = true;
         }
         else if(breakout.direction < 0 && low[i] < failsafeLow)
         {
            direction = -1;
            price = MathMin(o[i], failsafeLow - p.tick);
            failsafe = true;
         }
      }
   }
   else if(breakout.direction != 0)
   {
      direction = breakout.direction;
      price = breakout.price;
   }
}

void TurtleOHLCReplayOpenPosition(State &s, int direction, double price,
                                  bool failsafe, double n,
                                  TurtleBar &bar)
{
   s.dir = direction;
   s.units = 1;
   s.reduced = false;
   s.isFailsafe = failsafe;
   s.n = n;
   s.lastFill = price;
   s.stop[0] = price - direction * 2 * s.n;
   bar.entryDir = direction;
   bar.entryPx = price;
   bar.entryFailsafe = failsafe;
}

void TurtleOHLCReplayEnterPosition(
   State &s, const TurtleParams &p, const TurtleOHLCBreakout &breakout,
   bool skipS1, bool exitedThisBar, double n,
   int i, const double &o[], const double &h[], const double &low[],
   TurtleBar &bar)
{
   if(exitedThisBar && breakout.direction != 0)
   {
      bar.ambiguous = true;
      return;
   }
   if(s.dir != 0)
      return;

   int direction;
   double price;
   bool failsafe;
   TurtleOHLCReplayResolveEntrySignal(
      p, breakout, skipS1, i, o, h, low,
      direction, price, failsafe);
   if(direction != 0)
      TurtleOHLCReplayOpenPosition(s, direction, price, failsafe, n, bar);
}

bool TurtleOHLCReplayResolveNextAdd(const State &s, int i,
                                    const double &o[],
                                    const double &h[],
                                    const double &l[],
                                    TurtleOHLCAddSignal &signal)
{
   if(s.dir == 0 || s.reduced || s.units >= MAX_UNITS)
      return false;

   double level = s.lastFill + s.dir * 0.5 * s.n;
   if(!(s.dir > 0 ? h[i] >= level : l[i] <= level))
      return false;

   signal.direction = s.dir;
   signal.price = s.dir > 0
                  ? MathMax(o[i], level)
                  : MathMin(o[i], level);
   return true;
}

void TurtleOHLCReplayApplyAdd(State &s,
                              const TurtleOHLCAddSignal &signal,
                              TurtleBar &bar)
{
   int index = bar.addCount++;
   bar.adds[index].direction = signal.direction;
   bar.adds[index].price = signal.price;
   for(int k = 0; k < s.units; k++)
      s.stop[k] += signal.direction * 0.5 * s.n;
   s.stop[s.units] =
      signal.price - signal.direction * 2 * s.n;
   s.lastFill = signal.price;
   s.units++;
   bar.adds[index].units = s.units;
}

void TurtleOHLCReplayAddUnits(State &s, int i,
                              const double &o[],
                              const double &h[],
                              const double &l[],
                              TurtleBar &bar)
{
   TurtleOHLCAddSignal signal;
   while(TurtleOHLCReplayResolveNextAdd(s, i, o, h, l, signal))
   {
      if(bar.addCount >= MAX_UNITS)
      {
         bar.ambiguous = true;
         return;
      }
      TurtleOHLCReplayApplyAdd(s, signal, bar);
   }
}

bool TurtleOHLCReplayResolveStopAfterFill(
   const State &s, int i, const double &h[], const double &l[],
   bool newFill, TurtleOHLCExitSignal &signal)
{
   if(s.dir == 0 || !newFill) return false;

   double stop = s.stop[s.units - 1];
   bool stopHit = s.dir > 0 ? l[i] <= stop : h[i] >= stop;
   if(!stopHit)
      return false;

   signal.direction = s.dir;
   signal.price = stop;
   signal.byStop = true;
   signal.ambiguous = true;
   return true;
}

void TurtleOHLCReplayCheckStopsAfterFill(State &s,
                                         int i,
                                         const double &h[],
                                         const double &l[],
                                         TurtleBar &bar)
{
   bool newFill = bar.entryDir != 0 || bar.addCount > 0;
   TurtleOHLCExitSignal signal;
   if(TurtleOHLCReplayResolveStopAfterFill(
         s, i, h, l, newFill, signal))
      bar.ambiguous = true;
}

void TurtleOHLCReplayProcessBar(State &s, const TurtleParams &p, int i,
                                double n, const double &o[],
                                const double &h[], const double &l[],
                                TurtleBar &bar)
{
   TurtleOHLCBreakout breakout;
   TurtleOHLCReplayResolveBreakout(p, i, o, h, l, bar, breakout);
   if(breakout.ambiguous)
   {
      bar.ambiguous = true;
      return;
   }

   bool skipS1 = false;
   if(p.system == SYSTEM_1)
   {
      bool virtualWon = false;
      bool virtualAmbiguous = false;
      bool virtualClosed = TurtleVirtualResolveExit(
            s.virt, p, bar.exHi, bar.exLo,
            o[i], h[i], l[i], virtualWon, virtualAmbiguous);
      if(virtualAmbiguous ||
         (virtualClosed && breakout.direction != 0))
      {
         bar.ambiguous = true;
         return;
      }
      if(virtualClosed)
         TurtleVirtualRecordClose(s.virt, virtualWon);
      skipS1 = TurtleVirtualShouldSkipBreakout(s.virt);

      if(!s.virt.active && breakout.direction != 0)
      {
         TurtleVirtualOpen(
            s.virt, breakout.direction, breakout.price, n);
         if(TurtleVirtualEntryStopHit(s.virt, h[i], l[i]))
         {
            bar.ambiguous = true;
            return;
         }
      }
   }

   bool exitedThisBar = false;
   TurtleOHLCReplayExitPosition(
      s, p, i, o, h, l, bar.exHi, bar.exLo,
      exitedThisBar, bar);
   if(bar.ambiguous) return;
   TurtleOHLCReplayEnterPosition(
      s, p, breakout, skipS1, exitedThisBar, n, i, o, h, l, bar);
   if(bar.ambiguous) return;
   TurtleOHLCReplayAddUnits(s, i, o, h, l, bar);
   if(bar.ambiguous) return;

   TurtleOHLCReplayCheckStopsAfterFill(s, i, h, l, bar);
}

void TurtleOHLCReplayStep(State &s, const TurtleParams &p, int i,
                          double n, const double &o[],
                          const double &h[], const double &l[],
                          bool pauseOnAmbiguous,
                          TurtleBar &bar)
{
   ZeroMemory(bar);
   TurtleOHLCReplayCalculateChannels(p, i, h, l, bar);
   if(s.replayPaused)
   {
      bar.replayPaused = true;
      return;
   }

   State nextState;
   nextState = s;
   TurtleBar nextBar;
   nextBar = bar;
   TurtleOHLCReplayProcessBar(
      nextState, p, i, n, o, h, l, nextBar);
   if(nextBar.ambiguous)
   {
      bar.ambiguous = true;
      if(pauseOnAmbiguous)
      {
         s.replayPaused = true;
         s.replayPauseIndex = i;
         bar.replayPaused = true;
      }
      return;
   }

   s = nextState;
   bar = nextBar;
}

#endif
