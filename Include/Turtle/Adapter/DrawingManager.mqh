#ifndef TURTLE_ADAPTER_DRAWING_MANAGER_MQH
#define TURTLE_ADAPTER_DRAWING_MANAGER_MQH

#include <Turtle\Adapter\IndicatorPresentation.mqh>

const string TURTLE_LABEL_PREFIX = "TRTL_LBL_";
const string TURTLE_FONT_NAME = "Segoe UI Semibold";

struct TurtleIndicatorLabel
{
   datetime t;
   double price;
   bool below;
   string key;
   string text;
   color clr;
};

TurtleIndicatorLabel g_turtleIndicatorLabels[];
int g_turtleIndicatorLabelCount = 0;
int g_turtleIndicatorCreatedLabels = 0;
bool g_turtleIndicatorLabelsDirty = false;

void TurtleDrawingManagerApplyPresentation(
   const TurtleIndicatorPresentation &data,
   bool showLabels,
   bool showAddLabels)
{
   if(!showLabels) return;
   for(int i = 0; i < data.labelCount; i++)
   {
      if(data.labels[i].isAdd && !showAddLabels) continue;
      TurtleIndicatorAddLabel(
         data.labels[i].key,
         data.labels[i].t,
         data.labels[i].price,
         data.labels[i].below,
         data.labels[i].text,
         data.labels[i].clr);
   }
}

void TurtleIndicatorPutText(string key, datetime t, double price,
                            string text, color clr, int anchor,
                            bool showLabels, int fontSize)
{
   if(!showLabels) return;
   string name = TURTLE_LABEL_PREFIX + key;
   int size = MathMax(7, MathMin(12, fontSize));

   if(ObjectFind(0, name) < 0)
   {
      if(!ObjectCreate(0, name, OBJ_TEXT, 0, t, price)) return;
      g_turtleIndicatorCreatedLabels++;
      ObjectSetString(0, name, OBJPROP_FONT, TURTLE_FONT_NAME);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
   }
   else
   {
      datetime currentTime =
         (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
      double currentPrice =
         ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
      if(currentTime != t || MathAbs(currentPrice - price) > _Point * 0.5)
         ObjectMove(0, name, 0, t, price);
   }

   if(ObjectGetString(0, name, OBJPROP_TEXT) != text)
      ObjectSetString(0, name, OBJPROP_TEXT, text);
   if((int)ObjectGetInteger(0, name, OBJPROP_FONTSIZE) != size)
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   if((color)ObjectGetInteger(0, name, OBJPROP_COLOR) != clr)
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   if((int)ObjectGetInteger(0, name, OBJPROP_ANCHOR) != anchor)
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor);
}

bool TurtleIndicatorAddLabel(string key, datetime t, double price,
                             bool below, string text, color clr)
{
   for(int i = 0; i < g_turtleIndicatorLabelCount; i++)
   {
      if(g_turtleIndicatorLabels[i].key != key) continue;

      bool changed =
         g_turtleIndicatorLabels[i].t != t ||
         g_turtleIndicatorLabels[i].price != price ||
         g_turtleIndicatorLabels[i].below != below ||
         g_turtleIndicatorLabels[i].text != text ||
         g_turtleIndicatorLabels[i].clr != clr;
      if(!changed) return false;

      g_turtleIndicatorLabels[i].t = t;
      g_turtleIndicatorLabels[i].price = price;
      g_turtleIndicatorLabels[i].below = below;
      g_turtleIndicatorLabels[i].text = text;
      g_turtleIndicatorLabels[i].clr = clr;
      g_turtleIndicatorLabelsDirty = true;
      return true;
   }

   ArrayResize(g_turtleIndicatorLabels,
               g_turtleIndicatorLabelCount + 1, 256);
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].t = t;
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].price = price;
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].below = below;
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].key = key;
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].text = text;
   g_turtleIndicatorLabels[g_turtleIndicatorLabelCount].clr = clr;
   g_turtleIndicatorLabelCount++;
   g_turtleIndicatorLabelsDirty = true;
   return true;
}

int TurtleIndicatorLabelY(int anchorY, bool below,
                          int textHeight, int gapPx)
{
   int offset = textHeight / 2 + MathMax(3, gapPx);
   return anchorY + (below ? offset : -offset);
}

