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

- `IndicatorRenderer.mqh`: buffer, plot và nhãn chart.
- `IndicatorReplay.mqh`: điều phối dữ liệu chart, gọi replay và map kết quả sang buffers.

## Risk

- `UnitSizing.mqh`: tính lot tham chiếu từ equity, rủi ro và tick/volume specs.

## Luồng chính

```text
Market -> Domain
Replay -> Domain + Market
Adapter -> Replay + Market + chart API
Indicator -> Adapter + Risk
```

Indicator entry point chỉ nối tham số chart với adapter. Không có broker, order,
execution-evidence hay M1-replay module.
