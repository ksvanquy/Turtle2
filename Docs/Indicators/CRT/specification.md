# Đặc tả Indicator CRT

## 1. Mục tiêu

CRT là indicator MetaTrader 5 nhận diện cặp nến C1/C2 trên HTF, theo dõi lifecycle
của từng setup trên LTF và hiển thị CISD, mức C1, target và stop trên chart.

Indicator chỉ phân tích dữ liệu; nó không mở, sửa hoặc đóng lệnh giao dịch.

Implementation chuẩn của đặc tả này là `Indicators/CRT/CRT.mq5`.

### 1.0 Metadata đặc tả

| Thuộc tính | Giá trị |
|---|---|
| Document | CRT Software Requirements Specification |
| Specification revision | `1.6` |
| Implementation | `Indicators/CRT/CRT.mq5` |
| Implementation property version | `1.12` |
| Audit date | `2026-12-30` |
| Audit baseline | [SoftwareRequirementsSpecification.md](../../SoftwareRequirementsSpecification.md) |
| Document status | `Approved baseline for implementation and verification` |
| Requirement language | RFC 2119-style SHALL/MUST/SHOULD/MAY |
| Baseline approval | User confirmation, `2026-12-30`; revision 1.6 defines five CISD setup filter modes and preserves calculation behavior |

Đặc tả SHALL được đồng bộ revision khi requirement, implementation hoặc test
contract thay đổi. Implementation property version SHALL NOT được dùng thay
revision của tài liệu.

### 1.1 Revision history

| Revision | Ngày | Thay đổi |
|---|---|---|
| `1.0` | `2026-12-30` | Tạo đặc tả nghiệp vụ và kỹ thuật CRT, test seam và acceptance criteria. |
| `1.1` | `2026-12-30` | Thêm requirement IDs, RFC 2119 language, OHLC contract, CISD determinism, lifecycle table, error behavior và traceability. |
| `1.2` | `2026-12-30` | Chốt yêu cầu kỹ thuật của revision 1.1; thêm quyết định baseline và kiểm soát thay đổi. |
| `1.3` | `2026-12-30` | Tách coverage theo từng test case, requirement, expected result và evidence status; làm rõ lookback hiện hành, không đổi thuật toán CRT. |
| `1.4` | `2026-12-30` | Bổ sung trạng thái `Unmapped`, tách test biên CISD và từng kiểm tra chart, định danh requirement drawing; không đổi hành vi CRT. |
| `1.5` | `2026-12-30` | Đổi CISD Setup Filter thành enum 4 mode; xác định membership từng mode và ràng buộc filter chỉ tác động drawing. |
| `1.6` | `2026-12-30` | Bổ sung mode `CISD_SETUP_INVALID`, test membership và diagnostic count INVALID; COMBINE vẫn bao gồm mọi state. |

### 1.2 Baseline control

- `CRT-BASELINE-001`: Revision `1.6` SHALL là baseline được dùng để triển khai
  và đánh giá implementation CRT.
- `CRT-BASELINE-002`: Implementation SHALL conform to normative requirements
  trong baseline này hoặc ghi deviation có ID, lý do và trạng thái approval.
- `CRT-BASELINE-003`: Không thay đổi yêu cầu baseline bằng cách chỉ sửa code;
  requirement change SHALL cập nhật tài liệu, revision history và traceability.
- `CRT-BASELINE-004`: Test mới SHALL tham chiếu requirement IDs của baseline này.
- `CRT-BASELINE-005`: Baseline approval chốt tài liệu làm nguồn yêu cầu; nó
  SHALL NOT được hiểu là chứng nhận implementation conformance.

### 1.3 Assumptions và dependencies

- `CRT-ASSUME-001`: Terminal MT5 SHALL cung cấp OHLC theo symbol và timeframe hợp lệ.
- `CRT-ASSUME-002`: `TimeCurrent`, `iTime`, `CopyTime`, `CopyOpen`, `CopyHigh`,
  `CopyLow` và `CopyClose` SHALL được xem là terminal dependencies.
- `CRT-ASSUME-003`: Chart hiện tại SHALL có symbol hoặc timeframe tương thích
  với runtime configuration.
- `CRT-ASSUME-004`: DataProvider SHALL chịu trách nhiệm cung cấp array theo
  contract; engine SHALL NOT suy đoán ordering.
- `CRT-ASSUME-005`: Tất cả datetime SHALL được lưu và so sánh theo đơn vị
  terminal datetime; không dùng wall-clock làm transition key.
- `CRT-ASSUME-006`: Floating-point SHALL sử dụng phép so sánh strict mà đặc tả
  quy định; không sử dụng epsilon không được công bố.

Mục tiêu đặc tả của revision này là làm cho CRT có:

- Định nghĩa thuật toán nhất quán và có thể kiểm chứng.
- State/lifecycle xử lý xác định, không phụ thuộc vào state ngầm định.
- Chế độ xử lý OHLC độc lập với thứ tự ngẫu nhiên của dữ liệu đầu vào.
- Phân tách rõ detection, confirmation và lifecycle.
- Mỗi module có một trách nhiệm chính và ownership rõ ràng.
- Kết quả lặp lại được khi chạy cùng cấu hình và cùng dữ liệu.

Không bổ sung tính năng ngoài phạm vi; mọi yêu cầu dưới đây nhằm đóng vai trò
ràng buộc correctness và kiểm chứng implementation hiện có.

## 1.4 Nguyên tắc bất biến

Các bất biến sau là bắt buộc:

1. Không có nhánh thuật toán phụ thuộc vào `NaN`, giá trị giờ không hợp lệ hoặc
   OHLC ngoài thứ tự dữ liệu ngoài hợp đồng.
2. Cùng bộ dữ liệu chuẩn hóa, cùng state ban đầu và cùng config phải cho cùng
   candidate, state, mức và trạng thái CISD.
3. Không thay đổi dữ liệu provider gốc khi engine đang normalize hoặc sort.
4. Thứ tự OHLC dùng để xử lý phải được xác định tại Data Provider/Adapter và
   được ghi rõ trong đặc tả mỗi module.
5. Mỗi state transition phải có state nguồn, điều kiện đầu vào và state đích
   xác định.
6. Một bar chỉ được xử lý một lần theo đúng thứ tự lifecycle.
7. Một module không được thay đổi ownership của module khác:
   - Detection không sửa state lifecycle.
   - Confirmation không phát sinh target hoặc invalidation.
   - Lifecycle không nhận diện C1/C2 hay xác định CISD.
   - Runtime không sao chép thuật toán nghiệp vụ của engine.
   - Drawing không tính toán hoặc thay đổi domain state.

- `CRT-ARCH-001`: Mỗi module SHALL chỉ ghi các output thuộc ownership được định
  nghĩa tại mục 12.
- `CRT-ARCH-002`: Cùng normalized data, config và initial state SHALL tạo cùng
  output domain.
- `CRT-ARCH-003`: Detection, confirmation, lifecycle và drawing SHALL NOT mutate
  provider input arrays.
- `CRT-ARCH-004`: Runtime SHALL process candidate và LTF bars theo thứ tự quy
  định; collection iteration order SHALL NOT ảnh hưởng kết quả.
- `CRT-ARCH-005`: Runtime SHALL nhận provider và drawing adapter qua dependency
  injection; nghiệp vụ domain SHALL NOT truy cập chart/global dependencies trực tiếp.

### 1.5 Quy ước từ khóa bắt buộc

Trong tài liệu này:

- `MUST` và `SHALL` biểu thị yêu cầu bắt buộc.
- `SHOULD` biểu thị yêu cầu khuyến nghị; có thể bỏ qua chỉ khi có lý do ghi nhận.
- `MAY` biểu thị hành vi tùy chọn.
- `MUST NOT` và `SHALL NOT` biểu thị hành vi bị cấm.

Các từ khóa phải được đọc theo nghĩa yêu cầu kỹ thuật, không phải mô tả hành vi
Marketing hoặc nguyên tắc tùy ý.

### 1.6 Danh mục ID yêu cầu

Phạm vi ID:

| Nhóm | Meaning |
|---|---|
| `CRT-ARCH-*` | Kiến trúc, ownership và determinism |
| `CRT-DATA-*` | OHLC, ordering và lịch sử dữ liệu |
| `CRT-CFG-*` | Cấu hình và validation |
| `CRT-DET-*` | Detection C1/C2 |
| `CRT-CISD-*` | Confirmation CISD |
| `CRT-LIFE-*` | State và lifecycle |
| `CRT-RUNTIME-*` | Orchestration, quota và cache |
| `CRT-DRAW-*` | Presentation và chart objects |
| `CRT-ERR-*` | Boundary và error behavior |
| `CRT-TEST-*` | Kiểm thử và traceability |
| `CRT-DETERMINISM-*` | Tính xác định và repeatability |
| `CRT-ASSUME-*` | Assumptions và dependency contracts |
| `CRT-BASELINE-*` | Kiểm soát baseline và thay đổi |

## 2. Thuật ngữ

| Thuật ngữ | Ý nghĩa |
|---|---|
| HTF | Khung thời gian cao hơn dùng để nhận diện C1/C2. |
| LTF | Khung thời gian thấp hơn dùng để đánh giá lifecycle và CISD. |
| C1 | Nến HTF trước C2; cung cấp range C1H/C1L và EQ. |
| C2 | Nến HTF sweep một biên C1 rồi đóng bên trong range C1. |
| C3 | Vùng khung HTF sau C2; CISD không được trigger sau C3 boundary. |
| CISD | Change in state of delivery: xác nhận phá vỡ/đảo leg trên LTF. |
| EQ | Mức giữa C1H và C1L, tương ứng TP1. |
| TP1 | Giá chạm EQ. |
| TP2 | Giá chạm C1H đối với bullish hoặc C1L đối với bearish. |

## 3. Phạm vi

### 3.1 Trong phạm vi

- Chọn cặp HTF/LTF từ enum cấu hình.
- Chuẩn hóa và kiểm tra input.
- Tải lịch sử HTF/LTF.
- Nhận diện setup bullish hoặc bearish.
- Tính CISD và lifecycle.
- Áp dụng bias, CISD và finished-pattern filters.
- Vẽ range, stop, CISD, state và labels.
- Hỗ trợ dependency injection cho unit test.

### 3.2 Ngoài phạm vi

- Không có chiến lược Entry/position sizing.
- Không gửi lệnh qua broker.
- Không mô phỏng cổ tức, spread, tick volume hoặc slippage.
- Không phải engine backtest độc lập.

## 4. Cấu hình

### 4.0 Hợp đồng cấu hình

- `CRT-CFG-001`: HTF và LTF SHALL là timeframe hợp lệ và LTF SHALL ngắn hơn HTF.
- `CRT-CFG-002`: `lookback` SHALL được chuẩn hóa thành ít nhất 10.
- `CRT-CFG-003`: `max_eval_patterns` SHALL được chuẩn hóa thành tối thiểu 0.
- `CRT-CFG-004`: `max_draw_patterns` SHALL được chuẩn hóa thành ít nhất 1.
- `CRT-CFG-005`: `cisd_lookback` SHALL được chuẩn hóa thành ít nhất 1.
- `CRT-CFG-006`: Config không hợp lệ SHALL NOT khởi tạo Runtime.
- `CRT-CFG-007`: `OnCalculate` SHALL rebuild config trước khi sử dụng config
  trong scan hoặc lifecycle.
- `CRT-CFG-008`: Giá trị input mặc định SHALL khớp chính xác bảng input mặc định
  tại mục 4.2.
- `CRT-CFG-009`: `cisd_setup_filter` SHALL là một trong năm giá trị enum được
  định nghĩa; giá trị ngoài enum SHALL làm ConfigBuilder reject config.

