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

## Nến OHLC mơ hồ: giới hạn replay, không phải luật Turtle

Bộ luật Turtle gốc định nghĩa các mức Entry, Add, Stop và Exit. “Nến mơ hồ”
không phải một setup hay tín hiệu bổ sung của chiến lược; đây là giới hạn khi
replay chỉ có OHLC. OHLC cho biết Open, High, Low và Close nhưng không cho biết
giá đã đi qua các mức nào trước/sau nhau trong nến. Vì vậy không thể tự khẳng
định thứ tự khớp chỉ từ các giá trị này.

Implementation đánh dấu một nến mơ hồ khi các sự kiện cần thứ tự hóa cùng xảy ra,
ví dụ:

- cùng nến chạm cả breakout mua và breakout bán;
- breakout mới trùng với kết quả đóng virtual System 1;
- stop và channel exit cùng bị chạm, kể cả lệnh virtual;
- Add cùng nến với stop/channel exit;
- Entry/Add mới cùng nến chạm stop vừa phát sinh;
- thoát hết vị thế cùng nến có breakout mới.

Khi phát hiện mơ hồ, implementation loại bỏ toàn bộ thay đổi state và event dự
kiến của nến đó, giữ state từ trước nến. Marker trên chart chỉ báo nến bị bỏ
qua; nó không khẳng định lệnh đã hoặc chưa khớp.

- `InpPauseOnAmbiguousOHLC=false` (mặc định): bỏ qua nến đó rồi tiếp tục replay
  từ state trước nến ở nến kế tiếp.
- `InpPauseOnAmbiguousOHLC=true`: giữ state trước nến và dừng replay tại đó.

Ở chế độ mặc định, bỏ qua nến không có nghĩa là Stop chắc chắn không bị chạm.
Ví dụ, nếu OHLC chạm cả Stop và một mức Exit, mô phỏng không chọn mức nào đã
khớp; state cũ được giữ để có thể xem các setup tiếp theo. Kết quả sau đó là
visualization theo chính sách bỏ qua, không phải lịch sử khớp lệnh xác nhận.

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
- System 1 thoát bằng kênh 10 nến.
- System 2 thoát bằng kênh 20 nến.
- Không có Take Profit cố định.
- Sau khi thoát toàn bộ, một breakout mới trong cùng nến được coi là mơ hồ;
  xử lý theo chính sách tại mục “Nến OHLC mơ hồ”, thay vì giả định thứ tự
  thoát/đảo chiều.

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
