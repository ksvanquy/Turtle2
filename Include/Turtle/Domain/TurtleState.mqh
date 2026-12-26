#ifndef TURTLE_DOMAIN_STATE_MQH
#define TURTLE_DOMAIN_STATE_MQH

#include <Turtle\Domain\TurtleTypes.mqh>

#define TURTLE_MAX_DAILY_EVENTS 128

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
   double       n;
   double       lastFill;
   double       stop[4];
   VirtualState virt;
};

struct TurtleEntryEvent
{
   int    direction;
   double price;
   bool   failsafe;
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
   bool   assumed;

   int    entryDir;
   double entryPx;
   bool   entryFailsafe;
   int    entryCount;
   TurtleEntryEvent entries[TURTLE_MAX_DAILY_EVENTS];

   int    addCount;
   TurtleAddEvent adds[TURTLE_MAX_DAILY_EVENTS];

   int    exitCount;
   TurtleExitEvent exits[TURTLE_MAX_DAILY_EVENTS];
};

#endif
