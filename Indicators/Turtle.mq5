//+------------------------------------------------------------------+
//| Turtle single-file indicator                                      |
//+------------------------------------------------------------------+
#ifndef TURTLE_UNIT_TEST
#property version "1.92"
#property indicator_chart_window
#property indicator_buffers 19
#property indicator_plots 19

#property indicator_label1 "Entry High"
#property indicator_type1 DRAW_LINE
#property indicator_color1 C'41,98,255'
#property indicator_style1 STYLE_SOLID
#property indicator_width1 1
#property indicator_label2 "Entry Low"
#property indicator_type2 DRAW_LINE
#property indicator_color2 C'41,98,255'
#property indicator_style2 STYLE_SOLID
#property indicator_width2 1
#property indicator_label3 "Exit High"
#property indicator_type3 DRAW_LINE
#property indicator_color3 C'255,152,0'
#property indicator_style3 STYLE_DOT
#property indicator_width3 1
#property indicator_label4 "Exit Low"
#property indicator_type4 DRAW_LINE
#property indicator_color4 C'255,152,0'
#property indicator_style4 STYLE_DOT
#property indicator_width4 1
#property indicator_label5 "Stop 2N"
#property indicator_type5 DRAW_LINE
#property indicator_color5 C'255,0,0'
#property indicator_style5 STYLE_SOLID
#property indicator_width5 1
#property indicator_label6 "Buy"
#property indicator_type6 DRAW_ARROW
#property indicator_color6 C'38,166,154'
#property indicator_width6 2
#property indicator_label7 "Sell"
#property indicator_type7 DRAW_ARROW
#property indicator_color7 C'239,83,80'
#property indicator_width7 2
#property indicator_label8 "Add Buy"
#property indicator_type8 DRAW_ARROW
#property indicator_color8 C'38,166,154'
#property indicator_width8 2
#property indicator_label9 "Add Sell"
#property indicator_type9 DRAW_ARROW
#property indicator_color9 C'239,83,80'
#property indicator_width9 2
#property indicator_label10 "Exit/Stop"
#property indicator_type10 DRAW_ARROW
#property indicator_color10 C'255,152,0'
#property indicator_width10 2
#property indicator_label11 "N"
#property indicator_type11 DRAW_NONE
#property indicator_label12 "Add Buy 2"
#property indicator_type12 DRAW_ARROW
#property indicator_color12 C'38,166,154'
#property indicator_width12 2
#property indicator_label13 "Add Sell 2"
#property indicator_type13 DRAW_ARROW
#property indicator_color13 C'239,83,80'
#property indicator_width13 2
#property indicator_label14 "Add Buy 3"
#property indicator_type14 DRAW_ARROW
#property indicator_color14 C'38,166,154'
#property indicator_width14 2
#property indicator_label15 "Add Sell 3"
#property indicator_type15 DRAW_ARROW
#property indicator_color15 C'239,83,80'
#property indicator_width15 2
#property indicator_label16 "Exit/Stop 2"
#property indicator_type16 DRAW_ARROW
#property indicator_color16 C'255,152,0'
#property indicator_width16 2
#property indicator_label17 "Exit/Stop 3"
#property indicator_type17 DRAW_ARROW
#property indicator_color17 C'255,152,0'
#property indicator_width17 2
#property indicator_label18 "Exit/Stop 4"
#property indicator_type18 DRAW_ARROW
#property indicator_color18 C'255,152,0'
#property indicator_width18 2
#property indicator_label19 "OHLC Assumption"
#property indicator_type19 DRAW_ARROW
#property indicator_color19 C'255,69,0'
#property indicator_width19 3
#endif


// ===== BEGIN Turtle/Adapter/IndicatorBuffers.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_BUFFERS_MQH
#define TURTLE_ADAPTER_INDICATOR_BUFFERS_MQH


// ===== BEGIN Turtle/Adapter/IndicatorPresentation.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_PRESENTATION_MQH
#define TURTLE_ADAPTER_INDICATOR_PRESENTATION_MQH


// ===== BEGIN Turtle/Domain/TurtleRules.mqh =====
#ifndef TURTLE_DOMAIN_RULES_MQH
#define TURTLE_DOMAIN_RULES_MQH


// ===== BEGIN Turtle/Domain/TurtleTypes.mqh =====
#ifndef TURTLE_DOMAIN_TYPES_MQH
#define TURTLE_DOMAIN_TYPES_MQH

enum ENUM_TURTLE { SYSTEM_1 = 1, SYSTEM_2 = 2 };

struct TurtleParams
{
   ENUM_TURTLE system;
   double      tick;                 // SYMBOL_TRADE_TICK_SIZE
};

#endif

// ===== END Turtle/Domain/TurtleTypes.mqh =====

const int N_PERIOD = 20, MAX_UNITS = 4, FAILSAFE = 55;

int    TurtleEntryLen(ENUM_TURTLE sys) { return sys == SYSTEM_1 ? 20 : 55; }

int    TurtleExitLen(ENUM_TURTLE sys)  { return sys == SYSTEM_1 ? 10 : 20; }

#endif

// ===== END Turtle/Domain/TurtleRules.mqh =====

// ===== BEGIN Turtle/Domain/TurtleState.mqh =====
#ifndef TURTLE_DOMAIN_STATE_MQH
#define TURTLE_DOMAIN_STATE_MQH


// ===== BEGIN Turtle/Domain/TurtleTypes.mqh =====

// ===== END Turtle/Domain/TurtleTypes.mqh =====

#define TURTLE_MAX_DAILY_EVENTS 128

struct VirtualState
{
   bool   active;
   int    dir;
   double entry;
   double stop;
   bool   lastWin;
   bool   hasHistory;
};

struct State
{
   int          dir;
   int          units;
   bool         isFailsafe;
   double       n;
   double       lastFill;
   double       stop[4];
   VirtualState virt;
};

struct TurtleEntryEvent
{
   int    direction;
   double price;
   bool   failsafe;
};

struct TurtleAddEvent
{
   int    direction;
   double price;
   int    units;
};

struct TurtleExitEvent
{
   int    direction;
   double price;
   bool   byStop;
   bool   byChannel;
   int    unitsLeft;
};

struct TurtleBar
{
   double enHi, enLo, exHi, exLo;
   bool   assumed;

   int    entryDir;
   double entryPx;
   bool   entryFailsafe;
   int    entryCount;
   TurtleEntryEvent entries[TURTLE_MAX_DAILY_EVENTS];

   int    addCount;
   TurtleAddEvent adds[TURTLE_MAX_DAILY_EVENTS];

   int    exitCount;
   TurtleExitEvent exits[TURTLE_MAX_DAILY_EVENTS];
};

#endif

// ===== END Turtle/Domain/TurtleState.mqh =====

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
   double assumed, n;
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
   data.assumed = data.n = EMPTY_VALUE;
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

// ===== END Turtle/Adapter/IndicatorPresentation.mqh =====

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

// ===== END Turtle/Adapter/IndicatorBuffers.mqh =====

// ===== BEGIN Turtle/Adapter/DrawingManager.mqh =====
#ifndef TURTLE_ADAPTER_DRAWING_MANAGER_MQH
#define TURTLE_ADAPTER_DRAWING_MANAGER_MQH


// ===== BEGIN Turtle/Adapter/IndicatorPresentation.mqh =====

// ===== END Turtle/Adapter/IndicatorPresentation.mqh =====

// ===== BEGIN Turtle/Adapter/DrawingRegistry.mqh =====
#ifndef TURTLE_ADAPTER_DRAWING_REGISTRY_MQH
#define TURTLE_ADAPTER_DRAWING_REGISTRY_MQH


// ===== BEGIN Turtle/Adapter/DrawingTypes.mqh =====
#ifndef TURTLE_ADAPTER_DRAWING_TYPES_MQH
#define TURTLE_ADAPTER_DRAWING_TYPES_MQH

const string TURTLE_DRAWING_OBJECT_PREFIX = "TRTL_LBL_";
const string TURTLE_DRAWING_FONT_NAME = "Segoe UI Semibold";

struct TurtleDrawingLabel
{
   datetime anchorTime;
   double anchorPrice;
   bool below;
   bool isAdd;
   bool rendered;
   bool active;
   string key;
   string text;
   string tooltip;
   color clr;
};

#endif

// ===== END Turtle/Adapter/DrawingTypes.mqh =====

// ===== BEGIN DrawingEngine/DrawingEngine.mqh =====
#ifndef DRAWING_ENGINE_V1_MQH
#define DRAWING_ENGINE_V1_MQH


// ===== BEGIN DrawingEngine/Core/DrawingConfig.mqh =====
#ifndef DRAWING_ENGINE_V1_CONFIG_MQH
#define DRAWING_ENGINE_V1_CONFIG_MQH

#define DRAWING_ENGINE_VERSION "1.0.0"

const string DRAWING_ENGINE_DEFAULT_PREFIX = "DRAW_";
const string MT5_DRAWING_DEFAULT_FONT = "Segoe UI";

#endif

// ===== END DrawingEngine/Core/DrawingConfig.mqh =====

// ===== BEGIN DrawingEngine/Core/DrawingTypes.mqh =====
#ifndef DRAWING_ENGINE_V1_TYPES_MQH
#define DRAWING_ENGINE_V1_TYPES_MQH

enum ENUM_MT5_DRAWING_KIND
{
   MT5_DRAWING_TEXT = 0,
   MT5_DRAWING_LINE,
   MT5_DRAWING_RECTANGLE,
   MT5_DRAWING_ARROW
};

struct MT5DrawingRequest
{
   string                  key;
   ENUM_MT5_DRAWING_KIND   kind;
   datetime                time1;
   double                  price1;
   datetime                time2;
   double                  price2;
   string                  text;
   string                  tooltip;
   color                   clr;
   ENUM_ANCHOR_POINT       anchor;
   ENUM_LINE_STYLE         style;
   int                     width;
   int                     fontSize;
   string                  fontName;
   int                     arrowCode;
   int                     tag;
   bool                    below;
   bool                    filled;
   bool                    back;
   bool                    rayRight;
};

struct MT5DrawingRecord
{
   MT5DrawingRequest request;
   bool active;
   bool rendered;
};

struct MT5DrawingPlacement
{
   string key;
   bool valid;
   datetime time;
   double price;
   ENUM_ANCHOR_POINT anchor;
};

void MT5DrawingRequestInit(
   MT5DrawingRequest &request,
   const string key,
   ENUM_MT5_DRAWING_KIND kind)
{
   ZeroMemory(request);
   request.key = key;
   request.kind = kind;
   request.anchor = ANCHOR_LEFT;
   request.style = STYLE_SOLID;
   request.width = 1;
   request.fontName = "Segoe UI";
}

#endif

// ===== END DrawingEngine/Core/DrawingTypes.mqh =====

// ===== BEGIN DrawingEngine/Core/DrawingRegistry.mqh =====
#ifndef DRAWING_ENGINE_V1_REGISTRY_MQH
#define DRAWING_ENGINE_V1_REGISTRY_MQH


// ===== BEGIN DrawingEngine/Core/DrawingTypes.mqh =====

// ===== END DrawingEngine/Core/DrawingTypes.mqh =====

MT5DrawingRecord g_mt5DrawingRecords[];
int g_mt5DrawingRecordCount = 0;
int g_mt5DrawingCreatedObjectCount = 0;
bool g_mt5DrawingRegistryDirty = false;

