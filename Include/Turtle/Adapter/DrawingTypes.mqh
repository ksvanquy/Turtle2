#ifndef TURTLE_ADAPTER_DRAWING_TYPES_MQH
#define TURTLE_ADAPTER_DRAWING_TYPES_MQH

const string TURTLE_DRAWING_OBJECT_PREFIX = "TRTL_LBL_";
const string TURTLE_DRAWING_FONT_NAME = "Segoe UI Semibold";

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
   string tooltip;
   color clr;
};

#endif
