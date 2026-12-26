#ifndef TURTLE_ADAPTER_DRAWING_TYPES_MQH
#define TURTLE_ADAPTER_DRAWING_TYPES_MQH

struct TurtleDrawingLabel
{
   datetime anchorTime;
   double anchorPrice;
   bool below;
   string key;
   string text;
   color clr;
};

struct TurtleDrawingPlacement
{
   string key;
   datetime time;
   double price;
   int anchor;
};

#endif
