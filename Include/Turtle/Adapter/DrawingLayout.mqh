#ifndef TURTLE_ADAPTER_DRAWING_LAYOUT_MQH
#define TURTLE_ADAPTER_DRAWING_LAYOUT_MQH

#include <Turtle\Adapter\DrawingTypes.mqh>

int TurtleDrawingLayoutVerticalPosition(
   int anchorY,
   bool below,
   int textHeight,
   int gapPx)
{
   int offset = textHeight / 2 + MathMax(3, gapPx);
   return anchorY + (below ? offset : -offset);
}

void TurtleDrawingLayoutAdjustLiveLabels(
   const TurtleDrawingLabel &labels[],
   int labelCount,
   const string fontName,
   int fontSize,
   int labelGapPx,
   TurtleDrawingPlacement &placements[])
{
   int channelIndex = -1;
   int stopIndex = -1;
   for(int i = 0; i < labelCount; i++)
   {
      if(labels[i].key == "LIVE_CH") channelIndex = i;
      else if(labels[i].key == "LIVE_SL") stopIndex = i;
   }
   if(channelIndex < 0 || stopIndex < 0) return;

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0) return;

   int channelX = 0, channelY = 0;
   int stopX = 0, stopY = 0;
   if(!ChartTimePriceToXY(
         0, 0, placements[channelIndex].time,
         placements[channelIndex].price, channelX, channelY) ||
      !ChartTimePriceToXY(
         0, 0, placements[stopIndex].time,
         placements[stopIndex].price, stopX, stopY) ||
      channelX < 0 || channelX >= chartWidth ||
      channelY < 0 || channelY >= chartHeight ||
      stopX < 0 || stopX >= chartWidth ||
      stopY < 0 || stopY >= chartHeight)
   {
      placements[stopIndex].time = labels[stopIndex].anchorTime;
      placements[stopIndex].price = labels[stopIndex].anchorPrice;
      return;
   }

   TextSetFont(fontName, -10 * MathMax(7, MathMin(12, fontSize)));
   uint channelWidth = 0, channelHeight = 0;
   uint stopWidth = 0, stopHeight = 0;
   TextGetSize(labels[channelIndex].text, channelWidth, channelHeight);
   TextGetSize(labels[stopIndex].text, stopWidth, stopHeight);
   int minimumGap =
      (int)((channelHeight + stopHeight) / 2) +
      MathMax(3, labelGapPx);
   if(MathAbs(channelY - stopY) >= minimumGap)
   {
      placements[stopIndex].time = labels[stopIndex].anchorTime;
      placements[stopIndex].price = labels[stopIndex].anchorPrice;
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
   {
      placements[stopIndex].time = targetTime;
      placements[stopIndex].price = targetPrice;
   }
   else
   {
      placements[stopIndex].time = labels[stopIndex].anchorTime;
      placements[stopIndex].price = labels[stopIndex].anchorPrice;
   }
}

void TurtleDrawingLayoutCompute(
   const TurtleDrawingLabel &labels[],
   int labelCount,
   const string fontName,
   int fontSize,
   int labelGapPx,
   TurtleDrawingPlacement &placements[])
{
   ArrayResize(placements, labelCount);
   for(int i = 0; i < labelCount; i++)
   {
      placements[i].key = labels[i].key;
      placements[i].time = labels[i].anchorTime;
      placements[i].price = labels[i].anchorPrice;
      placements[i].anchor = ANCHOR_LEFT;
   }
   if(labelCount == 0) return;

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0) return;

   TextSetFont(fontName, -10 * MathMax(7, MathMin(12, fontSize)));
   double boxLeft[], boxRight[], boxTop[], boxBottom[];
   ArrayResize(boxLeft, labelCount);
   ArrayResize(boxRight, labelCount);
   ArrayResize(boxTop, labelCount);
   ArrayResize(boxBottom, labelCount);
   int placed = 0;
   int gap = MathMax(3, labelGapPx);

   for(int k = 0; k < labelCount; k++)
   {
      int anchorX = 0, anchorY = 0;
      if(!ChartTimePriceToXY(
            0, 0, labels[k].anchorTime, labels[k].anchorPrice,
            anchorX, anchorY) ||
         anchorX < 0 || anchorX >= chartWidth ||
         anchorY < 0 || anchorY >= chartHeight)
         continue;

      uint width = 0, height = 0;
      TextGetSize(labels[k].text, width, height);
      int labelWidth = (int)width;
      int labelHeight = (int)height;
      int left = anchorX - gap - labelWidth;
      int centerY = TurtleDrawingLayoutVerticalPosition(
         anchorY, labels[k].below, labelHeight, gap);
      int top = centerY - labelHeight / 2;
      int maxLeft = MathMax(0, chartWidth - labelWidth);
      int maxTop = MathMax(0, chartHeight - labelHeight);
      left = MathMax(0, MathMin(left, maxLeft));
      top = MathMax(0, MathMin(top, maxTop));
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
         else if(labels[k].below)
            top = (int)boxBottom[collision] + gap;
         else
            top = (int)boxTop[collision] - gap - labelHeight;

         left = MathMax(0, MathMin(left, maxLeft));
         top = MathMax(0, MathMin(top, maxTop));
         right = left + labelWidth;
         bottom = top + labelHeight;
      }

      int subWindow = 0;
      datetime labelTime = 0;
      double labelPrice = 0.0;
      if(!ChartXYToTimePrice(
            0, left, top + labelHeight / 2, subWindow,
            labelTime, labelPrice))
         continue;

      placements[k].time = labelTime;
      placements[k].price = labelPrice;
      boxLeft[placed] = left;
      boxRight[placed] = right;
      boxTop[placed] = top;
      boxBottom[placed] = bottom;
      placed++;
   }

   TurtleDrawingLayoutAdjustLiveLabels(
      labels, labelCount, fontName, fontSize, labelGapPx, placements);
}

#endif
