# Kiến trúc Indicator

## Domain

- `TurtleTypes.mqh`: tham số và enum hệ thống.
- `TurtleRules.mqh`: độ dài kênh, Failsafe và giới hạn Unit.
- `TurtleState.mqh`: trạng thái mô phỏng và kết quả nến.

## Market data calculations

- `Donchian.mqh`: kênh Entry/Exit.
- `TurtleN.mqh`: True Range và N Wilder 20 nến.

Các module này tính giá trị thuần từ OHLC, không truy cập chart hoặc symbol.

## Replay

- `TurtleReplayTypes.mqh`: kiểu signal breakout và Add dùng trong replay.
- `TurtleReplaySignals.mqh`: predicates và resolver thuần cho breakout, Stop,
  channel, Add và Entry.
- `TurtlePositionReplay.mqh`: mutator cho Entry, Add, Stop và Exit của vị thế thật.
- `TurtleOHLCReplay.mqh`: điều phối một nến theo thứ tự ưu tiên OHLC D1, kết hợp
  position thật và virtual trade; ghi cờ giả định mà không rollback state.
  Nhận OHLC arrays và các mức D1 cố định, không truy cập symbol/timeframe hoặc
  gọi `CopyRates`.
- `TurtleIntrabarReplay.mqh`: lọc MqlRates trong ngày D1, xác minh High/Low
  gộp so với D1, replay từng nến con và gộp events vào nến ngày.
- `VirtualTrade.mqh`: virtual System 1 dùng cùng thứ tự Stop/channel và gap-open.

## Adapter

- `IndicatorReplay.mqh`: gọi replay và chuyển kết quả thành presentation data; không
  gọi API chart hoặc thao tác buffer.
- `IndicatorIntrabarReplay.mqh`: kiểm tra đồng bộ series và đọc H1/M1 bằng
  `CopyRates` theo timeframe được truyền vào; chuyển rates cho replay logic.
  Khi series cần thiết tải muộn, indicator replay lại từ checkpoint trước ngày
  đang chờ.
- `IndicatorReplayController.mqh`: giữ state/checkpoint, điều phối replay D1
  cùng refinement H1/M1 và tìm lại bar cần replay khi series tải muộn. Khi
  replay lại, chỉ bỏ pending từ bar bắt đầu replay trở đi; replay sẽ đăng ký lại
  các ngày vẫn còn chờ dữ liệu.
- `IndicatorStatus.mqh`: tạo nhãn live, cập nhật Comment và phát alert; sizing
  lot hiển thị dùng `UnitSizing.mqh`.
- `IndicatorPresentation.mqh`: kiểu dữ liệu trung gian cho giá trị plot và ý định
  hiển thị nhãn.
- `IndicatorBuffers.mqh`: bind indicator buffers, cấu hình plot và map
  presentation data vào buffers. Indicator buffers là một cơ chế hiển thị riêng.

## Drawing Engine

- Public entry point: `Include/DrawingEngine/DrawingEngine.mqh`.
- Phiên bản hiện tại là `1.0.0`, khai báo trong `Core/DrawingConfig.mqh`.
- Thư viện độc lập với Turtle, Indicator Presentation và indicator buffers; dùng
  MQL5 native Chart Objects, hỗ trợ Text, Line, Rectangle và Arrow.
- `Core/DrawingRegistry.mqh`: quản lý key, request, trạng thái active/rendered,
  cập nhật và truy vấn các object đã đăng ký.
- `Objects/DrawingObject.mqh`: nơi duy nhất trong engine tạo, cập nhật và xóa
  native Chart Objects.
- `Layout/DrawingLayout.mqh`: chuyển vị trí Text qua tọa độ chart, đo text và
  tránh va chạm; Line, Rectangle và Arrow giữ tọa độ thời gian/giá native.
- `Lifecycle/DrawingLifecycle.mqh`: điều phối refresh, hide, remove, prune và
  clear theo registry cùng object prefix.
- `CDrawingEngine`: facade công khai để khởi tạo một engine với prefix riêng,
  upsert request và gọi refresh/remove/prune/clear mà không phụ thuộc Turtle.
  Mỗi Indicator dùng một facade và prefix riêng; registry có phạm vi trong từng
  Indicator. API cấp thấp vẫn có thể dùng trực tiếp khi cần.

## Turtle drawing adapter

- `DrawingTypes.mqh`: dữ liệu nhãn Turtle và cấu hình prefix/font riêng.
- `DrawingRegistry.mqh`: chuyển nhãn presentation thành request generic, gắn tag
  cho Add labels và cung cấp snapshot nhãn cho adapter.
- `DrawingManager.mqh`: áp dụng tùy chọn hiển thị Turtle rồi ủy quyền layout và
  vòng đời object cho Drawing Engine.
- Không còn `DrawingObject.mqh` hay `DrawingLayout.mqh` wrapper trong Turtle;
  logic generic chỉ nằm trong thư viện dùng chung.
- Event label ID dùng timestamp cùng loại event và sequence, không dùng bar index.

## EventEngine shared event module

- `EventEngine/EventEngine.mqh`: facade `CEventEngine` composition of the generic
  factory, ID generator, store, dispatcher and lifecycle components.
- Each indicator owns its own engine instance. The header has no indicator
  callbacks, global event instances or domain-specific event creation logic.
