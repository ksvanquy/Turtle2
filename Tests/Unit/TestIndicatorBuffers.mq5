#property script_show_inputs

#include "..\TestSupport.mqh"
#include <Turtle\Adapter\IndicatorBuffers.mqh>

void OnStart()
{
   TurtleIndicatorPresentation presentation;
   TurtlePresentationReset(presentation);
   presentation.enHi = 11.0;
   presentation.enLo = 10.0;
   presentation.exHi = 13.0;
   presentation.exLo = 9.0;
   presentation.stopLine = 8.0;
   presentation.buy = 14.0;
   presentation.sell = 15.0;
   presentation.addBuy = 16.0;
   presentation.addSell = 17.0;
   presentation.addBuy2 = 18.0;
   presentation.addSell2 = 19.0;
   presentation.addBuy3 = 20.0;
   presentation.addSell3 = 21.0;
   presentation.exit = 22.0;
   presentation.exit2 = 23.0;
   presentation.exit3 = 24.0;
   presentation.exit4 = 25.0;
   presentation.ambiguous = 26.0;
   presentation.n = 27.0;
   presentation.entryMid = 12.0;

   double enHi[], enLo[], exHi[], exLo[], stopLine[];
   double buy[], sell[], addBuy[], addSell[], exit[];
   double addBuy2[], addSell2[], addBuy3[], addSell3[];
   double exit2[], exit3[], exit4[], ambiguous[], n[], entryMid[];
   ArrayResize(enHi, 1);
   ArrayResize(enLo, 1);
   ArrayResize(exHi, 1);
   ArrayResize(exLo, 1);
   ArrayResize(stopLine, 1);
   ArrayResize(buy, 1);
   ArrayResize(sell, 1);
   ArrayResize(addBuy, 1);
   ArrayResize(addSell, 1);
   ArrayResize(exit, 1);
   ArrayResize(addBuy2, 1);
   ArrayResize(addSell2, 1);
   ArrayResize(addBuy3, 1);
   ArrayResize(addSell3, 1);
   ArrayResize(exit2, 1);
   ArrayResize(exit3, 1);
   ArrayResize(exit4, 1);
   ArrayResize(ambiguous, 1);
   ArrayResize(n, 1);
   ArrayResize(entryMid, 1);

   TurtleIndicatorBuffersMap(
      0, presentation,
      enHi, enLo, exHi, exLo, stopLine,
      buy, sell, addBuy, addSell, exit,
      addBuy2, addSell2, addBuy3, addSell3,
      exit2, exit3, exit4, ambiguous, n, entryMid);
   Check("TC244_buffers_map_presentation_values",
         enHi[0] == 11.0 && enLo[0] == 10.0 &&
         exHi[0] == 13.0 && exLo[0] == 9.0 &&
         stopLine[0] == 8.0 && buy[0] == 14.0 &&
         sell[0] == 15.0 && addBuy[0] == 16.0 &&
         addSell[0] == 17.0 && addBuy2[0] == 18.0 &&
         addSell2[0] == 19.0 && addBuy3[0] == 20.0 &&
         addSell3[0] == 21.0 && exit[0] == 22.0 &&
         exit2[0] == 23.0 && exit3[0] == 24.0 &&
         exit4[0] == 25.0 && ambiguous[0] == 26.0 &&
         n[0] == 27.0 && entryMid[0] == 12.0);

   PrintFormat("TestIndicatorBuffers: %d passed, %d failed",
               g_passed, g_failed);
}
