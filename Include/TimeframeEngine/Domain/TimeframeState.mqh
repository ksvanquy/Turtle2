#ifndef TIMEFRAME_ENGINE_STATE_MQH
#define TIMEFRAME_ENGINE_STATE_MQH

#include "TimeframeTypes.mqh"

struct STimeframeState
{
   ENUM_TIMEFRAME_STATUS status;

   datetime lastProcessedBar;
   datetime lastClosedBar;

   datetime currentBarTime;

   int      availableBars;
   int      loadedBars;

   bool     initialized;
   bool     dataReady;

   void Reset()
   {
      status           = TIMEFRAME_STATUS_UNINITIALIZED;

      lastProcessedBar = 0;
      lastClosedBar    = 0;
      currentBarTime   = 0;

      availableBars    = 0;
      loadedBars       = 0;

      initialized      = false;
      dataReady        = false;
   }

   void SetInitializing()
   {
      status = TIMEFRAME_STATUS_INITIALIZING;
   }

   void SetReady()
   {
      status      = TIMEFRAME_STATUS_READY;
      initialized = true;
      dataReady   = true;
   }

   void SetWaiting()
   {
      status    = TIMEFRAME_STATUS_WAITING_DATA;
      dataReady = false;
   }

   void SetError()
   {
      status    = TIMEFRAME_STATUS_ERROR;
      dataReady = false;
   }

   bool IsReady() const
   {
      return (
         initialized &&
         dataReady &&
         status == TIMEFRAME_STATUS_READY
      );
   }
};

#endif