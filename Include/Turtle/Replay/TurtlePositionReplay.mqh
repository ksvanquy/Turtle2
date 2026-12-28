#ifndef TURTLE_POSITION_REPLAY_MQH
#define TURTLE_POSITION_REPLAY_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Replay\TurtleReplayTypes.mqh>
#include <Turtle\Replay\TurtleReplaySignals.mqh>

bool TurtleOHLCReplayApplyExit(State &s,
                               int direction,
                               double price,
                               bool byStop,
                               bool &exitedThisBar,
                               int &exitedDirection,
                               TurtleReplayDayContext &dayContext,
                               TurtleBar &bar)
{
   if(s.dir == 0 || s.units <= 0)
   {
      Print("TurtleOHLCReplay: exit requested for an empty position");
      return false;
   }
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
      if(direction > 0)
         dayContext.exitedLong = true;
      else
         dayContext.exitedShort = true;
   }
   return true;
}

void TurtleOHLCReplayApplyOpenExits(State &s,
                                    double open,
                                    double exHi, double exLo,
                                    bool &stoppedAtOpen,
                                    bool &exitedThisBar,
                                    int &exitedDirection,
                                    TurtleReplayDayContext &dayContext,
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
         exitedThisBar, exitedDirection, dayContext, bar);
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
            exitedThisBar, exitedDirection, dayContext, bar))
         return;
   }
}

void TurtleOHLCReplayApplyAdd(State &s,
                              const TurtleOHLCAddSignal &signal,
                              TurtleBar &bar)
{
   if(s.dir == 0 || s.units <= 0 ||
      s.units >= MAX_UNITS)
      return;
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
   TurtleReplayDayContext &dayContext,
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
            exitedThisBar, exitedDirection, dayContext, bar))
         return;
   }
}

void TurtleOHLCReplayProcessExistingPosition(
   State &s, const TurtleParams &p,
   double open, double high, double low, double close,
   double exHi, double exLo,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   bool stoppedAtOpen = false;
   TurtleOHLCReplayApplyOpenExits(
      s, open, exHi, exLo, stoppedAtOpen,
      exitedThisBar, exitedDirection, dayContext, bar);
   if(s.dir == 0) return;

   bool stopHit =
      TurtleOHLCReplayStopTouched(
         s.dir, low, high, s.stop[s.units - 1]);
   double channel =
      s.dir > 0 ? exLo : exHi;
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
      exitedThisBar, exitedDirection, dayContext, bar);
}

void TurtleOHLCReplayOpenPosition(State &s,
                                  int direction, double price,
                                  bool failsafe, double n,
                                  TurtleBar &bar)
{
   if(s.dir != 0 || s.units != 0)
   {
      Print("TurtleOHLCReplay: entry requested while position is active");
      return;
   }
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

void TurtleOHLCReplayProcessNewPosition(
   State &s,
   double open, double high, double low, double close,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleReplayDayContext &dayContext,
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
            exitedThisBar, exitedDirection, dayContext, bar);
   }
}

#endif
