#ifndef TURTLE_DOMAIN_STATE_MQH
#define TURTLE_DOMAIN_STATE_MQH

#include <Turtle\Domain\TurtleTypes.mqh>

struct VirtualState
{
   bool   active;
   int    dir;
   double entry;
   double stop;
   bool   lastWin;
   bool   hasHistory;
};

struct State
{
   int          dir;
   int          units;
   bool         reduced;
   bool         isFailsafe;
   bool         replayPaused;
   int          replayPauseIndex;
   double       n;
   double       lastFill;
   double       stop[4];
   VirtualState virt;
};

struct TurtleAddEvent
{
   int    direction;
   double price;
   int    units;
};

struct TurtleExitEvent
{
   int    direction;
   double price;
   bool   byStop;
   bool   byChannel;
   int    unitsLeft;
};

struct TurtleBar
{
   double enHi, enLo, exHi, exLo;
   bool   ambiguous;
   bool   replayPaused;

   int    entryDir;
   double entryPx;
   bool   entryFailsafe;

   int    addCount;
   TurtleAddEvent adds[4];

   int    exitCount;
   TurtleExitEvent exits[4];
};

#endif
