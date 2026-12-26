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

bool TurtleDrawingLayoutHasCollision(
   int left,
   int top,
   int width,
   int height,
   const double &boxLeft[],
   const double &boxRight[],
   const double &boxTop[],
   const double &boxBottom[],
   int placed)
{
   double right = left + width;
   double bottom = top + height;
   for(int i = 0; i < placed; i++)
   {
      if(left < boxRight[i] + 3 &&
         right + 3 > boxLeft[i] &&
         top < boxBottom[i] + 2 &&
         bottom + 2 > boxTop[i])
         return true;
   }
   return false;
}

bool TurtleDrawingLayoutCompute(
   const TurtleDrawingLabel &labels[],
   int labelCount,
   const string fontName,
   int fontSize,
   int labelGapPx,
   bool showAddLabels,
   TurtleDrawingPlacement &placements[])
{
   if(ArrayResize(placements, labelCount) != labelCount)
   {
      Print("DrawingLayout: unable to allocate placements");
      return false;
   }
   for(int i = 0; i < labelCount; i++)
   {
      placements[i].key = labels[i].key;
      placements[i].valid = false;
      placements[i].time = labels[i].anchorTime;
      placements[i].price = labels[i].anchorPrice;
      placements[i].anchor = ANCHOR_LEFT;
   }
   if(labelCount == 0) return true;

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0) return true;

   if(!TextSetFont(fontName, -10 * MathMax(7, MathMin(12, fontSize))))
   {
      PrintFormat(
         "DrawingLayout: unable to select font %s",
         fontName);
      return false;
   }

   double boxLeft[], boxRight[], boxTop[], boxBottom[];
   if(ArrayResize(boxLeft, labelCount) != labelCount ||
      ArrayResize(boxRight, labelCount) != labelCount ||
      ArrayResize(boxTop, labelCount) != labelCount ||
      ArrayResize(boxBottom, labelCount) != labelCount)
   {
      Print("DrawingLayout: unable to allocate collision boxes");
      return false;
   }

   int placed = 0;
   int gap = MathMax(3, labelGapPx);
   for(int k = 0; k < labelCount; k++)
   {
      if(!labels[k].active ||
         (labels[k].isAdd && !showAddLabels))
         continue;

      int anchorX = 0, anchorY = 0;
      if(!ChartTimePriceToXY(
            0, 0, labels[k].anchorTime, labels[k].anchorPrice,
            anchorX, anchorY) ||
         anchorX < 0 || anchorX >= chartWidth ||
         anchorY < 0 || anchorY >= chartHeight)
         continue;

      uint width = 0, height = 0;
      if(!TextGetSize(labels[k].text, width, height))
      {
         PrintFormat(
            "DrawingLayout: unable to measure label %s",
            labels[k].key);
         continue;
      }
      int labelWidth = (int)width;
      int labelHeight = (int)height;
      if(labelWidth <= 0 || labelHeight <= 0 ||
         labelWidth > chartWidth || labelHeight > chartHeight)
         continue;

      int maxLeft = chartWidth - labelWidth;
      int maxTop = chartHeight - labelHeight;
      int baseLeft =
         MathMax(0, MathMin(anchorX - gap - labelWidth, maxLeft));
      int centerY = TurtleDrawingLayoutVerticalPosition(
         anchorY, labels[k].below, labelHeight, gap);
      int baseTop =
         MathMax(0, MathMin(centerY - labelHeight / 2, maxTop));
      int horizontalStep = labelWidth + gap;
      int verticalStep = labelHeight + gap;
      int maxDistance = placed + 1;
      int candidateCount = 1 + 8 * maxDistance;
      bool found = false;

      for(int candidate = 0;
          candidate < candidateCount && !found;
          candidate++)
      {
         int left = baseLeft;
         int top = baseTop;
         if(candidate > 0)
         {
            int offset = candidate - 1;
            int distance = offset / 8 + 1;
            int direction = offset % 8;
            int horizontal = distance * horizontalStep;
            int vertical = distance * verticalStep;
            if(direction == 0 || direction == 4 || direction == 6)
               left -= horizontal;
            else if(direction == 1 || direction == 5 || direction == 7)
               left += horizontal;
            if(direction == 2 || direction == 4 || direction == 5)
               top += vertical;
            else if(direction == 3 || direction == 6 || direction == 7)
               top -= vertical;
         }

         if(left < 0 || left > maxLeft ||
            top < 0 || top > maxTop ||
            TurtleDrawingLayoutHasCollision(
               left, top, labelWidth, labelHeight,
               boxLeft, boxRight, boxTop, boxBottom, placed))
            continue;

         int subWindow = 0;
         datetime labelTime = 0;
         double labelPrice = 0.0;
         if(!ChartXYToTimePrice(
               0, left, top + labelHeight / 2, subWindow,
               labelTime, labelPrice))
            continue;

         placements[k].time = labelTime;
         placements[k].price = labelPrice;
         placements[k].valid = true;
         boxLeft[placed] = left;
         boxRight[placed] = left + labelWidth;
         boxTop[placed] = top;
         boxBottom[placed] = top + labelHeight;
         placed++;
         found = true;
      }
   }
   return true;
}

#endif