bool MT5DrawingRequestChanged(
   const MT5DrawingRequest &left,
   const MT5DrawingRequest &right)
{
   return left.key != right.key ||
          left.kind != right.kind ||
          left.time1 != right.time1 ||
          left.price1 != right.price1 ||
          left.time2 != right.time2 ||
          left.price2 != right.price2 ||
          left.text != right.text ||
          left.tooltip != right.tooltip ||
          left.clr != right.clr ||
          left.anchor != right.anchor ||
          left.style != right.style ||
          left.width != right.width ||
          left.fontSize != right.fontSize ||
          left.fontName != right.fontName ||
          left.arrowCode != right.arrowCode ||
          left.tag != right.tag ||
          left.below != right.below ||
          left.filled != right.filled ||
          left.back != right.back ||
          left.rayRight != right.rayRight;
}

bool MT5DrawingRegistryUpsert(const MT5DrawingRequest &request)
{
   if(StringLen(request.key) == 0)
   {
      Print("MT5DrawingRegistry: empty object key");
      return false;
   }

   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key != request.key)
         continue;
      if(!MT5DrawingRequestChanged(
            g_mt5DrawingRecords[i].request, request) &&
         g_mt5DrawingRecords[i].active)
         return true;

      g_mt5DrawingRecords[i].request = request;
      g_mt5DrawingRecords[i].active = true;
      g_mt5DrawingRegistryDirty = true;
      return true;
   }

   int newCount = g_mt5DrawingRecordCount + 1;
   if(ArrayResize(g_mt5DrawingRecords, newCount, 64) != newCount)
   {
      Print("MT5DrawingRegistry: unable to allocate object record");
      return false;
   }

   g_mt5DrawingRecords[g_mt5DrawingRecordCount].request = request;
   g_mt5DrawingRecords[g_mt5DrawingRecordCount].active = true;
   g_mt5DrawingRecords[g_mt5DrawingRecordCount].rendered = false;
   g_mt5DrawingRecordCount = newCount;
   g_mt5DrawingRegistryDirty = true;
   return true;
}

int MT5DrawingRegistryCount()
{
   return g_mt5DrawingRecordCount;
}

bool MT5DrawingRegistryGet(int index, MT5DrawingRecord &record)
{
   if(index < 0 || index >= g_mt5DrawingRecordCount)
      return false;
   record = g_mt5DrawingRecords[index];
   return true;
}

bool MT5DrawingRegistryRemove(const string key)
{
   int kept = 0;
   bool removed = false;
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key == key)
      {
         removed = true;
         continue;
      }
      if(kept != i)
         g_mt5DrawingRecords[kept] = g_mt5DrawingRecords[i];
      kept++;
   }

   if(removed)
   {
      g_mt5DrawingRecordCount = kept;
      g_mt5DrawingRegistryDirty = true;
   }
   return removed;
}

bool MT5DrawingRegistryDeactivate(const string key)
{
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key != key)
         continue;
      if(g_mt5DrawingRecords[i].active)
      {
         g_mt5DrawingRecords[i].active = false;
         g_mt5DrawingRegistryDirty = true;
      }
      return true;
   }
   return false;
}

int MT5DrawingRegistryExpiredKeys(
   datetime oldestTime,
   string &expiredKeys[])
{
   if(ArrayResize(expiredKeys, 0) != 0)
   {
      Print("MT5DrawingRegistry: unable to clear expired-key list");
      return -1;
   }
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.time1 >= oldestTime)
         continue;
      int count = ArraySize(expiredKeys);
      if(ArrayResize(expiredKeys, count + 1) != count + 1)
      {
         Print("MT5DrawingRegistry: unable to allocate expired keys");
         return -1;
      }
      expiredKeys[count] = g_mt5DrawingRecords[i].request.key;
   }
   return ArraySize(expiredKeys);
}

void MT5DrawingRegistryMarkRendered(const string key, bool rendered)
{
   for(int i = 0; i < g_mt5DrawingRecordCount; i++)
   {
      if(g_mt5DrawingRecords[i].request.key == key)
      {
         g_mt5DrawingRecords[i].rendered = rendered;
         return;
      }
   }
}

void MT5DrawingRegistryMarkCreated()
{
   g_mt5DrawingCreatedObjectCount++;
}

void MT5DrawingRegistryResetCreatedCount()
{
   g_mt5DrawingCreatedObjectCount = 0;
}

int MT5DrawingRegistryCreatedCount()
{
   return g_mt5DrawingCreatedObjectCount;
}

void MT5DrawingRegistryMarkDirty()
{
   if(g_mt5DrawingRecordCount > 0)
      g_mt5DrawingRegistryDirty = true;
}

void MT5DrawingRegistryMarkClean()
{
   g_mt5DrawingRegistryDirty = false;
}

bool MT5DrawingRegistryIsDirty()
{
   return g_mt5DrawingRegistryDirty;
}

void MT5DrawingRegistryClear()
{
   g_mt5DrawingRecordCount = 0;
   if(ArrayResize(g_mt5DrawingRecords, 0) < 0)
      Print("MT5DrawingRegistry: unable to release object records");
   g_mt5DrawingCreatedObjectCount = 0;
   g_mt5DrawingRegistryDirty = false;
}

#endif

// ===== END DrawingEngine/Core/DrawingRegistry.mqh =====

// ===== BEGIN DrawingEngine/Objects/DrawingObject.mqh =====
#ifndef DRAWING_ENGINE_V1_OBJECT_MQH
#define DRAWING_ENGINE_V1_OBJECT_MQH


// ===== BEGIN DrawingEngine/Core/DrawingConfig.mqh =====

// ===== END DrawingEngine/Core/DrawingConfig.mqh =====

// ===== BEGIN DrawingEngine/Core/DrawingTypes.mqh =====

// ===== END DrawingEngine/Core/DrawingTypes.mqh =====

ENUM_OBJECT MT5DrawingObjectType(ENUM_MT5_DRAWING_KIND kind)
{
   switch(kind)
   {
      case MT5_DRAWING_TEXT:      return OBJ_TEXT;
      case MT5_DRAWING_LINE:      return OBJ_TREND;
      case MT5_DRAWING_RECTANGLE: return OBJ_RECTANGLE;
      case MT5_DRAWING_ARROW:     return OBJ_ARROW;
   }
   return OBJ_TEXT;
}

bool MT5DrawingObjectCreate(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   ResetLastError();
   bool created = false;
   switch(request.kind)
   {
      case MT5_DRAWING_TEXT:
      case MT5_DRAWING_ARROW:
         created = ObjectCreate(
            0, name, MT5DrawingObjectType(request.kind), 0,
            placement.time, placement.price);
         break;
      case MT5_DRAWING_LINE:
      case MT5_DRAWING_RECTANGLE:
         created = ObjectCreate(
            0, name, MT5DrawingObjectType(request.kind), 0,
            request.time1, request.price1,
            request.time2, request.price2);
         break;
   }
   if(!created)
      PrintFormat(
         "MT5DrawingObject: create failed for %s (error %d)",
         name, GetLastError());
   return created;
}

bool MT5DrawingObjectSetCommonProperties(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   bool updated = true;
   ResetLastError();
   updated = ObjectSetInteger(
      0, name, OBJPROP_SELECTABLE, false) && updated;
   updated = ObjectSetInteger(
      0, name, OBJPROP_BACK, request.back) && updated;
   updated = ObjectSetInteger(
      0, name, OBJPROP_COLOR, request.clr) && updated;
   string tooltip = request.tooltip;
   if(StringLen(tooltip) == 0)
      tooltip = "\n";
   updated = ObjectSetString(
      0, name, OBJPROP_TOOLTIP, tooltip) && updated;

   if(request.kind == MT5_DRAWING_TEXT)
   {
      int fontSize = MathMax(7, MathMin(12, request.fontSize));
      string fontName = request.fontName;
      if(StringLen(fontName) == 0)
         fontName = MT5_DRAWING_DEFAULT_FONT;
      updated = ObjectSetString(
         0, name, OBJPROP_FONT, fontName) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_FONTSIZE, fontSize) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ANCHOR, placement.anchor) && updated;
      updated = ObjectSetString(
         0, name, OBJPROP_TEXT, request.text) && updated;
   }
   else if(request.kind == MT5_DRAWING_ARROW)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ARROWCODE, request.arrowCode) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_ANCHOR, placement.anchor) && updated;
   }
   else if(request.kind == MT5_DRAWING_RECTANGLE)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_STYLE, request.style) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_FILL, request.filled) && updated;
   }
   else if(request.kind == MT5_DRAWING_LINE)
   {
      updated = ObjectSetInteger(
         0, name, OBJPROP_STYLE, request.style) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_WIDTH, MathMax(1, request.width)) && updated;
      updated = ObjectSetInteger(
         0, name, OBJPROP_RAY_RIGHT, request.rayRight) && updated;
   }

   if(!updated)
      PrintFormat(
         "MT5DrawingObject: property update failed for %s (error %d)",
         name, GetLastError());
   return updated;
}

