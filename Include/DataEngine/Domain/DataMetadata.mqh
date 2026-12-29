#ifndef DATA_ENGINE_METADATA_MQH
#define DATA_ENGINE_METADATA_MQH

#include "DataTypes.mqh"

struct SDataMetadata
{
   ENUM_DATA_STATUS status;

   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             requestedCount;
   int             receivedCount;

   datetime        firstTime;
   datetime        lastTime;
   datetime        updatedAt;

   int             lastError;

   void Reset()
   {
      status          = DATA_STATUS_NONE;

      symbol          = "";
      timeframe       = PERIOD_CURRENT;

      requestedCount  = 0;
      receivedCount   = 0;

      firstTime       = 0;
      lastTime        = 0;
      updatedAt       = 0;

      lastError       = 0;
   }

   bool IsReady() const
   {
      return (
         status == DATA_STATUS_READY ||
         status == DATA_STATUS_PARTIAL
      );
   }
};

#endif