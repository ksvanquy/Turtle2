# Turtle Indicator for MetaTrader 5

Repo gồm các indicator MT5 Turtle, SMC và Mean Reversion. Indicator Turtle phát
hiện setup breakout, điểm vào/nhồi lệnh, exit và stop trên nến D1 đã đóng; không
tính lot theo vốn, xử lý trạng thái live hay mở/quản lý lệnh giao dịch thực.

## Cấu trúc

```text
Indicators/
  Turtle.mq5
  SMC.mq5
  MeanReversion.mq5
  CRT.mq5
Tests/
Scripts/
```

Turtle hiện được đóng gói trong một file độc lập:
[Turtle.mq5](./Indicators/Turtle.mq5).
SMC sử dụng kiến trúc single-file tương tự CRT: domain, pivot/break detector
và runtime đều nằm trong
[SMC.mq5](./Indicators/SMC.mq5).
MeanReversion cũng là indicator single-file tại
[MeanReversion.mq5](./Indicators/MeanReversion.mq5).
Các logic Turtle và vẽ biểu đồ cần thiết đều nằm trong `Turtle.mq5`.

## Đồng bộ code MT5

Chạy sync, biên dịch bốn file `.mq5` trong MetaEditor, rồi chọn `TradingSuite`
từ **Charts > Templates** để nạp cả bốn lên chart:

```powershell
.\Scripts\Sync-MT5.ps1
```

Hoặc theo dõi thay đổi:

```powershell
.\Scripts\Sync-MT5.ps1 -Watch
```