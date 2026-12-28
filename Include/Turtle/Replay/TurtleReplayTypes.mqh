#ifndef TURTLE_REPLAY_TYPES_MQH
#define TURTLE_REPLAY_TYPES_MQH

struct TurtleOHLCBreakout
{
   int    direction;
   double price;
   bool   bothSides;
};

struct TurtleOHLCAddSignal
{
   int    direction;
   double price;
};

#endif
