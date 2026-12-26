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
   bool   bothSides;
};

struct TurtleOHLCExitSignal
{
   int    direction;
   double price;
   bool   byStop;
};

struct TurtleOHLCAddSignal
{
   int    direction;
   double price;
};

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

bool TurtleOHLCReplayApplyExit(State &s,
                               int direction,
                               double price,
                               bool byStop,
                               bool &exitedThisBar,
                               int &exitedDirection,
                               TurtleBar &bar)
{
   if(bar.exitCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily exit event capacity exceeded");
      return false;
   }

   int index = bar.exitCount++;
   bar.exits[index].direction = direction;
   bar.exits[index].price = price;
   bar.exits[index].byStop = byStop;
   bar.exits[index].byChannel = !byStop;
   if(byStop)
   {
      s.units--;
      s.reduced = true;
   }
   else
      s.units = 0;

   bar.exits[index].unitsLeft = s.units;
   if(s.units == 0)
   {
      s.dir = 0;
      s.isFailsafe = false;
      exitedThisBar = true;
      exitedDirection = direction;
   }
   return true;
}

void TurtleOHLCReplayApplyOpenExits(State &s,
                                    double open,
                                    double exHi, double exLo,
                                    bool &stoppedAtOpen,
                                    bool &exitedThisBar,
                                    int &exitedDirection,
                                    TurtleBar &bar)
{
   stoppedAtOpen = false;
   if(s.dir == 0 || s.units <= 0) return;

   int direction = s.dir;
   double channel = direction > 0 ? exLo : exHi;
   if(TurtleOHLCReplayOpenBeyondChannel(direction, open, channel))
   {
      TurtleOHLCReplayApplyExit(
         s, direction, open, false,
         exitedThisBar, exitedDirection, bar);
      return;
   }

   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      if(!TurtleOHLCReplayOpenBeyondStop(s.dir, open, stop))
         break;
      stoppedAtOpen = true;
      if(!TurtleOHLCReplayApplyExit(
            s, s.dir, open, true,
            exitedThisBar, exitedDirection, bar))
         return;
   }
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

void TurtleOHLCReplayApplyAdd(State &s,
                              const TurtleOHLCAddSignal &signal,
                              TurtleBar &bar)
{
   if(bar.addCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily Add event capacity exceeded");
      return;
   }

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

void TurtleOHLCReplayAddUnits(State &s,
                              double open, double high, double low,
                              TurtleBar &bar)
{
   TurtleOHLCAddSignal signal;
   while(TurtleOHLCReplayResolveNextAdd(
            s, open, high, low, signal))
   {
      if(bar.addCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleOHLCReplay: daily Add event capacity exceeded");
         return;
      }
      TurtleOHLCReplayApplyAdd(s, signal, bar);
   }
}

void TurtleOHLCReplayResolveTouchedExits(
   State &s, const TurtleParams &p,
   double open, double high, double low, double close,
   double exHi, double exLo,
   bool newlyFilled, bool stopTouchedBeforeAdd,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleBar &bar)
{
   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      double channel = s.dir > 0 ? exLo : exHi;
      bool stopHit = TurtleOHLCReplayStopTouched(
         s.dir, low, high, stop);
      bool channelHit = TurtleOHLCReplayChannelTouched(
         s.dir, low, high, channel);
      if(!stopHit && !channelHit) return;

      if(stopHit && newlyFilled && !stopTouchedBeforeAdd &&
         !TurtleOHLCReplayCloseBeyondStop(s.dir, close, stop))
      {
         if(!channelHit)
            bar.assumed = true;
         stopHit = false;
      }
      if(!stopHit && !channelHit) return;

      bool byStop = stopHit;
      if(stopHit && channelHit)
         byStop = MathAbs(open - stop) <= MathAbs(open - channel);

      double price = byStop ? stop : channel - s.dir * p.tick;
      if(!byStop)
         price = s.dir > 0 ? MathMin(open, price) : MathMax(open, price);
      if(!TurtleOHLCReplayApplyExit(
            s, s.dir, price, byStop,
            exitedThisBar, exitedDirection, bar))
         return;
   }
}

void TurtleOHLCReplayProcessExistingPosition(
   State &s, const TurtleParams &p,
   double open, double high, double low, double close,
   double exHi, double exLo,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleBar &bar)
{
   bool stoppedAtOpen = false;
   TurtleOHLCReplayApplyOpenExits(
      s, open, exHi, exLo, stoppedAtOpen,
      exitedThisBar, exitedDirection, bar);
   if(s.dir == 0) return;

   double stop = s.stop[s.units - 1];
   double channel = s.dir > 0 ? exLo : exHi;
   bool stopHit =
      TurtleOHLCReplayStopTouched(s.dir, low, high, stop);
   bool channelHit =
      TurtleOHLCReplayChannelTouched(s.dir, low, high, channel);

   TurtleOHLCAddSignal addSignal;
   bool addHit =
      !stoppedAtOpen &&
      TurtleOHLCReplayResolveNextAdd(
         s, open, high, low, addSignal);
   bool stopTouchedBeforeAdd = stopHit;
   bool newlyFilled = false;
   if(addHit)
   {
      if(stopHit || channelHit)
         bar.assumed = true;
      TurtleOHLCReplayAddUnits(s, open, high, low, bar);
      newlyFilled = true;
   }

   TurtleOHLCReplayResolveTouchedExits(
      s, p, open, high, low, close, exHi, exLo,
      newlyFilled, stopTouchedBeforeAdd,
      exitedThisBar, exitedDirection, bar);
}