bool MT5DrawingObjectMove(
   const string name,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement)
{
   if(request.kind == MT5_DRAWING_TEXT ||
      request.kind == MT5_DRAWING_ARROW)
   {
      datetime currentTime =
         (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
      double currentPrice =
         ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
      if(currentTime == placement.time &&
         MathAbs(currentPrice - placement.price) <= _Point * 0.5)
         return true;

      ResetLastError();
      if(ObjectMove(0, name, 0, placement.time, placement.price))
         return true;
      PrintFormat(
         "MT5DrawingObject: move failed for %s (error %d)",
         name, GetLastError());
      return false;
   }

   datetime currentTime1 =
      (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
   double currentPrice1 =
      ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
   datetime currentTime2 =
      (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 1);
   double currentPrice2 =
      ObjectGetDouble(0, name, OBJPROP_PRICE, 1);
   if(currentTime1 == request.time1 &&
      currentTime2 == request.time2 &&
      MathAbs(currentPrice1 - request.price1) <= _Point * 0.5 &&
      MathAbs(currentPrice2 - request.price2) <= _Point * 0.5)
      return true;

   ResetLastError();
   bool moved = ObjectMove(
      0, name, 0, request.time1, request.price1);
   moved = ObjectMove(
      0, name, 1, request.time2, request.price2) && moved;
   if(!moved)
      PrintFormat(
         "MT5DrawingObject: move failed for %s (error %d)",
         name, GetLastError());
   return moved;
}

bool MT5DrawingObjectUpsert(
   const string prefix,
   const MT5DrawingRequest &request,
   const MT5DrawingPlacement &placement,
   bool &created)
{
   created = false;
   if(StringLen(request.key) == 0 || !placement.valid)
   {
      Print("MT5DrawingObject: key or placement is invalid");
      return false;
   }

   string name = prefix + request.key;
   if(ObjectFind(0, name) < 0)
   {
      if(!MT5DrawingObjectCreate(name, request, placement))
         return false;
      created = true;
   }
   else if(!MT5DrawingObjectMove(name, request, placement))
      return false;

   return MT5DrawingObjectSetCommonProperties(
      name, request, placement);
}

bool MT5DrawingObjectDelete(const string prefix, const string key)
{
   string name = prefix + key;
   if(ObjectFind(0, name) < 0) return true;

   ResetLastError();
   if(ObjectDelete(0, name)) return true;
   PrintFormat(
      "MT5DrawingObject: delete failed for %s (error %d)",
      name, GetLastError());
   return false;
}

bool MT5DrawingObjectExists(const string prefix, const string key)
{
   return ObjectFind(0, prefix + key) >= 0;
}

bool MT5DrawingObjectDeleteAll(const string prefix)
{
   ResetLastError();
   int deleted = ObjectsDeleteAll(0, prefix);
   if(deleted >= 0) return true;
   PrintFormat(
      "MT5DrawingObject: delete-all failed for prefix %s (error %d)",
      prefix, GetLastError());
   return false;
}

#endif

// ===== END DrawingEngine/Objects/DrawingObject.mqh =====

// ===== BEGIN DrawingEngine/Layout/DrawingLayout.mqh =====
#ifndef DRAWING_ENGINE_V1_LAYOUT_MQH
#define DRAWING_ENGINE_V1_LAYOUT_MQH


// ===== BEGIN DrawingEngine/Core/DrawingTypes.mqh =====

// ===== END DrawingEngine/Core/DrawingTypes.mqh =====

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

// ===== END DrawingEngine/Layout/DrawingLayout.mqh =====

// ===== BEGIN DrawingEngine/Lifecycle/DrawingLifecycle.mqh =====
#ifndef DRAWING_ENGINE_V1_LIFECYCLE_MQH
#define DRAWING_ENGINE_V1_LIFECYCLE_MQH


// ===== BEGIN DrawingEngine/Core/DrawingRegistry.mqh =====

// ===== END DrawingEngine/Core/DrawingRegistry.mqh =====

// ===== BEGIN DrawingEngine/Objects/DrawingObject.mqh =====

// ===== END DrawingEngine/Objects/DrawingObject.mqh =====

// ===== BEGIN DrawingEngine/Layout/DrawingLayout.mqh =====

// ===== END DrawingEngine/Layout/DrawingLayout.mqh =====

bool MT5DrawingLifecycleDeleteAllObjects(const string prefix)
{
   bool complete = MT5DrawingObjectDeleteAll(prefix);
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(MT5DrawingObjectExists(prefix, record.request.key))
      {
         complete = false;
         MT5DrawingRegistryMarkRendered(record.request.key, true);
      }
      else
         MT5DrawingRegistryMarkRendered(record.request.key, false);
   }
   if(complete)
   {
      MT5DrawingRegistryResetCreatedCount();
      MT5DrawingRegistryMarkClean();
   }
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleRefresh(
   const string prefix,
   int defaultFontSize,
   int labelGapPx,
   bool hideTagged,
   int hiddenTag)
{
   int count = MT5DrawingRegistryCount();
   if(count == 0)
   {
      MT5DrawingRegistryMarkClean();
      return true;
   }

   MT5DrawingRecord records[];
   if(ArrayResize(records, count) != count)
   {
      Print("MT5DrawingLifecycle: unable to allocate record snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
      if(!MT5DrawingRegistryGet(i, records[i]))
         return false;

   MT5DrawingRecord layoutRecords[];
   if(ArrayResize(layoutRecords, count) != count)
   {
      Print("MT5DrawingLifecycle: unable to allocate layout snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
   {
      layoutRecords[i] = records[i];
      if(hideTagged &&
         layoutRecords[i].request.tag == hiddenTag)
         layoutRecords[i].active = false;
   }

   MT5DrawingPlacement placements[];
   if(!MT5DrawingLayoutCompute(
         layoutRecords, count, defaultFontSize, labelGapPx, placements))
      return false;

   bool complete = true;
   string removedKeys[];
   int removedCount = 0;
   for(int i = 0; i < count; i++)
   {
      MT5DrawingRequest request;
      request = records[i].request;
      bool hidden =
         hideTagged && request.tag == hiddenTag && records[i].active;
      if(!records[i].active || hidden || !placements[i].valid)
      {
         bool deleted =
            MT5DrawingObjectDelete(prefix, request.key);
         if(!deleted)
         {
            complete = false;
            continue;
         }
         MT5DrawingRegistryMarkRendered(request.key, false);
         if(!records[i].active)
         {
            int newSize = removedCount + 1;
            if(ArrayResize(removedKeys, newSize) != newSize)
            {
               Print("MT5DrawingLifecycle: unable to allocate removed keys");
               complete = false;
               continue;
            }
            removedKeys[removedCount++] = request.key;
         }
         continue;
      }

      bool created = false;
      if(!MT5DrawingObjectUpsert(
            prefix, request, placements[i], created))
      {
         complete = false;
         continue;
      }
      if(created)
         MT5DrawingRegistryMarkCreated();
      MT5DrawingRegistryMarkRendered(request.key, true);
   }

   for(int i = 0; i < removedCount; i++)
      MT5DrawingRegistryRemove(removedKeys[i]);

   if(complete)
      MT5DrawingRegistryMarkClean();
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleRemove(
   const string prefix,
   const string key)
{
   MT5DrawingRegistryDeactivate(key);
   if(!MT5DrawingObjectDelete(prefix, key))
   {
      MT5DrawingRegistryMarkDirty();
      return false;
   }
   MT5DrawingRegistryRemove(key);
   return true;
}

bool MT5DrawingLifecycleRemovePrefix(
   const string prefix,
   const string keyPrefix)
{
   string matchingKeys[];
   int matchingCount = 0;
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(StringFind(record.request.key, keyPrefix) != 0)
         continue;
      int newSize = matchingCount + 1;
      if(ArrayResize(matchingKeys, newSize) != newSize)
      {
         Print("DrawingLifecycle: unable to allocate matching drawing keys");
         return false;
      }
      matchingKeys[matchingCount++] = record.request.key;
   }

   bool complete = true;
   for(int i = 0; i < matchingCount; i++)
   {
      if(!MT5DrawingLifecycleRemove(prefix, matchingKeys[i]))
         complete = false;
   }
   if(!complete)
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecyclePrune(
   const string prefix,
   datetime oldestTime)
{
   string expiredKeys[];
   int count =
      MT5DrawingRegistryExpiredKeys(oldestTime, expiredKeys);
   if(count < 0)
      return false;

   bool complete = true;
   for(int i = 0; i < count; i++)
   {
      MT5DrawingRegistryDeactivate(expiredKeys[i]);
      if(MT5DrawingObjectDelete(prefix, expiredKeys[i]))
         MT5DrawingRegistryRemove(expiredKeys[i]);
      else
         complete = false;
   }
   if(complete)
      MT5DrawingRegistryMarkClean();
   else
      MT5DrawingRegistryMarkDirty();
   return complete;
}

bool MT5DrawingLifecycleClear(const string prefix)
{
   if(!MT5DrawingObjectDeleteAll(prefix))
   {
      MT5DrawingRegistryMarkDirty();
      return false;
   }
   for(int i = 0; i < MT5DrawingRegistryCount(); i++)
   {
      MT5DrawingRecord record;
      if(!MT5DrawingRegistryGet(i, record))
         continue;
      if(MT5DrawingObjectExists(prefix, record.request.key))
      {
         MT5DrawingRegistryMarkDirty();
         return false;
      }
   }
   MT5DrawingRegistryClear();
   return true;
}

#endif

// ===== END DrawingEngine/Lifecycle/DrawingLifecycle.mqh =====

class CDrawingEngine
{
private:
   string m_prefix;
   bool m_initialized;

   bool RequireInitialized()
   {
      if(m_initialized)
         return true;
      Print("DrawingEngine: initialize with an object prefix first");
      return false;
   }

public:
   CDrawingEngine()
   {
      m_prefix = "";
      m_initialized = false;
   }

   bool Initialize(const string prefix)
   {
      if(StringLen(prefix) == 0)
      {
         Print("DrawingEngine: object prefix is empty");
         return false;
      }
      if(m_initialized)
      {
         if(m_prefix == prefix)
            return true;
         Print("DrawingEngine: object prefix cannot be changed");
         return false;
      }

      m_prefix = prefix;
      m_initialized = true;
      return true;
   }

   bool Upsert(const MT5DrawingRequest &request)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingRegistryUpsert(request);
   }

   bool Refresh(
      int defaultFontSize = 8,
      int labelGapPx = 6,
      bool hideTagged = false,
      int hiddenTag = 0)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRefresh(
         m_prefix, defaultFontSize, labelGapPx, hideTagged, hiddenTag);
   }

   bool DeleteAllObjects()
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleDeleteAllObjects(m_prefix);
   }

   bool Remove(const string key)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRemove(m_prefix, key);
   }

   bool RemovePrefix(const string keyPrefix)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleRemovePrefix(m_prefix, keyPrefix);
   }

   bool Prune(datetime oldestTime)
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecyclePrune(m_prefix, oldestTime);
   }

   bool Clear()
   {
      if(!RequireInitialized())
         return false;
      return MT5DrawingLifecycleClear(m_prefix);
   }

   bool IsDirty()
   {
      return MT5DrawingRegistryIsDirty();
   }

   int CreatedObjectCount()
   {
      return MT5DrawingRegistryCreatedCount();
   }
};

#endif

// ===== END DrawingEngine/DrawingEngine.mqh =====

#define TURTLE_DRAWING_TAG_ADD 1

bool TurtleDrawingRegistryUpsert(
   const string key,
   datetime anchorTime,
   double anchorPrice,
   bool below,
   const string text,
   color clr,
   bool isAdd = false,
   const string tooltip = "")
{
   MT5DrawingRequest request;
   MT5DrawingRequestInit(request, key, MT5_DRAWING_TEXT);
   request.time1 = anchorTime;
   request.price1 = anchorPrice;
   request.text = text;
   request.tooltip = tooltip;
   request.clr = clr;
   request.fontName = TURTLE_DRAWING_FONT_NAME;
   request.tag = isAdd ? TURTLE_DRAWING_TAG_ADD : 0;
   request.below = below;
   return MT5DrawingRegistryUpsert(request);
}

bool TurtleDrawingRegistryGet(
   int index,
   TurtleDrawingLabel &label)
{
   MT5DrawingRecord record;
   if(!MT5DrawingRegistryGet(index, record))
      return false;

   label.anchorTime = record.request.time1;
   label.anchorPrice = record.request.price1;
   label.below = record.request.below;
   label.isAdd = record.request.tag == TURTLE_DRAWING_TAG_ADD;
   label.rendered = record.rendered;
   label.active = record.active;
   label.key = record.request.key;
   label.text = record.request.text;
   label.tooltip = record.request.tooltip;
   label.clr = record.request.clr;
   return true;
}

bool TurtleDrawingRegistrySnapshot(TurtleDrawingLabel &labels[])
{
   int count = MT5DrawingRegistryCount();
   if(ArrayResize(labels, count) != count)
   {
      Print("TurtleDrawingRegistry: unable to allocate label snapshot");
      return false;
   }
   for(int i = 0; i < count; i++)
      if(!TurtleDrawingRegistryGet(i, labels[i]))
         return false;
   return true;
}

int TurtleDrawingRegistryCount()
{
   return MT5DrawingRegistryCount();
}

bool TurtleDrawingRegistryRemove(const string key)
{
   return MT5DrawingRegistryRemove(key);
}

bool TurtleDrawingRegistryDeactivate(const string key)
{
   return MT5DrawingRegistryDeactivate(key);
}

int TurtleDrawingRegistryExpiredKeys(
   datetime oldestTime,
   string &expiredKeys[])
{
   return MT5DrawingRegistryExpiredKeys(oldestTime, expiredKeys);
}

void TurtleDrawingRegistryClear()
{
   MT5DrawingRegistryClear();
}

void TurtleDrawingRegistryMarkRendered(const string key, bool rendered)
{
   MT5DrawingRegistryMarkRendered(key, rendered);
}

void TurtleDrawingRegistryMarkObjectCreated()
{
   MT5DrawingRegistryMarkCreated();
}

void TurtleDrawingRegistryMarkAllDirty()
{
   MT5DrawingRegistryMarkDirty();
}

void TurtleDrawingRegistryResetCreatedObjectCount()
{
   MT5DrawingRegistryResetCreatedCount();
}

void TurtleDrawingRegistryMarkClean()
{
   MT5DrawingRegistryMarkClean();
}

bool TurtleDrawingRegistryIsDirty()
{
   return MT5DrawingRegistryIsDirty();
}

int TurtleDrawingRegistryCreatedObjectCount()
{
   return MT5DrawingRegistryCreatedCount();
}

#endif

// ===== END Turtle/Adapter/DrawingRegistry.mqh =====

// ===== BEGIN DrawingEngine/Lifecycle/DrawingLifecycle.mqh =====

// ===== END DrawingEngine/Lifecycle/DrawingLifecycle.mqh =====

bool g_turtleDrawingEnabled = true;
bool g_turtleDrawingAddLabelsEnabled = true;

bool TurtleDrawingManagerDeleteRegisteredObjects()
{
   return MT5DrawingLifecycleDeleteAllObjects(
      TURTLE_DRAWING_OBJECT_PREFIX);
}

void TurtleDrawingManagerSetOptions(
   bool showLabels,
   bool showAddLabels)
{
   bool wasEnabled = g_turtleDrawingEnabled;
   bool addOptionChanged =
      g_turtleDrawingAddLabelsEnabled != showAddLabels;
   if(wasEnabled == showLabels && !addOptionChanged) return;

   g_turtleDrawingEnabled = showLabels;
   g_turtleDrawingAddLabelsEnabled = showAddLabels;
   if(wasEnabled && !showLabels)
   {
      TurtleDrawingManagerDeleteRegisteredObjects();
      return;
   }
   if(showLabels)
      TurtleDrawingRegistryMarkAllDirty();
}

void TurtleDrawingManagerApplyPresentation(
   const TurtleIndicatorPresentation &data)
{
   for(int i = 0; i < data.labelCount; i++)
   {
      TurtleDrawingRegistryUpsert(
         data.labels[i].key,
         data.labels[i].t,
         data.labels[i].price,
         data.labels[i].below,
         data.labels[i].text,
         data.labels[i].clr,
         data.labels[i].isAdd,
         data.labels[i].tooltip);
   }
}

void TurtleDrawingManagerLayout(
   int fontSize,
   int labelGapPx)
{
   if(!g_turtleDrawingEnabled)
   {
      bool hasRenderedLabels = false;
      int count = TurtleDrawingRegistryCount();
      for(int i = 0; i < count; i++)
      {
         TurtleDrawingLabel label;
         if(TurtleDrawingRegistryGet(i, label) && label.rendered)
         {
            hasRenderedLabels = true;
            break;
         }
      }
      if(!hasRenderedLabels)
      {
         TurtleDrawingRegistryMarkClean();
         return;
      }
      TurtleDrawingManagerDeleteRegisteredObjects();
      return;
   }

   MT5DrawingLifecycleRefresh(
      TURTLE_DRAWING_OBJECT_PREFIX,
      fontSize,
      labelGapPx,
      !g_turtleDrawingAddLabelsEnabled,
      TURTLE_DRAWING_TAG_ADD);
}

void TurtleDrawingManagerPrune(datetime oldestTime)
{
   MT5DrawingLifecyclePrune(
      TURTLE_DRAWING_OBJECT_PREFIX, oldestTime);
}

void TurtleDrawingManagerRemove(const string key)
{
   MT5DrawingLifecycleRemove(
      TURTLE_DRAWING_OBJECT_PREFIX, key);
}

bool TurtleDrawingManagerRemoveAtTime(datetime anchorTime)
{
   TurtleDrawingLabel labels[];
   if(!TurtleDrawingRegistrySnapshot(labels))
      return false;

   bool complete = true;
   for(int i = 0; i < ArraySize(labels); i++)
   {
      if(labels[i].anchorTime != anchorTime)
         continue;
      if(!MT5DrawingLifecycleRemove(
            TURTLE_DRAWING_OBJECT_PREFIX, labels[i].key))
         complete = false;
   }
   return complete;
}

void TurtleDrawingManagerClear()
{
   MT5DrawingLifecycleClear(TURTLE_DRAWING_OBJECT_PREFIX);
}

bool TurtleDrawingManagerIsDirty()
{
   return TurtleDrawingRegistryIsDirty();
}

bool TurtleDrawingManagerBlinkLabel(
   const string key,
   bool bright,
   color brightColor,
   color dimColor)
{
   string name = TURTLE_DRAWING_OBJECT_PREFIX + key;
   if(ObjectFind(0, name) < 0)
      return false;
   return ObjectSetInteger(
      0, name, OBJPROP_COLOR,
      bright ? brightColor : dimColor);
}

int TurtleDrawingManagerCreatedObjectCount()
{
   return TurtleDrawingRegistryCreatedObjectCount();
}

#endif

// ===== END Turtle/Adapter/DrawingManager.mqh =====

// ===== BEGIN Turtle/Adapter/IndicatorReplay.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_REPLAY_MQH


// ===== BEGIN Turtle/Replay/TurtleOHLCReplay.mqh =====
#ifndef TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH
#define TURTLE_REPLAY_TURTLE_OHLC_REPLAY_MQH


// ===== BEGIN Turtle/Domain/TurtleRules.mqh =====

// ===== END Turtle/Domain/TurtleRules.mqh =====

// ===== BEGIN Turtle/Domain/TurtleState.mqh =====

// ===== END Turtle/Domain/TurtleState.mqh =====

// ===== BEGIN Turtle/Replay/VirtualTrade.mqh =====
#ifndef TURTLE_REPLAY_VIRTUAL_TRADE_MQH
#define TURTLE_REPLAY_VIRTUAL_TRADE_MQH


// ===== BEGIN Turtle/Domain/TurtleState.mqh =====

// ===== END Turtle/Domain/TurtleState.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplayTypes.mqh =====
#ifndef TURTLE_REPLAY_TYPES_MQH
#define TURTLE_REPLAY_TYPES_MQH

struct TurtleOHLCBreakout
{
   int    direction;
   double price;
   bool   bothSides;
};

struct TurtleOHLCAddSignal
{
   int    direction;
   double price;
};

struct TurtleReplayDayContext
{
   bool exitedLong;
   bool exitedShort;
   bool virtualExitedLong;
   bool virtualExitedShort;
};

#endif

// ===== END Turtle/Replay/TurtleReplayTypes.mqh =====

bool TurtleVirtualResolveExit(const VirtualState &v,
                              const TurtleParams &p,
                              double exHi, double exLo,
                              double o, double h, double l,
                              bool &won)
{
   won = false;
   if(!v.active) return false;

   double channel = v.dir > 0 ? exLo : exHi;
   bool channelGap = v.dir > 0 ? o < channel : o > channel;
   bool stopGap = v.dir > 0 ? o <= v.stop : o >= v.stop;
   if(channelGap || stopGap)
   {
      double gapPrice = o;
      won = v.dir * (gapPrice - v.entry) > 0.0;
      return true;
   }

   bool stopHit = v.dir > 0 ? l <= v.stop : h >= v.stop;
   bool channelHit = v.dir > 0 ? l < channel : h > channel;
   if(!stopHit && !channelHit) return false;

   bool byStop = stopHit;
   if(stopHit && channelHit)
      byStop = MathAbs(o - v.stop) <= MathAbs(o - channel);
   double level = byStop ? v.stop : channel - v.dir * p.tick;
   double price = v.dir > 0 ? MathMin(o, level) : MathMax(o, level);
   won = v.dir * (price - v.entry) > 0.0;
   return true;
}

void TurtleVirtualRecordClose(VirtualState &v, bool won)
{
   v.lastWin = won;
   v.hasHistory = true;
   v.active = false;
   v.dir = 0;
}

bool TurtleVirtualShouldSkipBreakout(const VirtualState &v)
{
   return v.hasHistory && v.lastWin;
}

void TurtleVirtualOpen(VirtualState &v, int direction,
                       double price, double n)
{
   v.active = true;
   v.dir = direction;
   v.entry = price;
   v.stop = price - direction * 2.0 * n;
}

bool TurtleVirtualEntryStopHit(const VirtualState &v,
                               double h, double l)
{
   return v.dir > 0 ? l <= v.stop : h >= v.stop;
}

void TurtleVirtualProcessEntry(
   VirtualState &virtualState,
   const TurtleOHLCBreakout &breakout,
   double n,
   double high, double low, double close,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   if(breakout.direction == 0 || breakout.bothSides)
      return;

   TurtleVirtualOpen(
      virtualState, breakout.direction, breakout.price, n);
   if(!TurtleVirtualEntryStopHit(virtualState, high, low))
      return;

   bool closeBeyondStop =
      virtualState.dir > 0
      ? close <= virtualState.stop
      : close >= virtualState.stop;
   if(closeBeyondStop)
   {
      int direction = virtualState.dir;
      bool won = virtualState.dir *
                 (virtualState.stop - virtualState.entry) > 0.0;
      TurtleVirtualRecordClose(virtualState, won);
      if(direction > 0)
         dayContext.virtualExitedLong = true;
      else
         dayContext.virtualExitedShort = true;
   }
   else
      bar.assumed = true;
}

#endif

// ===== END Turtle/Replay/VirtualTrade.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== END Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplaySignals.mqh =====
#ifndef TURTLE_REPLAY_SIGNALS_MQH
#define TURTLE_REPLAY_SIGNALS_MQH


// ===== BEGIN Turtle/Domain/TurtleRules.mqh =====

// ===== END Turtle/Domain/TurtleRules.mqh =====

// ===== BEGIN Turtle/Domain/TurtleState.mqh =====

// ===== END Turtle/Domain/TurtleState.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== END Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== BEGIN Turtle/Market/Donchian.mqh =====
#ifndef TURTLE_MARKET_DONCHIAN_MQH
#define TURTLE_MARKET_DONCHIAN_MQH

double HH(const double &h[], int i, int len) { return h[ArrayMaximum(h, i - len, len)]; }

double LL(const double &l[], int i, int len) { return l[ArrayMinimum(l, i - len, len)]; }

#endif

// ===== END Turtle/Market/Donchian.mqh =====

void TurtleOHLCReplayCalculateChannels(const TurtleParams &p, int i,
                                       const double &h[],
                                       const double &l[],
                                       TurtleBar &bar)
{
   bar.enHi = HH(h, i, TurtleEntryLen(p.system));
   bar.enLo = LL(l, i, TurtleEntryLen(p.system));
   bar.exHi = HH(h, i, TurtleExitLen(p.system));
   bar.exLo = LL(l, i, TurtleExitLen(p.system));
}

void TurtleOHLCReplayResolveBreakout(const TurtleParams &p,
                                     double o, double h, double l,
                                     double enHi, double enLo,
                                     TurtleOHLCBreakout &breakout)
{
   bool up = h > enHi;
   bool down = l < enLo;
   breakout.bothSides = up && down;
   breakout.direction = breakout.bothSides ? 0 : (up ? 1 : (down ? -1 : 0));
   breakout.price = up && !down
                    ? MathMax(o, enHi + p.tick)
                    : (down && !up ? MathMin(o, enLo - p.tick) : 0.0);
}

bool TurtleOHLCReplayOpenBeyondStop(int direction,
                                    double open,
                                    double stop)
{
   return direction > 0 ? open <= stop : open >= stop;
}

bool TurtleOHLCReplayOpenBeyondChannel(int direction,
                                       double open,
                                       double channel)
{
   return direction > 0 ? open < channel : open > channel;
}

bool TurtleOHLCReplayStopTouched(int direction,
                                 double low, double high,
                                 double stop)
{
   return direction > 0 ? low <= stop : high >= stop;
}

bool TurtleOHLCReplayChannelTouched(int direction,
                                    double low, double high,
                                    double channel)
{
   return direction > 0 ? low < channel : high > channel;
}

bool TurtleOHLCReplayCloseBeyondStop(int direction,
                                     double close,
                                     double stop)
{
   return direction > 0 ? close <= stop : close >= stop;
}

bool TurtleOHLCReplayResolveNextAdd(const State &s,
                                    double open, double high, double low,
                                    TurtleOHLCAddSignal &signal)
{
   if(s.dir == 0 || s.units >= MAX_UNITS)
      return false;

   double level = s.lastFill + s.dir * 0.5 * s.n;
   if(!(s.dir > 0 ? high >= level : low <= level))
      return false;

   signal.direction = s.dir;
   signal.price = s.dir > 0
                  ? MathMax(open, level)
                  : MathMin(open, level);
   return true;
}

void TurtleOHLCReplayResolveEntrySignal(
   const TurtleParams &p, const TurtleOHLCBreakout &breakout,
   bool skipS1,
   double open, double high, double low,
   double failsafeHi, double failsafeLo,
   int &direction, double &price, bool &failsafe)
{
   direction = 0;
   price = 0.0;
   failsafe = false;
   if(breakout.direction == 0 || breakout.bothSides)
      return;

   if(p.system != SYSTEM_1 || !skipS1)
   {
      direction = breakout.direction;
      price = breakout.price;
      return;
   }

   if(breakout.direction > 0 && high > failsafeHi)
   {
      direction = 1;
      price = MathMax(open, failsafeHi + p.tick);
      failsafe = true;
   }
   else if(breakout.direction < 0 && low < failsafeLo)
   {
      direction = -1;
      price = MathMin(open, failsafeLo - p.tick);
      failsafe = true;
   }
}

#endif

// ===== END Turtle/Replay/TurtleReplaySignals.mqh =====

// ===== BEGIN Turtle/Replay/TurtlePositionReplay.mqh =====
#ifndef TURTLE_POSITION_REPLAY_MQH
#define TURTLE_POSITION_REPLAY_MQH


// ===== BEGIN Turtle/Domain/TurtleRules.mqh =====

// ===== END Turtle/Domain/TurtleRules.mqh =====

// ===== BEGIN Turtle/Domain/TurtleState.mqh =====

// ===== END Turtle/Domain/TurtleState.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== END Turtle/Replay/TurtleReplayTypes.mqh =====

// ===== BEGIN Turtle/Replay/TurtleReplaySignals.mqh =====

// ===== END Turtle/Replay/TurtleReplaySignals.mqh =====

bool TurtleOHLCReplayApplyExit(State &s,
                               int direction,
                               double price,
                               bool byStop,
                               bool &exitedThisBar,
                               int &exitedDirection,
                               TurtleReplayDayContext &dayContext,
                               TurtleBar &bar)
{
   if(s.dir == 0 || s.units <= 0)
   {
      Print("TurtleOHLCReplay: exit requested for an empty position");
      return false;
   }
   if(bar.exitCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily exit event capacity exceeded");
      return false;
   }

   int index = bar.exitCount++;
   bar.exits[index].direction = direction;
   bar.exits[index].price = price;
   bar.exits[index].byStop = byStop;
   bar.exits[index].byChannel = !byStop;
   if(byStop)
      s.units--;
   else
      s.units = 0;

   bar.exits[index].unitsLeft = s.units;
   if(s.units == 0)
   {
      s.dir = 0;
      s.isFailsafe = false;
      exitedThisBar = true;
      exitedDirection = direction;
      if(direction > 0)
         dayContext.exitedLong = true;
      else
         dayContext.exitedShort = true;
   }
   return true;
}

void TurtleOHLCReplayApplyOpenExits(State &s,
                                    double open,
                                    double exHi, double exLo,
                                    bool &stoppedAtOpen,
                                    bool &exitedThisBar,
                                    int &exitedDirection,
                                    TurtleReplayDayContext &dayContext,
                                    TurtleBar &bar)
{
   stoppedAtOpen = false;
   if(s.dir == 0 || s.units <= 0) return;

   int direction = s.dir;
   double channel = direction > 0 ? exLo : exHi;
   if(TurtleOHLCReplayOpenBeyondChannel(direction, open, channel))
   {
      TurtleOHLCReplayApplyExit(
         s, direction, open, false,
         exitedThisBar, exitedDirection, dayContext, bar);
      return;
   }

   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      if(!TurtleOHLCReplayOpenBeyondStop(s.dir, open, stop))
         break;
      stoppedAtOpen = true;
      if(!TurtleOHLCReplayApplyExit(
            s, s.dir, open, true,
            exitedThisBar, exitedDirection, dayContext, bar))
         return;
   }
}