### 4.1 Cặp timeframe

| Giá trị | HTF | LTF |
|---|---|---|
| `PAIR_W1_D1` | W1 | D1 |
| `PAIR_D1_H4` | D1 | H4 |
| `PAIR_D1_H1` | D1 | H1 |
| `PAIR_H4_M30` | H4 | M30 |
| `PAIR_H4_M15` | H4 | M15 |
| `PAIR_H1_M5` | H1 | M5 |
| `PAIR_M15_M1` | M15 | M1 |

`ConfigBuilder` bắt buộc:

- HTF và LTF đều hợp lệ.
- LTF ngắn hơn HTF.
- `lookback >= 10`.
- `max_eval_patterns >= 0`.
- `max_draw_patterns >= 1`.
- `cisd_lookback >= 1`.
- `cisd_setup_filter` SHALL là một trong năm giá trị enum hợp lệ.

Các giá trị scan không hợp lệ phải được chuẩn hóa trước khi kiểm tra:

- `lookback = max(10, raw.lookback_bars)`.
- `max_eval_patterns = max(0, raw.max_eval_patterns)`.
- `max_draw_patterns = max(1, raw.max_draw_patterns)`.
- `cisd_lookback = max(1, raw.cisd_lookback)`.

### 4.2 Input mặc định

| Input | Mặc định |
|---|---|
| `InpTimeframePair` | `PAIR_H4_M15` |
| `InpLookbackBars` | `200` |
| `InpMaxEvalPatterns` | `10` |
| `InpMaxDrawPatterns` | `8` |
| `InpBiasFilter` | `COMBINE` |
| `InpInvalidMode` | `INVALID_BY_CLOSE` |
| `InpExpireBars` | `4` |
| `InpHideFinished` | `false` |
| `InpShowCISD` | `true` |
| `InpCISDLookback` | `48` |
| `InpCISDSetupFilter` | `CISD_SETUP_WITH_CISD` |
| `InpShowLabels` | `true` |
| `InpShowLevelLabels` | `false` |
| `InpShowC1HOnLTF` | `true` |
| `InpShowC1LOnLTF` | `true` |
| `InpShowEQOnLTF` | `true` |
| `InpEnableDebugLog` | `true` |
| `InpObjectPrefix` | `CRT_MVP_` |

## 5. Luồng Runtime

1. `OnInit` capture input, khởi tạo data provider và drawing adapter.
2. `OnCalculate` rebuild config và lấy thời gian HTF/LTF hiện tại.
3. Runtime chỉ scan lại khi HTF hoặc LTF bar thay đổi, hoặc lần tính đầu tiên.
4. Runtime chỉ scan và vẽ setup khi chart period bằng HTF hoặc LTF đã cấu hình.
5. Nếu không đủ dữ liệu:
   - không cache kết quả cuối;
   - đặt data incomplete;
   - reset marker HTF/LTF để lần tính sau thử lại.
6. Sau scan thành công, Runtime xóa object hiện tại, redraw và ghi log thống kê.

Trong mode chart khác hai timeframe đã chọn, không nhận diện hoặc vẽ setup.

Runtime là orchestrator duy nhất của vòng scan:

- Không nhận diện C1/C2.
- Không tính CISD hoặc state lifecycle.
- Không tính mức target/stop.
- Chỉ phối hợp data, detection, evaluation và drawing theo một thứ tự cố định.

Runtime được phép dùng marker HTF/LTF để bỏ scan trùng. Marker không được xem
là source state của pattern; source state của mỗi pattern thuộc
`SCRTPattern.state` và được evaluation cập nhật xác định.

### 5.1 Trạng thái scan

`SScanStats` gồm:

- `accepted`: setup C1/C2 được detection engine chấp nhận.
- `evaluated`: setup đã gửi vào evaluation engine.
- `hidden`: setup bị ẩn bởi `InpHideFinished`.
- `drawn`: setup đã gửi cho drawing adapter.

`evaluated` không bao gồm candidate bị detection loại. `drawn` không bằng số
chart object tạo ra.

- `CRT-RUNTIME-001`: Runtime SHALL chỉ orchestrate data, detection, evaluation
  và drawing; SHALL NOT triển khai lại C1/C2, CISD hoặc lifecycle algorithm.
- `CRT-RUNTIME-002`: `accepted` SHALL tăng chỉ khi Detection trả candidate hợp lệ.
- `CRT-RUNTIME-003`: `evaluated` SHALL tăng chỉ khi Evaluation được gọi cho candidate.
- `CRT-RUNTIME-004`: `hidden` SHALL tăng chỉ khi hide-finished loại pattern sau evaluation.
- `CRT-RUNTIME-005`: `drawn` SHALL tăng chỉ khi Drawing được gọi, không theo số object.
- `CRT-RUNTIME-006`: Bias và CISD filter SHALL được áp dụng sau evaluation.
- `CRT-RUNTIME-007`: Evaluation quota SHALL được kiểm tra trước mỗi candidate
  mới; zero SHALL bỏ quota.
- `CRT-RUNTIME-008`: Drawing quota SHALL được kiểm tra trước mỗi pattern draw.
- `CRT-RUNTIME-009`: Display-only flags SHALL NOT alter detection/evaluation
  results or scan quotas.
- `CRT-RUNTIME-010`: CISD Setup Filter SHALL được áp dụng sau successful
  Evaluation và SHALL NOT làm giảm `accepted`, `evaluated` hoặc số lần tải LTF.
- `CRT-RUNTIME-011`: `CISD_SETUP_WITH_CISD` SHALL match `cisd.found=true`,
  bất kể lifecycle state sau đó.
- `CRT-RUNTIME-012`: `CISD_SETUP_VALID` SHALL match duy nhất `pattern.state=CRT_VALID`.
- `CRT-RUNTIME-013`: `CISD_SETUP_EXPIRED` SHALL match duy nhất
  `pattern.state=CRT_EXPIRED`.
- `CRT-RUNTIME-014`: `CISD_SETUP_COMBINE` SHALL match mọi pattern đã evaluated;
  bias, `InpHideFinished` và draw quota SHALL vẫn được áp dụng độc lập.
- `CRT-RUNTIME-015`: Thay CISD Setup Filter SHALL NOT thay đổi detection,
  CISD/lifecycle calculation hoặc lifecycle state; chỉ tập pattern gửi tới
  DrawingAdapter và kết quả drawing mới được phép khác.
- `CRT-RUNTIME-016`: `CISD_SETUP_INVALID` SHALL match duy nhất
  `pattern.state=CRT_INVALID`.

## 6. Nhận diện C1/C2

### 6.0 Detection contract

- `CRT-DET-001`: Detection SHALL nhận duy nhất HTF bars và SHALL NOT đọc LTF.
- `CRT-DET-002`: Detection SHALL NOT thay đổi `SCRTPattern.state` ngoài việc khởi tạo
  candidate thành `CRT_VALID`.
- `CRT-DET-003`: Detection SHALL NOT tạo hoặc thay đổi CISD, TP hoặc invalidation.
- `CRT-DET-004`: Nếu array không thỏa Data contract, Detection SHALL trả false.
- `CRT-DET-005`: Candidate SHALL được đánh giá theo thứ tự index đã xác định;
  kết quả SHALL không phụ thuộc vào map/set iteration.
- `CRT-DET-006`: Cùng HTF input và cùng state ban đầu SHALL cho cùng candidate
  và cùng mức reference.
- `CRT-DET-007`: C1 và C2 SHALL có range dương (`high > low`).
- `CRT-DET-008`: Bullish SHALL yêu cầu sweep C1L strict, không sweep C1H, và
  C2 close nằm strict bên trong C1 range.
- `CRT-DET-009`: Bearish SHALL yêu cầu sweep C1H strict, không sweep C1L, và
  C2 close nằm strict bên trong C1 range.
- `CRT-DET-010`: Candidate SHALL reject nếu C2 sweep cả hai biên hoặc không
  sweep biên nào.
- `CRT-DET-011`: Bullish stop SHALL bằng C2 low; bearish stop SHALL bằng C2 high.
- `CRT-DET-012`: EQ SHALL bằng `0.5 * (C1H + C1L)`.

### 6.1 Phạm vi candidate

- Data Provider phải cung cấp HTF array theo cùng quy ước: series mới nhất ở
  index 0.
- Engine không được suy ra chiều OHLC từ thứ tự array của caller.
- `Detect` phải nhận `time[], open[], high[], low[], close[]` đã cùng chiều,
  cùng độ dài và có cùng index semantics.
- Nếu chiều array không nhất quán, detection phải trả false thay vì xử lý
  ngẫu nhiên hoặc đọc ngoài giới hạn.
- HTF array hợp lệ phải thỏa:
  - `time[i] > 0`;
  - `time[i+1] < time[i]` khi array là descending series;
  - `high[i] >= max(open[i], close[i])`;
  - `low[i] <= min(open[i], close[i])`.
- Tolerance cho OHLC không được lấy từ thứ tự gọi; broker/transport input cần
  adapter chuẩn hóa trước khi vào engine.
- Bắt đầu scan tại C2 index 1.
- C1 index là C2 index + 1.
- C2 không vượt quá bar cuối có C1 khả dụng.
- `InpLookbackBars` giới hạn vùng scan ngoài điều kiện history tối thiểu.
- Không xét HTF bar hiện tại làm C2.

### 6.2 Điều kiện bullish

Một candidate là bullish khi tất cả điều kiện sau thỏa:

- C1 high > C1 low.
- C2 high > C2 low.
- C2 low < C1 low.
- C2 high không lớn hơn C1 high.
- C2 close nằm nghiêm ngặt trong C1 range: `C1L < C2C < C1H`.

### 6.3 Điều kiện bearish

Một candidate là bearish khi tất cả điều kiện sau thỏa:

- C1 high > C1 low.
- C2 high > C2 low.
- C2 high > C1 high.
- C2 low không thấp hơn C1 low.
- C2 close nằm nghiêm ngặt trong C1 range: `C1L < C2C < C1H`.

Nếu C2 sweep cả hai biên C1 hoặc không sweep biên nào, candidate bị loại.

### 6.4 Mức được sinh

- C1H = C1 high.
- C1L = C1 low.
- EQ = `(C1H + C1L) / 2`.
- Bullish stop = C2 low.
- Bearish stop = C2 high.
- Pattern ban đầu có state `CRT_VALID`.

## 7. CISD

CISD là giai đoạn confirmation, không phải detection C1/C2. Detection engine chỉ
chấp nhận candidate theo C1/C2 và không xác định CISD. Confirmation engine nhận
candidate đã detection và chỉ xác định `cisd.found`, `leg_time`, `trigger_time`
và `level`.

CISD chỉ chạy khi `InpShowCISD=true`.

### 7.0 Deterministic CISD algorithm

- `CRT-CISD-001`: CISD detector SHALL nhận candidate đã detected, SPatternWindow,
  ordered LTF arrays và SCISDSearchState.
- `CRT-CISD-002`: CISD detector SHALL NOT thay đổi `SCRTPattern.state`,
  invalidation hoặc target milestone.
- `CRT-CISD-003`: Confirmation SHALL bắt đầu bằng break:
  bullish khi `low[i] < C1L`, bearish khi `high[i] > C1H`.
- `CRT-CISD-004`: Bar break đầu tiên theo thời gian SHALL được chọn làm
  `break_index`; không có tie-breaking ngoài thứ tự chronological.
- `CRT-CISD-005`: Sau break, theo thứ tự bar tăng dần, bullish SHALL cập nhật
  extreme khi `low[i] < extreme`; bearish SHALL cập nhật khi `high[i] > extreme`.
