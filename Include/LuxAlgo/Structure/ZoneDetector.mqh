#ifndef LUXALGO_ZONE_DETECTOR_MQH
#define LUXALGO_ZONE_DETECTOR_MQH

#include <LuxAlgo\Domain\StructureTypes.mqh>

bool LuxAlgoAppendZone(
   const SLuxAlgoZone &zone,
   SLuxAlgoZone &zones[])
{
   int size = ArraySize(zones);
   if(ArrayResize(zones, size + 1) != size + 1)
   {
      Print("LuxAlgoZoneDetector: unable to allocate zone batch");
      return false;
   }
   zones[size] = zone;
   return true;
}

bool LuxAlgoAppendZoneUnique(
   const SLuxAlgoZone &zone,
   SLuxAlgoZone &zones[])
{
   for(int i = 0; i < ArraySize(zones); i++)
   {
      if(zones[i].kind == zone.kind &&
         zones[i].direction == zone.direction &&
         zones[i].structureType == zone.structureType &&
         zones[i].top == zone.top &&
         zones[i].bottom == zone.bottom &&
         zones[i].startTime == zone.startTime &&
         zones[i].formationTime == zone.formationTime)
         return true;
   }
   return LuxAlgoAppendZone(zone, zones);
}

bool LuxAlgoCreateOrderBlock(
   const SLuxAlgoStructureEvent &event,
   const int index,
   const int ratesTotal,
   const datetime &time[],
   const double &high[],
   const double &low[],
   int &zoneSequence,
   SLuxAlgoZone &zone)
{
   if(index < 0 || index >= ratesTotal ||
      (event.bias != -1 && event.bias != 1) ||
      event.pivotTime <= 0 || event.breakTime <= 0)
      return false;

   int extremeIndex = -1;
   for(int candidate = index + 1; candidate < ratesTotal; candidate++)
   {
      if(time[candidate] > event.breakTime)
         continue;
      if(time[candidate] < event.pivotTime)
         break;

      if(extremeIndex < 0 ||
         (event.bias > 0 && low[candidate] < low[extremeIndex]) ||
         (event.bias < 0 && high[candidate] > high[extremeIndex]))
         extremeIndex = candidate;
   }
   if(extremeIndex < 0)
      return false;

   ZeroMemory(zone);
   zoneSequence++;
   zone.id = zoneSequence;
   zone.kind = LUXALGO_ZONE_OB;
   zone.direction = event.bias > 0
                    ? LUXALGO_ZONE_BULLISH
                    : LUXALGO_ZONE_BEARISH;
   zone.top = high[extremeIndex];
   zone.bottom = low[extremeIndex];
   zone.startTime = time[extremeIndex];
   zone.endTime = time[0];
   zone.formationTime = event.breakTime;
   zone.structureType = event.type;
   zone.mitigated = false;
   return true;
}

bool LuxAlgoDetectFvg(
   const int index,
   const int ratesTotal,
   const int fvgExtendBars,
   const int timeframeSeconds,
   const datetime &time[],
   const double &high[],
   const double &low[],
   int &zoneSequence,
   SLuxAlgoZone &newZones[])
{
   if(index < 0 || index + 2 >= ratesTotal)
      return true;

   SLuxAlgoZone zone;
   ZeroMemory(zone);

   if(low[index] > high[index + 2])
   {
      zone.kind = LUXALGO_ZONE_FVG;
      zone.direction = LUXALGO_ZONE_BULLISH;
      zone.bottom = high[index + 2];
      zone.top = low[index];
   }
   else if(high[index] < low[index + 2])
   {
      zone.kind = LUXALGO_ZONE_FVG;
      zone.direction = LUXALGO_ZONE_BEARISH;
      zone.bottom = high[index];
      zone.top = low[index + 2];
   }
   else
   {
      return true;
   }

   zoneSequence++;
   zone.id = zoneSequence;
   zone.startTime = time[index + 1];
   zone.endTime = time[index] +
      (datetime)(MathMax(0, fvgExtendBars) * timeframeSeconds);
   zone.formationTime = time[index];
   zone.mitigated = false;
   return LuxAlgoAppendZone(zone, newZones);
}

void LuxAlgoUpdateZoneMitigation(
   SLuxAlgoZone &zones[],
   const int index,
   const datetime &time[],
   const double &high[],
   const double &low[])
{
   for(int i = 0; i < ArraySize(zones); i++)
   {
      if(zones[i].mitigated)
         continue;
      if(index < 0 || time[index] <= zones[i].formationTime)
         continue;

      if(zones[i].direction == LUXALGO_ZONE_BULLISH &&
         low[index] < zones[i].bottom)
         zones[i].mitigated = true;
      else if(zones[i].direction == LUXALGO_ZONE_BEARISH &&
              high[index] > zones[i].top)
         zones[i].mitigated = true;
   }
}

void LuxAlgoExtendZones(
   SLuxAlgoZone &zones[],
   const datetime currentBarTime)
{
   for(int i = 0; i < ArraySize(zones); i++)
   {
      if(zones[i].kind == LUXALGO_ZONE_OB &&
         !zones[i].mitigated &&
         currentBarTime > zones[i].endTime)
         zones[i].endTime = currentBarTime;
   }
}

#endif
