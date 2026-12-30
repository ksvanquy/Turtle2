# Đặc tả CRT

Thư mục này chứa đặc tả nghiệp vụ và kỹ thuật của indicator CRT.

- [Đặc tả hệ thống](specification.md)
- Implementation: [Indicators/CRT/CRT.mq5](../../../Indicators/CRT/CRT.mq5)
- Unit test: [Tests/Unit/CRT_UnitTests.mq5](../../../Tests/Unit/CRT_UnitTests.mq5)
- Tài liệu kiến trúc: [architecture.md](architecture.md)
- Luật chiến lược: [strategy-rules.md](strategy-rules.md)
- Hướng dẫn kiểm thử: [testing.md](testing.md)

Ma trận tại mục 15 của đặc tả phân biệt evidence đã chạy với test chưa chạy,
kiểm thử thủ công đang chờ và requirement chưa được map. Coverage còn thiếu
không được tính là implementation conformance.

`InpCISDSetupFilter` có năm mode: `CISD_SETUP_WITH_CISD`, `CISD_SETUP_VALID`,
`CISD_SETUP_EXPIRED`, `CISD_SETUP_INVALID` và `CISD_SETUP_COMBINE`. Filter chỉ
tác động drawing sau evaluation; không thay đổi calculation hoặc lifecycle.
Khi báo lỗi mode lọc, gửi thêm dòng Journal `CISD setup filter` có `mode`,
`valid`, `confirmed_cisd`, `expired`, `invalid` và `matches`.