void TurtleIndicatorRestoreLabelAnchor(
   const TurtleIndicatorLabel &label)
{
   string name = TURTLE_LABEL_PREFIX + label.key;
   if(ObjectFind(0, name) >= 0)
      ObjectMove(0, name, 0, label.t, label.price);
}

void TurtleIndicatorLayoutLabels(bool showLabels, int fontSize, int labelGapPx)
{
   if(!showLabels || g_turtleIndicatorLabelCount == 0) return;

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0) return;

   TextSetFont(TURTLE_FONT_NAME,
               -10 * MathMax(7, MathMin(12, fontSize)));

   double boxLeft[], boxRight[], boxTop[], boxBottom[];
   ArrayResize(boxLeft, g_turtleIndicatorLabelCount);
   ArrayResize(boxRight, g_turtleIndicatorLabelCount);
   ArrayResize(boxTop, g_turtleIndicatorLabelCount);
   ArrayResize(boxBottom, g_turtleIndicatorLabelCount);
   int placed = 0;
   int gap = MathMax(3, labelGapPx);

   for(int k = 0; k < g_turtleIndicatorLabelCount; k++)
   {
      int anchorX = 0, anchorY = 0;
      if(!ChartTimePriceToXY(
            0, 0, g_turtleIndicatorLabels[k].t,
            g_turtleIndicatorLabels[k].price, anchorX, anchorY) ||
         anchorX < 0 || anchorX >= chartWidth ||
         anchorY < 0 || anchorY >= chartHeight)
      {
         TurtleIndicatorRestoreLabelAnchor(g_turtleIndicatorLabels[k]);
         continue;
      }

      uint width = 0, height = 0;
      TextGetSize(g_turtleIndicatorLabels[k].text, width, height);
      int labelWidth = (int)width;
      int labelHeight = (int)height;
      int left = anchorX - gap - labelWidth;
      int centerY = TurtleIndicatorLabelY(
         anchorY, g_turtleIndicatorLabels[k].below,
         labelHeight, gap);
      int top = centerY - labelHeight / 2;
      left = MathMax(0, MathMin(left, chartWidth - labelWidth));
      top = MathMax(0, MathMin(top, chartHeight - labelHeight));
      double right = left + labelWidth;
      double bottom = top + labelHeight;

      for(int attempt = 0; attempt < placed; attempt++)
      {
         int collision = -1;
         for(int j = 0; j < placed; j++)
         {
            if(left < boxRight[j] + 3 &&
               right + 3 > boxLeft[j] &&
               top < boxBottom[j] + 2 &&
               bottom + 2 > boxTop[j])
            {
               collision = j;
               break;
            }
         }
         if(collision < 0) break;

         int leftOfCollision =
            (int)boxLeft[collision] - gap - labelWidth;
         if(leftOfCollision >= 0)
            left = leftOfCollision;
         else if(g_turtleIndicatorLabels[k].below)
            top = (int)boxBottom[collision] + gap;
         else
            top = (int)boxTop[collision] - gap - labelHeight;

         left = MathMax(0, MathMin(left, chartWidth - labelWidth));
         top = MathMax(0, MathMin(top, chartHeight - labelHeight));
         right = left + labelWidth;
         bottom = top + labelHeight;
      }

      boxLeft[placed] = left;
      boxRight[placed] = right;
      boxTop[placed] = top;
      boxBottom[placed] = bottom;
      int subWindow = 0;
      datetime labelTime = 0;
      double labelPrice = 0.0;
      if(!ChartXYToTimePrice(
            0, left, top + labelHeight / 2, subWindow,
            labelTime, labelPrice))
      {
         TurtleIndicatorRestoreLabelAnchor(g_turtleIndicatorLabels[k]);
         continue;
      }

      TurtleIndicatorPutText(
         g_turtleIndicatorLabels[k].key,
         labelTime,
         labelPrice,
         g_turtleIndicatorLabels[k].text,
         g_turtleIndicatorLabels[k].clr,
         ANCHOR_LEFT,
         showLabels,
         fontSize);
      placed++;
   }
   g_turtleIndicatorLabelsDirty = false;
}

