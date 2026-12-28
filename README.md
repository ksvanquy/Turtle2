# Turtle Indicator for MetaTrader 5

Repo gồm Indicator Turtle và Mean Reversion EA. Indicator mô phỏng trạng thái
Turtle, hiển thị kênh breakout, N, Unit, stop và tín hiệu, nhưng không mở hoặc
quản lý lệnh giao dịch thực.

## Cấu trúc

```text
Include/Turtle/
  Domain/
  Market/
  Replay/
  Adapter/
  Risk/
Experts/MeanReversion_EA.mq5
Indicators/Turtle/Turtle.mq5
Tests/
Docs/mean-reversion-ea.md
```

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

## Mean Reversion EA

Xem [tài liệu Mean Reversion EA](Docs/mean-reversion-ea.md) để biết chiến lược,
tham số và cách backtest.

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