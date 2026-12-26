#ifndef TURTLE_TEST_SUPPORT_MQH
#define TURTLE_TEST_SUPPORT_MQH

#include <Turtle\Domain\TurtleRules.mqh>
#include <Turtle\Domain\TurtleState.mqh>
#include <Turtle\Market\Donchian.mqh>
#include <Turtle\Market\TurtleN.mqh>
#include <Turtle\Replay\TurtleOHLCReplay.mqh>
#include <Turtle\Risk\UnitSizing.mqh>

int g_passed = 0;
int g_failed = 0;

void Check(const string id, bool passed)
{
   if(passed)
      g_passed++;
   else
      g_failed++;
   PrintFormat("%s %s", passed ? "PASS" : "FAIL", id);
}

void CheckNear(const string id, double actual, double expected, double tolerance = 1e-8)
{
   Check(id, MathAbs(actual - expected) <= tolerance);
   if(MathAbs(actual - expected) > tolerance)
      PrintFormat("  expected=%.8f actual=%.8f", expected, actual);
}

void InitParams(TurtleParams &p, ENUM_TURTLE system)
{
   p.system = system;
   p.tick = 0.01;
}

void InitPrimary(double &h[], double &l[], double &c[])
{
   ArrayResize(h, 56);
   ArrayResize(l, 56);
   ArrayResize(c, 56);
   for(int i = 0; i < 56; i++)
   {
      h[i] = 100.0;
      l[i] = 90.0;
      c[i] = 95.0;
   }
}

#endif
