# Quy tắc cấu trúc LuxAlgo

LuxAlgo là indicator nhận diện market structure và hiển thị bias/event; nó
không tự xác định khối lượng, stop, target hoặc thực thi giao dịch.

## Swing và internal streams

- `InpSwingLength` mặc định là 50 nến; `InpInternalLength` mặc định là 5 nến.
- Mỗi stream duy trì các pivot high/low, trạng thái đã bị break và bias riêng.
- Break tăng được ghi nhận khi close vượt lên trên pivot high chưa bị break;
  break giảm xảy ra khi close xuống dưới pivot low chưa bị break.
- Internal stream bỏ qua mức pivot trùng với mức tương ứng của swing stream.
- Bias được giữ trong state cho tới khi có break ngược hướng.

## BOS và CHoCH

- Break cùng hướng với bias trước đó (hoặc khi chưa có bias) được phân loại
  `BOS`.
- Break ngược hướng bias trước đó được phân loại `CHoCH`.
- Mỗi pivot chỉ phát break một lần; event lưu loại stream, tag, bias, mức giá,
  thời gian pivot và thời gian break.
- `InpShowSwing` và `InpShowInternal` điều khiển hiển thị từng stream;
  `InpPresentOnly` giới hạn presentation, không đổi quy tắc nhận diện.

Đây là quy tắc của implementation hiện tại, không phải khẳng định tương đương
hoàn toàn với một sản phẩm hoặc bộ quy tắc bên ngoài. Tính toán chỉ dùng
timeframe biểu đồ; không có MTF calculation.
