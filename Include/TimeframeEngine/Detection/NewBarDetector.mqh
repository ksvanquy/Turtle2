#ifndef TIMEFRAME_NEW_BAR_DETECTOR_MQH
#define TIMEFRAME_NEW_BAR_DETECTOR_MQH

#include "../../DataEngine/Provider/IDataProvider.mqh"

class CNewBarDetector
{
private:
   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;

   datetime        m_lastBarTime;
   bool            m_initialized;

public:
   CNewBarDetector()
   {
      Reset();
   }

   void Reset()
   {
      m_symbol       = "";
      m_timeframe    = PERIOD_CURRENT;
      m_lastBarTime  = 0;
      m_initialized = false;
   }

   bool Configure(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      if(symbol == "" || PeriodSeconds(timeframe) <= 0)
         return false;

      m_symbol       = symbol;
      m_timeframe    = timeframe;
      m_lastBarTime  = 0;
      m_initialized = false;

      return true;
   }

   bool Check(
      IDataProvider *provider,
      datetime &currentBarTime,
      bool &isNewBar
   )
   {
      currentBarTime = 0;
      isNewBar       = false;

      if(CheckPointer(provider) == POINTER_INVALID)
         return false;

      currentBarTime = provider.GetBarTime(
         m_symbol,
         m_timeframe,
         0
      );

      if(currentBarTime <= 0)
         return false;

      if(!m_initialized)
      {
         m_lastBarTime = currentBarTime;
         m_initialized = true;

         return true;
      }

      if(currentBarTime != m_lastBarTime)
      {
         m_lastBarTime = currentBarTime;
         isNewBar      = true;
      }

      return true;
   }

   datetime LastBarTime() const
   {
      return m_lastBarTime;
   }
};

#endif