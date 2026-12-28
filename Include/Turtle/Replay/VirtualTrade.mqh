#ifndef TURTLE_REPLAY_VIRTUAL_TRADE_MQH
#define TURTLE_REPLAY_VIRTUAL_TRADE_MQH

#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Replay\TurtleReplayTypes.mqh>

bool TurtleVirtualResolveExit(const VirtualState &v,
                              const TurtleParams &p,
                              double exHi, double exLo,
                              double o, double h, double l,
                              bool &won)
{
   won = false;
   if(!v.active) return false;

   double channel = v.dir > 0 ? exLo : exHi;
   bool channelGap = v.dir > 0 ? o < channel : o > channel;
   bool stopGap = v.dir > 0 ? o <= v.stop : o >= v.stop;
   if(channelGap || stopGap)
   {
      double gapPrice = o;
      won = v.dir * (gapPrice - v.entry) > 0.0;
      return true;
   }

   bool stopHit = v.dir > 0 ? l <= v.stop : h >= v.stop;
   bool channelHit = v.dir > 0 ? l < channel : h > channel;
   if(!stopHit && !channelHit) return false;

   bool byStop = stopHit;
   if(stopHit && channelHit)
      byStop = MathAbs(o - v.stop) <= MathAbs(o - channel);
   double level = byStop ? v.stop : channel - v.dir * p.tick;
   double price = v.dir > 0 ? MathMin(o, level) : MathMax(o, level);
   won = v.dir * (price - v.entry) > 0.0;
   return true;
}

void TurtleVirtualRecordClose(VirtualState &v, bool won)
{
   v.lastWin = won;
   v.hasHistory = true;
   v.active = false;
   v.dir = 0;
}

bool TurtleVirtualShouldSkipBreakout(const VirtualState &v)
{
   return v.hasHistory && v.lastWin;
}

void TurtleVirtualOpen(VirtualState &v, int direction,
                       double price, double n)
{
   v.active = true;
   v.dir = direction;
   v.entry = price;
   v.stop = price - direction * 2.0 * n;
}

bool TurtleVirtualEntryStopHit(const VirtualState &v,
                               double h, double l)
{
   return v.dir > 0 ? l <= v.stop : h >= v.stop;
}

void TurtleVirtualProcessEntry(
   VirtualState &virtualState,
   const TurtleOHLCBreakout &breakout,
   double n,
   double high, double low, double close,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   if(breakout.direction == 0 || breakout.bothSides)
      return;

   TurtleVirtualOpen(
      virtualState, breakout.direction, breakout.price, n);
   if(!TurtleVirtualEntryStopHit(virtualState, high, low))
      return;

   bool closeBeyondStop =
      virtualState.dir > 0
      ? close <= virtualState.stop
      : close >= virtualState.stop;
   if(closeBeyondStop)
   {
      int direction = virtualState.dir;
      bool won = virtualState.dir *
                 (virtualState.stop - virtualState.entry) > 0.0;
      TurtleVirtualRecordClose(virtualState, won);
      if(direction > 0)
         dayContext.virtualExitedLong = true;
      else
         dayContext.virtualExitedShort = true;
   }
   else
      bar.assumed = true;
}

#endif