- `CRT-CISD-006`: Nếu nhiều bar có cùng extreme, bar đầu tiên theo thời gian
  SHALL giữ extreme_index; bar sau SHALL NOT replace extreme nếu không phá strict
  inequality.
- `CRT-CISD-007`: Leg reference SHALL được xác định tại thời điểm extreme mới:
  - Bullish: gán `k=i` nếu bar `i` là bearish (`close[i] < open[i]`);
    ngược lại, gán `k=i-1` nếu bar `i-1` là bearish; ngược lại `k=-1`.
    Khi `k>=0`, đẩy `k` lùi theo chuỗi liên tiếp bearish cho đến khi gặp bar
    không bearish, sau đó leg level là `open[k]`.
  - Bearish: gán `k=i` nếu bar `i` là bullish (`close[i] > open[i]`);
    ngược lại, gán `k=i-1` nếu bar `i-1` là bullish; ngược lại `k=-1`.
    Khi `k>=0`, đẩy `k` lùi theo chuỗi liên tiếp bullish cho đến khi gặp bar
    không bullish, sau đó leg level là `open[k]`.
- `CRT-CISD-008`: Khi không tìm được leg counter-direction hợp lệ, fallback
  SHALL giữ nguyên giá trị của implementation:
  bullish dùng `high[i]`, bearish dùng `low[i]`, và `leg_index=i`.
- `CRT-CISD-009`: `level` SHALL là giá trị open của leg khi hợp lệ; nó SHALL NOT
  được thay đổi bởi target hoặc invalidation.
- `CRT-CISD-010`: Bullish trigger SHALL bắt buộc `after_c2=true`,
  `i > extreme_index` và `close[i] > level`.
- `CRT-CISD-011`: Bearish trigger SHALL bắt buộc `after_c2=true`,
  `i > extreme_index` và `close[i] < level`.
- `CRT-CISD-012`: Khi `bar_time >= c3_end`, detector SHALL đóng search và SHALL
  NOT trigger tại hoặc sau boundary.
- `CRT-CISD-013`: Bar break SHALL được tính là bar số 1 của lookback. Detector
  SHALL process tối đa `InpCISDLookback` bars tính cả break bar; bar kế tiếp
  ngoài limit SHALL đóng search trước khi update extreme hoặc trigger.
- `CRT-CISD-014`: Khi detector dừng hoặc trigger, `search.done=true`.
- `CRT-CISD-015`: Nếu đã tìm thấy CISD, lần gọi sau SHALL NOT tìm lại hoặc
  ghi đè `SCISD`.

### 7.1 Bắt đầu theo dõi

- Bullish: đợi có LTF bar có low < C1L.
- Bearish: đợi có LTF bar có high > C1H.
- Mốc phá vỡ được ghi lại làm `break_index`.

### 7.2 Extreme và leg

- Sau khi break xuất hiện, theo dõi extreme kể từ mỗi LTF bar.
- Bullish extreme là low thấp nhất; bearish extreme là high cao nhất.
- Leg reference được tìm từ candle counter-direction tại hoặc gần extreme.
- `level` là open của leg; nếu không xác định leg counter-direction thì level
  fallback là extreme high đối với bullish hoặc extreme low đối với bearish.

### 7.3 Kích hoạt

- Bullish CISD trigger khi LTF close > level.
- Bearish CISD trigger khi LTF close < level.
- Trigger chỉ xét bar từ sau C2 close.
- Trigger phải xảy ra trong `InpCISDLookback` bars sau break.
- Khi bar đạt C3 boundary (`bar_time >= c3_end`) thì dừng tìm kiếm.

Một CISD thành công lưu:

- `leg_time`: thời gian của leg reference.
- `trigger_time`: thời gian bar trigger.
- `level`: mức xác nhận.

## 8. Lifecycle

### 8.1 State

| State | Ý nghĩa |
|---|---|
| `CRT_VALID` | Setup hợp lệ, chưa CISD hoặc target. |
| `CRT_CISD` | Đã phát hiện CISD, chưa TP1. |
| `CRT_TP1` | Đã chạm EQ. |
| `CRT_TP2` | Đã chạm C1 extreme mục tiêu. |
| `CRT_INVALID` | Bị invalid theo stop rule. |
| `CRT_EXPIRED` | Hết window lifecycle. |

### 8.2 Thứ tự xử lý một LTF bar

1. Kiểm tra expiration.
2. Kiểm tra invalidation.
3. Kiểm tra CISD.
4. Cập nhật TP1/TP2.

Expiration lấy precedence trên invalidation và target trong cùng bar.

Lifecycle ownership được ràng buộc theo transition table:

| ID | State nguồn | Precondition | Trigger | State đích | Postcondition |
|---|---|---|---|---|---|
| `CRT-LIFE-T01` | `CRT_VALID` | after-C2 và `bar_time >= expire_time` | expiration boundary | `CRT_EXPIRED` | ghi `state_time=expire_time` |
| `CRT-LIFE-T02` | `CRT_VALID` | after-C2 | close/wick vượt stop | `CRT_INVALID` | ghi bar trigger vào `state_time` |
| `CRT-LIFE-T03` | `CRT_CISD` | after-C2 | close/wick vượt stop | `CRT_INVALID` | giữ CISD milestone đã đạt |
| `CRT-LIFE-T04` | `CRT_VALID` | after-C2, chưa expiration/invalidation | CISD trigger | `CRT_CISD` | giữ pattern, ghi CISD separately |
| `CRT-LIFE-T05` | `CRT_VALID` | after-C2 | TP1 high/low chạm EQ | `CRT_TP1` | ghi bar trigger vào `state_time` |
| `CRT-LIFE-T06` | `CRT_CISD` | after-C2 | TP1 high/low chạm EQ | `CRT_TP1` | giữ CISD milestone |
| `CRT-LIFE-T07` | `CRT_TP1` | after-C2 | TP2 chạm C1H/C1L | `CRT_TP2` | ghi bar trigger vào `state_time` |
| `CRT-LIFE-T08` | `CRT_CISD` | after-C2 | TP1 và TP2 cùng bar | `CRT_TP2` | ghi một bar cho TP1/TP2; giữ CISD |
| `CRT-LIFE-T09` | `CRT_VALID` | after-C2 | TP1 và TP2 cùng bar | `CRT_TP2` | không cần CISD milestone |
| `CRT-LIFE-T10` | `CRT_CISD` | expiration boundary | expiration | `CRT_CISD` | không ghi đè CISD; giữ state |
| `CRT-LIFE-T11` | `CRT_TP1` | expiration boundary | expiration | `CRT_TP1` | không ghi đè TP1 |
| `CRT-LIFE-T12` | `CRT_TP2` | expiration boundary | expiration | `CRT_TP2` | không ghi đè TP2 |

- `CRT-LIFE-001`: Lifecycle SHALL xử lý đúng thứ tự
  `expiration -> invalidation -> CISD -> TP1 -> TP2`.
- `CRT-LIFE-002`: Một bar SHALL được lifecycle xử lý tối đa một lần.
- `CRT-LIFE-003`: Nếu expiration và invalidation/target cùng trigger,
  expiration SHALL có precedence.
- `CRT-LIFE-004`: `CRT_INVALID` và `CRT_EXPIRED` SHALL là terminal state;
  không transition ra ngoài.
- `CRT-LIFE-005`: `CRT_TP2` SHALL là terminal state cho target progression;
  không có transition ra state khác.
- `CRT-LIFE-006`: `CRT_VALID` SHALL NOT chuyển trực tiếp thành `CRT_TP2` trừ
  khi TP1 được ghi nhận rồi TP2 được ghi nhận trong cùng bar theo T08/T09.
- `CRT-LIFE-007`: `CRT_TP1` SHALL NOT chuyển về `CRT_VALID` hoặc `CRT_CISD`.
- `CRT-LIFE-008`: Invalidation SHALL chỉ kiểm tra state `CRT_VALID` và `CRT_CISD`.
- `CRT-LIFE-009`: Target SHALL chỉ kiểm tra sau C2 close.

### 8.6 Lifecycle state invariant

- `CRT-LIFE-I01`: `CRT_CISD` SHALL NOT tồn tại khi CISD bị tắt hoặc không có
  trigger xác nhận.
- `CRT-LIFE-I02`: `CRT_TP1` SHALL có nghĩa EQ đã được chạm sau C2 close.
- `CRT-LIFE-I03`: `CRT_TP2` SHALL không tồn tại trừ khi TP1 đã được đạt ở bar
  trước hoặc ở cùng bar trước khi TP2 được đánh giá.
- `CRT-LIFE-I04`: `CRT_INVALID` SHALL giữ stop reason theo invalidation mode
  và SHALL NOT bị target overwrite.
- `CRT-LIFE-I05`: `CRT_EXPIRED` SHALL không bị invalidation hoặc target overwrite.
- `CRT-LIFE-I06`: `state_time` SHALL là time của transition đầu tiên tới state
  hoặc milestone đó.

Các transition không có trong table là banned: lifecycle không được:

- chuyển `CRT_INVALID` sang state khác;
- chuyển `CRT_EXPIRED` sang state khác;
- chuyển `CRT_TP2` sang state khác;
- chuyển từ `CRT_VALID` trực tiếp thành `CRT_TP2`;
- chuyển `CRT_TP1` về `CRT_VALID`/`CRT_CISD`;
- ghi đè CISD/TP milestone đã đạt khi expiration xảy ra.

### 8.3 Invalidation

`CheckInvalidation` chỉ áp dụng khi state là `CRT_VALID` hoặc `CRT_CISD`.

| Mode | Bullish invalid | Bearish invalid |
|---|---|---|
| `INVALID_BY_CLOSE` | close < stop | close > stop |
| `INVALID_BY_WICK` | low < stop | high > stop |

### 8.4 Targets

- TP1 bullish: high >= EQ.
- TP1 bearish: low <= EQ.
- TP2 chỉ có thể đạt sau TP1.
- TP2 bullish: high >= C1H.
- TP2 bearish: low <= C1L.

Targets chỉ được xét từ bar sau C2 close.

### 8.5 Expiration

- `InpExpireBars > 0`: expiration dựa theo số HTF bars.
- `InpExpireBars <= 0`: expiration tại C2 close.
- Nếu C2 chưa có đủ lịch sử để tính expiration, dùng thời lượng lý thuyết bằng
  `c2_close + expire_bars * PeriodSeconds(htf)`.
- Một bar trước C2 không thể kích hoạt expiration.
- Khi gặp boundary expiration, `CRT_VALID` chuyển thành `CRT_EXPIRED`.
- Pattern đã ở state `CRT_CISD`, `CRT_TP1` hoặc `CRT_TP2` giữ nguyên milestone
  đó khi expiration được gặp.

## 9. Bộ lọc và quota

### 9.1 Bias filter

- `UP`: chỉ pattern bullish được vẽ.
- `DOWN`: chỉ pattern bearish được vẽ.
- `COMBINE`: vẽ cả bullish và bearish.

Bias filter chỉ ảnh hưởng drawing, không làm giảm evaluation quota.

### 9.2 CISD setup filter

- `CISD_SETUP_WITH_CISD`: chỉ vẽ pattern có `cisd.found=true`; CISD đã xác nhận
  vẫn thuộc mode này nếu lifecycle sau đó chuyển sang TP1, TP2, INVALID hoặc EXPIRED.
- `CISD_SETUP_VALID`: chỉ vẽ pattern có state chính xác `CRT_VALID`.
- `CISD_SETUP_EXPIRED`: chỉ vẽ pattern có state chính xác `CRT_EXPIRED`.
- `CISD_SETUP_INVALID`: chỉ vẽ pattern có state chính xác `CRT_INVALID`.
- `CISD_SETUP_COMBINE`: cho phép mọi evaluated pattern, bất kể CISD hoặc lifecycle state.

