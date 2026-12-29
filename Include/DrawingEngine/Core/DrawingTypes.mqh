#ifndef DRAWING_ENGINE_V1_TYPES_MQH
#define DRAWING_ENGINE_V1_TYPES_MQH

enum ENUM_MT5_DRAWING_KIND
{
   MT5_DRAWING_TEXT = 0,
   MT5_DRAWING_LINE,
   MT5_DRAWING_RECTANGLE,
   MT5_DRAWING_ARROW
};

struct MT5DrawingRequest
{
   string                  key;
   ENUM_MT5_DRAWING_KIND   kind;
   datetime                time1;
   double                  price1;
   datetime                time2;
   double                  price2;
   string                  text;
   string                  tooltip;
   color                   clr;
   ENUM_ANCHOR_POINT       anchor;
   ENUM_LINE_STYLE         style;
   int                     width;
   int                     fontSize;
   string                  fontName;
   int                     arrowCode;
   int                     tag;
   bool                    below;
   bool                    filled;
   bool                    back;
   bool                    rayRight;
};

struct MT5DrawingRecord
{
   MT5DrawingRequest request;
   bool active;
   bool rendered;
};

struct MT5DrawingPlacement
{
   string key;
   bool valid;
   datetime time;
   double price;
   ENUM_ANCHOR_POINT anchor;
};

void MT5DrawingRequestInit(
   MT5DrawingRequest &request,
   const string key,
   ENUM_MT5_DRAWING_KIND kind)
{
   ZeroMemory(request);
   request.key = key;
   request.kind = kind;
   request.anchor = ANCHOR_LEFT;
   request.style = STYLE_SOLID;
   request.width = 1;
   request.fontName = "Segoe UI";
}

#endif
