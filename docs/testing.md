# Kiểm thử Indicator

## Unit tests

Chạy từng script trong `Tests\Unit` từ MetaEditor:

- `TestTurtleN.mq5`
- `TestDonchian.mq5`
- `TestUnitSizing.mq5`
- `TestTurtleRules.mq5`
- `TestTurtleState.mq5`
- `TestVirtualTrade.mq5`
- `TestIndicatorReplay.mq5`
- `TestIndicatorBuffers.mq5`
- `TestDrawingManager.mq5`

## Scenario tests

Chạy từng script trong `Tests\Scenarios`:

- `TestOHLCReplay.mq5`

## Tiêu chí đạt

- Script xuất `PASS` cho từng test và tổng kết không có `FAIL`.
- Indicator compile thành công trong MetaEditor.
- Indicator được coi là visualization OHLC-only, không phải execution được xác nhận.
- Scenario replay kiểm tra nhiều Add trong một nến, bỏ qua nến mơ hồ theo mặc
  định và tiếp tục tìm setup; chế độ pause vẫn được kiểm tra riêng.
- Indicator buffers map presentation data vào các plot marker riêng.
- DrawingRegistry cập nhật duy nhất theo key và prune nhãn theo lookback.
- DrawingLayout đặt label theo hướng trên/dưới mà không gọi API chart objects.
- Placement không hợp lệ bị ẩn; collision detector không chấp nhận box còn giao nhau.
- DrawingObject là module duy nhất tạo, cập nhật và xóa chart objects.
- Tắt labels xóa chart objects nhưng giữ registry; bật lại đánh dấu cần layout lại.
- Event label key đổi theo timestamp và sequence, không phụ thuộc bar index.
- Nến OHLC mơ hồ phải có marker riêng trên chart dù ngoài lookback hoặc tắt text labels.
