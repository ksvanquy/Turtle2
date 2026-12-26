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

- `TurtleOHLCReplay.mqh`: cập nhật state theo thứ tự ưu tiên OHLC D1; ghi cờ
  giả định mà không rollback state. Nhận OHLC arrays và các mức D1 cố định, không
  truy cập symbol/timeframe hoặc gọi `CopyRates`.
- `VirtualTrade.mqh`: virtual System 1 dùng cùng thứ tự Stop/channel và gap-open.

## Adapter

- `IndicatorReplay.mqh`: gọi replay và chuyển kết quả thành presentation data; không
  gọi API chart hoặc thao tác buffer.
- `IndicatorH1Replay.mqh`: adapter duy nhất đọc H1 bằng `CopyRates`, kiểm tra
  khoảng thời gian và High/Low D1–H1; nếu H1 hợp lệ, truyền chuỗi OHLC arrays
  cho engine. Khi H1 tải muộn, indicator replay lại từ checkpoint trước ngày
  đang chờ.
- `IndicatorPresentation.mqh`: kiểu dữ liệu trung gian cho giá trị plot và ý định
  hiển thị nhãn.
- `IndicatorBuffers.mqh`: cấu hình plot và map presentation data vào indicator
  buffers. Indicator buffers là một cơ chế hiển thị riêng.
- `Include/MT5DrawingEngine/MT5DrawingEngine.mqh`: thư viện MQL5 generic,
  độc lập với Turtle, Indicator Presentation và indicator buffers. Dùng native
  Chart Objects; bản đầu hỗ trợ Text, Line, Rectangle và Arrow, cùng Registry,
  Layout, Lifecycle.
- `DrawingTypes.mqh`, `DrawingRegistry.mqh`, `DrawingManager.mqh`: adapter
  Turtle. Chuyển label
  presentation thành request generic, gắn tag cho Add labels và cấu hình prefix
  riêng; không chứa implementation Chart Object.
- Registry generic giữ key, request, trạng thái active/rendered và prune theo
  thời gian. Layout generic đặt Text, đo kích thước và tránh va chạm; các object
  hình học giữ tọa độ native. Lifecycle dùng cùng prefix để refresh, hide, prune
  và xóa object đã quản lý.
- ID nhãn sự kiện dùng timestamp cùng loại event và sequence, không dùng bar index.

## Risk

- `UnitSizing.mqh`: tính lot tham chiếu từ equity, rủi ro và tick/volume specs.

## Luồng chính

```text
Market -> Domain
Replay -> Domain + Market
IndicatorH1Replay -> CopyRates -> OHLC arrays -> Replay
IndicatorReplay -> Presentation Data
Presentation Data -> IndicatorBuffers -> Indicator plots
Presentation Data -> Turtle Drawing Adapter -> MT5DrawingEngine v1.0
MT5DrawingEngine -> Registry + Layout + Lifecycle
MT5DrawingEngine -> native Chart Objects
Indicator -> Adapter + Risk
```

Include public entry point bằng `<MT5DrawingEngine\MT5DrawingEngine.mqh>`.
Engine giữ phiên bản trong `MT5_DRAWING_ENGINE_VERSION`; không phụ thuộc Turtle
modules. `Scripts/Sync-MT5.ps1` đồng bộ package cùng indicator/includes vào
thư mục MQL5 của terminal.

Indicator entry point chỉ nối tham số chart với adapter. Không có broker, order,
execution-evidence hay M1-replay module.