void TurtleOHLCReplayApplyAdd(State &s,
                              const TurtleOHLCAddSignal &signal,
                              TurtleBar &bar)
{
   if(s.dir == 0 || s.units <= 0 ||
      s.units >= MAX_UNITS)
      return;
   if(bar.addCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily Add event capacity exceeded");
      return;
   }

   int index = bar.addCount++;
   bar.adds[index].direction = signal.direction;
   bar.adds[index].price = signal.price;
   for(int k = 0; k < s.units; k++)
      s.stop[k] += signal.direction * 0.5 * s.n;
   s.stop[s.units] =
      signal.price - signal.direction * 2 * s.n;
   s.lastFill = signal.price;
   s.units++;
   bar.adds[index].units = s.units;
}

void TurtleOHLCReplayAddUnits(State &s,
                              double open, double high, double low,
                              TurtleBar &bar)
{
   TurtleOHLCAddSignal signal;
   while(TurtleOHLCReplayResolveNextAdd(
            s, open, high, low, signal))
   {
      if(bar.addCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleOHLCReplay: daily Add event capacity exceeded");
         return;
      }
      TurtleOHLCReplayApplyAdd(s, signal, bar);
   }
}

void TurtleOHLCReplayResolveTouchedExits(
   State &s, const TurtleParams &p,
   double open, double high, double low, double close,
   double exHi, double exLo,
   bool newlyFilled, bool stopTouchedBeforeAdd,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      double channel = s.dir > 0 ? exLo : exHi;
      bool stopHit = TurtleOHLCReplayStopTouched(
         s.dir, low, high, stop);
      bool channelHit = TurtleOHLCReplayChannelTouched(
         s.dir, low, high, channel);
      if(!stopHit && !channelHit) return;

      if(stopHit && newlyFilled && !stopTouchedBeforeAdd &&
         !TurtleOHLCReplayCloseBeyondStop(s.dir, close, stop))
      {
         if(!channelHit)
            bar.assumed = true;
         stopHit = false;
      }
      if(!stopHit && !channelHit) return;

      bool byStop = stopHit;
      if(stopHit && channelHit)
         byStop = MathAbs(open - stop) <= MathAbs(open - channel);

      double price = byStop ? stop : channel - s.dir * p.tick;
      if(!byStop)
         price = s.dir > 0 ? MathMin(open, price) : MathMax(open, price);
      if(!TurtleOHLCReplayApplyExit(
            s, s.dir, price, byStop,
            exitedThisBar, exitedDirection, dayContext, bar))
         return;
   }
}

