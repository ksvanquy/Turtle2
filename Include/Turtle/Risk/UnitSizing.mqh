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
   const double stopDistanceN = 2.0 * n;
   double lots = capital * riskPercent / 100.0
                 / (stopDistanceN / tickSize * tickValueLoss);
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
