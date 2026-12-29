# Kiến trúc Indicator CRT

## Entry point và module

`Indicators/CRT/CRT.mq5` giữ toàn bộ implementation trong một file để dễ phân
phối. Các module được đánh dấu trực tiếp trong source:

1. `Domain`: enums, pattern/config structs và input.
2. `ConfigBuilder`: map `SCRTRawInputs` thành config đã chuẩn hóa.
3. `DataProvider`: interface `ICRTDataProvider` và adapter MT5 dùng series API.
4. `WindowResolver`: tính C2 close, C3 boundary và thời điểm expiration.
5. `DetectionEngine`: nhận diện cặp nến C1/C2 trên HTF.
6. `CISDDetector`: theo dõi break, extreme, leg level và trigger trên LTF.
7. `Lifecycle`: expiration, invalidation, TP1/TP2.
8. `BarProcessor`: xử lý một LTF bar theo thứ tự nghiệp vụ.
9. `EvaluationEngine`: tải LTF và đánh giá vòng đời từng pattern.
10. `DrawingAdapter`: interface `ICRTDrawingAdapter` và adapter chart objects.
11. `Runtime`: orchestration, scan quota, filter hiển thị và cache.
12. `MT5 Entrypoints`: capture inputs, inject dependencies và chuyển tiếp callback.

## Dependency injection và test seam

- `CCRTDataProvider` truy cập symbol/series MT5; engine dùng interface
  `ICRTDataProvider`.
- `CCRTDrawingAdapter` thao tác chart objects; Runtime dùng interface
  `ICRTDrawingAdapter`.
- Runtime nhận symbol, chart period và hai dependency khi `Initialize`; các
  lớp nghiệp vụ không đọc `_Symbol`/`_Period` trực tiếp.
- `CRT_UNIT_TEST` bỏ qua indicator properties và Module 12 để test script có
  thể include cùng file. Test thay provider/drawing bằng fake, không cần chart
  hay lịch sử giá thật cho các test Runtime/Lifecycle.

## Luồng chạy

```text
MT5 OnInit / OnCalculate
  -> CaptureRawInputs
  -> ConfigBuilder
  -> Runtime
       -> DataProvider: HTF series
       -> DetectionEngine: C1/C2 candidates
       -> EvaluationEngine: LTF lifecycle + CISD
       -> CISD/bias/display filters
       -> DrawingAdapter: chart objects
```

Runtime chỉ tạo setup để vẽ khi chart period bằng HTF hoặc LTF đã cấu hình.
Trên timeframe khác, scan loop không đánh giá setup để vẽ. Khi LTF data chưa
đủ, Runtime đánh dấu data incomplete để thử lại ở lần tính tiếp theo.

`InpMaxEvalPatterns` giới hạn số candidate được đánh giá; giá trị `0` bỏ giới
hạn này ngoài lookback. CISD và bias filters chỉ lọc pattern sau evaluation;
`InpMaxDrawPatterns` giới hạn số pattern phù hợp được gửi tới drawing adapter.
`SScanStats.drawn` đếm pattern được gửi tới adapter, không đếm số chart objects.

## Chart presentation

- C1H/C1L/EQ là các mức tham chiếu màu `clrSilver`, nét mảnh; các cờ riêng điều
  khiển đường C1H, C1L, EQ trên LTF.
- `InpShowLevelLabels` bật các text `C1H`, `C1L`, `EQ / TP1` và tag `TP2` trên
  C1 extreme tương ứng. Các text vẫn chịu master switch `InpShowLabels`.
- CISD line nối leg time tới trigger time; trạng thái CRT và CISD direction
  labels dùng `InpShowLabels`.
- Object names dùng `InpObjectPrefix`. Adapter kiểm tra object sau khi enqueue
  bằng `ObjectFind` và ghi Journal nếu tạo object thất bại.

