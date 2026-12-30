# Kiểm thử Indicator CRT

## Unit tests

Test script: `Tests/Unit/CRT_UnitTests.mq5`.

Để compile trong MT5, đặt các file theo cấu trúc:

```text
MQL5/
  Indicators/CRT/CRT.mq5
  Scripts/Turtle2Tests/Unit/CRT_UnitTests.mq5
```

Script include indicator bằng đường dẫn tương đối
`..\..\..\Indicators\CRT\CRT.mq5`. Compile và chạy `CRT_UnitTests.mq5` trong
MetaEditor/MT5. Kết quả phải có `PASS` cho từng assertion và tổng kết
`0 failed`.

Unit tests hiện bao phủ:

- expiration trước/đúng boundary, điều kiện after-C2 và giữ nguyên CISD/TP1/TP2;
- expiration ưu tiên trên bar đồng thời chạm invalidation/target;
- chuyển trạng thái CISD → TP1 → TP2;
- fake dependencies, scan, eval/draw quota và `hide_finished`;
- input defaults và truyền display/CISD/bias filters vào Runtime;
- năm CISD setup filter modes, membership từng mode và invariance của accepted,
  evaluated, LTF loads, hidden khi đổi mode;
- tắt đường LTF không làm thay đổi evaluation/draw quota;
- CISD filter không làm thay đổi evaluation quota;
- bias DOWN loại bullish draws mà không dừng evaluation.

Test dùng fake provider/drawing; nó không xác nhận native chart rendering hoặc
vị trí text thực tế.

## Kiểm tra thủ công trên chart

1. Compile `Indicators\CRT\CRT.mq5` trong MetaEditor.
2. Gắn indicator lên chart có period khớp HTF hoặc LTF đã chọn; chart period
   khác các timeframe đó không chạy scan/draw loop.
3. Kiểm tra Journal: `accepted`, `evaluated` và `drawn` phản ánh lần scan;
   các filter hiển thị có thể khiến `drawn` nhỏ hơn `evaluated`.
4. Trên LTF, bật/tắt riêng C1H/C1L/EQ. Bật `InpShowLevelLabels` để kiểm tra nhãn
   `C1H`, `C1L`, `EQ / TP1` và tag TP2. `InpShowLabels` cũng cần bật.
5. Chọn từng `InpBiasFilter` (UP, DOWN, COMBINE) và CISD Setup Filter
   (`CISD_SETUP_WITH_CISD`, `CISD_SETUP_VALID`, `CISD_SETUP_EXPIRED`,
    `CISD_SETUP_INVALID`, `CISD_SETUP_COMBINE`). Xác nhận từng mode chỉ thay
   pattern được vẽ, không thay accepted/evaluated, LTF loads hoặc lifecycle;
   `InpHideFinished` vẫn áp dụng.
6. Giữ `InpEnableDebugLog=true`; nếu mode không cho kết quả như mong đợi, gửi
   Journal line `CISD setup filter` có `mode`, `valid`, `confirmed_cisd`,
   `expired`, `invalid` và `matches`.
7. Kiểm tra CISD line/label, SL, trạng thái TP/invalid/expired và
   `InpHideFinished`.
8. Xác nhận không có log `[CRT MVP] ObjectCreate failed` khi adapter tạo line
   và text trên chart.

Compile thành công không thay thế các kiểm tra hiển thị trên chart. Unit test
cũng không mô phỏng lỗi native chart object.

