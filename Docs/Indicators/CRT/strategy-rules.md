# Luật nhận diện và vòng đời CRT

Tài liệu mô tả implementation hiện tại trong `CRT.mq5`, không khẳng định đây là
quy tắc CRT duy nhất và không định nghĩa lệnh Entry. Đây là indicator phân tích,
không gửi lệnh broker.

## Cặp timeframe

| Input | HTF | LTF |
|---|---|---|
| `PAIR_W1_D1` | W1 | D1 |
| `PAIR_D1_H4` | D1 | H4 |
| `PAIR_D1_H1` | D1 | H1 |
| `PAIR_H4_M30` | H4 | M30 |
| `PAIR_H4_M15` | H4 | M15 |
| `PAIR_H1_M5` | H1 | M5 |
| `PAIR_M15_M1` | M15 | M1 |

Chart cần chạy trên HTF hoặc LTF đã chọn để Runtime đi vào scan/draw loop.

## Inputs và mặc định

| Input | Mặc định | Tác dụng |
|---|---:|---|
| `InpTimeframePair` | `PAIR_H4_M15` | Chọn cặp HTF/LTF. |
| `InpLookbackBars` | `200` | Số HTF bars tối đa trong vùng tìm pattern. |
| `InpMaxEvalPatterns` | `10` | Số pattern tối đa được đánh giá; `0` bỏ giới hạn ngoài lookback. |
| `InpMaxDrawPatterns` | `8` | Số pattern khớp filter tối đa được vẽ. |
| `InpBiasFilter` | `COMBINE` | `UP` chỉ bullish, `DOWN` chỉ bearish, `COMBINE` cả hai. |
| `InpInvalidMode` | `INVALID_BY_CLOSE` | Invalidation theo close hoặc wick. |
| `InpExpireBars` | `4` | Số HTF bars tới expiration. `0` hoặc âm hiện hết hạn tại C2 close. |
| `InpHideFinished` | `false` | Ẩn INVALID, EXPIRED, TP2 sau khi evaluation hoàn tất. |
| `InpShowCISD` | `true` | Bật/tắt CISD detection, không chỉ bật/tắt đường CISD. |
| `InpCISDLookback` | `48` | Giới hạn tìm CISD theo LTF bars. |
| `InpCISDSetupFilter` | `CISD_SETUP_WITH_CISD` | Chọn một trong năm tập setup được phép vẽ: có CISD, VALID, EXPIRED, INVALID hoặc COMBINE. |
| `InpShowLabels` | `true` | Master switch cho text labels. |
| `InpShowLevelLabels` | `false` | Bật nhãn C1H/C1L/EQ và các tag TP1/TP2. |
| `InpShowC1HOnLTF` | `true` | Hiện đường C1H trên LTF. |
| `InpShowC1LOnLTF` | `true` | Hiện đường C1L trên LTF. |
| `InpShowEQOnLTF` | `true` | Hiện đường EQ trên LTF. |
| `InpEnableDebugLog` | `true` | Ghi log scan/status trong Journal. |
| `InpObjectPrefix` | `CRT_MVP_` | Prefix chart objects của indicator. |

## Nhận diện C1/C2

- Scan bỏ qua HTF bar hiện tại; C2 bắt đầu từ bar index 1 và C1 là bar HTF liền
  trước đó.
- C2 phải sweep đúng một phía của range C1: sweep low tạo bullish CRT; sweep
  high tạo bearish CRT. Sweep cả hai phía hoặc không sweep đều bị bỏ qua.
- C2 close phải nằm bên trong range C1.
- Stop level lấy từ C2 low với bullish CRT, hoặc C2 high với bearish CRT.
- Các cặp nến được xét độc lập; một nến có thể được tái sử dụng giữa hai setup
  liền kề. Implementation không áp đặt quy tắc cấm setup chồng lấn.

## CISD

- Khi bật `InpShowCISD`, detector tìm break khỏi biên C1, theo dõi extreme và
  leg reference level; trigger bullish là LTF close vượt lên level, bearish là
  close xuống dưới level.
- Tìm kiếm bị giới hạn bởi `InpCISDLookback` LTF bars và C3 boundary nếu có.
- `CISD_SETUP_WITH_CISD` chỉ cho vẽ setup đã xác nhận CISD (`cisd.found=true`),
  kể cả khi lifecycle sau đó chuyển sang TP1/TP2/INVALID/EXPIRED.
- `CISD_SETUP_VALID` chỉ cho vẽ state chính xác `CRT_VALID`.
- `CISD_SETUP_EXPIRED` chỉ cho vẽ state chính xác `CRT_EXPIRED`.
- `CISD_SETUP_INVALID` chỉ cho vẽ state chính xác `CRT_INVALID`.
- `CISD_SETUP_COMBINE` cho phép mọi evaluated state.
- Filter chỉ áp dụng sau evaluation. Các mode không thay đổi detection, CISD,
  lifecycle, accepted/evaluated, số LTF loads hoặc calculation quotas; chỉ ảnh
  hưởng pattern được gửi đi vẽ. `InpHideFinished`, bias và draw quota vẫn độc lập.
- Nếu tắt `InpShowCISD`, detector không chạy; khi đó mọi pattern đều được xem
  là chưa có CISD, nên mode `CISD_SETUP_WITH_CISD` không vẽ setup nào.
- CISD level là mức xác nhận, không phải quy tắc Entry.

## Lifecycle và targets

Thứ tự xử lý mỗi LTF bar:

1. Expiration.
2. Invalidation.
3. CISD trigger.
4. TP1/TP2.

Expiration dừng xử lý bar nhưng không ghi đè các trạng thái CISD, TP1 hoặc TP2
đã đạt. Invalidation chỉ áp dụng khi state còn `CRT_VALID` hoặc `CRT_CISD`;
`InpInvalidMode` chọn kiểm tra theo close hay wick.

| Trạng thái | Bullish | Bearish |
|---|---|---|
| TP1 | giá chạm C1 midpoint (EQ) | giá chạm C1 midpoint (EQ) |
| TP2 | giá chạm C1H | giá chạm C1L |

`InpExpireBars` tính theo HTF bars. Giá trị `0` hoặc âm hiện đặt expiration
tại C2 close, không có nghĩa là tắt expiration. `InpHideFinished=true` chỉ ẩn
pattern đã INVALID, EXPIRED hoặc TP2; evaluation vẫn tiếp tục.

## Bộ lọc vẽ và quota

- `InpBiasFilter=UP`: chỉ vẽ bullish/BUY; `DOWN`: chỉ vẽ bearish/SELL;
  `COMBINE`: vẽ cả hai.
- CISD filter và bias filter được áp dụng sau evaluation. Vì vậy chúng có thể
  làm số `drawn` thấp hơn `evaluated` nhưng không làm thay đổi logic nhận diện
  hay evaluation.
- `InpMaxDrawPatterns` giới hạn số pattern qua các filter được vẽ.
- `InpMaxEvalPatterns=0` bỏ giới hạn evaluation ngoài lookback.

## Mức và nhãn chart

- C1H/C1L/EQ bắt đầu ở C1 open; SL bắt đầu ở C2 open. Các mức kết thúc tại
  C2 open cộng hai HTF periods.
- EQ tương ứng TP1. C1H là TP2 bullish; C1L là TP2 bearish.
- `InpShowLevelLabels` mặc định tắt; bật lên để vẽ nhãn mức/target. `InpShowLabels`
  là master switch cho toàn bộ text labels.
- CISD line kéo từ leg time tới trigger time; nhãn direction là `CISD+` hoặc
  `CISD-`.