Khi `InpShowCISD=false`, CISD không được xác nhận; mode `CISD_SETUP_WITH_CISD`
do đó không vẽ pattern nào.

Filter được áp dụng sau khi Evaluation hoàn tất và sau khi tăng `accepted`/
`evaluated`. Nó chỉ quyết định pattern có được đưa tiếp tới drawing hay không;
không thay đổi detection, CISD calculation, lifecycle, trạng thái pattern, LTF
data load, evaluation/drawing quota hoặc stats `accepted`/`evaluated`. Drawing
quota vẫn chỉ tính các pattern vượt qua filter và các filter hiển thị khác.
`InpHideFinished` vẫn có hiệu lực sau CISD Setup Filter và có thể ẩn INVALID,
EXPIRED hoặc TP2 ngay cả trong mode COMBINE.

Debug Journal ghi `mode`, số pattern được evaluate ở state VALID, số confirmed
CISD, số EXPIRED, số INVALID và số pattern match filter. Các counts này chỉ
phục vụ chẩn đoán, không tham gia quyết định calculation.

### 9.3 Finished pattern filter

`InpHideFinished=true` ẩn:

- `CRT_INVALID`;
- `CRT_EXPIRED`;
- `CRT_TP2`.

State vẫn được evaluation và milestone vẫn được ghi nhận; chỉ ẩn trên chart.

### 9.4 Quota

- `InpMaxEvalPatterns=0`: không giới hạn evaluation ngoài lookback/history.
- `InpMaxEvalPatterns>0`: evaluation dừng khi đạt quota.
- `InpMaxDrawPatterns`: giới hạn pattern được gửi tới drawing adapter.
- CISD và bias filter không làm giảm `stats.evaluated`.

## 10. Cửa sổ dữ liệu và window

### 10.1 OHLC contract và ordering

- `CRT-DATA-001`: HTF provider SHALL cung cấp series descending theo thời gian;
  index `0` là bar mới nhất và index lớn hơn là bar cũ hơn.
- `CRT-DATA-002`: LTF provider SHALL cung cấp array ascending theo thời gian;
  index `0` là bar sớm nhất, index cuối là bar muộn nhất.
- `CRT-DATA-003`: Cùng một provider SHALL giữ cùng convention array cho toàn bộ
  lần gọi; engine SHALL NOT infer convention bằng giá trị OHLC.
- `CRT-DATA-004`: Data arrays SHALL có cùng độ dài theo từng triplet `time/open/high/low/close`.
- `CRT-DATA-005`: Array OHLC có độ dài lệch SHALL được xem là dữ liệu không hợp lệ
  và SHALL NOT tạo candidate.
- `CRT-DATA-006`: `time` SHALL là positive datetime và SHALL không bị trùng.
- `CRT-DATA-007`: HTF/LTF array SHALL được theo thứ tự tăng/giảm như contract
  trước khi engine xử lý.
- `CRT-DATA-008`: Mỗi bar SHALL thỏa `high >= max(open, close)` và
  `low <= min(open, close)`.
- `CRT-DATA-009`: Bar có OHLC không hợp lệ SHALL được loại khỏi candidate
  stream; data provider SHALL không tự sửa OHLC gốc.
- `CRT-DATA-010`: Duplicate timestamp SHALL làm data stream không xác định;
  provider SHALL loại hoặc reject stream trước khi gọi engine.
- `CRT-DATA-011`: Khoảng trống timestamp SHALL NOT được điền bằng OHLC giả.
- `CRT-DATA-012`: Bar có size không đúng timeframe SHALL NOT được reinterpret
  thành bar timeframe đích.
- `CRT-DATA-013`: Unclosed terminal bar SHALL NOT được đưa vào LTF lifecycle.
- `CRT-DATA-014`: Floating-point values SHALL được so sánh theo operation rõ
  ràng: strict comparison cho sweep/close và mid; không dùng epsilon ngẫu nhiên.

### 10.2 HTF scan ordering

- `CRT-DATA-015`: C2 SHALL bắt đầu tại HTF index `1`.
- `CRT-DATA-016`: C1 SHALL luôn là index `C2 + 1`.
- `CRT-DATA-017`: C2 SHALL không lớn hơn `available - 2`.
- `CRT-DATA-018`: Scan SHALL đi theo index tăng dần, từ C2 mới nhất về C2 cũ hơn.
- `CRT-DATA-019`: Candidate duplicate SHALL được giữ nguyên nếu tạo ra bởi cặp
  C1/C2 khác nhau; engine SHALL NOT dùng set/HashMap phụ thuộc thứ tự iteration.

### 10.3 LTF lifecycle ordering

- `CRT-DATA-020`: LTF array SHALL được xử lý từ bar sớm nhất đến bar muộn nhất.
- `CRT-DATA-021`: Một LTF bar SHALL được xử lý tối đa một lần trong một evaluation.
- `CRT-DATA-022`: Bar trước C2 SHALL không kích hoạt expiration, invalidation hoặc target.
- `CRT-DATA-023`: Bar bằng C2 close SHALL được xem là after-C2 theo timestamp.
- `CRT-DATA-024`: Bar tại hoặc sau terminal bar của timeframe LTF SHALL NOT được evaluate.

- C2 close là thời gian close/open của bar C2 theo implementation HTF.
- C3 end là bar HTF trước C2, nếu C2 có đủ history.
- Expiration được tính bằng window resolver và có thể dùng dữ liệu thực hoặc
  thời lượng lý thuyết.
- Tải LTF bằng `[pattern.c2_time, stop_time]`.
- Bỏ các LTF bar tại hoặc sau bar LTF hiện tại để tránh dùng nến chưa đóng.

## 11. Hiển thị chart

### 11.1 Phạm vi vẽ

- Trên chart HTF:
  - vẽ range C1H/C1L.
  - không vẽ setup LTF, stop, EQ và CISD.
- Trên chart LTF:
  - vẽ toàn bộ setup và mức được cấu hình.
- Trên timeframe khác: không scan hoặc redraw setup.

- `CRT-DRAW-010`: Timeframe ngoài HTF/LTF SHALL NOT scan hoặc redraw setup.

### 11.2 Mức và object

- C1H/C1L/EQ: đường từ C1 time đến `C2 time + 2*HTF period`.
- SL: đường từ C2 time đến cùng end time.
- C1H/C1L/EQ dùng `clrSilver`, style khác nhau và width 1.
- SL bullish/bearish dùng `clrOrange`, dash-dot.
- State bullish dùng `clrDodgerBlue`; bearish dùng `clrTomato`.
- State invalid/expired dùng `clrDimGray`.
- CISD line nối `leg_time` tới `trigger_time`.

Object names phải bắt đầu bằng `InpObjectPrefix`:

- C1H: `C1H_{C1Time}`
- C1L: `C1L_{C1Time}`
- EQ: `EQ_{C1Time}`
- SL: `SL_{C1Time}`
- State: `STATE_{C1Time}`
- CISD: `CISD_{C1Time}`
- Level labels: `C1H_TXT`, `C1L_TXT`, `EQ_TXT`

- `CRT-DRAW-011`: Drawing objects SHALL dùng configured prefix, tên theo mapping
  trên và thời điểm bắt đầu/kết thúc đúng theo mức đã định nghĩa.
- `CRT-DRAW-012`: C1H/C1L/EQ/SL/state objects SHALL dùng màu, style và width
  được định nghĩa trong section này.

### 11.3 Labels

- `InpShowLabels=false` tắt toàn bộ text label.
- `InpShowLevelLabels=false` tắt nhãn C1H/C1L/EQ nhưng không ẩn các đường.
- Trạng thái chart dùng caption `CRT+` hoặc `CRT-` cộng state.
- CISD caption là `CISD+` cho bullish và `CISD-` cho bearish.
- Bật riêng `InpShowC1HOnLTF`, `InpShowC1LOnLTF`, `InpShowEQOnLTF` chỉ áp dụng
  ở setup trên LTF.

- `CRT-DRAW-013`: State/CISD text SHALL dùng caption theo direction và state
  được định nghĩa trong section này.

- `CRT-DRAW-001`: Drawing SHALL nhận kết quả evaluated và SHALL NOT tính lại
  C1/C2, CISD, stop hoặc lifecycle.
- `CRT-DRAW-002`: Drawing SHALL NOT mutate `SCRTPattern` hoặc `SCISD`.
- `CRT-DRAW-003`: Clear SHALL chỉ xóa object theo config prefix.
- `CRT-DRAW-004`: HTF chart SHALL chỉ vẽ range khi không ở LTF setup mode.
- `CRT-DRAW-005`: LTF chart SHALL được phép vẽ range/setup theo flags.
- `CRT-DRAW-006`: ObjectCreate failure SHALL được ghi log nhưng SHALL NOT thay đổi
  domain state hoặc scan result.
- `CRT-DRAW-007`: `InpShowLabels=false` SHALL suppress text objects; level-label
  flags SHALL NOT suppress their corresponding lines.
- `CRT-DRAW-008`: Deinitialize SHALL clear chart objects using the configured prefix.
- `CRT-DRAW-009`: Deinitialize SHALL request chart redraw after clearing objects.

## 12. Test seam và kiến trúc

`CRT.mq5` giữ implementation trong một file để dễ phân phối.

| Module | Ownership bắt buộc |
|---|---|
| `ICRTDataProvider` | Hợp đồng tải HTF/LTF, bar shift/time và terminal time. |
| `CCRTDataProvider` | Chuẩn hóa truy cập lịch sử MT5 và cung cấp array cùng convention. |
| `CCRTConfigBuilder` | Validate và map raw input thành `SCRTConfig`. |
| `CCRTWindowResolver` | Tính C2 close, C3 end và expiration time. |
| `CCRTDetectionEngine` | Nhận diện C1/C2 và mức sơ bộ; không đọc confirmation/lifecycle. |
| `CCRTCISDDetector` | Xác định CISD/leg/trigger; không phát sinh invalidation hoặc target. |
| `CCRTLifecycle` | Quản lý expiration, invalidation và TP state transition. |
| `CCRTPatternBarProcessor` | Thực thi đúng thứ tự lifecycle cho một LTF bar. |
| `CCRTEvaluationEngine` | Phối hợp window, dữ liệu LTF, confirmation và lifecycle của một pattern. |
| `ICRTDrawingAdapter` | Hợp đồng presentation, không xử lý thuật toán. |
| `CCRTDrawingAdapter` | Chuyển domain state thành chart object MT5. |
| `CCRTRuntime` | Orchestration scan, quota, filter, cache marker và callback. |

Unit test phải có thể thay data/drawing bằng fake mà không cần chart hoặc lịch sử
thực. Compile test bằng `CRT_UNIT_TEST` để bỏ indicator properties và entrypoints
của MT5.

Không module nào được phép:

- thay đổi OHLC provider gốc;
- infer thứ tự array không được công bố;
- đọc/ghi biến toàn cục nghiệp vụ để truyền state qua module;
- tự áp dụng bias/drawing quota bên trong detection, confirmation hoặc lifecycle;
- dùng wall clock làm state key thay cho `bar_time`;
- thay đổi state qua drawing/label side effect.

### 12.1 Data and state contracts

#### SCRTConfig

