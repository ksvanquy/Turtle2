#ifndef LUXALGO_DOMAIN_STRUCTURE_TYPES_MQH
#define LUXALGO_DOMAIN_STRUCTURE_TYPES_MQH

enum ENUM_LUXALGO_STRUCTURE_KIND
{
   LUXALGO_STRUCTURE_SWING = 0,
   LUXALGO_STRUCTURE_INTERNAL
};

enum ENUM_LUXALGO_STRUCTURE_TAG
{
   LUXALGO_TAG_BOS = 0,
   LUXALGO_TAG_CHOCH
};

struct SLuxAlgoPivot
{
   double currentLevel;
   double lastLevel;
   bool crossed;
   datetime barTime;
};

struct SLuxAlgoStream
{
   SLuxAlgoPivot high;
   SLuxAlgoPivot low;
   int trend;
   int leg;
   int previousLeg;
   bool legInitialized;
};

struct SLuxAlgoTimeframeContext
{
   ENUM_TIMEFRAMES timeframe;
   string label;
};

struct SLuxAlgoEngineState
{
   SLuxAlgoStream swing;
   SLuxAlgoStream internal;
   int eventSequence;
};

struct SLuxAlgoTimeframeState
{
   SLuxAlgoEngineState structure;
   SLuxAlgoTimeframeContext context;
};

struct SLuxAlgoBreak
{
   bool detected;
   bool bullish;
   datetime pivotTime;
   datetime breakTime;
   double level;
};

struct SLuxAlgoStructureEvent
{
   int id;
   string timeframe;
   ENUM_LUXALGO_STRUCTURE_KIND type;
   ENUM_LUXALGO_STRUCTURE_TAG tag;
   int bias;
   double level;
   datetime pivotTime;
   datetime breakTime;
};

struct SLuxAlgoEventFilter
{
   bool filterFrom;
   datetime fromTime;
   bool filterTo;
   datetime toTime;
   bool filterTimeframe;
   string timeframe;
   bool filterType;
   ENUM_LUXALGO_STRUCTURE_KIND type;
   bool filterTag;
   ENUM_LUXALGO_STRUCTURE_TAG tag;
   bool filterBias;
   int bias;
};

struct SLuxAlgoEventStats
{
   int total;
   int swing;
   int internal;
   int bullish;
   int bearish;
   int bos;
   int choch;
};

void LuxAlgoEventFilterInit(SLuxAlgoEventFilter &filter)
{
   ZeroMemory(filter);
}

#endif