void TurtleOHLCReplayProcessExistingPosition(
   State &s, const TurtleParams &p,
   double open, double high, double low, double close,
   double exHi, double exLo,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   bool stoppedAtOpen = false;
   TurtleOHLCReplayApplyOpenExits(
      s, open, exHi, exLo, stoppedAtOpen,
      exitedThisBar, exitedDirection, dayContext, bar);
   if(s.dir == 0) return;

   bool stopHit =
      TurtleOHLCReplayStopTouched(
         s.dir, low, high, s.stop[s.units - 1]);
   double channel =
      s.dir > 0 ? exLo : exHi;
   bool channelHit =
      TurtleOHLCReplayChannelTouched(s.dir, low, high, channel);

   TurtleOHLCAddSignal addSignal;
   bool addHit =
      !stoppedAtOpen &&
      TurtleOHLCReplayResolveNextAdd(
         s, open, high, low, addSignal);
   bool stopTouchedBeforeAdd = stopHit;
   bool newlyFilled = false;
   if(addHit)
   {
      if(stopHit || channelHit)
         bar.assumed = true;
      TurtleOHLCReplayAddUnits(s, open, high, low, bar);
      newlyFilled = true;
   }

   TurtleOHLCReplayResolveTouchedExits(
      s, p, open, high, low, close, exHi, exLo,
      newlyFilled, stopTouchedBeforeAdd,
      exitedThisBar, exitedDirection, dayContext, bar);
}

void TurtleOHLCReplayOpenPosition(State &s,
                                  int direction, double price,
                                  bool failsafe, double n,
                                  TurtleBar &bar)
{
   if(s.dir != 0 || s.units != 0)
   {
      Print("TurtleOHLCReplay: entry requested while position is active");
      return;
   }
   if(bar.entryCount >= TURTLE_MAX_DAILY_EVENTS)
   {
      Print("TurtleOHLCReplay: daily entry event capacity exceeded");
      return;
   }
   s.dir = direction;
   s.units = 1;
   s.isFailsafe = failsafe;
   s.n = n;
   s.lastFill = price;
   s.stop[0] = price - direction * 2 * s.n;

   int index = bar.entryCount++;
   bar.entries[index].direction = direction;
   bar.entries[index].price = price;
   bar.entries[index].failsafe = failsafe;
   bar.entryDir = direction;
   bar.entryPx = price;
   bar.entryFailsafe = failsafe;
}

void TurtleOHLCReplayProcessNewPosition(
   State &s,
   double open, double high, double low, double close,
   bool &exitedThisBar,
   int &exitedDirection,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   TurtleOHLCReplayAddUnits(s, open, high, low, bar);
   while(s.dir != 0 && s.units > 0)
   {
      double stop = s.stop[s.units - 1];
      if(!TurtleOHLCReplayStopTouched(s.dir, low, high, stop))
         return;
      if(!TurtleOHLCReplayCloseBeyondStop(s.dir, close, stop))
      {
         bar.assumed = true;
         return;
      }
      TurtleOHLCReplayApplyExit(
         s, s.dir, stop, true,
            exitedThisBar, exitedDirection, dayContext, bar);
   }
}

#endif

// ===== END Turtle/Replay/TurtlePositionReplay.mqh =====

void TurtleOHLCReplayProcessBar(
   State &s, const TurtleParams &p, double n,
   double open, double high, double low, double close,
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   TurtleOHLCBreakout breakout;
   TurtleOHLCReplayResolveBreakout(
      p, open, high, low, enHi, enLo, breakout);

   bool exitedThisBar = false;
   int exitedDirection = 0;
   TurtleOHLCReplayProcessExistingPosition(
      s, p, open, high, low, close, exHi, exLo,
      exitedThisBar, exitedDirection, dayContext, bar);

   bool virtualWasActive = p.system == SYSTEM_1 && s.virt.active;
   bool virtualClosed = false;
   int closedVirtualDirection = 0;
   bool skipS1 = false;
   if(p.system == SYSTEM_1)
   {
      bool virtualWon = false;
      if(virtualWasActive)
      {
         closedVirtualDirection = s.virt.dir;
         virtualClosed = TurtleVirtualResolveExit(
            s.virt, p, exHi, exLo,
            open, high, low, virtualWon);
         if(virtualClosed)
         {
            TurtleVirtualRecordClose(s.virt, virtualWon);
            if(closedVirtualDirection > 0)
               dayContext.virtualExitedLong = true;
            else
               dayContext.virtualExitedShort = true;
         }
      }
      skipS1 = TurtleVirtualShouldSkipBreakout(s.virt);
   }

   if(s.dir == 0 && breakout.bothSides)
      bar.assumed = true;

   if(s.dir == 0 && breakout.direction != 0)
   {
      bool sameDirectionExit =
         (exitedThisBar && breakout.direction == exitedDirection) ||
         (breakout.direction > 0
          ? dayContext.exitedLong
          : dayContext.exitedShort);
      if(!sameDirectionExit)
      {
         int direction;
         double price;
         bool failsafe;
         TurtleOHLCReplayResolveEntrySignal(
            p, breakout, skipS1,
            open, high, low,
            failsafeHi, failsafeLo,
            direction, price, failsafe);
         if(direction != 0)
         {
            TurtleOHLCReplayOpenPosition(
               s, direction, price, failsafe, n, bar);
            TurtleOHLCReplayProcessNewPosition(
               s, open, high, low, close,
               exitedThisBar, exitedDirection, dayContext, bar);
         }
      }
   }

   if(p.system == SYSTEM_1)
   {
      bool openVirtual =
         !virtualWasActive ||
         (virtualClosed &&
          breakout.direction != 0 &&
          !breakout.bothSides &&
          breakout.direction == -closedVirtualDirection);
      bool sameDirectionVirtualExit =
         breakout.direction > 0
         ? dayContext.virtualExitedLong
         : (breakout.direction < 0 && dayContext.virtualExitedShort);
      if(openVirtual && !sameDirectionVirtualExit)
      {
         TurtleVirtualProcessEntry(
            s.virt, breakout, n, high, low, close, dayContext, bar);
      }
   }
}

