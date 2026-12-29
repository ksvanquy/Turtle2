# Kiến trúc Indicator Market Structure

## Entry point

- `Indicators/LuxAlgo/LuxAlgo.mq5` (legacy path; hiển thị trong terminal là
  `Market Structure`) giữ inputs, buffers, callback MT5 và chọn khoảng bar cần
  tính.
- `CLuxAlgoRuntime` điều phối xử lý bar và refresh drawing; indicator không tự
  khởi tạo từng module.
- `ProcessBar` chỉ cập nhật structure/zone state, lưu event và đưa yêu cầu vẽ
  structure vào hàng đợi. Sau vòng tính toán, runtime mới đăng ký event, equal
  levels và zones với DrawingEngine rồi refresh chart objects.
- PRESENT chỉ thay thế drawing structure cùng stream, không xóa toàn bộ chart
  objects; việc chọn và loại FVG/OB được zone renderer quản lý riêng.
- Tính toán hiện tại dùng timeframe của chart. `TimeframeManager` chỉ tạo
  timeframe context/label, chưa thực hiện tính MTF.

## Modules

- `Include/LuxAlgo/Domain/StructureTypes.mqh`: kiểu dữ liệu cho stream,
  timeframe state, break và structure event.
- `Include/LuxAlgo/Structure/`: phát hiện pivot, equal highs/lows, break, FVG,
  OB, chuyển bias và điều phối structure engine. OB được tạo từ nến cực trị
  trong đoạn pivot-break.
- `Include/LuxAlgo/Events/`: chuyển structure event sang event tổng quát,
  lưu/query payload riêng và cung cấp facade cho indicator.
- `Include/LuxAlgo/Adapter/TimeframeManager.mqh`: khởi tạo chart timeframe
  context.
- `Include/LuxAlgo/Adapter/DrawingAdapter.mqh`: chuyển structure events và
  FVG/OB zones thành request cho DrawingEngine; FVG vẽ thành hai nửa, OB vẽ
  từ nến nguồn đến nến hiện tại.
- `Include/LuxAlgo/Runtime/LuxAlgoRuntime.mqh`: composition root sở hữu
  timeframe state, `CEventEngine`, `CDrawingEngine` và các adapter.

## Ownership và luồng phụ thuộc

```text
LuxAlgo callbacks -> CLuxAlgoRuntime
CLuxAlgoRuntime -> StructureEngine + Events + DrawingAdapter
StructureEngine -> PivotDetector + BreakDetector + TrendClassifier
StructureEngine -> EventRecorder -> Events -> CEventEngine
Structure events -> DrawingAdapter -> CDrawingEngine -> Chart Objects
```

Runtime khởi tạo và inject engine vào adapter. Events và DrawingAdapter không
phụ thuộc lẫn nhau; EventEngine và DrawingEngine là các package dùng chung,
không phụ thuộc vào domain LuxAlgo. `LuxAlgo.mq5` giữ một runtime instance để
đáp ứng vòng đời callback MT5.