void TurtleIndicatorPruneLabels(datetime oldestTime)
{
   int kept = 0;
   for(int i = 0; i < g_turtleIndicatorLabelCount; i++)
   {
      if(g_turtleIndicatorLabels[i].t < oldestTime)
      {
         ObjectDelete(
            0, TURTLE_LABEL_PREFIX + g_turtleIndicatorLabels[i].key);
         continue;
      }

      if(kept != i)
         g_turtleIndicatorLabels[kept] = g_turtleIndicatorLabels[i];
      kept++;
   }
   g_turtleIndicatorLabelCount = kept;
}

void TurtleDrawingManagerRemoveLabel(const string key)
{
   string name = TURTLE_LABEL_PREFIX + key;
   ObjectDelete(0, name);

   int kept = 0;
   for(int i = 0; i < g_turtleIndicatorLabelCount; i++)
   {
      if(g_turtleIndicatorLabels[i].key == key) continue;
      if(kept != i)
         g_turtleIndicatorLabels[kept] = g_turtleIndicatorLabels[i];
      kept++;
   }
   if(kept != g_turtleIndicatorLabelCount)
   {
      g_turtleIndicatorLabelCount = kept;
      g_turtleIndicatorLabelsDirty = true;
   }
}

void TurtleIndicatorLayoutLiveLabels(bool showLabels, int fontSize,
                                     int labelGapPx)
{
   if(!showLabels) return;
   string channelName =
      TURTLE_LABEL_PREFIX + "LIVE_CH";
   string stopName =
      TURTLE_LABEL_PREFIX + "LIVE_SL";
   if(ObjectFind(0, channelName) < 0 ||
      ObjectFind(0, stopName) < 0)
      return;

   datetime channelTime =
      (datetime)ObjectGetInteger(0, channelName, OBJPROP_TIME, 0);
   double channelPrice =
      ObjectGetDouble(0, channelName, OBJPROP_PRICE, 0);
   double stopPrice =
      ObjectGetDouble(0, stopName, OBJPROP_PRICE, 0);
   string channelText =
      ObjectGetString(0, channelName, OBJPROP_TEXT);
   string stopText =
      ObjectGetString(0, stopName, OBJPROP_TEXT);

   TextSetFont(TURTLE_FONT_NAME,
               -10 * MathMax(7, MathMin(12, fontSize)));
   uint channelWidth = 0, channelHeight = 0;
   uint stopWidth = 0, stopHeight = 0;
   TextGetSize(channelText, channelWidth, channelHeight);
   TextGetSize(stopText, stopWidth, stopHeight);

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0) return;

   int channelX = 0, channelY = 0;
   int stopX = 0, stopY = 0;
   if(!ChartTimePriceToXY(
         0, 0, channelTime, channelPrice, channelX, channelY) ||
      !ChartTimePriceToXY(
         0, 0, channelTime, stopPrice, stopX, stopY) ||
      channelX < 0 || channelX >= chartWidth ||
      channelY < 0 || channelY >= chartHeight ||
      stopX < 0 || stopX >= chartWidth ||
      stopY < 0 || stopY >= chartHeight)
   {
      ObjectMove(0, stopName, 0, channelTime, stopPrice);
      return;
   }

   int minimumGap =
      (int)((channelHeight + stopHeight) / 2) +
      MathMax(3, labelGapPx);
   if(MathAbs(channelY - stopY) >= minimumGap)
   {
      ObjectMove(0, stopName, 0, channelTime, stopPrice);
      return;
   }

   int gap = MathMax(3, labelGapPx);
   int stopLabelWidth = (int)stopWidth;
   int targetX = channelX + (int)MathMax(channelWidth, stopWidth) + gap;
   if(targetX + stopLabelWidth > chartWidth)
      targetX = channelX - stopLabelWidth - gap;
   targetX = MathMax(0, MathMin(targetX, chartWidth - stopLabelWidth));

   int subWindow = 0;
   datetime targetTime = 0;
   double targetPrice = 0.0;
   if(ChartXYToTimePrice(
         0, targetX, stopY, subWindow, targetTime, targetPrice))
      ObjectMove(0, stopName, 0, targetTime, targetPrice);
   else
      ObjectMove(0, stopName, 0, channelTime, stopPrice);
}

void TurtleIndicatorClearLabels()
{
   g_turtleIndicatorLabelCount = 0;
   g_turtleIndicatorLabelsDirty = false;
   ObjectsDeleteAll(0, TURTLE_LABEL_PREFIX);
   g_turtleIndicatorCreatedLabels = 0;
}

#endif
