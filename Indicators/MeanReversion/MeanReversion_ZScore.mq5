//+------------------------------------------------------------------+
//| MeanReversion_ZScore.mq5                                         |
//| Z-score mean reversion: tin hieu khi gia QUAY LAI vao trong dai  |
//| Chi dung nen da dong. Thong ke R co tinh spread.                 |
//+------------------------------------------------------------------+
#property version   "1.01"
#property strict
#property indicator_chart_window
#property indicator_buffers 5
#property indicator_plots   5

#property indicator_label1  "Mean"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrGold
#property indicator_label2  "Upper"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrTomato
#property indicator_label3  "Lower"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrMediumSeaGreen
#property indicator_label4  "Buy"
#property indicator_type4   DRAW_NONE
#property indicator_color4  clrLime
#property indicator_label5  "Sell"
#property indicator_type5   DRAW_NONE
#property indicator_color5  clrRed

input group "Mean Reversion"
input int    InpPeriod     = 50;    // Chu ky SMA va do lech chuan
input double InpEntryZ     = 2.0;   // Nguong Z-score
input group "Quan ly lenh"
input int    InpATRPeriod  = 14;    // Chu ky ATR
input double InpSLATR      = 0.5;   // Dem SL ngoai dinh/day (x ATR)
input double InpMinRR      = 0.8;   // RR toi thieu
input int    InpMaxBars    = 40;    // Thoat sau N nen
input group "Hien thi"
input int    InpHistory    = 5000;  // So nen tinh toan
input bool   InpShowBands  = false; // Hien Upper, Lower va Mid
input bool   InpShowTradeLevels = false; // Hien Entry, SL va TP

double bMean[], bUp[], bDn[], bBuy[], bSell[];
int    hATR = INVALID_HANDLE;
datetime lastBar = 0;
const string PFX = "MRZ_";

int OnInit()
{
   if(InpPeriod < 2 || InpEntryZ <= 0)
      return INIT_PARAMETERS_INCORRECT;

   SetIndexBuffer(0, bMean, INDICATOR_DATA);
   SetIndexBuffer(1, bUp,   INDICATOR_DATA);
   SetIndexBuffer(2, bDn,   INDICATOR_DATA);
   SetIndexBuffer(3, bBuy,  INDICATOR_DATA);
   SetIndexBuffer(4, bSell, INDICATOR_DATA);
   for(int p = 0; p < 5; p++)
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   for(int p = 0; p <= 2; p++)
      PlotIndexSetInteger(p, PLOT_DRAW_TYPE, InpShowBands ? DRAW_LINE : DRAW_NONE);

   hATR = iATR(_Symbol, _Period, InpATRPeriod);
   if(hATR == INVALID_HANDLE) return INIT_FAILED;

   lastBar = 0;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(hATR != INVALID_HANDLE) IndicatorRelease(hATR);
   ObjectsDeleteAll(0, PFX);
   Comment("");
}

void DrawLevel(const string tag, const datetime t1, const datetime t2,
               const double price, const color clr)
{
   string name = PFX + tag;
   ObjectCreate(0, name, OBJ_TREND, 0, t1, price, t2, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DASH);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetString(0, name, OBJPROP_TEXT, tag);
}

bool DrawSignalMarker(const string name, const datetime t,
                      const double price, const ushort symbol,
                      const color clr)
{
   string objectName = PFX + name;
   if(!ObjectCreate(0, objectName, OBJ_TEXT, 0, t, price))
   {
      PrintFormat("MeanReversion: unable to create marker %s (error %d)",
                  objectName, GetLastError());
      return false;
   }

   bool configured = ObjectSetString(
      0, objectName, OBJPROP_TEXT, ShortToString(symbol));
   configured = ObjectSetString(
      0, objectName, OBJPROP_FONT, "Arial") && configured;
   configured = ObjectSetInteger(
      0, objectName, OBJPROP_FONTSIZE, 12) && configured;
   configured = ObjectSetInteger(
      0, objectName, OBJPROP_COLOR, clr) && configured;
   configured = ObjectSetInteger(
      0, objectName, OBJPROP_ANCHOR, ANCHOR_CENTER) && configured;
   configured = ObjectSetInteger(
      0, objectName, OBJPROP_SELECTABLE, false) && configured;
   configured = ObjectSetInteger(
      0, objectName, OBJPROP_HIDDEN, true) && configured;

   if(!configured)
   {
      int error = GetLastError();
      ObjectDelete(0, objectName);
      PrintFormat("MeanReversion: unable to configure marker %s (error %d)",
                  objectName, error);
      return false;
   }

   return true;
}