| Field | Kiểu | Hợp lệ |
|---|---|---|
| `htf` | enum timeframe | positive period; lớn hơn LTF |
| `ltf` | enum timeframe | positive period; nhỏ hơn HTF |
| `lookback` | int | >= 10 |
| `max_eval_patterns` | int | >= 0 |
| `max_draw_patterns` | int | >= 1 |
| `bias_filter` | enum | UP/DOWN/COMBINE |
| `invalid_mode` | enum | CLOSE/WICK |
| `expire_bars` | int | any int; <=0 nghĩa expiration tại C2 close |
| `hide_finished` | bool | true/false |
| `show_cisd` | bool | true/false |
| `cisd_lookback` | int | >= 1 |
| `cisd_setup_filter` | `ENUM_CRT_CISD_SETUP_FILTER` | `CISD_SETUP_WITH_CISD`, `CISD_SETUP_VALID`, `CISD_SETUP_EXPIRED`, `CISD_SETUP_INVALID`, `CISD_SETUP_COMBINE` |
| `show_labels` | bool | true/false |
| `show_level_labels` | bool | true/false |
| `show_c1h_on_ltf` | bool | true/false |
| `show_c1l_on_ltf` | bool | true/false |
| `show_eq_on_ltf` | bool | true/false |
| `debug` | bool | true/false |
| `prefix` | string | non-empty prefix |

- `CRT-DATA-S01`: SCRTConfig SHALL được tạo chỉ bởi CCRTConfigBuilder.
- `CRT-DATA-S02`: Module khác SHALL NOT tự sửa từng field config để thay đổi
  behavior ngoài config rebuild.

#### SCRTPattern

| Field | Ý nghĩa |
|---|---|
| `bull` | true cho bullish, false cho bearish |
| `c1_time/c2_time` | datetime HTF của C1/C2 |
| `c1_high/c1_low/c1_mid` | C1 reference và EQ |
| `c2_high/c2_low` | C2 extreme |
| `stop` | C2 low/high theo direction |
| `state` | enum lifecycle state |
| `state_time` | datetime của transition state đầu tiên |

- `CRT-DATA-S03`: Detection SHALL đặt state ban đầu `CRT_VALID`.
- `CRT-DATA-S04`: Lifecycle SHALL là owner duy nhất của transition `state`.
- `CRT-DATA-S05`: Drawing SHALL NOT thay đổi bất kỳ field nào của SCRTPattern.

#### SCISD và SCISDSearchState

- `CRT-DATA-S06`: CISD SHALL thuộc một pattern cụ thể và SHALL NOT tồn tại
  global ngoài EvaluationContext.
- `CRT-DATA-S07`: `found=false` SHALL có `leg_time=0`, `trigger_time=0`,
  `level=0.0`.
- `CRT-DATA-S08`: `found=true` SHALL có `leg_time>0`, `trigger_time>0`,
  `level` hợp lệ và `trigger_time >= c2_close`.
- `CRT-DATA-S09`: `search.done=true` SHALL cấm cập nhật extreme hoặc trigger thêm.
- `CRT-DATA-S10`: Search state SHALL được khởi tạo mới cho mỗi pattern evaluation.

#### SPatternWindow

- `CRT-DATA-S11`: `c2_close` SHALL là bar close time của C2.
- `CRT-DATA-S12`: `c3_end` SHALL là 0 hoặc time boundary theo WindowResolver.
- `CRT-DATA-S13`: `expire_time` SHALL >0 hoặc, với semantics expiring tại C2,
  SHALL bằng c2_close.

#### SScanStats

- `CRT-DATA-S14`: Các counter SHALL được khởi tạo bằng 0 trước scan.
- `CRT-DATA-S15`: Counter SHALL không vượt quota tương ứng.
- `CRT-DATA-S16`: `drawn` SHALL không được suy ra từ số chart object.

## 13. Logging và lỗi

- Với `InpEnableDebugLog=true`, Runtime ghi:
  - initialized HTF/LTF;
  - waiting for HTF history;
  - accepted/evaluated/hidden/drawn;
  - trạng thái data incomplete.
- Logging prefix: `[CRT MVP]`.
- Khi Runtime nhận config hoặc dependency không hợp lệ, OnInit trả
  `INIT_PARAMETERS_INCORRECT`.
- Khi `ObjectCreate` thất bại, ghi object type, name và mã lỗi MT5.
- Việc tạo một object thành công được xác nhận bằng `ObjectFind`.
- Deinit phải clear toàn bộ object theo prefix và redraw chart.

### 13.1 Boundary và error behavior

- `CRT-ERR-001`: HTF history ít hơn 5 bar SHALL báo waiting và SHALL NOT scan.
- `CRT-ERR-002`: HTF array length không đủ candidate SHALL trả scan false.
- `CRT-ERR-003`: LTF array rỗng SHALL đánh dấu `data_incomplete=true`.
- `CRT-ERR-004`: Một trong các LTF OHLC array thiếu dữ liệu SHALL đánh dấu
  `data_incomplete=true` và SHALL NOT evaluate pattern.
- `CRT-ERR-005`: C2 window không tìm được bar shift SHALL đánh dấu
  `data_incomplete=true`.
- `CRT-ERR-006`: Expiration time không resolve được SHALL đánh dấu
  `data_incomplete=true`.
- `CRT-ERR-007`: Data incomplete SHALL reset marker HTF/LTF để retry ở lần tính sau.
- `CRT-ERR-008`: Runtime SHALL NOT cache state final trong trường hợp data incomplete.
- `CRT-ERR-009`: Bar tại hoặc sau terminal LTF SHALL NOT được lifecycle xử lý.
- `CRT-ERR-010`: `expire_bars <= 0` SHALL đặt expiration tại C2 close.
- `CRT-ERR-011`: Nếu C2 chưa đủ history để resolve HTF future, expiration SHALL
  dùng thời lượng lý thuyết `c2_close + expire_bars * PeriodSeconds(htf)`.
- `CRT-ERR-012`: Bar trước C2 SHALL NOT kích hoạt expiration, invalidation hoặc target.
- `CRT-ERR-013`: ObjectCreate failure SHALL không làm abort scan/evaluation;
  SHALL chỉ ghi log và được verification bằng ObjectFind.
- `CRT-ERR-014`: Dependency pointer invalid SHALL làm initialization fail.
- `CRT-ERR-015`: Runtime SHALL NOT success-shape fallback sai dữ liệu:
  missing history SHALL được báo incomplete hoặc không evaluate.

## 14. Acceptance criteria

Phiên bản CRT được coi là đạt khi:

1. Cấu hình không hợp lệ không khởi tạo Runtime.
2. Tất cả cặp timeframe mapping đều đúng.
3. Cùng HTF/LTF/OHLC/config cho kết quả candidate và state giống nhau qua
   nhiều lần chạy.
4. Thay đổi thứ tự gọi lifecycle không làm thay đổi kết quả khi dữ liệu và
   state input đã được chuẩn hóa.
5. Mọi HTF/LTF array được xử lý theo convention index đã đặc tả; không có kết
   quả phụ thuộc vào caller pass array theo chiều ngẫu nhiên.
6. Candidate chỉ được accept khi sweep đúng một biên C1 và close nằm trong range.
7. Bullish/bearish stop, EQ, C1H/C1L được tính đúng.
8. CISD chỉ thuộc confirmation; không thay đổi state trong detection engine.
9. CISD được tìm trong C3/lookback và chỉ trigger sau C2 close.
10. Lifecycle tuân thủ `expiration -> invalidation -> CISD -> targets`.
11. Mọi state transition thuộc đúng transition table; banned transition không xảy ra.
12. Expiration không làm mất milestone CISD/TP1/TP2 đã đạt.
13. Bias/CISD/finished filters không thay đổi evaluation quota ngoài quy tắc riêng.
14. Quota evaluation/draw luôn không vượt giới hạn cấu hình.
15. HTF/LTF chart chỉ vẽ đúng phạm vi display tương ứng.
16. Drawing không tính toán hoặc sửa domain state.
17. Deinit clear object bằng prefix và redraw chart.
18. Unit test pass với `0 failed`.

## 15. Traceability matrix

### 15.1 Quy tắc đọc coverage

- `Verified`: test assertion xuất hiện `PASS` trong evidence run.
- `Failed`: assertion xuất hiện `FAIL`; requirement chưa conform.
- `Not covered`: chưa có assertion tự động trong evidence run.
- `Manual pending`: cần chart/terminal verification; unit fake không đủ.
- `Unmapped`: requirement chưa được liên kết với test hoặc verification cụ thể;
  mặc định chưa được xác minh.
- Requirement ID không có trong matrix tự động hoặc manual SHALL được xem là
  `Unmapped`; không được suy diễn coverage từ requirement cùng module hay test gần
  giống.
- Normative prose chưa có `CRT-*` requirement ID SHALL cũng được xem là
  `Unmapped` cho tới khi được định danh và map.
- Một test có thể trace tới nhiều requirement, nhưng mỗi test SHALL kiểm tra
  expected result cụ thể, không chỉ gọi code.
- Wildcard như `CRT-CISD-*` SHALL NOT được dùng làm bằng chứng thay cho danh
  sách test/requirement chính xác.

### 15.2 Coverage tự động đã chạy (evidence revision 1.5)

Evidence source: Journal `CRT_UnitTests.mq5`, `58 passed, 0 failed`, timestamp
`2026-12-30 09:34:24`, summary `spec_revision=1.5`,
`implementation_version=1.11`. Đây là evidence lịch sử cho baseline bốn mode,
không phải verification cho revision 1.6/mode INVALID. Assertion PASS khớp tên
trong Journal; các dòng `Historical PASS; superseded` chỉ thuộc run boolean
filter trước đó.

