#ifndef MT5_DRAWING_ENGINE_V1_LAYOUT_MQH
#define MT5_DRAWING_ENGINE_V1_LAYOUT_MQH

#include <MT5DrawingEngine\Core\DrawingTypes.mqh>

int MT5DrawingLayoutVerticalPosition(
   int anchorY,
   bool below,
   int textHeight,
   int gapPx)
{
   int offset = textHeight / 2 + MathMax(3, gapPx);
   return anchorY + (below ? offset : -offset);
}

bool MT5DrawingLayoutHasCollision(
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

bool MT5DrawingLayoutCompute(
   const MT5DrawingRecord &records[],
   int recordCount,
   int defaultFontSize,
   int labelGapPx,
   MT5DrawingPlacement &placements[])
{
   if(ArrayResize(placements, recordCount) != recordCount)
   {
      Print("MT5DrawingLayout: unable to allocate placements");
      return false;
   }

   for(int i = 0; i < recordCount; i++)
   {
      placements[i].key = records[i].request.key;
      placements[i].valid = false;
      placements[i].time = records[i].request.time1;
      placements[i].price = records[i].request.price1;
      placements[i].anchor = records[i].request.anchor;

      if(records[i].active &&
         records[i].request.kind != MT5_DRAWING_TEXT)
         placements[i].valid = true;
   }
   if(recordCount == 0) return true;

   int chartWidth =
      (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chartHeight =
      (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chartWidth <= 0 || chartHeight <= 0)
      return true;

   double boxLeft[], boxRight[], boxTop[], boxBottom[];
   if(ArrayResize(boxLeft, recordCount) != recordCount ||
      ArrayResize(boxRight, recordCount) != recordCount ||
      ArrayResize(boxTop, recordCount) != recordCount ||
      ArrayResize(boxBottom, recordCount) != recordCount)
   {
      Print("MT5DrawingLayout: unable to allocate collision boxes");
      return false;
   }

   int placed = 0;
   int gap = MathMax(3, labelGapPx);
   for(int i = 0; i < recordCount; i++)
   {
      MT5DrawingRequest request;
      request = records[i].request;
      if(!records[i].active || request.kind != MT5_DRAWING_TEXT)
         continue;

      int fontSize = request.fontSize > 0
                     ? MathMax(7, MathMin(12, request.fontSize))
                     : MathMax(7, MathMin(12, defaultFontSize));
      string fontName = request.fontName;
      if(StringLen(fontName) == 0)
         fontName = "Segoe UI";
      if(!TextSetFont(fontName, -10 * fontSize))
      {
         PrintFormat(
            "MT5DrawingLayout: unable to select font %s",
            fontName);
         continue;
      }

      int anchorX = 0, anchorY = 0;
      if(!ChartTimePriceToXY(
            0, 0, request.time1, request.price1,
            anchorX, anchorY) ||
         anchorX < 0 || anchorX >= chartWidth ||
         anchorY < 0 || anchorY >= chartHeight)
         continue;

      uint measuredWidth = 0, measuredHeight = 0;
      if(!TextGetSize(request.text, measuredWidth, measuredHeight))
      {
         PrintFormat(
            "MT5DrawingLayout: unable to measure object %s",
            request.key);
         continue;
      }
      int width = (int)measuredWidth;
      int height = (int)measuredHeight;
      if(width <= 0 || height <= 0 ||
         width > chartWidth || height > chartHeight)
         continue;

      int maxLeft = chartWidth - width;
      int maxTop = chartHeight - height;
      int baseLeft =
         MathMax(0, MathMin(anchorX - gap - width, maxLeft));
      int centerY = MT5DrawingLayoutVerticalPosition(
         anchorY, request.below, height, gap);
      int baseTop =
         MathMax(0, MathMin(centerY - height / 2, maxTop));
      int horizontalStep = width + gap;
      int verticalStep = height + gap;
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
            MT5DrawingLayoutHasCollision(
               left, top, width, height,
               boxLeft, boxRight, boxTop, boxBottom, placed))
            continue;

         int subWindow = 0;
         datetime placedTime = 0;
         double placedPrice = 0.0;
         if(!ChartXYToTimePrice(
               0, left, top + height / 2, subWindow,
               placedTime, placedPrice))
            continue;

         placements[i].time = placedTime;
         placements[i].price = placedPrice;
         placements[i].valid = true;
         boxLeft[placed] = left;
         boxRight[placed] = left + width;
         boxTop[placed] = top;
         boxBottom[placed] = top + height;
         placed++;
         found = true;
      }
   }
   return true;
}

#endif
