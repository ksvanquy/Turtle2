#ifndef TURTLE_ADAPTER_INDICATOR_BUFFERS_MQH
#define TURTLE_ADAPTER_INDICATOR_BUFFERS_MQH

#include <Turtle\Adapter\IndicatorPresentation.mqh>

void TurtleIndicatorBuffersMap(
   int i,
   const TurtleIndicatorPresentation &data,
   double &enHi[], double &enLo[],
   double &exHi[], double &exLo[],
   double &stopLine[], double &buy[],
   double &sell[], double &addBuy[],
   double &addSell[], double &exit[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit2[], double &exit3[], double &exit4[],
   double &assumed[], double &n[])
{
   enHi[i] = data.enHi;
   enLo[i] = data.enLo;
   exHi[i] = data.exHi;
   exLo[i] = data.exLo;
   stopLine[i] = data.stopLine;
   buy[i] = data.buy;
   sell[i] = data.sell;
   addBuy[i] = data.addBuy;
   addSell[i] = data.addSell;
   addBuy2[i] = data.addBuy2;
   addSell2[i] = data.addSell2;
   addBuy3[i] = data.addBuy3;
   addSell3[i] = data.addSell3;
   exit[i] = data.exit;
   exit2[i] = data.exit2;
   exit3[i] = data.exit3;
   exit4[i] = data.exit4;
   assumed[i] = data.assumed;
   n[i] = data.n;
}

void TurtleIndicatorBuffersClearFrom(
   double &enHi[], double &enLo[],
   double &exHi[], double &exLo[],
   double &stopLine[], double &buy[],
   double &sell[], double &addBuy[],
   double &addSell[], double &exit[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit2[], double &exit3[], double &exit4[],
   double &assumed[], double &n[],
   int start, int total)
{
   for(int i = start; i < total; i++)
   {
      enHi[i] = enLo[i] = exHi[i] = exLo[i] = EMPTY_VALUE;
      stopLine[i] = buy[i] = sell[i] = EMPTY_VALUE;
      addBuy[i] = addSell[i] = EMPTY_VALUE;
      addBuy2[i] = addSell2[i] = EMPTY_VALUE;
      addBuy3[i] = addSell3[i] = EMPTY_VALUE;
      exit[i] = exit2[i] = exit3[i] = exit4[i] = EMPTY_VALUE;
      assumed[i] = n[i] = EMPTY_VALUE;
   }
}

void TurtleIndicatorBuffersConfigurePlots()
{
   for(int p = 0; p < 19; p++)
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);

   PlotIndexSetInteger(5, PLOT_ARROW, 233);
   PlotIndexSetInteger(5, PLOT_ARROW_SHIFT, 10);
   PlotIndexSetInteger(6, PLOT_ARROW, 234);
   PlotIndexSetInteger(6, PLOT_ARROW_SHIFT, -10);
   PlotIndexSetInteger(7, PLOT_ARROW, 159);
   PlotIndexSetInteger(7, PLOT_ARROW_SHIFT, 0);
   PlotIndexSetInteger(8, PLOT_ARROW, 159);
   PlotIndexSetInteger(8, PLOT_ARROW_SHIFT, 0);
   PlotIndexSetInteger(9, PLOT_ARROW, 251);
   PlotIndexSetInteger(9, PLOT_ARROW_SHIFT, 0);
   PlotIndexSetInteger(11, PLOT_ARROW, 159);
   PlotIndexSetInteger(11, PLOT_ARROW_SHIFT, 4);
   PlotIndexSetInteger(12, PLOT_ARROW, 159);
   PlotIndexSetInteger(12, PLOT_ARROW_SHIFT, -4);
   PlotIndexSetInteger(13, PLOT_ARROW, 159);
   PlotIndexSetInteger(13, PLOT_ARROW_SHIFT, 8);
   PlotIndexSetInteger(14, PLOT_ARROW, 159);
   PlotIndexSetInteger(14, PLOT_ARROW_SHIFT, -8);
   PlotIndexSetInteger(15, PLOT_ARROW, 251);
   PlotIndexSetInteger(15, PLOT_ARROW_SHIFT, 5);
   PlotIndexSetInteger(16, PLOT_ARROW, 251);
   PlotIndexSetInteger(16, PLOT_ARROW_SHIFT, 10);
   PlotIndexSetInteger(17, PLOT_ARROW, 251);
   PlotIndexSetInteger(17, PLOT_ARROW_SHIFT, 15);
   PlotIndexSetInteger(18, PLOT_ARROW, 251);
   PlotIndexSetInteger(18, PLOT_ARROW_SHIFT, 0);
}

bool TurtleIndicatorBuffersSetChannelVisibility(
   bool showHigh,
   bool showLow,
   bool showExit,
   bool showStopLoss)
{
   bool configured = true;
   configured = PlotIndexSetInteger(
      0, PLOT_DRAW_TYPE, showHigh ? DRAW_LINE : DRAW_NONE) && configured;
   configured = PlotIndexSetInteger(
      1, PLOT_DRAW_TYPE, showLow ? DRAW_LINE : DRAW_NONE) && configured;
   configured = PlotIndexSetInteger(
      2, PLOT_DRAW_TYPE, showExit ? DRAW_LINE : DRAW_NONE) && configured;
   configured = PlotIndexSetInteger(
      3, PLOT_DRAW_TYPE, showExit ? DRAW_LINE : DRAW_NONE) && configured;
   configured = PlotIndexSetInteger(
      4, PLOT_DRAW_TYPE,
      showStopLoss ? DRAW_LINE : DRAW_NONE) && configured;
   if(!configured)
      Print("TurtleIndicatorBuffers: unable to configure channel visibility");
   return configured;
}

void TurtleIndicatorBuffersBind(
   double &enHi[], double &enLo[],
   double &exHi[], double &exLo[],
   double &stopLine[], double &buy[],
   double &sell[], double &addBuy[],
   double &addSell[], double &exit[],
   double &n[],
   double &addBuy2[], double &addSell2[],
   double &addBuy3[], double &addSell3[],
   double &exit2[], double &exit3[], double &exit4[],
   double &assumed[])
{
   SetIndexBuffer(0, enHi);
   SetIndexBuffer(1, enLo);
   SetIndexBuffer(2, exHi);
   SetIndexBuffer(3, exLo);
   SetIndexBuffer(4, stopLine);
   SetIndexBuffer(5, buy);
   SetIndexBuffer(6, sell);
   SetIndexBuffer(7, addBuy);
   SetIndexBuffer(8, addSell);
   SetIndexBuffer(9, exit);
   SetIndexBuffer(10, n);
   SetIndexBuffer(11, addBuy2);
   SetIndexBuffer(12, addSell2);
   SetIndexBuffer(13, addBuy3);
   SetIndexBuffer(14, addSell3);
   SetIndexBuffer(15, exit2);
   SetIndexBuffer(16, exit3);
   SetIndexBuffer(17, exit4);
   SetIndexBuffer(18, assumed);
   TurtleIndicatorBuffersConfigurePlots();
}

#endif
