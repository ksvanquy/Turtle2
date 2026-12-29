#ifndef DRAWING_ENGINE_V1_OBJECT_MQH
#define DRAWING_ENGINE_V1_OBJECT_MQH

#include <DrawingEngine\Core\DrawingConfig.mqh>
#include <DrawingEngine\Core\DrawingTypes.mqh>

ENUM_OBJECT MT5DrawingObjectType(ENUM_MT5_DRAWING_KIND kind)
{
   switch(kind)
   {
      case MT5_DRAWING_TEXT:      return OBJ_TEXT;
      case MT5_DRAWING_LINE:      return OBJ_TREND;
      case MT5_DRAWING_RECTANGLE: return OBJ_RECTANGLE;
      case MT5_DRAWING_ARROW:     return OBJ_ARROW;
   }
   return OBJ_TEXT;
}

bool MT5DrawingObjectCreate(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   ResetLastError();
   bool created = false;
   switch(request.kind)
   {
      case MT5_DRAWING_TEXT:
      case MT5_DRAWING_ARROW:
         created = ObjectCreate(
            0, name, MT5DrawingObjectType(request.kind), 0,
            placement.time, placement.price);
         break;
      case MT5_DRAWING_LINE:
      case MT5_DRAWING_RECTANGLE:
         created = ObjectCreate(
            0, name, MT5DrawingObjectType(request.kind), 0,
            request.time1, request.price1,
            request.time2, request.price2);
         break;
   }
   if(!created)
      PrintFormat(
         "MT5DrawingObject: create failed for %s (error %d)",
         name, GetLastError());
   return created;
}

bool MT5DrawingObjectSetCommonProperties(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   bool updated = true;
   ResetLastError();
   updated = ObjectSetInteger(
      0, name, OBJPROP_SELECTABLE, false) && updated;
   updated = ObjectSetInteger(
      0, name, OBJPROP_BACK, request.back) && updated;
   updated = ObjectSetInteger(
      0, name, OBJPROP_COLOR, request.clr) && updated;
   string tooltip = request.tooltip;
   if(StringLen(tooltip) == 0)
      tooltip = "\n";
   updated = ObjectSetString(
      0, name, OBJPROP_TOOLTIP, tooltip) && updated;

   if(request.kind == MT5_DRAWING_TEXT)
   {
      int fontSize = MathMax(7, MathMin(12, request.fontSize));
      string fontName = request.fontName;
      if(StringLen(fontName) == 0)
         fontName = MT5_DRAWING_DEFAULT_FONT;
      updated = ObjectSetString(
         0, name, OBJPROP_FONT, fontName) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_FONTSIZE, fontSize) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ANCHOR, placement.anchor) && updated;
      updated = ObjectSetString(
         0, name, OBJPROP_TEXT, request.text) && updated;
   }
   else if(request.kind == MT5_DRAWING_ARROW)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ARROWCODE, request.arrowCode) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ANCHOR, placement.anchor) && updated;
   }
   else if(request.kind == MT5_DRAWING_RECTANGLE)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_STYLE, request.style) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_FILL, request.filled) && updated;
   }
   else if(request.kind == MT5_DRAWING_LINE)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_STYLE, request.style) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_RAY_RIGHT, request.rayRight) && updated;
   }

   if(!updated)
      PrintFormat(
         "MT5DrawingObject: property update failed for %s (error %d)",
         name, GetLastError());
   return updated;
}

bool MT5DrawingObjectMove(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   if(request.kind == MT5_DRAWING_TEXT ||
      request.kind == MT5_DRAWING_ARROW)
   {
      datetime currentTime =
         (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
      double currentPrice =
         ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
      if(currentTime == placement.time &&
         MathAbs(currentPrice - placement.price) <= _Point * 0.5)
         return true;

      ResetLastError();
      if(ObjectMove(0, name, 0, placement.time, placement.price))
         return true;
      PrintFormat(
         "MT5DrawingObject: move failed for %s (error %d)",
         name, GetLastError());
      return false;
   }

   datetime currentTime1 =
      (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
   double currentPrice1 =
      ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
   datetime currentTime2 =
      (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 1);
   double currentPrice2 =
      ObjectGetDouble(0, name, OBJPROP_PRICE, 1);
   if(currentTime1 == request.time1 &&
      currentTime2 == request.time2 &&
      MathAbs(currentPrice1 - request.price1) <= _Point * 0.5 &&
      MathAbs(currentPrice2 - request.price2) <= _Point * 0.5)
      return true;

   ResetLastError();
   bool moved = ObjectMove(
      0, name, 0, request.time1, request.price1);
   moved = ObjectMove(
      0, name, 1, request.time2, request.price2) && moved;
   if(!moved)
      PrintFormat(
         "MT5DrawingObject: move failed for %s (error %d)",
         name, GetLastError());
   return moved;
}

bool MT5DrawingObjectUpsert(
   const string prefix,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement,
   bool &created)
{
   created = false;
   if(StringLen(request.key) == 0 || !placement.valid)
   {
      Print("MT5DrawingObject: key or placement is invalid");
      return false;
   }

   string name = prefix + request.key;
   if(ObjectFind(0, name) < 0)
   {
      if(!MT5DrawingObjectCreate(name, request, placement))
         return false;
      created = true;
   }
   else if(!MT5DrawingObjectMove(name, request, placement))
      return false;

   return MT5DrawingObjectSetCommonProperties(
      name, request, placement);
}

bool MT5DrawingObjectDelete(const string prefix, const string key)
{
   string name = prefix + key;
   if(ObjectFind(0, name) < 0) return true;

   ResetLastError();
   if(ObjectDelete(0, name)) return true;
   PrintFormat(
      "MT5DrawingObject: delete failed for %s (error %d)",
      name, GetLastError());
   return false;
}

bool MT5DrawingObjectExists(const string prefix, const string key)
{
   return ObjectFind(0, prefix + key) >= 0;
}

bool MT5DrawingObjectDeleteAll(const string prefix)
{
   ResetLastError();
   int deleted = ObjectsDeleteAll(0, prefix);
   if(deleted >= 0) return true;
   PrintFormat(
      "MT5DrawingObject: delete-all failed for prefix %s (error %d)",
      prefix, GetLastError());
   return false;
}

#endif
