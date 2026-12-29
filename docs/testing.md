# Kiểm thử Indicator

## Chuẩn bị

Chạy `Scripts\Sync-MT5.ps1` để chép tests mới nhất vào
`MQL5\Scripts\Turtle2Tests`. Luôn compile và chạy scripts từ thư mục này trong
MetaEditor/MT5; không chạy bản sao tests cũ ở thư mục khác.

## Unit tests

Chạy từng script trong `MQL5\Scripts\Turtle2Tests\Unit`:

- `TestTurtleN.mq5`
- `TestDonchian.mq5`
- `TestUnitSizing.mq5`
- `TestTurtleRules.mq5`
- `TestTurtleState.mq5`
- `TestVirtualTrade.mq5`
- `TestIndicatorReplay.mq5`
- `TestIndicatorH1Replay.mq5`
- `TestIndicatorM1Replay.mq5`
- `TestIndicatorBuffers.mq5`
- `TestDrawingManager.mq5`
- `DrawingEngine\TestDrawingEngine.mq5`
- `LuxAlgo\TestLuxAlgoStructure.mq5`

## Scenario tests

Chạy từng script trong `MQL5\Scripts\Turtle2Tests\Scenarios`:

- `TestOHLCReplay.mq5`

## Tiêu chí đạt

- Script xuất `PASS` cho từng test và tổng kết không có `FAIL`.
- Indicator compile thành công trong MetaEditor.
- Indicator là visualization D1 OHLC với H1/M1 refinement tùy dữ liệu, không
  phải execution được xác nhận.
- Scenario replay kiểm tra quy tắc OHLC 1–7 cho cả LONG và SHORT; nến giả định
  vẫn cập nhật state và events, không còn chế độ pause.
- Sau Stop từng phần, Add được phép trở lại ở nến sau nếu vị thế còn dưới 4 Unit;
  TC311/TC312 kiểm tra cả LONG và SHORT.
- Sizing Unit dùng ngân sách biến động `1N`; stop ban đầu `2N` tương ứng mức lỗ
  lý thuyết xấp xỉ gấp đôi `InpRiskPercent`. `TestUnitSizing` kiểm tra công thức,
  tick specs và giới hạn volume.
- H1/M1 refinement kiểm tra duyệt từng nến con với mức D1 cố định, chấp nhận
  lệch cực trị tối đa một tick và fallback khi cực trị gộp không khớp.
- Indicator buffers map presentation data vào các plot marker riêng.
- Exit Stop hiển thị dấu × đỏ cùng nhãn STOP 2N; tooltip gộp các exit cùng nến,
  giá và loại, nhưng giữ nguyên event count và buffer theo từng exit.
- DrawingRegistry cập nhật duy nhất theo key và prune nhãn theo lookback.
- DrawingLayout đặt label theo hướng trên/dưới mà không gọi API chart objects.
- Placement không hợp lệ bị ẩn; collision detector không chấp nhận box còn giao nhau.
- `DrawingEngine` không phụ thuộc Turtle và quản lý native Text, Line,
  Rectangle, Arrow cùng Registry/Layout/Lifecycle.
- Public `CDrawingEngine` facade khởi tạo bằng prefix, render request generic
  và clear object qua API độc lập; TC313/TC314 kiểm tra luồng này.
- LuxAlgo tests verify timeframe context, pivot confirmation, break/trend
  classification, and event storage filtering/statistics (TC401-TC404).
- `DrawingEngine\Objects\DrawingObject.mqh` là lớp duy nhất gọi API
  Chart Objects; Turtle adapter chỉ chuyển presentation sang request generic.
- Smoke tests tạo/xóa native Line, Rectangle và Arrow bên cạnh Text upsert hiện có.
- Tắt labels xóa chart objects nhưng giữ registry; bật lại đánh dấu cần layout lại.
- Event label key đổi theo timestamp và sequence, không phụ thuộc bar index.
- Nến còn giả định phải có marker riêng trên chart dù ngoài lookback hoặc tắt text labels.
