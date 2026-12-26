#ifndef TURTLE_ADAPTER_DRAWING_TYPES_MQH
#define TURTLE_ADAPTER_DRAWING_TYPES_MQH

struct TurtleDrawingLabel
{
   datetime anchorTime;
   double anchorPrice;
   bool below;
   bool isAdd;
   bool rendered;
   bool active;
   string key;
   string text;
   color clr;
};

struct TurtleDrawingPlacement
{
   string key;
   bool valid;
   datetime time;
   double price;
   int anchor;
};

#endif
