#ifndef TURTLE_REPLAY_VIRTUAL_TRADE_MQH
#define TURTLE_REPLAY_VIRTUAL_TRADE_MQH

#include <Turtle\Domain\TurtleState.mqh>

bool TurtleVirtualResolveExit(const VirtualState &v,
                              const TurtleParams &p,
                              double exHi, double exLo,
                              double o, double h, double l,
                              bool &won, bool &ambiguous)
{
   won = false;
   ambiguous = false;
   if(!v.active) return false;

   double channel = v.dir > 0 ? exLo : exHi;
   bool stopHit = v.dir > 0 ? l <= v.stop : h >= v.stop;
   bool channelHit = v.dir > 0 ? l < channel : h > channel;
   if(!stopHit && !channelHit) return false;
   if(stopHit && channelHit)
   {
      ambiguous = true;
      return true;
   }

   bool byStop =
      stopHit &&
      (!channelHit || v.dir * (v.stop - channel) >= 0);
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

#endif