| Test assertion | Requirement được cover | Kết quả | Điều assertion chứng minh |
|---|---|---|---|
| `CRT_UnitTests_indicator_ltf_display_defaults_are_enabled` | `CRT-CFG-008`, `CRT-DRAW-005` | PASS | Ba cờ hiển thị LTF mặc định bật. |
| `CRT_UnitTests_cisd_setup_filter_defaults_to_with_cisd` | — | Historical PASS; superseded | Assertion cũ chỉ kiểm tra boolean `true`; không xác minh enum mặc định và các mode enum. |
| `CRT_UnitTests_cisd_setup_filter_enum_defaults_to_with_cisd` | `CRT-CFG-008` | PASS | Enum mặc định đúng `CISD_SETUP_WITH_CISD`. |
| `CRT_UnitTests_cisd_filter_modes_reach_config` | `CRT-CFG-009` | Historical PASS; partial | Run revision 1.5 xác minh bốn mode khi đó; chưa xác minh mode INVALID mới. |
| `CRT_UnitTests_invalid_cisd_filter_mode_rejected` | `CRT-CFG-009` | PASS (revision 1.5) | Enum ngoài miền (0 và 99) bị reject; miền hợp lệ revision 1.6 cần run lại. |
| `CRT_UnitTests_cisd_filter_with_cisd_uses_confirmation` | `CRT-RUNTIME-011` | PASS | `cisd.found=true` vẫn match khi lifecycle đã EXPIRED. |
| `CRT_UnitTests_cisd_filter_with_cisd_rejects_unconfirmed` | `CRT-RUNTIME-011` | PASS | `cisd.found=false` không match mode có CISD. |
| `CRT_UnitTests_cisd_filter_valid_matches_exact_state` | `CRT-RUNTIME-012` | PASS | State CRT_VALID match. |
| `CRT_UnitTests_cisd_filter_valid_excludes_other_states` | `CRT-RUNTIME-012` | PASS | State CRT_CISD không match mode VALID. |
| `CRT_UnitTests_cisd_filter_expired_matches_exact_state` | `CRT-RUNTIME-013` | PASS | State CRT_EXPIRED match. |
| `CRT_UnitTests_cisd_filter_expired_excludes_other_states` | `CRT-RUNTIME-013` | PASS | State CRT_INVALID không match mode EXPIRED. |
| `CRT_UnitTests_cisd_filter_invalid_matches_exact_state` | `CRT-RUNTIME-016` | Not covered | Test mới trong revision 1.6; chưa có Journal evidence. |
| `CRT_UnitTests_cisd_filter_invalid_excludes_other_states` | `CRT-RUNTIME-016` | Not covered | Test mới trong revision 1.6; chưa có Journal evidence. |
| `CRT_UnitTests_cisd_filter_combine_includes_all_states` | `CRT-RUNTIME-014` | PASS | Sáu lifecycle states match với `cisd.found` true và false. |
| `CRT_UnitTests_bias_filter_defaults_to_combine` | `CRT-CFG-008`, `CRT-RUNTIME-006` | PASS | Bias mặc định là COMBINE. |
| `CRT_UnitTests_level_labels_default_to_disabled` | `CRT-CFG-008`, `CRT-DRAW-007` | PASS | Level labels mặc định tắt. |
| `CRT_UnitTests_expiration_does_not_trigger_before_boundary` | `CRT-LIFE-T01` | PASS | Không expire trước boundary. |
| `CRT_UnitTests_valid_pattern_expires_at_boundary` | `CRT-LIFE-T01` | PASS | VALID expire đúng boundary. |
| `CRT_UnitTests_expiration_requires_after_c2` | `CRT-DATA-022`, `CRT-ERR-012` | PASS | Bar trước C2 không expire. |
| `CRT_UnitTests_expiration_preserves_cisd` | `CRT-LIFE-T10` | PASS | Expire không ghi đè state CISD. |
| `CRT_UnitTests_expiration_preserves_tp1` | `CRT-LIFE-T11` | PASS | Expire không ghi đè TP1. |
| `CRT_UnitTests_expiration_preserves_tp2` | `CRT-LIFE-T12` | PASS | Expire không ghi đè TP2. |
| `CRT_UnitTests_expiration_precedes_same_bar_invalidation_and_targets` | `CRT-LIFE-001`, `CRT-LIFE-003` | PASS | Expiration có precedence trên cùng bar. |
| `CRT_UnitTests_targets_advance_cisd_to_tp1_to_tp2` | `CRT-LIFE-T06`, `CRT-LIFE-T07` | PASS | State CISD tiến lần lượt qua TP1 và TP2 trên hai bar. |
| `CRT-DATA-004__array_length_mismatch_rejected` | `CRT-DATA-004`, `CRT-DATA-005` | PASS | Detection từ chối các input array lệch length. |
| `CRT-DATA-008__invalid_ohlc_rejected` | `CRT-DATA-008`, `CRT-DATA-009` | PASS | Detection từ chối impossible OHLC. |
| `CRT-DATA-010__duplicate_timestamp_rejected` | `CRT-DATA-006`, `CRT-DATA-010` | PASS | Detection từ chối duplicate timestamp. |
| `CRT-DATA-001__HTF_descending_order_enforced` | `CRT-DATA-001`, `CRT-DATA-007` | PASS | Detection từ chối HTF sai chiều. |
| `CRT-DET-001__valid_bullish_candidate_detected` | `CRT-DET-008`, `CRT-DET-006` | PASS | Candidate bullish hợp lệ được nhận diện; state khởi tạo VALID. Không assertion stop/EQ. |
| `CRT-DET-004__valid_bearish_candidate_detected` | `CRT-DET-009`, `CRT-DET-006` | PASS | Candidate bearish hợp lệ được nhận diện; state khởi tạo VALID. Không assertion stop/EQ. |
| `CRT-CISD-010__bullish_trigger_after_c2` | `CRT-CISD-010` | PASS | Bullish close vượt level sau extreme và C2 trigger CISD. |
| `CRT-CISD-006__same_extreme_keeps_first_index` | `CRT-CISD-005`, `CRT-CISD-006` | PASS | Equal low không thay extreme index đầu tiên. |
| `CRT-CISD-015__found_cisd_is_not_overwritten` | `CRT-CISD-014`, `CRT-CISD-015` | PASS | Search đã done không ghi đè CISD. |
| `CRT-DETERMINISM-001__repeat_cisd_run_matches` | `CRT-ARCH-002`, `CRT-CISD-015` | PASS | Hai run CISD với fixture giống nhau có result giống nhau. |
| `CRT-CISD-011__bearish_trigger_after_c2` | `CRT-CISD-011` | PASS | Bearish close xuống dưới level sau C2 trigger CISD. |
| `CRT-CISD-012__C3_boundary_prevents_trigger` | `CRT-CISD-012` | PASS | Không trigger tại/qua C3 boundary trong fixture. |
| `CRT-CISD-013__lookback_limit_prevents_trigger` | `CRT-CISD-013` | PASS | Search đóng khi fixture vượt lookback đã đặt. |
| `CRT-LIFE-I03__repeat_lifecycle_target_matches` | `CRT-LIFE-I03`, `CRT-ARCH-002` | PASS | Hai lần UpdateTargets trên cùng input cho cùng state/time. |
| `CRT_UnitTests_runtime_initializes_with_fake_dependencies` | `CRT-ARCH-005`, `CRT-RUNTIME-001` | PASS | Runtime init với fake provider/drawing thành công. |
| `CRT_UnitTests_scan_succeeds` | `CRT-RUNTIME-001` | PASS | Scan fake data thành công. |
| `CRT_UnitTests_eval_quota_exceeds_draw_quota` | `CRT-RUNTIME-003`, `CRT-RUNTIME-007` | PASS | Evaluation quota lớn hơn draw quota vẫn đạt eval quota. |
| `CRT_UnitTests_hide_finished_does_not_stop_evaluation` | `CRT-RUNTIME-003`, `CRT-RUNTIME-004` | PASS | Hide-finished không ngăn evaluation. |
| `CRT_UnitTests_draw_count_respects_limit` | `CRT-RUNTIME-005`, `CRT-RUNTIME-008` | PASS | Số draw không vượt quota. |
| `CRT_UnitTests_evaluated_patterns_reach_fake_provider` | `CRT-RUNTIME-003` | PASS | Mỗi evaluated pattern gọi fake LTF provider. |
| `CRT_UnitTests_default_ltf_display_flags_are_enabled` | `CRT-DRAW-005`, `CRT-DRAW-007` | PASS | Runtime truyền flags hiển thị mặc định. |
| `CRT_UnitTests_level_label_setting_reaches_runtime` | `CRT-DRAW-007` | PASS | Runtime truyền level-label option. |
| `CRT_UnitTests_cisd_setup_filter_reaches_runtime` | — | Historical PASS; superseded | Assertion cũ chỉ truyền boolean; không xác minh enum mapping của revision 1.5. |
| `CRT_UnitTests_cisd_setup_filter_enum_reaches_runtime` | `CRT-CFG-009` | PASS | Runtime/DrawingAdapter nhận mode COMBINE. |
| `CRT_UnitTests_bias_filter_reaches_runtime` | `CRT-RUNTIME-006` | PASS | Runtime truyền bias filter configuration. |
| `CRT_UnitTests_runtime_redraw_uses_drawing_adapter` | `CRT-DRAW-009` | PASS | Deinitialize gọi drawing redraw. |
| `CRT_UnitTests_runtime_initializes_with_ltf_lines_disabled` | `CRT-RUNTIME-001`, `CRT-DRAW-005` | PASS | Runtime init khi LTF line flags tắt. |
| `CRT_UnitTests_ltf_display_flags_do_not_change_eval_or_draw_quota` | `CRT-RUNTIME-009` | PASS | Thay display flags không đổi evaluation/draw quota trong fixture. |
| `CRT_UnitTests_disabled_ltf_flags_reach_drawing_adapter` | `CRT-DRAW-005`, `CRT-DRAW-007` | PASS | Adapter nhận các flag LTF đã tắt. |
| `CRT_UnitTests_level_labels_can_be_enabled` | `CRT-DRAW-007` | PASS | Adapter nhận level-label bật. |
| `CRT_UnitTests_runtime_initializes_with_cisd_draw_filter` | — | Historical PASS; superseded | Assertion cũ dùng bool; không xác minh enum input hiện tại. |
| `CRT_UnitTests_cisd_filter_does_not_change_evaluation_quota` | — | Historical PASS; superseded | Assertion cũ dùng bool; không chứng minh calculation isolation cho các enum mode. |
| `CRT_UnitTests_runtime_initializes_with_cisd_enum_filter` | `CRT-CFG-009`, `CRT-RUNTIME-010` | PASS | Runtime khởi tạo với mode có CISD. |
| `CRT_UnitTests_cisd_enum_filter_does_not_change_evaluation_quota` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015` | PASS | Evaluation vẫn chạy khi mode có CISD nhưng CISD detection tắt. |
| `CRT_UnitTests_runtime_initializes_with_down_bias` | `CRT-RUNTIME-001`, `CRT-RUNTIME-006` | PASS | Runtime init với DOWN bias. |
| `CRT_UnitTests_down_bias_excludes_bullish_draws_only` | `CRT-RUNTIME-003`, `CRT-RUNTIME-006` | PASS | DOWN bias loại bullish draw, không dừng evaluation. |
| `CRT_UnitTests_cisd_filter_with_cisd_preserves_calculation` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015` | PASS | Counters calculation không đổi; mode không có CISD match vẽ 0. |
| `CRT_UnitTests_cisd_filter_valid_preserves_calculation` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015` | PASS | Counters không đổi; chỉ CRT_VALID được vẽ (`drawn=1`). |
| `CRT_UnitTests_cisd_filter_expired_preserves_calculation` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015` | PASS | Counters không đổi; fixture không có EXPIRED (`drawn=0`). |
| `CRT_UnitTests_cisd_filter_combine_preserves_calculation` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015` | PASS | Counters không đổi; mọi evaluated pattern được vẽ (`drawn=3`). |
| `CRT_UnitTests_cisd_filter_invalid_preserves_calculation` | `CRT-RUNTIME-010`, `CRT-RUNTIME-015`, `CRT-RUNTIME-016` | Not covered | Assertion mới; cần xác minh INVALID filter chỉ đổi drawing, không đổi evaluation/lifecycle. |
| `CRT_UnitTests_cisd_filter_five_modes_reach_config` | `CRT-CFG-009` | Not covered | Assertion mới kiểm tra đủ năm enum modes trong ConfigBuilder. |

### 15.3 Coverage còn thiếu hoặc chưa đủ bằng chứng

Các mục dưới đây là test case tách biệt; không được xem là đã PASS. Mỗi case
có expected result và requirement cụ thể.

| Test ID đề xuất | Requirement | Input / điều kiện | Expected result | Status |
|---|---|---|---|---|
| `CRT-UT-CFG-012` | `CRT-CFG-001` | Parameterized qua đủ 7 enum timeframe pairs | Mỗi enum map đúng HTF/LTF và LTF ngắn hơn HTF | Not covered |
| `CRT-UT-CFG-013` | `CRT-CFG-002` | `lookback` âm, 0, 9 và 10 | Giá trị chuẩn hóa lần lượt 10, 10, 10, 10 | Not covered |
| `CRT-UT-CFG-014` | `CRT-CFG-003` | `max_eval_patterns` âm, 0 và dương | Âm thành 0; 0 giữ unlimited; dương giữ nguyên | Not covered |
| `CRT-UT-CFG-015` | `CRT-CFG-004` | `max_draw_patterns` âm, 0 và 1 | Giá trị nhỏ hơn 1 thành 1; 1 giữ nguyên | Not covered |
| `CRT-UT-CFG-016` | `CRT-CFG-005` | `cisd_lookback` âm, 0 và 1 | Giá trị nhỏ hơn 1 thành 1; 1 giữ nguyên | Not covered |
| `CRT-UT-DATA-011` | `CRT-DATA-006` | Một timestamp bằng 0 | Provider/engine reject stream | Not covered |
| `CRT-UT-DATA-012` | `CRT-DATA-006` | Một timestamp âm | Provider/engine reject stream | Not covered |
| `CRT-UT-DATA-013` | `CRT-DATA-008` | `open` chứa NaN | OHLC stream reject | Not covered |
| `CRT-UT-DATA-014` | `CRT-DATA-008` | Parameterized 11 subcases còn lại: open ±Infinity; high/low/close NaN, ±Infinity | Mỗi subcase reject OHLC stream | Not covered |
| `CRT-UT-DATA-015` | `CRT-DATA-002`, `CRT-DATA-007`, `CRT-DATA-020` | LTF timestamps tăng strictly | Evaluation chấp nhận và xử lý chronological | Not covered |
| `CRT-UT-DATA-016` | `CRT-DATA-002`, `CRT-DATA-007`, `CRT-DATA-020` | LTF timestamps giảm | Evaluation reject, `data_incomplete=true` | Not covered |
| `CRT-UT-DATA-017` | `CRT-DATA-006`, `CRT-DATA-010` | LTF timestamp trùng | Evaluation reject, `data_incomplete=true` | Not covered |
| `CRT-UT-DATA-018` | `CRT-DATA-011` | Có timestamp gap | Không chèn OHLC giả; bars thực xử lý theo chronological order | Not covered |
| `CRT-UT-DATA-019` | `CRT-DATA-012` | Bar span không khớp timeframe được cấu hình | Không reinterpret thành bar timeframe đích | Not covered |
| `CRT-UT-DET-011` | `CRT-DET-010` | C2 sweep cả C1H và C1L | Candidate reject | Not covered |
| `CRT-UT-DET-012` | `CRT-DET-010` | C2 không sweep biên C1 nào | Candidate reject | Not covered |
| `CRT-UT-DET-013` | `CRT-DET-008`, `CRT-DET-009` | C2 close bằng C1L | Candidate reject | Not covered |
| `CRT-UT-DET-014` | `CRT-DET-008`, `CRT-DET-009` | C2 close bằng C1H | Candidate reject | Not covered |
| `CRT-UT-DET-015` | `CRT-DET-007` | C1 range bằng 0 | Candidate reject | Not covered |
| `CRT-UT-DET-016` | `CRT-DET-007` | C2 range bằng 0 | Candidate reject | Not covered |
| `CRT-UT-DET-018` | `CRT-DET-011` | Bullish candidate: kiểm tra stop bằng C2 low | Stop exact match | Not covered |
| `CRT-UT-DET-019` | `CRT-DET-011` | Bearish candidate: kiểm tra stop bằng C2 high | Stop exact match | Not covered |
| `CRT-UT-DET-020` | `CRT-DET-012` | Bullish và bearish candidate: kiểm tra EQ | EQ bằng midpoint C1 exact | Not covered |
| `CRT-UT-CISD-011` | `CRT-CISD-004` | Hai break bar trước trigger | `break_index` giữ bar break đầu tiên | Not covered |
| `CRT-UT-CISD-012` | `CRT-CISD-007` | Bullish: extreme bar là bearish candle | Leg index/level khớp nhánh current counter candle | Not covered |
| `CRT-UT-CISD-013` | `CRT-CISD-007` | Bullish: extreme bar không counter, bar trước counter | Leg index/level lấy previous counter candle | Not covered |
| `CRT-UT-CISD-014` | `CRT-CISD-007` | Bullish: nhiều bearish candle liên tiếp | Leg scan dừng tại đầu chuỗi theo rule | Not covered |
| `CRT-UT-CISD-015` | `CRT-CISD-007` | Bearish: extreme bar là bullish candle | Leg index/level khớp nhánh current counter candle | Not covered |
| `CRT-UT-CISD-016` | `CRT-CISD-007` | Bearish: extreme bar không counter, bar trước counter | Leg index/level lấy previous counter candle | Not covered |
| `CRT-UT-CISD-017` | `CRT-CISD-007` | Bearish: nhiều bullish candle liên tiếp | Leg scan dừng tại đầu chuỗi theo rule | Not covered |
| `CRT-UT-CISD-018` | `CRT-CISD-008` | Bullish không tìm thấy leg | Fallback level=`high[i]`, leg index=`i` | Not covered |
| `CRT-UT-CISD-019` | `CRT-CISD-008` | Bearish không tìm thấy leg | Fallback level=`low[i]`, leg index=`i` | Not covered |
| `CRT-UT-CISD-020` | `CRT-CISD-010` | Bullish trigger close xảy ra trước C2 | Không trigger | Not covered |
| `CRT-UT-CISD-021` | `CRT-CISD-011` | Bearish trigger close xảy ra trước C2 | Không trigger | Not covered |
| `CRT-UT-CISD-022` | `CRT-CISD-010`, `CRT-CISD-011` | Trigger xảy ra trên extreme bar, không phải bar sau | Không trigger cùng bar extreme | Not covered |
| `CRT-UT-CISD-023` | `CRT-CISD-013` | `lookback=2`, break ở bar 1, extreme ở bar 1, trigger ở bar 2 (bar thứ hai tính cả break) | CISD trigger | Not covered |
| `CRT-UT-CISD-024` | `CRT-CISD-013` | `lookback=2`, trigger chỉ có ở bar 3 (bar thứ ba tính cả break) | Search done trước bar 3; không trigger | Not covered |
| `CRT-UT-CISD-025` | `CRT-CISD-010` | Bullish close bằng CISD level | Không trigger vì comparison strict `>` | Not covered |
| `CRT-UT-CISD-026` | `CRT-CISD-011` | Bearish close bằng CISD level | Không trigger vì comparison strict `<` | Not covered |
| `CRT-UT-CISD-027` | `CRT-CISD-005`, `CRT-CISD-006` | Bearish equal-high ở nhiều bar | Extreme index giữ bar đầu tiên | Not covered |
| `CRT-UT-CISD-028` | `CRT-CISD-007`, `CRT-CISD-009` | Tìm được leg bullish/bearish | `SCISD.level == open[leg_index]`, `leg_time == time[leg_index]` | Not covered |
| `CRT-UT-LIFE-011` | `CRT-LIFE-004` | Gọi invalidation/target trên `CRT_INVALID` | State và state_time không đổi | Not covered |
| `CRT-UT-LIFE-012` | `CRT-LIFE-004` | Gọi invalidation/target trên `CRT_EXPIRED` | State và state_time không đổi | Not covered |
| `CRT-UT-LIFE-013` | `CRT-LIFE-005` | Gọi target trên `CRT_TP2` | State và state_time không đổi | Not covered |
| `CRT-UT-LIFE-014` | `CRT-LIFE-T08` | CISD state, một bar chạm EQ và TP2 | State cuối TP2; CISD milestone giữ nguyên | Not covered |
| `CRT-UT-LIFE-015` | `CRT-LIFE-T09` | VALID state, một bar chạm EQ và TP2 | TP1 rồi TP2 được ghi nhận cùng bar | Not covered |
| `CRT-UT-LIFE-016` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bullish `INVALID_BY_CLOSE`, close dưới stop | Invalid | Not covered |
| `CRT-UT-LIFE-017` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bullish `INVALID_BY_CLOSE`, close bằng stop | Không invalid | Not covered |
| `CRT-UT-LIFE-018` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bearish `INVALID_BY_CLOSE`, close trên stop | Invalid | Not covered |
| `CRT-UT-LIFE-019` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bearish `INVALID_BY_CLOSE`, close bằng stop | Không invalid | Not covered |
| `CRT-UT-LIFE-020` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bullish `INVALID_BY_WICK`, low dưới stop | Invalid | Not covered |
| `CRT-UT-LIFE-021` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bullish `INVALID_BY_WICK`, low bằng stop | Không invalid | Not covered |
| `CRT-UT-LIFE-022` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bearish `INVALID_BY_WICK`, high trên stop | Invalid | Not covered |
| `CRT-UT-LIFE-023` | `CRT-LIFE-T02`, `CRT-LIFE-008` | Bearish `INVALID_BY_WICK`, high bằng stop | Không invalid | Not covered |
| `CRT-UT-ERR-011` | `CRT-ERR-001` | HTF history dưới 5 bar | Scan false; waiting log; không detection | Not covered |
| `CRT-UT-ERR-012` | `CRT-ERR-002`, `CRT-DET-004` | Detection nhận array không đủ index cho cặp C1/C2 | Candidate reject; không đọc ngoài bounds | Not covered |
| `CRT-UT-ERR-013` | `CRT-ERR-003` | LTF provider trả 0 bar | `data_incomplete=true`; pattern không evaluate | Not covered |
| `CRT-UT-ERR-014` | `CRT-ERR-004` | LTF CopyOpen thiếu một bar | `data_incomplete=true`; pattern không evaluate | Not covered |
| `CRT-UT-ERR-019` | `CRT-ERR-004` | LTF CopyHigh, CopyLow hoặc CopyClose thiếu một bar (parameterized 3 subcases) | Mỗi subcase `data_incomplete=true`; pattern không evaluate | Not covered |
| `CRT-UT-ERR-015` | `CRT-ERR-005` | C2 không resolve được exact HTF bar shift | Resolve false; data incomplete | Not covered |
| `CRT-UT-ERR-016` | `CRT-ERR-006` | Expiration time resolve về 0 khi cần bar time | Resolve false; data incomplete | Not covered |
| `CRT-UT-ERR-017` | `CRT-ERR-007` | Evaluation báo data incomplete | HTF/LTF markers reset để lần calculate kế tiếp retry | Not covered |
| `CRT-UT-ERR-020` | `CRT-ERR-008` | Evaluation báo data incomplete | State cuối không được cache/commit | Not covered |
| `CRT-UT-ERR-018` | `CRT-ERR-014` | Data hoặc drawing dependency pointer invalid | Initialize false, không chạy scan | Not covered |
| `CRT-UT-CFG-011` | `CRT-CFG-006` | Timeframe/config invalid | Initialize false; không chạy scan | Not covered |
| `CRT-UT-CFG-017` | `CRT-CFG-007` | Raw inputs thay đổi giữa các OnCalculate | Runtime dùng config đã rebuild trong scan kế tiếp | Not covered |
| `CRT-UT-ARCH-011` | `CRT-ARCH-001`, `CRT-DET-002` | Snapshot Detection output | Chỉ candidate fields được khởi tạo; lifecycle state là VALID | Not covered |
| `CRT-UT-ARCH-012` | `CRT-ARCH-001`, `CRT-CISD-002` | Snapshot pattern trước/sau CISD Detect | Pattern state, stop và target fields không đổi | Not covered |
| `CRT-UT-ARCH-013` | `CRT-ARCH-003`, `CRT-DATA-009` | Snapshot provider OHLC arrays trước/sau Evaluation | Mọi input array giữ nguyên | Not covered |
| `CRT-UT-DET-017` | `CRT-DET-005`, `CRT-DET-006` | Chạy Detect lặp lại cùng HTF input | Candidate fields/state giống nhau | Not covered |
| `CRT-UT-RUNTIME-011` | `CRT-ARCH-002`, `CRT-ARCH-004`, `CRT-RUNTIME-001` | Chạy full Runtime scan 2 lần cùng fake data/config | Candidate, lifecycle, CISD, stats và draw inputs giống nhau | Not covered |
| `CRT-UT-DRAW-011` | `CRT-DRAW-002` | Snapshot pattern/CISD trước/sau fake DrawingAdapter | Domain fields không đổi | Not covered |
| `CRT-REVIEW-DRAW-001` | `CRT-DRAW-001` | Review dependencies/call sites của DrawingAdapter | Chỉ consume kết quả evaluated; không gọi lại Detection/CISD/Lifecycle | Not covered |
| `CRT-UT-DRAW-012` | `CRT-DRAW-006`, `CRT-ERR-013` | Fake native object create failure | Lỗi được log; evaluation/scan tiếp tục; domain state không đổi | Manual pending / unit seam needed |
| `CRT-MANUAL-CHART-011` | `CRT-DRAW-004` | Gắn indicator trên HTF chart | Chỉ C1 range được vẽ; không có LTF setup/stop/EQ/CISD | Manual pending |
| `CRT-MANUAL-CHART-012` | `CRT-DRAW-010` | Gắn indicator trên timeframe ngoài HTF/LTF | Không scan hoặc redraw setup | Manual pending |
| `CRT-MANUAL-CHART-013` | `CRT-DRAW-005` | Gắn indicator trên LTF chart với từng tổ hợp show-C1H/C1L/EQ | Chỉ line tương ứng flag được vẽ; setup vẫn hiển thị đúng | Manual pending |
| `CRT-MANUAL-CHART-014` | `CRT-DRAW-007` | Tách riêng `InpShowLabels` và `InpShowLevelLabels` bật/tắt | Text object theo flag; tắt level labels không ẩn level lines | Manual pending |
| `CRT-MANUAL-CHART-015` | `CRT-DRAW-011` | Kiểm tra object name, prefix, start/end time của từng mức | Mọi object khớp mapping name và đúng geometry/time | Manual pending |
| `CRT-MANUAL-CHART-016` | `CRT-DRAW-012` | Kiểm tra colors, style và width của C1H/C1L/EQ/SL/state | Mỗi object dùng đúng presentation properties | Manual pending |
| `CRT-MANUAL-CHART-017` | `CRT-DRAW-013` | Tạo bullish/bearish state và CISD labels | Caption khớp direction và state | Manual pending |
| `CRT-MANUAL-CHART-018` | `CRT-DRAW-003` | Gọi clear khi chart có object thuộc prefix CRT và prefix khác | Chỉ object thuộc prefix cấu hình bị xóa | Manual pending |
| `CRT-MANUAL-CHART-019` | `CRT-DRAW-008` | Deinitialize indicator khi chart có object thuộc prefix CRT | Deinitialize xóa toàn bộ object theo prefix cấu hình | Manual pending |
| `CRT-MANUAL-CHART-020` | `CRT-DRAW-009` | Theo dõi chart redraw sau deinitialize/clear | Chart redraw được request sau khi clear hoàn tất | Manual pending |
| `CRT-MANUAL-CHART-021` | `CRT-RUNTIME-010`, `CRT-RUNTIME-011`, `CRT-RUNTIME-012`, `CRT-RUNTIME-013`, `CRT-RUNTIME-014`, `CRT-RUNTIME-015` | Trên cùng chart/data, giữ Bias=COMBINE và HideFinished=false; so COMBINE với VALID | VALID vẽ các setup nhãn CRT_VALID; `valid=matches`; accepted/evaluated giữ nguyên | Manual pending |
| `CRT-MANUAL-CHART-022` | `CRT-RUNTIME-016` | Trên cùng chart/data, giữ Bias=COMBINE và HideFinished=false; chọn INVALID rồi COMBINE | INVALID chỉ vẽ setup state CRT_INVALID; diagnostic `invalid=matches`; accepted/evaluated giữ nguyên | Manual pending |

- `CRT-TEST-001`: Mỗi normative requirement SHALL có test/verification row chính
  xác, hoặc SHALL mặc định là `Unmapped` cho tới khi row đó được thêm.
- `CRT-TEST-002`: Các test mới SHOULD dùng deterministic fake data, không dựa
  vào giá live.
- `CRT-TEST-003`: Manual test SHALL NOT thay unit test cho domain state transition.
- `CRT-TEST-004`: Native chart verification chỉ chứng minh presentation và
  terminal object lifecycle.
- `CRT-TEST-005`: Sau khi test chạy, trạng thái `Not covered` chỉ được đổi thành
  `Verified` khi log PASS có test ID tương ứng được ghi nhận.
- `CRT-TEST-006`: Không dùng wildcard nhóm requirement làm thay thế mapping
  từng case.
- `CRT-TEST-007`: Requirement có trạng thái `Unmapped` hoặc `Not covered` SHALL
  NOT được tính là implementation conformance verified.

## 15.4 Kết quả audit tiêu chuẩn SRS

Audit dựa trên [SoftwareRequirementsSpecification.md](../../SoftwareRequirementsSpecification.md).
Audit này đánh giá chất lượng của Software Requirements Specification, không
đồng nhất với chứng minh implementation. Kết quả industry-ready áp dụng cho
đặc tả; implementation conformance SHALL được xác minh riêng bằng test evidence.

| Tiêu chí | Trạng thái đặc tả | Đánh giá |
|---|---|---|
| Unambiguous | Pass | Có metadata, glossary, normative language, ID và state/data contracts. |
| Complete | Pass | Bao phủ scope, config, data, algorithm, lifecycle, drawing, lỗi, edge case và verification. |
| Consistent | Pass | Rule thuật toán, state table, ownership và error behavior không có yêu cầu xung đột trong revision. |
| Traceable | Pass | Có requirement IDs, module owner, test IDs/verifications và maintenance rule. |
| Verifiable | Pass | Có acceptance criteria, test matrix và measurable pass/fail evidence. |
| Atomic | Pass | Requirement được viết theo ID/rule đơn trách nhiệm; prose mô tả dùng cho context. |
| Modular | Pass | Detection, CISD, lifecycle, runtime và drawing có owner riêng. |
| Deterministic | Pass | Có ordering, tie-breaking, state transition và OHLC contract xác định. |
| Versioned | Pass | Có metadata document revision, implementation version và audit date. |

### 15.5 Conformance và release gate

- `CRT-CONFORM-001`: Một requirement SHALL được ở một trong ba trạng thái:
  `Implemented`, `Not Implemented` hoặc `Excluded`.
- `CRT-CONFORM-002`: `Implemented` SHALL có unit evidence hoặc verified integration evidence.
- `CRT-CONFORM-003`: `Excluded` SHALL có owner, lý do và revision approval.
- `CRT-CONFORM-004`: Release SHALL NOT claim industry-ready implementation khi còn
  requirement normative ở trạng thái `Not Implemented`.
- `CRT-CONFORM-005`: Tài liệu SHALL giữ trạng thái industry-ready độc lập với
  implementation conformance: đặc tả có thể pass dù implementation chưa được test đầy đủ.
- `CRT-CONFORM-006`: Khi release implementation, traceability SHALL ghi pass/fail,
  environment, revision, test output và ngày verification.
- `CRT-CONFORM-007`: Thay đổi requirement SHALL yêu cầu revision tăng và review
  lại module ownership, state contract và test mapping.

### 15.6 Evidence status hiện tại

| Evidence | Trạng thái | Nhận xét |
|---|---|---|
| Lifecycle unit suite | `Verified` | Journal MT5 của revision 1.5 ghi lifecycle assertions PASS trong suite 58 PASS, 0 FAIL. |
| Runtime/filter/drawing unit suite | `Partially Verified` | Unit suite revision 1.5 xác minh bốn enum modes và calculation invariance; mode INVALID revision 1.6 chưa chạy; chart behavior cần evidence terminal riêng. |
| CISD Setup Filter revision 1.6 | `Partially Verified` | Bốn mode cũ có evidence unit revision 1.5; membership/invariance/config cho INVALID và chart report vẫn pending. |
| OHLC contract | `Partially Verified` | PASS length mismatch, impossible OHLC, duplicate timestamp, HTF descending; chưa có test cho mọi invalid-time/NaN/LTF-order boundary. |
| Detection | `Partially Verified` | PASS candidate bullish/bearish và invalid data rejection; chưa có exhaustive boundary matrix. |
| CISD algorithm | `Partially Verified` | PASS bullish/bearish trigger, equal extreme, non-overwrite, C3 boundary và lookback; chưa có fixture riêng cho mọi leg/fallback/tie boundary. |
| Determinism repeat run | `Partially Verified` | PASS repeated CISD result và repeated lifecycle target result; chưa chứng minh toàn Runtime/scan/draw order. |
| Native chart verification | `Partially Verified` | Có log Runtime scan/draw thực tế; chưa có evidence object/label/failure paths đầy đủ. |

#### Evidence run đã nhận

| Thuộc tính | Giá trị |
|---|---|
| Test script | `CRT_UnitTests.mq5` |
| Journal timestamp | `2026-12-30 09:34:24` |
| Specification revision in test summary | `1.5` |
| Current baseline revision | `1.6` |
| Implementation property version | `1.11` |
| Result | `58 passed, 0 failed` |
| Conformance summary | `CRT_CONFORMANCE_SUMMARY spec_revision=1.5 implementation_version=1.11 passed=58 failed=0` |

Run 58/0 verifies the automated assertions in section 15.2 that were present
for revision 1.5, including its four filter modes and calculation isolation on
deterministic fake data. It does not verify the new INVALID mode, its ConfigBuilder
acceptance or its calculation-isolation assertion in revision 1.6. The older
45/0 run (`2026-12-30 09:02:13`, spec 1.1, implementation 1.10) predates the enum
change and remains historical only. Neither unit run verifies the reported
real-chart case where mode VALID appears empty; that requires the indicator's
`CISD setup filter` diagnostic line.

Các assertion mới xuất hiện trong Journal gồm:

- `CRT-DATA-004__array_length_mismatch_rejected`
- `CRT-DATA-008__invalid_ohlc_rejected`
- `CRT-DATA-010__duplicate_timestamp_rejected`
- `CRT-DATA-001__HTF_descending_order_enforced`
- `CRT-DET-001__valid_bullish_candidate_detected`
- `CRT-DET-004__valid_bearish_candidate_detected`
- `CRT-CISD-010__bullish_trigger_after_c2`
- `CRT-CISD-006__same_extreme_keeps_first_index`
- `CRT-CISD-015__found_cisd_is_not_overwritten`
- `CRT-CISD-011__bearish_trigger_after_c2`
- `CRT-CISD-012__C3_boundary_prevents_trigger`
- `CRT-CISD-013__lookback_limit_prevents_trigger`
- `CRT-DETERMINISM-001__repeat_cisd_run_matches`
- `CRT-LIFE-I03__repeat_lifecycle_target_matches`

- Log cũ `31 passed, 0 failed` (trước khi thêm assertion conformance) SHALL NOT
  được dùng làm bằng chứng cho toàn bộ nhóm OHLC, CISD hoặc determinism.
- Log 58/0 SHALL được dùng làm evidence cho các assertion liệt kê ở trên, không
  tự động xác minh toàn bộ requirement cùng nhóm.
- Log 45/0 implementation 1.10 SHALL chỉ được giữ làm historical evidence cho
  các assertion phù hợp; không chứng minh enum modes của revision 1.5.
- Evidence hiện tại SHALL được ghi là `Baseline unit conformance`,
  không phải `Industry-ready implementation conformance`.
- Từng dòng trong coverage matrix SHALL chỉ chuyển sang `Verified` sau khi log
  có PASS cho đúng assertion/test ID hoặc manual evidence được ghi nhận.
- Release evidence SHALL giữ timestamp, implementation version và spec revision
  cùng với kết quả PASS/FAIL.

## 16. Kiểm thử

Coverage phải được đọc theo ma trận tại mục 15:

- [Tài liệu kiểm thử CRT](testing.md)
- [Unit test CRT](../../../Tests/Unit/CRT_UnitTests.mq5)

Chỉ các dòng `Verified` có log PASS theo đúng test ID mới được tính là evidence
đã chạy. Các dòng `Not covered` và `Manual pending` là công việc chưa hoàn tất;
chúng không được tính vào tổng số test PASS.
