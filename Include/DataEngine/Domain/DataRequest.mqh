#ifndef DATA_ENGINE_REQUEST_MQH
#define DATA_ENGINE_REQUEST_MQH

#include "DataTypes.mqh"

struct SDataRequest
{
   ENUM_DATA_TYPE  type;
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             startPosition;
   int             count;

   datetime        fromTime;
   datetime        toTime;

   void Reset()
   {
      type          = DATA_TYPE_RATES;
      symbol        = "";
      timeframe     = PERIOD_CURRENT;
      startPosition = 0;
      count         = 0;
      fromTime      = 0;
      toTime        = 0;
   }

   bool IsValid() const
   {
      if(symbol == "")
         return false;

      if(type == DATA_TYPE_RATES)
      {
         if(count <= 0)
            return false;
      }

      if(type == DATA_TYPE_TICKS)
      {
         if(fromTime <= 0 || toTime <= fromTime)
            return false;
      }

      return true;
   }
};

#endif