# Quy tắc cấu trúc Market Structure

Market Structure là indicator nhận diện cấu trúc thị trường và hiển thị
bias/event; nó không tự xác định khối lượng, stop, target hoặc thực thi giao dịch.

## Swing và internal streams

- `InpSwingLength` mặc định là 50 nến; `InpInternalLength` mặc định là 5 nến.
- Mỗi stream duy trì các pivot high/low, trạng thái đã bị break và bias riêng.
- Break tăng được ghi nhận khi close vượt lên trên pivot high chưa bị break;
  break giảm xảy ra khi close xuống dưới pivot low chưa bị break.
- Internal stream bỏ qua mức pivot trùng với mức tương ứng của swing stream.
- Bias được giữ trong state cho tới khi có break ngược hướng.
- `InpDisplayMode` chọn chế độ trình bày: `HISTORICAL` mặc định giữ các
  tín hiệu/zone trong lịch sử; `PRESENT` chỉ giữ các tín hiệu/zone mới nhất
  theo từng loại/stream.

## BOS và CHoCH

- Break cùng hướng với bias trước đó (hoặc khi chưa có bias) được phân loại
  `BOS`.
- Break ngược hướng bias trước đó được phân loại `CHoCH`.
- Mỗi pivot chỉ phát break một lần; event lưu loại stream, tag, bias, mức giá,
  thời gian pivot và thời gian break.
- `InpShowSwing` và `InpShowInternal` điều khiển hiển thị từng stream;
  `InpDisplayMode` giới hạn hoặc giữ presentation, không đổi quy tắc nhận diện.

## Equal Highs and Lows

- Một pivot stream riêng xác nhận swing highs/lows theo
  `InpEqualPivotLength` (mặc định 3 bar).
- Hai pivot high hoặc low liên tiếp được đánh dấu `EQH`/`EQL` khi chênh lệch
  giá nhỏ hơn ngưỡng `InpEqualThresholdAtr` nhân ATR(200) (mặc định 0.1,
  cùng cách tính ngưỡng với `SMC.pine`).
- `InpShowEqualHighLows` bật/tắt hiển thị. `PRESENT` chỉ giữ EQH và EQL
  mới nhất, với EQH đặt nhãn phía trên mức giá và EQL phía dưới mức giá.
  `HISTORICAL` giữ các tín hiệu đã xác nhận.
- `InpEqualFontSize` điều chỉnh kích thước chữ EQH/EQL.

Đây là quy tắc của implementation hiện tại, không phải khẳng định tương đương
hoàn toàn với một sản phẩm hoặc bộ quy tắc bên ngoài. Tính toán chỉ dùng
timeframe biểu đồ; không có MTF calculation.

## Fair Value Gap và Order Block

- Bullish FVG xác định khi low của nến mới nhất lớn hơn high của nến cách
  hai nến; Bearish FVG xác định khi high của nến mới nhất nhỏ hơn low của
  nến cách hai nến.
- Khi BOS/CHoCH xảy ra, bullish OB lấy nến có low thấp nhất từ pivot đến break;
  bearish OB lấy nến có high cao nhất trong cùng đoạn. Miền OB là high-low của
  nến đó.
- Internal OB được tạo từ BOS/CHoCH của internal stream
  (`InpInternalLength`, mặc định 5); Swing OB đến từ swing stream
  (`InpSwingLength`, mặc định 50). `InpShowOb` bật/tắt OB nói chung,
  `InpShowSwingOb` bật/tắt riêng Swing OB; số vùng được giới hạn riêng bởi
  `InpInternalObCount` và `InpSwingObCount`.
- FVG được chia thành hai rectangle tại midpoint, cùng màu fill/viền và kéo dài
  theo `InpFvgExtendBars` (mặc định 20 nến); FVG và OB không có nhãn chữ trên
  vùng.
- Opacity được mô phỏng bằng cách pha màu zone với màu nền chart (FVG 70%, OB
  80%).
- Vẽ tối đa số vùng gần nhất theo hai giới hạn trên.
- Bullish zone chỉ bị mitigated khi low xuyên xuống dưới đáy zone; bearish zone
  chỉ bị mitigated khi high xuyên lên trên đỉnh zone.
- `InpShowFvg`, `InpShowOb` điều khiển từng loại vùng.
