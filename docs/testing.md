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
- DrawingManager đặt text label theo hướng trên/dưới và xóa chart object cũ ngoài
  lookback.
- Nến OHLC mơ hồ phải có marker riêng trên chart dù ngoài lookback hoặc tắt text labels.