int OnCalculate(const int rates_total, const int prev_calculated,
                const datetime &time[], const double &open[],
                const double &high[], const double &low[], const double &close[],
                const long &tick_volume[], const long &volume[], const int &spread[])
{
   // Chi tinh lai khi co nen moi
   if(prev_calculated > 0 && time[rates_total-1] == lastBar)
      return rates_total;

   int warmup = InpPeriod + 50;
   if(rates_total < warmup + 10) return 0;
   if(BarsCalculated(hATR) < rates_total) return 0;

   double atr[];
   if(CopyBuffer(hATR, 0, 0, rates_total, atr) != rates_total) return 0;

   ArrayInitialize(bMean, EMPTY_VALUE);
   ArrayInitialize(bUp,   EMPTY_VALUE);
   ArrayInitialize(bDn,   EMPTY_VALUE);
   ArrayInitialize(bBuy,  EMPTY_VALUE);
   ArrayInitialize(bSell, EMPTY_VALUE);

   int start = MathMax(warmup, rates_total - InpHistory);
   int first = start - 2;
   double z[];
   ArrayResize(z, rates_total);
   ArrayInitialize(z, 0.0);

   for(int i = first; i < rates_total; i++)
   {
      double sum = 0, sq = 0;
      for(int k = i - InpPeriod + 1; k <= i; k++) sum += close[k];
      double mean = sum / InpPeriod;
      for(int k = i - InpPeriod + 1; k <= i; k++) sq += (close[k]-mean) * (close[k]-mean);
      double sd = MathSqrt(sq / InpPeriod);

      bMean[i] = mean;
      bUp[i]   = mean + InpEntryZ * sd;
      bDn[i]   = mean - InpEntryZ * sd;
      z[i]     = (sd > 0) ? (close[i] - mean) / sd : 0;
   }

   int    dir = 0, entryBar = 0;
   double entry = 0, sl = 0, tp = 0, risk = 0;
   int    trades = 0, wins = 0;
   double netR = 0, grossWin = 0, grossLoss = 0, peak = 0, maxDD = 0;

   // i la nen dang xet; chi dung nen da dong (<= rates_total-2)
   for(int i = start; i <= rates_total - 1; i++)
   {
      bool closed = (i <= rates_total - 2);
      double spr = spread[i] * _Point;

      // 1) Mo lenh tai gia open, dua tren tin hieu cua nen i-1
      if(dir == 0 && i - 1 >= start)
      {
         int s = i - 1;
         int sig = 0;
         if(z[s-1] <= -InpEntryZ && z[s] > -InpEntryZ && z[s] < 0) sig = 1;
         if(z[s-1] >=  InpEntryZ && z[s] <  InpEntryZ && z[s] > 0) sig = -1;

         if(sig != 0)
         {
            double e  = (sig == 1) ? open[i] + spr : open[i];
            double stop = (sig == 1)
                          ? MathMin(low[s], low[s-1])  - InpSLATR * atr[s]
                          : MathMax(high[s], high[s-1]) + InpSLATR * atr[s] + spr;
            double target = bMean[s];
            double rk = (e - stop) * sig;
            double rw = (target - e) * sig;

            if(rk > 0 && rw / rk >= InpMinRR)
            {
               dir = sig; entryBar = i; entry = e; sl = stop; tp = target; risk = rk;
               if(sig == 1) bBuy[s]  = low[s]  - 0.5 * atr[s];
               else         bSell[s] = high[s] + 0.5 * atr[s];
            }
         }
      }

      // 2) Kiem tra thoat lenh (cung nen cham ca hai thi tinh SL)
      if(dir != 0 && closed)
      {
         double px = 0;
         bool done = false;
         if(dir == 1)
         {
            if(low[i] <= sl)       { px = MathMin(open[i], sl); done = true; }
            else if(high[i] >= tp) { px = tp; done = true; }
         }
         else
         {
            if(high[i] + spr >= sl)     { px = MathMax(open[i] + spr, sl); done = true; }
            else if(low[i] + spr <= tp) { px = tp; done = true; }
         }
         if(!done && i - entryBar + 1 >= InpMaxBars)
         {
            px = (dir == 1) ? close[i] : close[i] + spr;
            done = true;
         }

         if(done)
         {
            double r = (px - entry) * dir / risk;
            trades++;
            netR += r;
            if(r > 0) { wins++; grossWin += r; }
            else      grossLoss -= r;
            peak  = MathMax(peak, netR);
            maxDD = MathMax(maxDD, peak - netR);
            dir = 0;
         }
      }
   }

   ObjectsDeleteAll(0, PFX);
   for(int i = start; i < rates_total - 1; i++)
   {
      if(bBuy[i] != EMPTY_VALUE)
         DrawSignalMarker(
            "BUY_" + IntegerToString(i),
            time[i], bBuy[i], (ushort)0x25B2, clrLime);
      if(bSell[i] != EMPTY_VALUE)
         DrawSignalMarker(
            "SELL_" + IntegerToString(i),
            time[i], bSell[i], (ushort)0x25BC, clrRed);
   }

   if(InpShowTradeLevels && dir != 0)
   {
      datetime t1 = time[entryBar];
      datetime t2 = time[rates_total-1];
      if(t2 <= t1) t2 = t1 + PeriodSeconds();
      DrawLevel("Entry", t1, t2, entry, clrSilver);
      DrawLevel("SL", t1, t2, sl, clrRed);
      DrawLevel("TP", t1, t2, tp, clrLime);
   }

   double wr = trades > 0 ? 100.0 * wins / trades : 0;
   string pf = grossLoss > 0 ? DoubleToString(grossWin / grossLoss, 2) : "-";
   Comment(StringFormat("Mean Reversion Z-score\nZ (nen da dong): %.2f\nTrang thai: %s\n"
                        "Lenh: %d | Thang: %.1f%% | PF: %s\nNet: %.2fR | Max DD: %.2fR",
                        z[rates_total-2],
                        dir == 1 ? "BUY dang mo" : dir == -1 ? "SELL dang mo" : "Cho tin hieu",
                        trades, wr, pf, netR, maxDD));

   lastBar = time[rates_total-1];
   return rates_total;
}
//+------------------------------------------------------------------+