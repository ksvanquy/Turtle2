#ifndef TURTLE_ADAPTER_INDICATOR_PRESENTATION_MQH
#define TURTLE_ADAPTER_INDICATOR_PRESENTATION_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>

const color TURTLE_CLR_LONG = C'38,166,154';
const color TURTLE_CLR_SHORT = C'239,83,80';
const color TURTLE_CLR_ADD = C'0,188,212';
const color TURTLE_CLR_EXIT = C'255,152,0';
const color TURTLE_CLR_STOP = C'233,30,99';

#define TURTLE_PRESENTATION_MAX_LABELS 385

struct TurtlePresentationLabel
{
   datetime t;
   double price;
   bool below;
   bool isAdd;
   string key;
   string text;
   string tooltip;
   color clr;
};

struct TurtleIndicatorPresentation
{
   double enHi, enLo, exHi, exLo, stopLine;
   double buy, sell;
   double addBuy, addSell, addBuy2, addSell2, addBuy3, addSell3;
   double exit, exit2, exit3, exit4;
   double assumed, n, entryMid;
   int labelCount;
   TurtlePresentationLabel labels[TURTLE_PRESENTATION_MAX_LABELS];
};

void TurtlePresentationReset(TurtleIndicatorPresentation &data)
{
   data.enHi = data.enLo = data.exHi = data.exLo = EMPTY_VALUE;
   data.stopLine = EMPTY_VALUE;
   data.buy = data.sell = EMPTY_VALUE;
   data.addBuy = data.addSell = EMPTY_VALUE;
   data.addBuy2 = data.addSell2 = EMPTY_VALUE;
   data.addBuy3 = data.addSell3 = EMPTY_VALUE;
   data.exit = data.exit2 = data.exit3 = data.exit4 = EMPTY_VALUE;
   data.assumed = data.n = data.entryMid = EMPTY_VALUE;
   data.labelCount = 0;
}

void TurtlePresentationAddLabel(
   TurtleIndicatorPresentation &data,
   const string key,
   datetime t,
   double price,
   bool below,
   const string text,
   color clr,
   bool isAdd = false,
   const string tooltip = "")
{
   if(data.labelCount >= TURTLE_PRESENTATION_MAX_LABELS)
   {
      Print("Turtle presentation label capacity exceeded");
      return;
   }

   int index = data.labelCount++;
   data.labels[index].t = t;
   data.labels[index].price = price;
   data.labels[index].below = below;
   data.labels[index].isAdd = isAdd;
   data.labels[index].key = key;
   data.labels[index].text = text;
   data.labels[index].tooltip = tooltip;
   data.labels[index].clr = clr;
}

color TurtlePresentationDirColor(int dir)
{
   return dir > 0 ? TURTLE_CLR_LONG : TURTLE_CLR_SHORT;
}

string TurtlePresentationUnitCode(int units, bool isFailsafe)
{
   return (isFailsafe ? "FS55 " : "") + IntegerToString(units) + "U";
}

string TurtlePresentationStopCode(int unitsLeft)
{
   return unitsLeft > 0
          ? "STOP 2N →" + IntegerToString(unitsLeft) + "U"
          : "STOP 2N";
}

#endif
