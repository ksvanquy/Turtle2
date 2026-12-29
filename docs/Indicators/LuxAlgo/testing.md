# Kiểm thử Indicator LuxAlgo

## Chuẩn bị

Chạy `Scripts\Sync-MT5.ps1` để đồng bộ tests mới nhất, sau đó compile và chạy
`MQL5\Scripts\Turtle2Tests\Unit\LuxAlgo\TestLuxAlgoStructure.mq5` trong
MetaEditor/MT5.

## Phạm vi test hiện có

- `TC401`: cập nhật pivot low đã xác nhận.
- `TC402`: phát hiện break và chuyển trend thành CHoCH.
- `TC403`: lưu event, query theo timeframe/type/tag/bias và thống kê.
- `TC404`: khởi tạo timeframe context.
- `TC405`: vòng đời shared event.
- `TC406`: EventEngine nhận source/type tổng quát.
- `TC407`: reset structure state nhưng bảo toàn timeframe context.

Compile thêm `Indicators\LuxAlgo\LuxAlgo.mq5` để kiểm tra indicator entry point.
Test script tự in kết quả `PASS`/`FAIL`; cần chạy script để xác nhận kết quả.

## Chưa được bao phủ

Runtime lifecycle, nhiều runtime độc lập, consistency giữa tính lại đầy đủ và
tính tăng dần, cùng cleanup drawing khi reset/deinitialize chưa có test runtime
riêng. Không xem compile thành công là bằng chứng các scenario này đã chạy đạt.
