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

- `TurtleOHLCReplay.mqh`: cập nhật Turtle state từ OHLC; giữ các event Add/Exit
  riêng, đánh dấu nến mơ hồ và mặc định bỏ qua nến đó. Có thể bật cấu hình để
  dừng replay tại nến mơ hồ.
- `VirtualTrade.mqh`: bộ lọc virtual System 1.

## Adapter

- `IndicatorReplay.mqh`: gọi replay và chuyển kết quả thành presentation data; không
  gọi API chart hoặc thao tác buffer.
- `IndicatorPresentation.mqh`: kiểu dữ liệu trung gian cho giá trị plot và ý định
  hiển thị nhãn.
- `IndicatorBuffers.mqh`: cấu hình plot và map presentation data vào indicator
  buffers. Indicator buffers là một cơ chế hiển thị riêng.
- `DrawingTypes.mqh`: kiểu nhãn và placement dùng chung giữa Registry và Layout.
- `DrawingRegistry.mqh`: giữ danh sách nhãn, key, trạng thái cập nhật và prune
  theo thời gian.
- `DrawingObject.mqh`: tạo, cập nhật và xóa chart objects.
- `DrawingLayout.mqh`: tính tọa độ, kích thước, placement hợp lệ và tránh va
  chạm; không thao tác chart objects.
- `DrawingManager.mqh`: điều phối Registry, Layout và Object để quản lý vòng đời
  nhãn và đồng bộ khi bật/tắt labels. Placement không hợp lệ sẽ không được vẽ;
  Registry giữ dữ liệu để layout lại khi chart đổi. Chart objects là cơ chế hiển
  thị riêng, không dùng indicator buffers để quản lý vòng đời.
- ID nhãn sự kiện dùng timestamp cùng loại event và sequence, không dùng bar index.

## Risk

- `UnitSizing.mqh`: tính lot tham chiếu từ equity, rủi ro và tick/volume specs.

## Luồng chính

```text
Market -> Domain
Replay -> Domain + Market
IndicatorReplay -> Presentation Data
Presentation Data -> IndicatorBuffers -> Indicator plots
Presentation Data -> DrawingManager -> DrawingRegistry
DrawingManager -> DrawingLayout -> DrawingObject -> Chart Objects
Indicator -> Adapter + Risk
```

Indicator entry point chỉ nối tham số chart với adapter. Không có broker, order,
execution-evidence hay M1-replay module.
