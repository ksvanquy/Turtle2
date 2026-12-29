#ifndef TIMEFRAME_CLOSED_BAR_DETECTOR_MQH
#define TIMEFRAME_CLOSED_BAR_DETECTOR_MQH

#include "../../DataEngine/Provider/IDataProvider.mqh"

class CClosedBarDetector
{
private:
   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;

   datetime        m_lastClosedBar;
   bool            m_initialized;

public:
   CClosedBarDetector()
   {
      Reset();
   }

   void Reset()
   {
      m_symbol        = "";
      m_timeframe     = PERIOD_CURRENT;
      m_lastClosedBar = 0;
      m_initialized   = false;
   }

   bool Configure(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      if(symbol == "" || PeriodSeconds(timeframe) <= 0)
         return false;

      m_symbol        = symbol;
      m_timeframe     = timeframe;
      m_lastClosedBar = 0;
      m_initialized   = false;

      return true;
   }

   bool Check(
      IDataProvider *provider,
      datetime &closedBarTime,
      bool &isNewClosedBar
   )
   {
      closedBarTime  = 0;
      isNewClosedBar = false;

      if(CheckPointer(provider) == POINTER_INVALID)
         return false;

      closedBarTime = provider.GetBarTime(
         m_symbol,
         m_timeframe,
         1
      );

      if(closedBarTime <= 0)
         return false;

      if(!m_initialized)
      {
         m_lastClosedBar = closedBarTime;
         m_initialized   = true;

         return true;
      }

      if(closedBarTime != m_lastClosedBar)
      {
         m_lastClosedBar = closedBarTime;
         isNewClosedBar  = true;
      }

      return true;
   }

   datetime LastClosedBarTime() const
   {
      return m_lastClosedBar;
   }
};

#endif