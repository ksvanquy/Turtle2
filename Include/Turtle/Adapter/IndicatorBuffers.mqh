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
   double &ambiguous[], double &n[], double &entryMid[])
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
   ambiguous[i] = data.ambiguous;
   n[i] = data.n;
   entryMid[i] = data.entryMid;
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
   double &ambiguous[], double &n[], double &entryMid[],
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
      ambiguous[i] = n[i] = entryMid[i] = EMPTY_VALUE;
   }
}

void TurtleIndicatorBuffersConfigurePlots()
{
   for(int p = 0; p < 20; p++)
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
   PlotIndexSetInteger(12, PLOT_ARROW, 159);
   PlotIndexSetInteger(12, PLOT_ARROW_SHIFT, 4);
   PlotIndexSetInteger(13, PLOT_ARROW, 159);
   PlotIndexSetInteger(13, PLOT_ARROW_SHIFT, -4);
   PlotIndexSetInteger(14, PLOT_ARROW, 159);
   PlotIndexSetInteger(14, PLOT_ARROW_SHIFT, 8);
   PlotIndexSetInteger(15, PLOT_ARROW, 159);
   PlotIndexSetInteger(15, PLOT_ARROW_SHIFT, -8);
   PlotIndexSetInteger(16, PLOT_ARROW, 251);
   PlotIndexSetInteger(16, PLOT_ARROW_SHIFT, 5);
   PlotIndexSetInteger(17, PLOT_ARROW, 251);
   PlotIndexSetInteger(17, PLOT_ARROW_SHIFT, 10);
   PlotIndexSetInteger(18, PLOT_ARROW, 251);
   PlotIndexSetInteger(18, PLOT_ARROW_SHIFT, 15);
   PlotIndexSetInteger(19, PLOT_ARROW, 251);
   PlotIndexSetInteger(19, PLOT_ARROW_SHIFT, 0);
}

#endif
