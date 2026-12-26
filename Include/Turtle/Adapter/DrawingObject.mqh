#ifndef TURTLE_ADAPTER_DRAWING_OBJECT_MQH
#define TURTLE_ADAPTER_DRAWING_OBJECT_MQH

const string TURTLE_DRAWING_OBJECT_PREFIX = "TRTL_LBL_";
const string TURTLE_DRAWING_FONT_NAME = "Segoe UI Semibold";

bool TurtleDrawingObjectUpsert(
   const string key,
   datetime time,
   double price,
   const string text,
   color clr,
   int anchor,
   int fontSize,
   bool &created)
{
   created = false;
   string name = TURTLE_DRAWING_OBJECT_PREFIX + key;
   int size = MathMax(7, MathMin(12, fontSize));
   bool updated = true;

   if(ObjectFind(0, name) < 0)
   {
      ResetLastError();
      if(!ObjectCreate(0, name, OBJ_TEXT, 0, time, price))
      {
         PrintFormat(
            "DrawingObject: failed to create %s (error %d)",
            name, GetLastError());
         return false;
      }
      created = true;
      ResetLastError();
      updated =
         ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false) && updated;
      updated = ObjectSetInteger(0, name, OBJPROP_BACK, false) && updated;
      updated = ObjectSetString(
         0, name, OBJPROP_FONT, TURTLE_DRAWING_FONT_NAME) && updated;
   }
   else
   {
      datetime currentTime =
         (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
      double currentPrice =
         ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
      if(currentTime != time ||
         MathAbs(currentPrice - price) > _Point * 0.5)
      {
         ResetLastError();
         if(!ObjectMove(0, name, 0, time, price))
         {
            PrintFormat(
               "DrawingObject: failed to move %s (error %d)",
               name, GetLastError());
            return false;
         }
      }
   }

   if(ObjectGetString(0, name, OBJPROP_TEXT) != text)
      updated = ObjectSetString(0, name, OBJPROP_TEXT, text) && updated;
   if((int)ObjectGetInteger(0, name, OBJPROP_FONTSIZE) != size)
      updated = ObjectSetInteger(
         0, name, OBJPROP_FONTSIZE, size) && updated;
   if((color)ObjectGetInteger(0, name, OBJPROP_COLOR) != clr)
      updated = ObjectSetInteger(0, name, OBJPROP_COLOR, clr) && updated;
   if((int)ObjectGetInteger(0, name, OBJPROP_ANCHOR) != anchor)
      updated = ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor) && updated;

   if(!updated)
      PrintFormat(
         "DrawingObject: failed to update properties for %s (error %d)",
         name, GetLastError());
   return updated;
}

bool TurtleDrawingObjectDelete(const string key)
{
   string name = TURTLE_DRAWING_OBJECT_PREFIX + key;
   if(ObjectFind(0, name) < 0) return true;

   ResetLastError();
   if(ObjectDelete(0, name)) return true;
   PrintFormat(
      "DrawingObject: failed to delete %s (error %d)",
      name, GetLastError());
   return false;
}

bool TurtleDrawingObjectExists(const string key)
{
   return ObjectFind(
      0, TURTLE_DRAWING_OBJECT_PREFIX + key) >= 0;
}

void TurtleDrawingObjectDeleteAll()
{
   ObjectsDeleteAll(0, TURTLE_DRAWING_OBJECT_PREFIX);
}

#endif
