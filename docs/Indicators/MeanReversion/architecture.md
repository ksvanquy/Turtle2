# Kiến trúc Indicator MeanReversion

## Entry point và tính toán

- `Indicators/MeanReversion/MeanReversion_ZScore.mq5` hiện chứa toàn bộ logic;
  chưa có package `.mqh` riêng.
- `OnInit` kiểm tra `InpPeriod`/`InpEntryZ`, tạo ATR handle và cấu hình plots.
- `OnCalculate` tính SMA, độ lệch chuẩn và Z-score từ close; sử dụng ATR để
  đặt stop và xử lý lịch sử trade mô phỏng.
- Mảng buffers hiển thị mean, upper/lower bands và tín hiệu buy/sell.

## Presentation và lifecycle

- `InpShowBands` bật/tắt bands; tín hiệu buy/sell dùng indicator buffers.
- Marker buy/sell dùng tam giác Unicode tô màu đặc để phân biệt với mũi tên
  của Turtle; buffers tín hiệu vẫn được giữ làm dữ liệu indicator.
- `InpShowTradeLevels` bật/tắt các native chart objects cho Entry, SL và TP.
- `Comment` hiển thị trạng thái, số trade, win rate, profit factor, Net R và
  Max DD.
- `OnDeinit` release ATR handle, xóa objects theo prefix và xóa Comment.

```text
MT5 callbacks -> MeanReversion_ZScore
MeanReversion_ZScore -> SMA / standard deviation / Z-score
MeanReversion_ZScore -> ATR -> simulated entry/exit and R statistics
Buffers + optional chart objects + Comment -> chart
```

Indicator hiện tự quản lý calculation, simulation và drawing trong một file;
chưa dùng Runtime, DrawingEngine hoặc EventEngine.