- Event sources and types are supplied by the caller; domain-specific payloads
  stay in the corresponding adapter.

## LuxAlgo structure modules

- `Domain/StructureTypes.mqh`: định nghĩa stream, break, timeframe context,
  structure event, filter và thống kê. `SLuxAlgoTimeframeState` đóng gói
  `SLuxAlgoEngineState` cùng context; engine state không lưu bản sao timeframe.
- `Structure/PivotDetector.mqh`: phát hiện Swing High/Low, không phụ thuộc chart hay
  event storage.
- `Structure/BreakDetector.mqh`: phát hiện break từ pivot state và close.
- `Structure/TrendClassifier.mqh`: chỉ phân loại chuyển trạng thái thành BOS hoặc CHoCH.
- `Structure/StructureEngine.mqh`: điều phối PivotDetector, BreakDetector,
  TrendClassifier và tạo structure event qua EventRecorder; reset calculation
  state nhưng giữ nguyên timeframe context.
- `Adapter/TimeframeManager.mqh`: tạo context/label timeframe. Hiện tại giữ nguyên
  hành vi tính trên timeframe của chart; không tự thêm timeframe MTF.
- `Events/EventRecorder.mqh`: chuyển break thành structure event, sau đó map
  payload thành event tổng quát qua `CEventEngine`.
- `Events/EventStore.mqh`: dùng `CEventEngine` làm history, lifecycle và
  dispatch backend, đồng thời lưu payload structure để query theo timeframe,
  loại, tag, bias và thống kê.
- `Events/Events.mqh`: facade LuxAlgo ghi và truy vấn event; payload riêng
  không được đưa vào EventEngine; Runtime inject `CEventEngine` vào facade.
- `Adapter/DrawingAdapter.mqh`: class adapter chuyển event thành request cho
  `DrawingEngine`; Runtime inject engine instance, adapter không tự tạo
  singleton hoặc tính cấu trúc.
- `Runtime/LuxAlgoRuntime.mqh`: `CLuxAlgoRuntime` sở hữu timeframe state,
  `CEventEngine`, `CDrawingEngine`, Events và DrawingAdapter; inject hai engine
  vào adapter rồi điều phối initialize, reset, xử lý từng bar, refresh và
  deinitialize.
- `LuxAlgo.mq5` giữ callback MT5, inputs, buffers và chọn range; gọi Runtime
  để xử lý các bar.

Các module dùng chung kiểu dữ liệu từ Domain theo một chiều. EventStore và
DrawingAdapter không phụ thuộc lẫn nhau; `Events` chỉ phụ thuộc các component
generic của EventEngine và không phụ thuộc StructureEngine. Runtime phụ thuộc
các module để điều phối, các module không phụ thuộc ngược lại vào Runtime.

```text
LuxAlgo callbacks -> range selection -> CLuxAlgoRuntime
CLuxAlgoRuntime -> CEventEngine + CDrawingEngine
CLuxAlgoRuntime -> TimeframeManager -> SLuxAlgoTimeframeState -> StructureEngine
StructureEngine -> PivotDetector + BreakDetector + TrendClassifier
StructureEngine -> EventRecorder -> StructureEvent -> Events
Events -> CEventEngine -> factory + store + lifecycle + dispatcher
StructureEvent -> DrawingAdapter -> CDrawingEngine -> Chart Objects
```

Indicator khác có thể dùng thư viện qua
`#include <DrawingEngine\DrawingEngine.mqh>`, tạo một
`CDrawingEngine`, khởi tạo bằng prefix riêng rồi gửi `MT5DrawingRequest`.
Prefix cần phân biệt với các Indicator/EA khác đang vẽ trên cùng chart.

## Risk

- `UnitSizing.mqh`: tính lot tham chiếu từ ngân sách biến động `1N` trên equity
  cùng tick/volume specs; stop ban đầu `2N` không phải mẫu số sizing.

## Luồng chính

```text
Market -> Domain
Replay -> Domain + Market
TurtleIndicatorIntrabarReplay(timeframe)
  -> CopyRates -> TurtleIntrabarReplayRates -> TurtleOHLCReplay
H1 replay -> M1 replay when unavailable or still assumed
IndicatorReplayController -> replay checkpoints and pending refinement
IndicatorReplay -> Presentation Data
Presentation Data -> IndicatorBuffers -> Indicator plots
Presentation Data -> Turtle Drawing Adapter -> DrawingEngine v1.0
IndicatorStatus -> live labels + Comment + alerts
DrawingEngine -> Registry + Layout + Lifecycle
DrawingEngine -> native Chart Objects
Indicator -> Adapter + Risk
```

Include public entry point bằng `<DrawingEngine\DrawingEngine.mqh>`.
`Scripts/Sync-MT5.ps1` đồng bộ các package root `Include/DataEngine`,
`Include/DrawingEngine`, `Include/EventEngine`, `Include/TimeframeEngine`,
module LuxAlgo và indicator/includes vào thư mục MQL5;
script cũng dọn các wrapper Turtle đã loại bỏ khỏi source.

`Turtle.mq5` giữ callback MT5 và điều phối lượt tính; replay/checkpoint, hiển thị
trạng thái và bind/map indicator buffers nằm trong các module tương ứng.
Indicator không có broker, order hay execution-evidence; M1 chỉ refine thứ tự
OHLC lịch sử của các nến D1 đang có giả định.