void TurtleOHLCReplayStepWithLevels(
   State &s, const TurtleParams &p, int i, double n,
   const double &o[], const double &h[],
   const double &l[], const double &c[],
   double enHi, double enLo, double exHi, double exLo,
   double failsafeHi, double failsafeLo,
   TurtleReplayDayContext &dayContext,
   TurtleBar &bar)
{
   ZeroMemory(bar);
   bar.enHi = enHi;
   bar.enLo = enLo;
   bar.exHi = exHi;
   bar.exLo = exLo;
   TurtleOHLCReplayProcessBar(
      s, p, n, o[i], h[i], l[i], c[i],
      enHi, enLo, exHi, exLo,
      failsafeHi, failsafeLo, dayContext, bar);
}

void TurtleOHLCReplayStep(State &s, const TurtleParams &p, int i,
                          double n, const double &o[],
                          const double &h[], const double &l[],
                          const double &c[],
                          TurtleBar &bar)
{
   ZeroMemory(bar);
   TurtleOHLCReplayCalculateChannels(p, i, h, l, bar);
   double failsafeHi = HH(h, i, FAILSAFE);
   double failsafeLo = LL(l, i, FAILSAFE);
   TurtleReplayDayContext dayContext;
   ZeroMemory(dayContext);
   TurtleOHLCReplayStepWithLevels(
      s, p, i, n, o, h, l, c,
      bar.enHi, bar.enLo, bar.exHi, bar.exLo,
      failsafeHi, failsafeLo, dayContext, bar);
}

#endif

// ===== END Turtle/Replay/TurtleOHLCReplay.mqh =====

// ===== BEGIN Turtle/Adapter/IndicatorPresentation.mqh =====

// ===== END Turtle/Adapter/IndicatorPresentation.mqh =====

// ===== BEGIN Turtle/Market/Donchian.mqh =====

// ===== END Turtle/Market/Donchian.mqh =====

// ===== BEGIN Turtle/Market/TurtleN.mqh =====
#ifndef TURTLE_MARKET_TURTLE_N_MQH
#define TURTLE_MARKET_TURTLE_N_MQH


// ===== BEGIN Turtle/Domain/TurtleRules.mqh =====

// ===== END Turtle/Domain/TurtleRules.mqh =====

double TurtleN(int i, double prevN, const double &h[], const double &l[], const double &c[])
{
   if(i < N_PERIOD) return EMPTY_VALUE;
   if(i == N_PERIOD)
   {
      double sum = 0;
      for(int k = 1; k <= N_PERIOD; k++)
         sum += MathMax(h[k], c[k - 1]) - MathMin(l[k], c[k - 1]);
      return sum / N_PERIOD;
   }
   double tr = MathMax(h[i], c[i - 1]) - MathMin(l[i], c[i - 1]);
   return ((N_PERIOD - 1) * prevN + tr) / N_PERIOD;
}

#endif

// ===== END Turtle/Market/TurtleN.mqh =====

void TurtleIndicatorReplayAppendReason(string &reason,
                                       const string detail)
{
   if(StringLen(reason) > 0) reason += "; ";
   reason += detail;
}

void TurtleIndicatorReplayAppendBarLabel(
   string &bucket,
   const string code)
{
   if(StringLen(bucket) == 0)
      bucket = code;
   else if(StringFind(bucket, code) < 0)
      bucket += "·" + code;
}

string TurtleIndicatorReplayEventKey(
   datetime eventTime,
   const string eventType,
   int sequence)
{
   return "OHLC_" + IntegerToString((long)eventTime) + "_" +
          eventType + "_" + IntegerToString(sequence);
}

void TurtleIndicatorReplaySetBarReason(
   const State &state,
   const TurtleBar &bar,
   ENUM_TURTLE system,
   string &barReason)
{
   string reason = "";
   for(int i = 0; i < bar.exitCount; i++)
   {
      string prefix = bar.exits[i].unitsLeft == 0 ? "FLAT do " : "";
      if(bar.exits[i].byStop)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    TurtlePresentationStopCode(bar.exits[i].unitsLeft));
      if(bar.exits[i].byChannel)
         TurtleIndicatorReplayAppendReason(
            reason, prefix +
                    (system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D"));
   }
   if(bar.exitCount == 0 && state.dir == 0)
      TurtleIndicatorReplayAppendReason(
         reason, "Không có Entry đủ điều kiện");

   for(int i = 0; i < bar.entryCount; i++)
   {
      string entryReason =
         bar.entries[i].direction > 0 ? "Entry LONG" : "Entry SHORT";
      if(bar.entries[i].failsafe) entryReason += " FS55";
      TurtleIndicatorReplayAppendReason(reason, entryReason);
   }
   for(int i = 0; i < bar.addCount; i++)
      TurtleIndicatorReplayAppendReason(
         reason, "Add " + IntegerToString(bar.adds[i].units) + "U");
   if(StringLen(reason) == 0)
      reason = "Không có sự kiện mới; giữ vị thế";
   if(bar.assumed)
      reason = "Giả định OHLC; " + reason;
   barReason = reason;
}

void TurtleIndicatorReplayDisplayOnly(
   int i,
   const double &high[],
   const double &low[],
   const double &close[],
   const TurtleParams &params,
   const double &n[],
   TurtleIndicatorPresentation &presentation)
{
   TurtlePresentationReset(presentation);
   presentation.n = TurtleN(
      i, i > N_PERIOD ? n[i - 1] : 0.0, high, low, close);
   if(i < FAILSAFE) return;
   presentation.enHi = HH(high, i, TurtleEntryLen(params.system));
   presentation.enLo = LL(low, i, TurtleEntryLen(params.system));
   presentation.exHi = HH(high, i, TurtleExitLen(params.system));
   presentation.exLo = LL(low, i, TurtleExitLen(params.system));
}

void TurtleIndicatorReplayMapEvents(
   const TurtleBar &bar,
   TurtleIndicatorPresentation &presentation)
{
   for(int event = 0; event < bar.entryCount; event++)
   {
      if(bar.entries[event].direction > 0)
         presentation.buy = bar.entries[event].price;
      else
         presentation.sell = bar.entries[event].price;
   }

   for(int event = 0; event < bar.addCount && event < 3; event++)
   {
      if(event == 0)
      {
         if(bar.adds[event].direction > 0)
            presentation.addBuy = bar.adds[event].price;
         else
            presentation.addSell = bar.adds[event].price;
      }
      else if(event == 1)
      {
         if(bar.adds[event].direction > 0)
            presentation.addBuy2 = bar.adds[event].price;
         else
            presentation.addSell2 = bar.adds[event].price;
      }
      else if(bar.adds[event].direction > 0)
         presentation.addBuy3 = bar.adds[event].price;
      else
         presentation.addSell3 = bar.adds[event].price;
   }

   for(int event = 0; event < bar.exitCount && event < MAX_UNITS; event++)
   {
      if(event == 0)
         presentation.exit = bar.exits[event].price;
      else if(event == 1)
         presentation.exit2 = bar.exits[event].price;
      else if(event == 2)
         presentation.exit3 = bar.exits[event].price;
      else
         presentation.exit4 = bar.exits[event].price;
   }
}

void TurtleIndicatorReplayStepD1(
   State &state,
   const TurtleParams &params,
   int i,
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   TurtleBar &bar)
{
   ZeroMemory(bar);
   if(i < FAILSAFE) return;
   TurtleOHLCReplayStep(
      state, params, i, n[i - 1],
      open, high, low, close, bar);
}

void TurtleIndicatorReplayBuildPresentation(
   const State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   const TurtleBar &bar,
   string &barReason,
   TurtleIndicatorPresentation &presentation)
{
   TurtlePresentationReset(presentation);
   presentation.n = TurtleN(
      i, i > N_PERIOD ? n[i - 1] : 0.0, high, low, close);
   if(i < FAILSAFE) return;

   TurtleIndicatorReplaySetBarReason(
      state, bar, params.system, barReason);

   presentation.enHi = bar.enHi;
   presentation.enLo = bar.enLo;
   presentation.exHi = bar.exHi;
   presentation.exLo = bar.exLo;
   TurtleIndicatorReplayMapEvents(bar, presentation);

   if(bar.assumed)
   {
      presentation.assumed = close[i];
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ASSUMED", 0),
         time[i], close[i], true,
         "OHLC ASSUMPTION", clrOrangeRed);
   }

   for(int event = 0; event < bar.exitCount; event++)
   {
      if(bar.exits[event].price <= 0) continue;
      string label = "";
      string tooltip = "";
      color labelColor =
         TurtlePresentationDirColor(bar.exits[event].direction);
      if(bar.exits[event].byStop)
      {
         int matchingStops = 0;
         bool alreadyDisplayed = false;
         for(int candidate = 0; candidate < bar.exitCount; candidate++)
         {
            if(!bar.exits[candidate].byStop ||
               bar.exits[candidate].byChannel !=
                  bar.exits[event].byChannel ||
               bar.exits[candidate].price != bar.exits[event].price)
               continue;

            matchingStops++;
            if(candidate < event)
               alreadyDisplayed = true;
         }
         if(!alreadyDisplayed)
         {
            tooltip = matchingStops > 1
                      ? "STOP 2N ×" +
                        IntegerToString(matchingStops)
                      : TurtlePresentationStopCode(
                           bar.exits[event].unitsLeft);
            label = "× STOP 2N";
            labelColor = clrRed;
         }
      }
      if(bar.exits[event].byChannel)
         TurtleIndicatorReplayAppendBarLabel(
            label, params.system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D");
      if(bar.exits[event].byStop && bar.exits[event].byChannel)
         TurtleIndicatorReplayAppendBarLabel(
            tooltip,
            params.system == SYSTEM_1 ? "EXIT 10D" : "EXIT 20D");
      if(StringLen(label) == 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "EXIT", event),
         time[i], bar.exits[event].price,
         bar.exits[event].direction < 0, label,
         labelColor, false, tooltip);
   }

   for(int event = 0; event < bar.entryCount; event++)
   {
      if(bar.entries[event].price <= 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ENTRY", event),
         time[i], bar.entries[event].price,
         bar.entries[event].direction > 0,
         TurtlePresentationUnitCode(1, bar.entries[event].failsafe),
         TurtlePresentationDirColor(bar.entries[event].direction));
   }

   for(int event = 0; event < bar.addCount; event++)
   {
      if(bar.adds[event].price <= 0) continue;
      TurtlePresentationAddLabel(
         presentation,
         TurtleIndicatorReplayEventKey(time[i], "ADD", event),
         time[i], bar.adds[event].price,
         bar.adds[event].direction > 0,
         TurtlePresentationUnitCode(bar.adds[event].units, false),
         TurtlePresentationDirColor(bar.adds[event].direction),
         true);
   }

   if(state.dir != 0)
      presentation.stopLine = state.stop[state.units - 1];
}