void TurtleOHLCReplayOpenPosition(State &s,
                                 int direction, double price,
                                 bool failsafe, double n,
                                 TurtleBar &bar)
{
   if(bar.entryCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily entry event capacity exceeded");
      return;
   }

   s.dir = direction;
   s.units = 1;
   s.reduced = false;
   s.isFailsafe = failsafe;
   s.n = n;
   s.lastFill = price;
   s.stop[0] = price - direction * 2 * s.n;

   int index = bar.entryCount++;
   bar.entries[index].direction = direction;
   bar.entries[index].price = price;
   bar.entries[index].failsafe = failsafe;
   bar.entryDir = direction;
   bar.entryPx = price;
   bar.entryFailsafe = failsafe;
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

void TurtleOHLCReplayProcessNewPosition(
   State &s,
   double open, double high, double low, double close,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleBar &bar)
{
   TurtleOHLCReplayAddUnits(s, open, high, low, bar);
   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      if(!TurtleOHLCReplayStopTouched(s.dir, low, high, stop))
         return;
      if(!TurtleOHLCReplayCloseBeyondStop(s.dir, close, stop))
      {
         bar.assumed = true;
         return;
      }
      TurtleOHLCReplayApplyExit(
         s, s.dir, stop, true,
         exitedThisBar, exitedDirection, bar);
   }
}

void TurtleOHLCReplayProcessVirtualEntry(
   VirtualState &virtualState,
   const TurtleOHLCBreakout &breakout,
   double n,
   double high, double low, double close,
   TurtleBar &bar)
{
   if(breakout.direction == 0 || breakout.bothSides)
      return;

   TurtleVirtualOpen(
      virtualState, breakout.direction, breakout.price, n);
   if(!TurtleVirtualEntryStopHit(virtualState, high, low))
      return;

   if(TurtleOHLCReplayCloseBeyondStop(
         virtualState.dir, close, virtualState.stop))
   {
      bool won = virtualState.dir *
                 (virtualState.stop - virtualState.entry) > 0.0;
      TurtleVirtualRecordClose(virtualState, won);
   }
   else
      bar.assumed = true;
}

void TurtleOHLCReplayProcessBar(
   State &s, const TurtleParams &p, double n,
   double open, double high, double low, double close,
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleBar &bar)
{
   TurtleOHLCBreakout breakout;
   TurtleOHLCReplayResolveBreakout(
      p, open, high, low, enHi, enLo, breakout);

   bool exitedThisBar = false;
   int exitedDirection = 0;
   TurtleOHLCReplayProcessExistingPosition(
      s, p, open, high, low, close, exHi, exLo,
      exitedThisBar, exitedDirection, bar);

   bool virtualWasActive = p.system == SYSTEM_1 && s.virt.active;
   bool virtualClosed = false;
   int closedVirtualDirection = 0;
   bool skipS1 = false;
   if(p.system == SYSTEM_1)
   {
      bool virtualWon = false;
      if(virtualWasActive)
      {
         closedVirtualDirection = s.virt.dir;
         virtualClosed = TurtleVirtualResolveExit(
            s.virt, p, exHi, exLo,
            open, high, low, virtualWon);
         if(virtualClosed)
            TurtleVirtualRecordClose(s.virt, virtualWon);
      }
      skipS1 = TurtleVirtualShouldSkipBreakout(s.virt);
   }

   if(s.dir == 0 && breakout.bothSides)
      bar.assumed = true;

   if(s.dir == 0 && breakout.direction != 0)
   {
      bool sameDirectionExit =
         exitedThisBar && breakout.direction == exitedDirection;
      if(!sameDirectionExit)
      {
         int direction;
         double price;
         bool failsafe;
         TurtleOHLCReplayResolveEntrySignal(
            p, breakout, skipS1,
            open, high, low,
            failsafeHi, failsafeLo,
            direction, price, failsafe);
         if(direction != 0)
         {
            TurtleOHLCReplayOpenPosition(
               s, direction, price, failsafe, n, bar);
            TurtleOHLCReplayProcessNewPosition(
               s, open, high, low, close,
               exitedThisBar, exitedDirection, bar);
         }
      }
   }

   if(p.system == SYSTEM_1)
   {
      bool openVirtual =
         !virtualWasActive ||
         (virtualClosed &&
          breakout.direction != 0 &&
          !breakout.bothSides &&
          breakout.direction == -closedVirtualDirection);
      if(openVirtual)
      {
         TurtleOHLCReplayProcessVirtualEntry(
            s.virt, breakout, n, high, low, close, bar);
      }
   }
}

void TurtleOHLCReplayStepWithLevels(
   State &s, const TurtleParams &p, int i, double n,
   const double &o[], const double &h[],
   const double &l[], const double &c[],
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleBar &bar)
{
   ZeroMemory(bar);
   bar.enHi = enHi;
   bar.enLo = enLo;
   bar.exHi = exHi;
   bar.exLo = exLo;
   TurtleOHLCReplayProcessBar(
      s, p, n, o[i], h[i], l[i], c[i],
      enHi, enLo, exHi, exLo,
      failsafeHi, failsafeLo, bar);
}

void TurtleOHLCReplayStep(State &s, const TurtleParams &p, int i,
                          double n, const double &o[],
                          const double &h[], const double &l[],
                          const double &c[],
                          TurtleBar &bar)
{
   ZeroMemory(bar);
   TurtleOHLCReplayCalculateChannels(p, i, h, l, bar);
   double failsafeHi = HH(h, i, FAILSAFE);
   double failsafeLo = LL(l, i, FAILSAFE);
   TurtleOHLCReplayStepWithLevels(
      s, p, i, n, o, h, l, c,
      bar.enHi, bar.enLo, bar.exHi, bar.exLo,
      failsafeHi, failsafeLo, bar);
}

#endif
