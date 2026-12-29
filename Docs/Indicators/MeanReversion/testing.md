# Kiểm thử Indicator MeanReversion

Hiện chưa có unit hoặc scenario test chuyên biệt cho
`MeanReversion_ZScore.mq5`. Compile thành công chỉ kiểm tra cú pháp và liên kết,
không xác nhận kết quả mô phỏng.

## Kiểm tra thủ công

1. Compile `Indicators\MeanReversion\MeanReversion_ZScore.mq5` trong MetaEditor.
2. Xác nhận tham số không hợp lệ (`InpPeriod < 2` hoặc `InpEntryZ <= 0`) bị từ
   chối; kiểm tra chart có đủ warm-up bars và ATR data.
3. Dùng dữ liệu có thể kiểm tra thủ công để xác nhận tín hiệu chỉ phát khi
   Z-score quay lại qua ngưỡng và vẫn nằm giữa ngưỡng với zero.
4. Xác nhận Entry dùng Open của bar sau tín hiệu, RR phải đạt `InpMinRR`, và
   bar chạm cả stop/target được xử lý theo ưu tiên stop.
5. Kiểm tra thoát theo `InpMaxBars`, spread cho LONG/SHORT, plots tùy chọn và
   việc xóa chart objects khi indicator bị gỡ.
6. Xác nhận plot Buy/Sell hiển thị mũi tên xanh/đỏ và vẫn còn khi thêm/gỡ
   indicator khác trên cùng chart.

Đây là checklist thủ công, không phải test tự động đã chạy. Khi thêm test tự
động, đặt cùng test trong `Tests\Unit\MeanReversion` và cập nhật tài liệu này.
