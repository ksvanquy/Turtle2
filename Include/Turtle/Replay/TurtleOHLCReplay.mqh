#ifndef TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH
#define TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Replay\VirtualTrade.mqh>
#include <Turtle\Replay\TurtleReplayTypes.mqh>
#include <Turtle\Replay\TurtleReplaySignals.mqh>
#include <Turtle\Replay\TurtlePositionReplay.mqh>

void TurtleOHLCReplayProcessBar(
   State &s, const TurtleParams &p, double n,
   double open, double high, double low, double close,
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   TurtleOHLCBreakout breakout;
   TurtleOHLCReplayResolveBreakout(
      p, open, high, low, enHi, enLo, breakout);

   bool exitedThisBar = false;
   int exitedDirection = 0;
   TurtleOHLCReplayProcessExistingPosition(
      s, p, open, high, low, close, exHi, exLo,
      exitedThisBar, exitedDirection, dayContext, bar);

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
         {
            TurtleVirtualRecordClose(s.virt, virtualWon);
            if(closedVirtualDirection > 0)
               dayContext.virtualExitedLong = true;
            else
               dayContext.virtualExitedShort = true;
         }
      }
      skipS1 = TurtleVirtualShouldSkipBreakout(s.virt);
   }

   if(s.dir == 0 && breakout.bothSides)
      bar.assumed = true;

   if(s.dir == 0 && breakout.direction != 0)
   {
      bool sameDirectionExit =
         (exitedThisBar && breakout.direction == exitedDirection) ||
         (breakout.direction > 0
          ? dayContext.exitedLong
          : dayContext.exitedShort);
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
               exitedThisBar, exitedDirection, dayContext, bar);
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
      bool sameDirectionVirtualExit =
         breakout.direction > 0
         ? dayContext.virtualExitedLong
         : (breakout.direction < 0 && dayContext.virtualExitedShort);
      if(openVirtual && !sameDirectionVirtualExit)
      {
         TurtleVirtualProcessEntry(
            s.virt, breakout, n, high, low, close, dayContext, bar);
      }
   }
}

void TurtleOHLCReplayStepWithLevels(
   State &s, const TurtleParams &p, int i, double n,
   const double &o[], const double &h[],
   const double &l[], const double &c[],
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleReplayDayContext &dayContext,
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
      failsafeHi, failsafeLo, dayContext, bar);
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
   TurtleReplayDayContext dayContext;
   ZeroMemory(dayContext);
   TurtleOHLCReplayStepWithLevels(
      s, p, i, n, o, h, l, c,
      bar.enHi, bar.enLo, bar.exHi, bar.exLo,
      failsafeHi, failsafeLo, dayContext, bar);
}

#endif
