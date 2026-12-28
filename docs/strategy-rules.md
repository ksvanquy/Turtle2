# Luật chiến lược

Tài liệu này mô tả hành vi hiện tại của implementation; không thay thế quy định quản trị rủi ro ngoài repo.

## Hai hệ thống

| Tham số | System 1 | System 2 |
|---|---:|---:|
| Entry High/Low | 20 nến | 55 nến |
| Exit High/Low | 10 nến | 20 nến |
| Failsafe 55 nến | Có | Không |

Các kênh loại trừ nến hiện tại. Tín hiệu breakout mua xảy ra trên mức cao; breakout bán xảy ra trên mức thấp.

Các quy tắc chiến lược dựa trên bộ luật Turtle gốc:
[Original Turtle Rules](https://www.tradingblox.com/originalturtles/originalturtlerules.htm)
([PDF](https://www.tradingblox.com/originalturtles/originalturtlerules.pdf)).
Indicator này không phải công cụ thực thi giao dịch.

## N

N là 20-period Wilder average của True Range:

```text
True Range = max(high, close_n-1) - min(low, close_n-1)
N = average(True Range, 20)
```

Trước khi đủ 20 nến, N không có giá trị.

## Entry

- Breakout mua: giá > Entry High; giá mô phỏng ít nhất tick phía trên mức kênh.
- Breakout bán: giá < Entry Low; giá mô phỏng ít nhất tick phía dưới mức kênh.
- System 1 có bộ lọc virtual:
  - breakout virtual trước đó thắng thì breakout 20 nến kế tiếp bị bỏ qua;
  - breakout trước đó thua thì breakout 20 nến kế tiếp được nhận;
  - breakout 20 nến bị bỏ qua vẫn có thể tạo tín hiệu Failsafe 55.

## Thứ tự xử lý OHLC trên D1

Replay D1 dùng các kênh và N đã đóng; nó không hủy nến khi OHLC không xác định
được đường đi giá. Các trường hợp dưới đây được áp dụng theo thứ tự ưu tiên:

1. Nếu Open đã vượt Stop thì Stop khớp tại Open (LONG: `Open <= Stop`;
   SHORT: `Open >= Stop`). Nếu Open vượt hẳn channel exit (LONG:
   `Open < Exit Low`; SHORT: `Open > Exit High`), đóng toàn bộ Unit tại Open.
   Channel chỉ được coi là vượt khi Open ít nhất một tick ở phía ngoài mức.
2. Nếu intrabar chạm cả Stop và channel exit, xử lý mức gần Open hơn trước;
   nếu khoảng cách bằng nhau, Stop trước. Stop từng phần tiếp tục xét các mức
   còn lại. Channel exit đóng toàn bộ Unit còn lại.
3. Nếu đóng hết vị thế rồi breakout ngược chiều xuất hiện cùng nến, ghi Exit
   trước rồi xét Entry ngược chiều.
4. Nếu breakout cùng chiều vị thế vừa đóng, chỉ ghi Exit, không vào lại trong
   nến đó.
5. Nếu vị thế đang mở và nến chạm Add cùng Stop/channel exit, nhưng Open chưa
   vượt mức exit, áp dụng giả định bất lợi: xử lý tất cả Add hợp lệ đã chạm
   trước Exit.
6. Sau Entry/Add, nếu cùng nến chạm Stop mới, Close ở phía ngoài Stop thì Stop
   khớp; nếu Close không vượt Stop thì giữ vị thế và đánh dấu giả định. Không
   dùng giả định giữ vị thế này nếu Stop của vị thế trước Add đã bị chạm trong
   cùng nến; khi đó vẫn xử lý Exit theo Rule 5.
7. Khi đang flat mà nến phá cả hai biên Entry, không vào lệnh.

Sau khi Open đã làm khớp một phần Stop, không Add thêm trong nến đó; các Unit
còn lại tiếp tục được xét theo High/Low. Mọi fill do gap Open được ghi tại Open.
Fill Stop intrabar ở mức Stop; fill channel intrabar giữ quy ước một tick ngoài
kênh. Stop partial tiếp tục xét các Unit còn lại.

Chỉ các nến phải dùng giả định của Rule 5, Rule 6 (trường hợp giữ vị thế), hoặc
Rule 7 mới có cờ và marker “OHLC ASSUMPTION”. Những nến đó vẫn cập nhật state và
events bình thường. Các quy tắc này cũng áp dụng cho virtual System 1. Nếu
virtual System 1 đóng rồi có breakout ngược chiều, ghi kết quả thắng/thua trước,
sau đó mở virtual trade mới theo breakout. Virtual thắng thì breakout 20 nến
không mở lệnh thật, nhưng Failsafe 55 vẫn có thể mở; virtual thua thì breakout
20 nến được phép mở lệnh thật. Breakout cùng chiều virtual vừa đóng không mở lại
virtual trong cùng D1 bar. Khi refinement H1/M1, quy tắc không vào lại cùng
hướng được giữ xuyên suốt các nến con của ngày; LONG và SHORT được theo dõi
riêng, và virtual trade có bộ cờ riêng.

## H1 và M1 refinement cho nến có giả định

Chỉ các nến D1 còn cờ giả định sau Giai đoạn 1 mới thử refinement bằng H1.
Adapter dùng API chung `TurtleIndicatorIntrabarReplay(PERIOD_H1, ...)`.
Adapter gọi `CopyRates` theo timeframe được truyền vào rồi chuyển rates cho
`TurtleIntrabarReplayRates`. Replay layer chỉ dùng nến con có thời gian mở trong
`[time[i], time[i] + 24h)` và không yêu cầu đủ 24 nến; High/Low gộp phải khớp
High/Low D1 trong sai số tối đa một tick.

Khi hợp lệ, duyệt H1 tăng dần theo thời gian và cập nhật state sau từng nến.
N, Entry/Exit channels và Failsafe vẫn lấy từ D1 đã đóng. Nếu H1 thiếu hoặc
High/Low không khớp hoặc H1 vẫn còn giả định, thử lại cùng API với
`PERIOD_M1`. M1 phải khớp High/Low D1 trong sai số tối đa một tick; khi hợp lệ,
duyệt M1 tăng dần theo thời gian với cùng các mức D1 cố định. Nếu M1 thiếu hoặc
High/Low không khớp, giữ kết quả refinement H1 nếu đã hợp lệ, nếu không thì
giữ kết quả Giai đoạn 1.
Nếu H1 hoặc M1 chưa đồng bộ, indicator không chờ bằng vòng lặp: nó tạm commit
kết quả tốt nhất hiện có, rồi ở `OnCalculate` tiếp theo thử lại. Khi series cần
thiết sẵn sàng, replay từ checkpoint trước D1 sớm nhất đang chờ và tính lại các
nến sau nó; lần sửa lịch sử này không phát alert mới. Marker D1 được xóa nếu
chuỗi con được chọn không còn nến nào phải dùng giả định. Một nến M1 vẫn có thể
còn OHLC ASSUMPTION nếu thứ tự giá bên trong phút không xác định được.

## Unit và Add

- Tối đa 4 Unit.
- Unit đầu khớp tại breakout có điều chỉnh tick.
- Unit mới được thêm sau mỗi `0.5N` theo hướng vị thế.
- Mức Add lấy theo giá khớp gần nhất.
- Khi Unit mới khớp, mọi stop hiện có dịch `0.5N` theo hướng vị thế.
- Không thêm Unit vượt mức 4.

## Stop và Exit

- Stop ban đầu mỗi Unit cách Entry `2N`.
- Khi stop chạm, Unit giảm dần; stop một phần không đóng toàn bộ vị thế nếu còn Unit.
- Sau một Stop từng phần, không Add thêm trong cùng nến.
- System 1 thoát bằng kênh 10 nến.
- System 2 thoát bằng kênh 20 nến.
- Không có Take Profit cố định.

## Sizing Unit

### Công thức Turtle gốc

`N` là khoảng biến động theo giá, không phải số tiền. Giá trị biến động bằng USD
của `1N` cho 1 lot được tính từ thông số hợp đồng:

```text
dollar_volatility_per_lot = N / tick_size * tick_value_loss
unit_risk_budget = equity * risk_percent / 100
raw_unit_lots = unit_risk_budget / dollar_volatility_per_lot
unit_lots = floor(raw_unit_lots / volume_step) * volume_step
```

Theo cách định nghĩa Unit gốc, `risk_percent=1` có nghĩa biến động `1N` của
một Unit xấp xỉ 1% equity. Stop ban đầu cách Entry `2N`, nên nếu stop đó khớp
đúng giá thì lỗ của một Unit ban đầu xấp xỉ **2% equity**, chưa tính gap, phí
và trượt giá.

### Ví dụ: equity $10,000 USD

Giả sử tài khoản USD và thông số giả định của symbol:

| Thông số | Giá trị |
|---|---:|
| Equity | $10,000 |
| Risk per Unit | 1% |
| `N` | 2.00 đơn vị giá |
| Tick size | 0.01 |
| Tick value loss | $1.00 mỗi tick cho 1 lot |
| Volume step | 0.10 lot |

1. Ngân sách biến động `1N` cho một Unit là `$10,000 * 1% = $100`.
2. Với 1 lot, `1N` tương đương `2.00 / 0.01 = 200` ticks, tức
   `200 * $1 = $200`.
3. Kích thước thô là `$100 / $200 = 0.50` lot. Nó vừa đúng volume step,
   nên Unit là **0.50 lot**.
4. `2N = 4.00` đơn vị giá, tương đương 400 ticks. Stop ban đầu của Unit
   0.50 lot có mức lỗ lý thuyết `400 * $1 * 0.50 = $200`, tức 2% equity.

Với Entry LONG giả định tại 100.00, mỗi Add cách nhau `0.5N = 1.00`. Khi
thêm Unit, stop của các Unit trước được dịch lên `0.5N`; minh họa theo luật
hiện tại:

| Unit | Giá Entry | Stop sau lần Add | Khoảng cách Entry tới stop |
|---|---:|---:|---:|
| 1 | 100.00 | 99.00 sau khi đủ 4 Unit | 0.5N |
| 2 | 101.00 | 99.00 sau khi đủ 4 Unit | 1N |
| 3 | 102.00 | 99.00 sau khi đủ 4 Unit | 1.5N |
| 4 | 103.00 | 99.00 sau khi đủ 4 Unit | 2N |

Ở mức stop 99.00, giá trị 1.00 đơn vị giá của 0.50 lot là `$50`. Lỗ lý
thuyết của bốn Unit lần lượt là `$50`, `$100`, `$150`, `$200`, tổng **$500
(5% equity)**. Đây là phép minh họa với N và tick value cố định; thực tế thông
số symbol, gap, phí và cách khớp có thể làm kết quả khác.

### Làm tròn và giới hạn của broker

- Nếu `N=2.30` với cùng tick specs, dollar volatility là `$230/lot`;
  `$100 / $230 = 0.4348` lot. Với step `0.10`, làm tròn xuống thành
  `0.40` lot, không làm tròn lên.
- Nếu kết quả làm tròn thấp hơn volume minimum, Indicator trả `0.00 lot`;
  ví dụ `0.50` lot nhưng minimum là `0.60`.
- Nếu cấu hình risk trong ví dụ chính tăng từ 1% lên 2%, ngân sách `1N` tăng
  từ `$100` lên `$200`, nên kích thước thô tăng từ `0.50` lên `1.00` lot.
- Nếu `N=0.05`, tick size `0.01` và tick value `$1`, kích thước thô là
  `$100 / (0.05 / 0.01 * $1) = 20` lot. Khi volume maximum là `10` lot,
  kết quả bị giới hạn ở `10` lot; mức trần này làm dollar volatility thực tế
  thấp hơn ngân sách mục tiêu.

### Khác biệt với sizing hiện tại của Indicator

Implementation hiện tại dùng khoảng stop `2N` làm mẫu số:

```text
indicator_lots = equity * risk_percent / 100
                 / (2N / tick_size * tick_value_loss)
```

Với ví dụ trên, công thức hiện tại cho `0.25` lot thay vì `0.50` lot. Do đó
`InpRiskPercent=1` trong Indicator hiện có nghĩa là rủi ro lý thuyết tại stop
`2N` bằng 1% equity; đây là cách sizing theo **rủi ro tại stop**, không phải
cách định nghĩa Unit gốc theo biến động `1N`. Phần phân biệt này cần lưu ý khi
so sánh khối lượng hiển thị với công thức Turtle gốc.
