# Turtle Indicator for MetaTrader 5

Repo này chỉ giữ Indicator Turtle. Indicator mô phỏng trạng thái Turtle,
hiển thị kênh breakout, N, Unit, stop và tín hiệu, nhưng không mở hoặc quản lý
lệnh giao dịch thực.

## Cấu trúc

```text
Include/Turtle/
  Domain/
  Market/
  Replay/
  Adapter/
  Risk/
Indicators/Turtle/Turtle.mq5
Tests/
docs/
```

## Chạy Indicator

Chạy lệnh sau trong PowerShell từ thư mục repo để tự đồng bộ code sang MT5 mỗi giây:

```powershell
.\Scripts\Sync-MT5.ps1 -Watch
```

Giữ cửa sổ PowerShell này mở khi phát triển; nhấn `Ctrl+C` để dừng. Script đồng
bộ `Include\Turtle`, `Indicators\Turtle` và `Tests` vào thư mục MQL5 đã cài đặt.
Test được đặt trong `MQL5\Scripts\Turtle2Tests`; hãy compile và chạy script từ
thư mục này để dùng đúng bản mới nhất trong repo. Có thể chỉ đồng bộ một lần
bằng cách bỏ `-Watch`, hoặc chỉ định thư mục khác bằng
`-Mql5Path 'C:\duong-dan\MQL5'`. Sau khi sửa code, compile Indicator trong
MetaEditor rồi kéo lên chart. Luật gốc Turtle được thiết kế cho khung D1.

## Tham số chính

- `InpSystem`: chọn SYSTEM_1 hoặc SYSTEM_2.
- `InpRiskPercent`: tính khối lượng tham chiếu cho 1 Unit theo biến động `1N`.
- `InpAlerts`, `InpShowLabels`, `InpShowAddLabels`: điều khiển cảnh báo và nhãn.
- `InpLabelLookback`: giới hạn số nến lịch sử dùng để vẽ nhãn; `0` hiển thị toàn bộ.
Indicator chỉ chạy replay OHLC-only. Các tín hiệu và fill thứ tự không được
xác nhận từ dữ liệu nến. Trên một nến có nhiều mức giá được chạm, trình tự
thực tế có thể khác mô phỏng.

## Kiểm thử

Các script trong `Tests\Unit` và `Tests\Scenarios` kiểm thử module và replay
liên quan đến Indicator. Compile từng script trong MetaEditor và chạy từ Navigator.