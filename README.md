# Turtle Indicator for MetaTrader 5

Repo gồm các MT5 indicator Turtle, LuxAlgo và Mean Reversion. Indicator Turtle
mô phỏng trạng thái, hiển thị kênh breakout, N, Unit, stop và tín hiệu, nhưng
không mở hoặc quản lý lệnh giao dịch thực.

## Cấu trúc

```text
Include/Turtle/
  Domain/
  Market/
  Replay/
  Adapter/
  Risk/
Include/DataEngine/
  Cache/
  Core/
  Domain/
  Provider/
  Series/
Include/TimeframeEngine/
  Core/
  Detection/
  Domain/
  Synchronization/
Include/DrawingEngine/
  Core/
  Layout/
  Lifecycle/
  Objects/
Include/EventEngine/
  EventEngine.mqh
  Core/
  Dispatch/
  Domain/
  Lifecycle/
  Store/
Include/LuxAlgo/
  Adapter/
    DrawingAdapter.mqh
    TimeframeManager.mqh
  Domain/
  Events/
    EventRecorder.mqh
    EventStore.mqh
    Events.mqh
  Runtime/
    LuxAlgoRuntime.mqh
  Structure/
    PivotDetector.mqh
    StructureEngine.mqh
    BreakDetector.mqh
    TrendClassifier.mqh
Indicators/Turtle/Turtle.mq5
Indicators/LuxAlgo/LuxAlgo.mq5
Indicators/MeanReversion/MeanReversion_ZScore.mq5
Tests/
Docs/Indicators/
  Turtle/
    architecture.md
    testing.md
    strategy-rules.md
  LuxAlgo/
    architecture.md
    testing.md
    strategy-rules.md
  MeanReversion/
    architecture.md
    testing.md
    strategy-rules.md
```

`Include/DrawingEngine/DrawingEngine.mqh` là thư viện `.mqh` dùng chung,
độc lập với Turtle. Indicator dùng public header này, khởi tạo một
`CDrawingEngine` bằng object prefix riêng, rồi gửi các `MT5DrawingRequest`;
xem [kiến trúc theo indicator](Docs/architecture.md) để biết các module và API.
`Include/EventEngine/EventEngine.mqh` cung cấp facade `CEventEngine` độc lập
với indicator và domain cụ thể; mỗi indicator tạo instance riêng, không cần
callback `OnInit()` do thư viện định nghĩa.
LuxAlgo tách Structure, Events, Runtime và Adapter trong `Include/LuxAlgo`.
`CLuxAlgoRuntime` sở hữu state, khởi tạo `CEventEngine`/`CDrawingEngine` và
inject chúng vào các adapter; Events giữ payload structure riêng. Các module
không gọi trực tiếp Chart Objects.

## Đồng bộ code MT5

Chạy lệnh sau trong PowerShell từ thư mục repo để tự đồng bộ code sang MT5 mỗi giây:

```powershell
.\Scripts\Sync-MT5.ps1 -Watch
```

Giữ cửa sổ PowerShell này mở khi phát triển; nhấn `Ctrl+C` để dừng. Script đồng
bộ `Experts`, `Include`, `Indicators\Turtle`, `Indicators\LuxAlgo`,
`Indicators\MeanReversion` và `Tests` vào thư mục MQL5 đã cài đặt. Test được đặt
trong `MQL5\Scripts\Turtle2Tests`; hãy compile và chạy script từ thư mục này để
dùng đúng bản mới nhất trong repo. Có thể chỉ đồng bộ một lần bằng cách bỏ
`-Watch`, hoặc chỉ định thư mục khác bằng
`-Mql5Path 'C:\duong-dan\MQL5'`. Sau khi sửa EA hoặc Indicator, compile file
`.mq5` tương ứng trong MetaEditor để cập nhật `.ex5`; sau đó refresh EA trong
Navigator/Strategy Tester. Luật gốc Turtle được thiết kế cho khung D1.

## Tài liệu theo indicator

- [Turtle](Docs/Indicators/Turtle/architecture.md):
  [kiến trúc](Docs/Indicators/Turtle/architecture.md),
  [kiểm thử](Docs/Indicators/Turtle/testing.md),
  [chiến lược](Docs/Indicators/Turtle/strategy-rules.md).
- [LuxAlgo](Docs/Indicators/LuxAlgo/architecture.md):
  [kiến trúc](Docs/Indicators/LuxAlgo/architecture.md),
  [kiểm thử](Docs/Indicators/LuxAlgo/testing.md),
  [quy tắc cấu trúc](Docs/Indicators/LuxAlgo/strategy-rules.md).
- [MeanReversion](Docs/Indicators/MeanReversion/architecture.md):
  [kiến trúc](Docs/Indicators/MeanReversion/architecture.md),
  [kiểm thử](Docs/Indicators/MeanReversion/testing.md),
  [chiến lược](Docs/Indicators/MeanReversion/strategy-rules.md).

## Tham số chính của Indicator Turtle

- `InpSystem`: chọn SYSTEM_1 hoặc SYSTEM_2.
- `InpRiskPercent`: tính khối lượng tham chiếu cho 1 Unit theo biến động `1N`.
- `InpShowHigh`, `InpShowLow`, `InpShowExit`, `InpShowStopLoss`: bật/tắt các
  đường High, Low, Exit và Stop loss; mặc định đều tắt.
- `InpAlerts`, `InpShowLabels`, `InpShowAddLabels`: điều khiển cảnh báo và nhãn.
- `InpLabelLookback`: giới hạn số nến lịch sử dùng để vẽ nhãn; `0` hiển thị toàn bộ.
Indicator chỉ chạy replay OHLC-only. Các tín hiệu và fill thứ tự không được
xác nhận từ dữ liệu nến. Trên một nến có nhiều mức giá được chạm, trình tự
thực tế có thể khác mô phỏng.

## Kiểm thử

Các script trong `Tests\Unit` và `Tests\Scenarios` kiểm thử module và replay
liên quan đến Indicator. Compile từng script trong MetaEditor và chạy từ Navigator.