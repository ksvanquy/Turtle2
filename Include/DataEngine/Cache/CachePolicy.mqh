#ifndef DATA_ENGINE_CACHE_POLICY_MQH
#define DATA_ENGINE_CACHE_POLICY_MQH

enum ENUM_DATA_CACHE_MODE
{
   DATA_CACHE_DISABLED = 0,
   DATA_CACHE_TTL      = 1
};

struct SDataCachePolicy
{
   ENUM_DATA_CACHE_MODE mode;
   uint                 ttlMilliseconds;

   void Reset()
   {
      mode             = DATA_CACHE_DISABLED;
      ttlMilliseconds  = 0;
   }

   bool IsEnabled() const
   {
      return (
         mode == DATA_CACHE_TTL &&
         ttlMilliseconds > 0
      );
   }
};

#endif