void TurtleIndicatorReplayOHLC(
   State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   string &barReason,
   TurtleBar &bar,
   TurtleIndicatorPresentation &presentation)
{
   TurtleIndicatorReplayStepD1(
      state, params, i, open, high, low, close, n, bar);
   TurtleIndicatorReplayBuildPresentation(
      state, params, i, time, high, low, close, n,
      bar, barReason, presentation);
}

#endif

// ===== END Turtle/Adapter/IndicatorReplay.mqh =====

// ===== BEGIN Turtle/Adapter/IndicatorReplayController.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_REPLAY_CONTROLLER_MQH
#define TURTLE_ADAPTER_INDICATOR_REPLAY_CONTROLLER_MQH


// ===== BEGIN Turtle/Adapter/IndicatorReplay.mqh =====

// ===== END Turtle/Adapter/IndicatorReplay.mqh =====

// ===== BEGIN Turtle/Adapter/IndicatorIntrabarReplay.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_INTRABAR_REPLAY_MQH
#define TURTLE_ADAPTER_INDICATOR_INTRABAR_REPLAY_MQH


// ===== BEGIN Turtle/Replay/TurtleIntrabarReplay.mqh =====
#ifndef TURTLE_REPLAY_TURTLE_INTRABAR_REPLAY_MQH
#define TURTLE_REPLAY_TURTLE_INTRABAR_REPLAY_MQH


// ===== BEGIN Turtle/Replay/TurtleOHLCReplay.mqh =====

// ===== END Turtle/Replay/TurtleOHLCReplay.mqh =====

#define TURTLE_INTRABAR_REPLAY_FALLBACK 0
#define TURTLE_INTRABAR_REPLAY_USED 1

void TurtleIntrabarAppendEvents(
   const TurtleBar &subBar,
   TurtleBar &dayBar)
{
   dayBar.assumed = dayBar.assumed || subBar.assumed;

   for(int i = 0; i < subBar.entryCount; i++)
   {
      if(dayBar.entryCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily entry event capacity exceeded");
         break;
      }
      int index = dayBar.entryCount++;
      dayBar.entries[index] = subBar.entries[i];
      dayBar.entryDir = subBar.entries[i].direction;
      dayBar.entryPx = subBar.entries[i].price;
      dayBar.entryFailsafe = subBar.entries[i].failsafe;
   }

   for(int i = 0; i < subBar.addCount; i++)
   {
      if(dayBar.addCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily Add event capacity exceeded");
         break;
      }
      dayBar.adds[dayBar.addCount++] = subBar.adds[i];
   }

   for(int i = 0; i < subBar.exitCount; i++)
   {
      if(dayBar.exitCount >= TURTLE_MAX_DAILY_EVENTS)
      {
         Print("TurtleIntrabarReplay: daily exit event capacity exceeded");
         break;
      }
      dayBar.exits[dayBar.exitCount++] = subBar.exits[i];
   }
}

int TurtleIntrabarReplayRates(
   const State &stateBefore,
   State &stateAfter,
   const TurtleParams &params,
   datetime d1Time,
   double d1High, double d1Low,
   double n,
   double failsafeHi, double failsafeLo,
   const TurtleBar &d1Bar,
   const MqlRates &rates[],
   int ratesCount,
   TurtleBar &dayBar)
{
   datetime exclusiveEnd =
      d1Time + PeriodSeconds(PERIOD_D1);
   int count = 0;
   double aggregateHigh = -DBL_MAX;
   double aggregateLow = DBL_MAX;
   for(int i = 0; i < ratesCount; i++)
   {
      if(rates[i].time < d1Time || rates[i].time >= exclusiveEnd)
         continue;
      aggregateHigh = MathMax(aggregateHigh, rates[i].high);
      aggregateLow = MathMin(aggregateLow, rates[i].low);
      count++;
   }

   if(count == 0)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   if(MathAbs(aggregateHigh - d1High) > params.tick + 1e-10 ||
      MathAbs(aggregateLow - d1Low) > params.tick + 1e-10)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;

   double open[], high[], low[], close[];
   if(ArrayResize(open, count) != count ||
      ArrayResize(high, count) != count ||
      ArrayResize(low, count) != count ||
      ArrayResize(close, count) != count)
   {
      Print("TurtleIntrabarReplay: unable to allocate sub-bar price arrays");
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   }

   int target = 0;
   for(int i = 0; i < ratesCount; i++)
   {
      if(rates[i].time < d1Time || rates[i].time >= exclusiveEnd)
         continue;
      open[target] = rates[i].open;
      high[target] = rates[i].high;
      low[target] = rates[i].low;
      close[target] = rates[i].close;
      target++;
   }

   State replayState;
   replayState = stateBefore;
   ZeroMemory(dayBar);
   dayBar.enHi = d1Bar.enHi;
   dayBar.enLo = d1Bar.enLo;
   dayBar.exHi = d1Bar.exHi;
   dayBar.exLo = d1Bar.exLo;
   TurtleReplayDayContext dayContext;
   ZeroMemory(dayContext);
   for(int i = 0; i < count; i++)
   {
      TurtleBar subBar;
      TurtleOHLCReplayStepWithLevels(
         replayState, params, i, n, open, high, low, close,
         d1Bar.enHi, d1Bar.enLo, d1Bar.exHi, d1Bar.exLo,
         failsafeHi, failsafeLo, dayContext, subBar);
      TurtleIntrabarAppendEvents(subBar, dayBar);
   }

   stateAfter = replayState;
   return TURTLE_INTRABAR_REPLAY_USED;
}

#endif

// ===== END Turtle/Replay/TurtleIntrabarReplay.mqh =====

#define TURTLE_INTRABAR_REPLAY_PENDING -1

bool TurtleIndicatorIntrabarSeriesSynchronized(
   ENUM_TIMEFRAMES timeframe)
{
   long synchronized = 0;
   if(!SeriesInfoInteger(
         _Symbol, timeframe, SERIES_SYNCHRONIZED, synchronized))
      return false;
   return synchronized != 0;
}

bool TurtleIndicatorIntrabarReplayIsReady(
   ENUM_TIMEFRAMES timeframe)
{
   return TurtleIndicatorIntrabarSeriesSynchronized(timeframe);
}

int TurtleIndicatorIntrabarReplay(
   ENUM_TIMEFRAMES timeframe,
   const State &stateBefore,
   State &stateAfter,
   const TurtleParams &params,
   datetime d1Time,
   double d1High, double d1Low,
   double n,
   double failsafeHi, double failsafeLo,
   const TurtleBar &d1Bar,
   TurtleBar &dayBar)
{
   datetime endTime =
      d1Time + PeriodSeconds(PERIOD_D1) - 1;
   MqlRates rates[];
   int copied = CopyRates(
      _Symbol, timeframe, d1Time, endTime, rates);

   if(!TurtleIndicatorIntrabarSeriesSynchronized(timeframe))
      return TURTLE_INTRABAR_REPLAY_PENDING;
   if(copied <= 0)
      return TURTLE_INTRABAR_REPLAY_FALLBACK;
   ArraySetAsSeries(rates, false);

   return TurtleIntrabarReplayRates(
      stateBefore, stateAfter, params, d1Time,
      d1High, d1Low, n, failsafeHi, failsafeLo,
      d1Bar, rates, copied, dayBar);
}

#endif

// ===== END Turtle/Adapter/IndicatorIntrabarReplay.mqh =====

// ===== BEGIN Turtle/Adapter/DrawingManager.mqh =====

// ===== END Turtle/Adapter/DrawingManager.mqh =====

struct TurtleReplayCheckpoint
{
   State beforeBar;
};

struct TurtleReplayOutputCounts
{
   int  entryCount;
   int  addCount;
   int  exitCount;
   bool assumed;
};

State g_state;
TurtleParams g_params;
int g_next = 1;
int g_replayStartIndex = 1;
datetime g_h1PendingTimes[];
datetime g_m1PendingTimes[];
TurtleReplayCheckpoint g_replayCheckpoints[];
TurtleReplayOutputCounts g_replayOutputCounts[];
string g_barReason = "Chưa có sự kiện";

void TurtleIndicatorMarkH1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_h1PendingTimes); i++)
      if(g_h1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_h1PendingTimes);
   if(ArrayResize(g_h1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending H1 replay date");
      return;
   }
   g_h1PendingTimes[count] = d1Time;
}

void TurtleIndicatorMarkM1Pending(datetime d1Time)
{
   for(int i = 0; i < ArraySize(g_m1PendingTimes); i++)
      if(g_m1PendingTimes[i] == d1Time)
         return;

   int count = ArraySize(g_m1PendingTimes);
   if(ArrayResize(g_m1PendingTimes, count + 1) != count + 1)
   {
      Print("Turtle: unable to track pending M1 replay date");
      return;
   }
   g_m1PendingTimes[count] = d1Time;
}

bool TurtleIndicatorDropPendingTimesFrom(
   datetime &pendingTimes[],
   datetime replayFrom,
   const string timeframe)
{
   int kept = 0;
   for(int i = 0; i < ArraySize(pendingTimes); i++)
   {
      if(pendingTimes[i] >= replayFrom)
         continue;
      if(kept != i)
         pendingTimes[kept] = pendingTimes[i];
      kept++;
   }

   if(ArrayResize(pendingTimes, kept) != kept)
   {
      PrintFormat(
         "Turtle: unable to drop pending %s replay dates",
         timeframe);
      return false;
   }
   return true;
}

bool TurtleIndicatorDropPendingFrom(datetime replayFrom)
{
   bool h1Dropped = TurtleIndicatorDropPendingTimesFrom(
      g_h1PendingTimes, replayFrom, "H1");
   bool m1Dropped = TurtleIndicatorDropPendingTimesFrom(
      g_m1PendingTimes, replayFrom, "M1");
   return h1Dropped && m1Dropped;
}

bool TurtleIndicatorHasReadyPendingH1()
{
   return ArraySize(g_h1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_H1);
}

bool TurtleIndicatorHasReadyPendingM1()
{
   return ArraySize(g_m1PendingTimes) > 0 &&
          TurtleIndicatorIntrabarReplayIsReady(PERIOD_M1);
}

