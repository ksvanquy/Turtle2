# LuxAlgo Runtime Refactor Plan

## Goal

Introduce `CLuxAlgoRuntime` as the owner of LuxAlgo's calculation state and
module instances. Reduce hidden global state, centralize initialization/reset/
deinitialization, and keep the structure, event, and drawing modules independent.

The runtime coordinates work only; pivot, break, trend, event, and drawing
algorithms remain in their existing single-purpose modules.

## Progress

- [x] Combine structure calculation state and timeframe context in
  `SLuxAlgoTimeframeState`; reset clears calculation state while preserving its
  initialized timeframe context.
- [x] Convert Events and DrawingAdapter globals to instance-owned adapters.
- [x] Add `CLuxAlgoRuntime` as composition root; it owns and injects
  `CEventEngine` and `CDrawingEngine`.
- [x] Route MT5 callbacks through the runtime.
- [x] Compile LuxAlgo and its unit test with zero errors and warnings.
- [ ] Run the focused runtime tests listed below in MetaTrader.

## Current state

- `LuxAlgo.mq5` owns one persistent `g_luxAlgoRuntime`; calculation state,
  timeframe context, `CEventEngine`, `CDrawingEngine`, Events, and DrawingAdapter
  are owned transitively by that runtime.
- `Events.mqh` and `DrawingAdapter.mqh` expose instance APIs and no longer
  define module-level global instances. Runtime injects engine dependencies
  into both adapters.
- `CLuxAlgoRuntime` coordinates initialization, reset, per-bar processing,
  drawing refresh, and deinitialization.
- `LuxAlgo.mq5` retains MT5 inputs, buffers, callback setup, and calculation
  range selection.
- Structure calculations currently use only the chart timeframe. The
  `TimeframeManager` creates context/labels; it does not perform MTF
  calculations.

## Target architecture

```text
MT5 callbacks and indicator buffers
                |
                v
        CLuxAlgoRuntime
         /      |       \
 Structure   Timeframe   Events
  Engine      Context   CEventEngine
                            |
                       Domain payload
         \                  /
          \                /
           Drawing Adapter
                 |
           DrawingEngine
```

`CLuxAlgoRuntime` owns and coordinates module instances. It must not implement
structure detection or drawing algorithms. `DrawingEngine` and `EventEngine`
remain independent of one another.

## Ownership and API

1. **Done:** `SLuxAlgoTimeframeState` groups the structure calculation state
   and its timeframe context. `LuxAlgoStructureEngineReset` resets calculation
   fields without clearing the timeframe context.
2. **Done:** Make `CLuxAlgoEvents` an ordinary instance with no global and
   inject its `CEventEngine` dependency from Runtime.
3. **Done:** Replace the global drawing engine/free-function wrapper with a
   `CLuxAlgoDrawingAdapter` that receives its `CDrawingEngine` dependency from
   Runtime.
4. **Done:** `CLuxAlgoRuntime` owns the state, both engine instances, Events
   facade, and Drawing adapter. Its lifecycle API covers:
   - `Initialize(symbol, timeframe, drawingPrefix)`
   - `Reset()`
   - `ProcessBar(...)` for structure processing and event/drawing coordination
   - `RefreshDrawing(...)`
   - `Deinitialize()`
5. **Done:** Keep a single persistent runtime instance at the indicator boundary for MT5
   callbacks. This is an explicit owner, not an attempt to eliminate every
   global. Indicator inputs and buffers remain at the boundary as required by
   the MT5 indicator API.

## Callback responsibilities

- `OnInit`: bind indicator buffers and initialize the runtime; propagate
  initialization failure as `INIT_FAILED`.
- `OnCalculate`: retain series setup and `prev_calculated`/range selection;
  delegate each bar's processing to the runtime and write returned bias values
  to indicator buffers.
- `OnDeinit`: delegate cleanup to the runtime.
- Full recalculation/reset must clear structure state, event history, and
  drawings through their owners, without reinitializing unrelated modules.

## Scope and compatibility

- Preserve current chart-timeframe calculations and existing indicator inputs,
  output buffers, event content, drawing names/styles, and present-only
  behavior.
- Do not add real MTF calculations in this refactor.
- Keep structure event IDs and generic EventEngine IDs distinct unless a
  separate design proves they can be unified without changing drawing identity
  or event-store behavior. Document and test their mapping.
- Keep `StructureEngine`, `Events`, `DrawingAdapter`, `EventEngine`, and
  `DrawingEngine` free of dependencies on the runtime or on one another beyond
  their explicit adapter/API boundaries.

## Implementation phases

1. **Structure State + Timeframe Context (done)**: combine the active
   timeframe's calculation state and context; eliminate duplicate timeframe
   state and preserve chart-timeframe behavior.
2. **Make adapters instance-owned (done)**: remove the Events and
   DrawingAdapter globals; expose class APIs without changing behavior.
3. **Add runtime ownership (done)**: introduce `CLuxAlgoRuntime`, move initialization,
   reset, per-bar orchestration, and cleanup out of the indicator callbacks.
4. **Simplify indicator entry point (done)**: retain only MT5 inputs, buffers, callback
   argument handling, range selection, and calls to the runtime.
5. **Update architecture documentation and MT5 sync (done)** as required by any new
   runtime headers.
6. **Validate** by compiling LuxAlgo and its unit test, then running focused
   tests for initialization failure, repeated reset, event/drawing cleanup,
   incremental versus full replay consistency, and two independent runtime
   instances.

## Acceptance criteria

- No module-level global Events or LuxAlgo DrawingAdapter singleton remains.
- Runtime constructs and injects EventEngine and DrawingEngine instances into
  adapters, then controls their lifecycle.
- One explicit runtime owner controls LuxAlgo module construction and lifecycle.
- Repeated reset is safe and returns the runtime to the same initial state.
- One runtime owns all LuxAlgo module instances for a loaded indicator.
- Independent MT5 indicator instances remain isolated and use distinct drawing
  prefixes. Do not create multiple runtime instances inside one MQL program
  until the shared DrawingEngine registry is scoped per engine instance.
- Existing chart-timeframe output and drawing behavior are preserved.
- Unit tests can instantiate runtime/modules locally without depending on
  indicator callbacks.
- LuxAlgo and its unit test compile with zero errors and warnings.
