#ifndef TURTLE_ADAPTER_INDICATOR_STATUS_MQH
#define TURTLE_ADAPTER_INDICATOR_STATUS_MQH

#include <Turtle\Risk\UnitSizing.mqh>
#include <Turtle\Adapter\DrawingManager.mqh>

string g_lastKey = "";
string g_alerted = "";
datetime g_alertBar = 0;
double g_liveExitPrice = EMPTY_VALUE;
bool g_liveExitBlinking = false;
bool g_liveExitBlinkPhase = false;
ulong g_liveExitBlinkUntil = 0;

string TurtleIndicatorLiveExitText(
   ENUM_TURTLE system,
   double channelPrice)
{
   string channelName =
      system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D";
   return channelName + " " +
          DoubleToString(channelPrice, _Digits);
}

void TurtleIndicatorBlinkLiveExit()
{
   if(!g_liveExitBlinking)
   {
      TurtleDrawingManagerBlinkLabel(
         "LIVE_CH", true, clrYellow, C'255,245,157');
      return;
   }

   if((ulong)GetTickCount() >= g_liveExitBlinkUntil)
   {
      g_liveExitBlinking = false;
      TurtleDrawingManagerBlinkLabel(
         "LIVE_CH", true, clrYellow, C'255,245,157');
      return;
   }

   g_liveExitBlinkPhase = !g_liveExitBlinkPhase;
   TurtleDrawingManagerBlinkLabel(
      "LIVE_CH", g_liveExitBlinkPhase,
      clrYellow, C'255,245,157');
}

void TurtleIndicatorUpdateLiveStatus(
   const State &live,
   int last,
   const datetime &time[],
   const double &exitHigh[],
   const double &exitLow[],
   const double &nBuffer[],
   ENUM_TURTLE system,
   bool showLabels,
   int labelLookback,
   int fontSize,
   int labelGapPx,
   bool first,
   bool refinementReplay,
   bool alerts,
   double riskPercent,
   const string &barReason)
{
   if(labelLookback > 0)
      TurtleDrawingManagerPrune(
         time[MathMax(0, last - labelLookback + 1)]);

   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   if(showLabels)
   {
      double channelPrice =
         live.dir < 0 ? exitHigh[last] : exitLow[last];
      if(channelPrice != EMPTY_VALUE && channelPrice > 0)
      {
         if(g_liveExitPrice != EMPTY_VALUE &&
            MathAbs(channelPrice - g_liveExitPrice) > _Point * 0.5)
         {
            g_liveExitBlinking = true;
            g_liveExitBlinkUntil = (ulong)GetTickCount() + 3000;
         }
         g_liveExitPrice = channelPrice;
      }
      if(channelPrice != EMPTY_VALUE && channelPrice > 0)
         TurtlePresentationAddLabel(
            presentation, "LIVE_CH", time[last], channelPrice,
            false,
            TurtleIndicatorLiveExitText(system, channelPrice),
            clrYellow);
      if(live.dir != 0)
         TurtlePresentationAddLabel(
            presentation, "LIVE_SL", time[last],
            live.stop[live.units - 1],
            false,
            "STOP 2N " +
            DoubleToString(live.stop[live.units - 1], _Digits),
            TurtlePresentationDirColor(live.dir));
      else
         TurtleDrawingManagerRemove("LIVE_SL");
      TurtleDrawingManagerApplyPresentation(presentation);
   }
   else
   {
      TurtleDrawingManagerRemove("LIVE_CH");
      TurtleDrawingManagerRemove("LIVE_SL");
   }
   if(first || TurtleDrawingManagerIsDirty())
      TurtleDrawingManagerLayout(fontSize, labelGapPx);

   double n = nBuffer[last - 1];
   string side =
      live.dir > 0 ? "LONG" :
      (live.dir < 0 ? "SHORT" : "FLAT");
   string stateSummary =
      side + " " + IntegerToString(live.units) + " Unit";
   string info = StringFormat(
      "Turtle S%d | %s | N=%s | 1 Unit=%.2f lot | Lbl=%d",
      (int)system, stateSummary,
      DoubleToString(n, _Digits),
      TurtleUnitLots(
         _Symbol, live.dir != 0 ? live.n : n,
         AccountInfoDouble(ACCOUNT_EQUITY),
         riskPercent),
      TurtleDrawingManagerCreatedObjectCount());
   info += "\nVisualization: OHLC D1; refinement H1/M1 tùy dữ liệu";
   info += "\n" + barReason;
   if(live.dir != 0)
      info += " | STP=" +
              DoubleToString(live.stop[live.units - 1], _Digits);
   if(_Period != PERIOD_D1)
      info += "\nLưu ý: luật gốc dùng khung D1";
   Comment(info);

   string key = side + IntegerToString(live.units);
   if(time[last] != g_alertBar)
   {
      g_alertBar = time[last];
      g_alerted = "|";
   }
   if(alerts &&
      !first &&
      !refinementReplay &&
      key != g_lastKey &&
      StringFind(g_alerted, "|" + key + "|") < 0)
   {
      Alert(_Symbol, ": Turtle ", side, " ", live.units,
            " Unit | ", barReason);
      g_alerted += key + "|";
   }
   g_lastKey = key;
}

#endif
