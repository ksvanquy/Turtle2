#ifndef TIMEFRAME_ENGINE_CORE_MQH
#define TIMEFRAME_ENGINE_CORE_MQH

#include "../Domain/TimeframeTypes.mqh"
#include "../Domain/TimeframeContext.mqh"
#include "../Domain/TimeframeState.mqh"

#include "../Detection/NewBarDetector.mqh"
#include "../Detection/ClosedBarDetector.mqh"

#include "../../DataEngine/Provider/IDataProvider.mqh"

class CTimeframeEngine
{
private:
   STimeframeContext  m_context;
   STimeframeState    m_state;

   CNewBarDetector    m_newBarDetector;
   CClosedBarDetector m_closedBarDetector;

   IDataProvider     *m_provider;

   int                m_minimumBars;

public:
   CTimeframeEngine()
   {
      m_context.Reset();
      m_state.Reset();

      m_provider    = NULL;
      m_minimumBars = 2;
   }

   bool Initialize(
      IDataProvider *provider,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int minimumBars = 2
   )
   {
      Reset();

      if(CheckPointer(provider) == POINTER_INVALID)
         return false;

      if(minimumBars < 2)
         return false;

      if(!m_context.Configure(symbol, timeframe))
         return false;

      if(!m_newBarDetector.Configure(symbol, timeframe))
         return false;

      if(!m_closedBarDetector.Configure(symbol, timeframe))
         return false;

      m_provider    = provider;
      m_minimumBars = minimumBars;

      m_state.SetInitializing();

      // Engine vẫn được khởi tạo nếu MT5 chưa tải đủ dữ liệu.
      Refresh();

      return true;
   }

   bool Refresh()
   {
      if(CheckPointer(m_provider) == POINTER_INVALID)
      {
         m_state.SetError();
         return false;
      }

      m_state.SetInitializing();

      int available = m_provider.GetBars(
         m_context.symbol,
         m_context.timeframe
      );

      m_state.availableBars = available;

      if(available < m_minimumBars)
      {
         m_state.SetWaiting();
         return false;
      }

      MqlRates rates[];

      int copied = m_provider.CopyRatesData(
         m_context.symbol,
         m_context.timeframe,
         0,
         m_minimumBars,
         rates
      );

      if(copied < m_minimumBars)
      {
         m_state.SetWaiting();
         return false;
      }

      if(rates[0].time <= 0 || rates[1].time <= 0)
      {
         m_state.SetError();
         return false;
      }

      m_state.loadedBars     = copied;
      m_state.currentBarTime = rates[0].time;
      m_state.lastProcessedBar = rates[0].time;
      m_state.lastClosedBar  = rates[1].time;

      m_state.SetReady();

      return true;
   }

   ENUM_TIMEFRAME_UPDATE_RESULT Update()
   {
      if(CheckPointer(m_provider) == POINTER_INVALID)
      {
         m_state.SetError();
         return TIMEFRAME_UPDATE_FAILED;
      }

      if(!m_context.IsValid())
         return TIMEFRAME_UPDATE_FAILED;

      // Khi dữ liệu chưa sẵn sàng, thử tải lại.
      if(!m_state.IsReady())
      {
         if(!Refresh())
            return TIMEFRAME_UPDATE_FAILED;

         return TIMEFRAME_UPDATE_DATA_CHANGED;
      }

      datetime currentBar = 0;
      datetime closedBar  = 0;

      bool isNewBar       = false;
      bool isNewClosedBar = false;

      if(!m_newBarDetector.Check(
         m_provider,
         currentBar,
         isNewBar
      ))
      {
         return TIMEFRAME_UPDATE_FAILED;
      }

      if(!m_closedBarDetector.Check(
         m_provider,
         closedBar,
         isNewClosedBar
      ))
      {
         return TIMEFRAME_UPDATE_FAILED;
      }

      if(!isNewBar && !isNewClosedBar)
         return TIMEFRAME_UPDATE_NONE;

      if(!Refresh())
         return TIMEFRAME_UPDATE_FAILED;

      if(isNewBar && isNewClosedBar)
         return TIMEFRAME_UPDATE_BOTH;

      if(isNewClosedBar)
         return TIMEFRAME_UPDATE_CLOSED_BAR;

      return TIMEFRAME_UPDATE_NEW_BAR;
   }

   void Reset()
   {
      m_context.Reset();
      m_state.Reset();

      m_newBarDetector.Reset();
      m_closedBarDetector.Reset();

      m_provider    = NULL;
      m_minimumBars = 2;
   }

   bool IsReady() const
   {
      return m_state.IsReady();
   }

   STimeframeContext Context() const
   {
      return m_context;
   }

   STimeframeState State() const
   {
      return m_state;
   }

   string Symbol() const
   {
      return m_context.symbol;
   }

   ENUM_TIMEFRAMES Timeframe() const
   {
      return m_context.timeframe;
   }

   datetime CurrentBarTime() const
   {
      return m_state.currentBarTime;
   }

   datetime LastClosedBarTime() const
   {
      return m_state.lastClosedBar;
   }

   int AvailableBars() const
   {
      return m_state.availableBars;
   }
};

#endif