int TurtleIndicatorFirstReadyPendingIndex(
   const datetime &time[],
   int rates_total)
{
   bool h1Ready = TurtleIndicatorHasReadyPendingH1();
   bool m1Ready = TurtleIndicatorHasReadyPendingM1();
   if(!h1Ready && !m1Ready)
      return -1;

   int earliest = rates_total;
   if(h1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_h1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_h1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   if(m1Ready)
   {
      for(int pending = 0;
          pending < ArraySize(g_m1PendingTimes);
          pending++)
      {
         for(int i = g_replayStartIndex; i < rates_total - 1; i++)
         {
            if(time[i] == g_m1PendingTimes[pending])
            {
               earliest = MathMin(earliest, i);
               break;
            }
         }
      }
   }
   return earliest < rates_total ? earliest : -1;
}

void TurtleIndicatorStoreOutputCounts(int i, const TurtleBar &bar)
{
   g_replayOutputCounts[i].entryCount = bar.entryCount;
   g_replayOutputCounts[i].addCount = bar.addCount;
   g_replayOutputCounts[i].exitCount = bar.exitCount;
   g_replayOutputCounts[i].assumed = bar.assumed;
}

void TurtleIndicatorRemoveReplayLabelsFrom(
   int start,
   int rates_total,
   const datetime &time[])
{
   int end = MathMin(rates_total, ArraySize(g_replayOutputCounts));
   for(int i = start; i < end; i++)
   {
      TurtleReplayOutputCounts counts;
      counts = g_replayOutputCounts[i];
      if(counts.assumed)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ASSUMED", 0));
      for(int event = 0; event < counts.entryCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ENTRY", event));
      for(int event = 0; event < counts.addCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "ADD", event));
      for(int event = 0; event < counts.exitCount; event++)
         TurtleDrawingManagerRemove(
            TurtleIndicatorReplayEventKey(time[i], "EXIT", event));
   }
}

void TurtleIndicatorReplayD1WithIntrabar(
   State &state,
   const TurtleParams &params,
   int i,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const double &n[],
   string &barReason,
   TurtleBar &resultBar,
   TurtleIndicatorPresentation &presentation)
{
   State stateBefore;
   stateBefore = state;
   State d1State;
   d1State = stateBefore;
   TurtleBar d1Bar;
   TurtleIndicatorReplayStepD1(
      d1State, params, i, open, high, low, close, n, d1Bar);

   if(d1Bar.assumed && _Period == PERIOD_D1)
   {
      State h1State;
      h1State = stateBefore;
      TurtleBar h1Bar;
      int h1Result = TurtleIndicatorIntrabarReplay(
         PERIOD_H1,
         stateBefore, h1State, params, time[i],
         high[i], low[i], n[i - 1],
         HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
         d1Bar, h1Bar);
      if(h1Result == TURTLE_INTRABAR_REPLAY_USED)
      {
         d1State = h1State;
         d1Bar = h1Bar;
      }

      if(h1Result != TURTLE_INTRABAR_REPLAY_USED || h1Bar.assumed)
      {
         State m1State;
         m1State = stateBefore;
         TurtleBar m1Bar;
         int m1Result = TurtleIndicatorIntrabarReplay(
            PERIOD_M1,
            stateBefore, m1State, params, time[i],
            high[i], low[i], n[i - 1],
            HH(high, i, FAILSAFE), LL(low, i, FAILSAFE),
            d1Bar, m1Bar);
         if(m1Result == TURTLE_INTRABAR_REPLAY_USED)
         {
            d1State = m1State;
            d1Bar = m1Bar;
         }
         else
         {
            if(h1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkH1Pending(time[i]);
            if(m1Result == TURTLE_INTRABAR_REPLAY_PENDING)
               TurtleIndicatorMarkM1Pending(time[i]);
         }
      }
   }

   state = d1State;
   resultBar = d1Bar;
   TurtleIndicatorReplayBuildPresentation(
      state, params, i, time, high, low, close, n,
      d1Bar, barReason, presentation);
}

#endif

// ===== END Turtle/Adapter/IndicatorReplayController.mqh =====

// ===== BEGIN Turtle/Adapter/IndicatorStatus.mqh =====
#ifndef TURTLE_ADAPTER_INDICATOR_STATUS_MQH
#define TURTLE_ADAPTER_INDICATOR_STATUS_MQH


// ===== BEGIN Turtle/Risk/UnitSizing.mqh =====
#ifndef TURTLE_RISK_UNIT_SIZING_MQH
#define TURTLE_RISK_UNIT_SIZING_MQH

double TurtleUnitLotsFromSpec(double n, double capital, double riskPercent,
                              double tickValueLoss, double tickSize, double volumeStep,
                              double volumeMin, double volumeMax)
{
   if(n <= 0 ||
      capital <= 0 ||
      riskPercent <= 0 ||
      tickValueLoss <= 0 ||
      tickSize <= 0 ||
      volumeStep <= 0 ||
      volumeMin < 0 ||
      volumeMax < 0 ||
      volumeMax < volumeMin)
      return 0;
   double lots = capital * riskPercent / 100.0
                 / (n / tickSize * tickValueLoss);
   lots = MathFloor(lots / volumeStep + 1e-8) * volumeStep;
   double adjustedMin =
      MathCeil(volumeMin / volumeStep - 1e-8) * volumeStep;
   double adjustedMax =
      MathFloor(volumeMax / volumeStep + 1e-8) * volumeStep;
   if(adjustedMax < adjustedMin) return 0;
   if(lots < adjustedMin) return 0;
   return MathMin(lots, adjustedMax);
}

// Number of lots for one Unit; capital is the equity used for risk sizing.

double TurtleUnitLots(string symbol, double n, double capital, double riskPercent)
{
   double tv   = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   double ts   = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
   double step = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   return TurtleUnitLotsFromSpec(n, capital, riskPercent, tv, ts, step, minLot, maxLot);
}

#endif

// ===== END Turtle/Risk/UnitSizing.mqh =====

// ===== BEGIN Turtle/Adapter/DrawingManager.mqh =====

// ===== END Turtle/Adapter/DrawingManager.mqh =====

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

// ===== END Turtle/Adapter/IndicatorStatus.mqh =====

#ifndef TURTLE_UNIT_TEST
input ENUM_TURTLE InpSystem = SYSTEM_1;
input double InpRiskPercent = 1.0;
input bool InpAlerts = false;
input bool InpShowHigh = false;
input bool InpShowLow = false;
input bool InpShowExit = false;
input bool InpShowStopLoss = false;
input bool InpShowLabels = false;
input bool InpShowAddLabels = false;
input int InpLabelLookback = 300;
input int InpFontSize = 8;
input int InpLabelGapPx = 6;

double EnHi[], EnLo[], ExHi[], ExLo[], StopLine[];
double BuyA[], SellA[], AddBuyA[], AddSellA[], ExitA[], NBuf[];
double AddBuy2A[], AddSell2A[], AddBuy3A[], AddSell3A[];
double Exit2A[], Exit3A[], Exit4A[];
double AssumedA[];

void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   if(id != CHARTEVENT_CHART_CHANGE) return;
   TurtleDrawingManagerLayout(InpFontSize, InpLabelGapPx);
   ChartRedraw();
}

int OnInit()
{
   g_params.system = InpSystem;
   g_params.tick =
      SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);

   TurtleIndicatorBuffersBind(
      EnHi, EnLo, ExHi, ExLo, StopLine,
      BuyA, SellA, AddBuyA, AddSellA, ExitA, NBuf,
      AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
      Exit2A, Exit3A, Exit4A, AssumedA);
   if(!TurtleIndicatorBuffersSetChannelVisibility(
         InpShowHigh, InpShowLow, InpShowExit, InpShowStopLoss))
      return INIT_FAILED;

   IndicatorSetString(
      INDICATOR_SHORTNAME,
      "Turtle S" + IntegerToString((int)InpSystem) + " v1.92");
   if(!EventSetMillisecondTimer(500))
      Print("Turtle: unable to start live exit blink timer");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   TurtleDrawingManagerClear();
   Comment("");
}

void OnTimer()
{
   TurtleIndicatorBlinkLiveExit();
}

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   if(rates_total < FAILSAFE + 2) return 0;
   ArraySetAsSeries(time, false);
   ArraySetAsSeries(open, false);
   ArraySetAsSeries(high, false);
   ArraySetAsSeries(low, false);
   ArraySetAsSeries(close, false);

   int refinementReplayIndex =
      prev_calculated == 0
      ? -1
      : TurtleIndicatorFirstReadyPendingIndex(time, rates_total);
   bool first = prev_calculated == 0;
   bool refinementReplay = refinementReplayIndex >= 0;
   if(ArrayResize(g_replayCheckpoints, rates_total) != rates_total ||
      ArrayResize(g_replayOutputCounts, rates_total) != rates_total)
   {
      Print("Turtle: unable to allocate replay checkpoints");
      return 0;
   }

   if(first)
   {
      TurtleDrawingManagerClear();
      ZeroMemory(g_state);
      g_replayStartIndex = MathMax(1, FAILSAFE);
      g_next = g_replayStartIndex;
      g_barReason = "Chưa có sự kiện";
      ArrayResize(g_h1PendingTimes, 0);
      ArrayResize(g_m1PendingTimes, 0);
      NBuf[0] = EMPTY_VALUE;
   }
   else if(refinementReplay)
   {
      if(!TurtleIndicatorDropPendingFrom(
            time[refinementReplayIndex]))
         return 0;
      TurtleIndicatorRemoveReplayLabelsFrom(
         refinementReplayIndex, rates_total, time);
      g_state =
         g_replayCheckpoints[refinementReplayIndex].beforeBar;
      g_next = refinementReplayIndex;
   }
   TurtleDrawingManagerSetOptions(
      InpShowLabels, InpShowAddLabels);

   TurtleIndicatorPresentation presentation;
   for(int i = 1; i < rates_total - 1; i++)
      NBuf[i] = TurtleN(
         i, i > N_PERIOD ? NBuf[i - 1] : 0.0,
         high, low, close);

   if(first)
   {
      for(int i = 1; i < g_replayStartIndex; i++)
      {
         TurtleIndicatorReplayDisplayOnly(
            i, high, low, close, g_params,
            NBuf, presentation);
         TurtleIndicatorBuffersMap(
            i, presentation,
            EnHi, EnLo, ExHi, ExLo, StopLine,
            BuyA, SellA, AddBuyA, AddSellA, ExitA,
            AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
            Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
      }
   }

   while(g_next < rates_total - 1)
   {
      bool closingLiveBar =
         !first &&
         !refinementReplay &&
         g_next == prev_calculated - 1;
      if(closingLiveBar &&
         !TurtleDrawingManagerRemoveAtTime(time[g_next]))
         Print("Turtle: unable to remove labels from the closed candle");

      g_replayCheckpoints[g_next].beforeBar = g_state;
      TurtleBar replayBar;
      TurtleIndicatorReplayD1WithIntrabar(
         g_state, g_params, g_next,
         time, open, high, low, close,
         NBuf, g_barReason, replayBar, presentation);
      TurtleIndicatorStoreOutputCounts(g_next, replayBar);
      TurtleIndicatorBuffersMap(
         g_next, presentation,
         EnHi, EnLo, ExHi, ExLo, StopLine,
         BuyA, SellA, AddBuyA, AddSellA, ExitA,
         AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
         Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
      bool inLookback =
         InpLabelLookback <= 0 ||
         g_next >= rates_total - InpLabelLookback;
      if(inLookback)
         TurtleDrawingManagerApplyPresentation(presentation);
      g_next++;
   }

   int last = rates_total - 1;
   if(!TurtleDrawingManagerRemoveAtTime(time[last]))
      Print("Turtle: unable to remove live-candle labels");
   State live = g_state;
   TurtleBar liveBar;
   TurtleIndicatorReplayOHLC(
      live, g_params, last,
      time, open, high, low, close,
      NBuf, g_barReason, liveBar, presentation);
   TurtleIndicatorStoreOutputCounts(last, liveBar);
   TurtleIndicatorBuffersMap(
      last, presentation,
      EnHi, EnLo, ExHi, ExLo, StopLine,
      BuyA, SellA, AddBuyA, AddSellA, ExitA,
      AddBuy2A, AddSell2A, AddBuy3A, AddSell3A,
      Exit2A, Exit3A, Exit4A, AssumedA, NBuf);
   TurtleDrawingManagerApplyPresentation(presentation);

   TurtleIndicatorUpdateLiveStatus(
      live, last, time, ExHi, ExLo, NBuf,
      InpSystem, InpShowLabels, InpLabelLookback,
      InpFontSize, InpLabelGapPx, first, refinementReplay,
      InpAlerts, InpRiskPercent, g_barReason);
   return rates_total;
}
#endif
