# Luật chiến lược MeanReversion Z-Score

Tài liệu mô tả mô phỏng hiện tại trong `MeanReversion_ZScore.mq5`. Indicator
không gửi hoặc quản lý lệnh broker.

## Tín hiệu

- Mean là SMA của close trong `InpPeriod`; độ lệch chuẩn dùng cùng cửa sổ.
- Z-score được tính từ close và mean/deviation; mặc định
  `InpPeriod=50`, `InpEntryZ=2.0`.
- LONG: Z-score bar tín hiệu đi từ `<= -InpEntryZ` lên trên ngưỡng âm nhưng
  vẫn dưới zero.
- SHORT: Z-score đi từ `>= InpEntryZ` xuống dưới ngưỡng dương nhưng vẫn trên
  zero.
- Tín hiệu chỉ dùng bar đã đóng; entry mô phỏng ở Open của bar kế tiếp.

## Entry, stop và target

- Stop nằm ngoài cực trị của bar tín hiệu và bar liền trước, cộng khoảng đệm
  `InpSLATR * ATR`; mặc định ATR period 14, đệm 0.5 ATR.
- Target là mean của bar tín hiệu.
- Chỉ nhận trade khi risk dương và reward/risk đạt tối thiểu `InpMinRR`
  (mặc định 0.8).
- Spread được tính vào giá mô phỏng theo hướng giao dịch.

## Exit và thống kê

- Stop được ưu tiên nếu cùng một bar chạm cả stop và target.
- Nếu chưa thoát, đóng tại close khi thời gian giữ đạt `InpMaxBars` (mặc định
  40 bar).
- Hiển thị lịch sử giới hạn bởi `InpHistory` (mặc định 5000 bar).
- Kết quả được tổng hợp theo R, win rate, profit factor và max drawdown; đây
  là thống kê của mô phỏng indicator, không phải kết quả khớp lệnh thực tế.
