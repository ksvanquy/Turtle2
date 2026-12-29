#property script_show_inputs
#property strict

#include <DrawingEngine\DrawingEngine.mqh>

int g_passed = 0;
int g_failed = 0;

void Check(const string name, bool condition)
{
   if(condition)
   {
      g_passed++;
      Print("PASS ", name);
   }
   else
   {
      g_failed++;
      Print("FAIL ", name);
   }
}

void OnStart()
{
   CDrawingEngine engine;
   string prefix = "DRAWING_ENGINE_API_TEST_";
   bool initialized = engine.Initialize(prefix);
   bool clean = initialized && engine.Clear();

   MT5DrawingRequest request;
   MT5DrawingRequestInit(request, "line", MT5_DRAWING_LINE);
   request.time1 = TimeCurrent() - PeriodSeconds() * 2;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   request.price1 = bid;
   request.time2 = TimeCurrent();
   request.price2 = bid + _Point;
   request.clr = clrBlue;

   bool accepted = clean && engine.Upsert(request);
   bool refreshed = accepted && engine.Refresh();
   string objectName = prefix + request.key;
   Check("TC313_generic_engine_public_api",
         refreshed &&
         !engine.IsDirty() &&
         ObjectFind(0, objectName) >= 0);

   bool cleared = engine.Clear();
   Check("TC314_generic_engine_public_api_clear",
         cleared && ObjectFind(0, objectName) < 0);

   PrintFormat("TestDrawingEngine: %d passed, %d failed",
               g_passed, g_failed);
}
