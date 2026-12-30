Tiêu chí đặc tả kỹ thuật chuẩn
Một đặc tả CRT theo tiêu chuẩn ngành nên đáp ứng các đặc tính sau:

Unambiguous — không mơ hồ: chỉ có một cách hiểu.
Complete — đầy đủ: mô tả behavior, data, lỗi, edge case và ràng buộc.
Consistent — nhất quán: không có yêu cầu xung đột.
Traceable — truy vết được: yêu cầu liên kết được với implementation và test.
Verifiable — có thể kiểm chứng: mọi yêu cầu đều có test hoặc phương pháp xác minh.
Atomic — một trách nhiệm mỗi yêu cầu: không ghép nhiều rule trong một câu.
Modular: phân tách rõ data, detection, confirmation, lifecycle và presentation.
Deterministic: cùng input/config/state cho kết quả giống nhau.
Versioned: ghi rõ phiên bản implementation và ngày revision.
Có thể tham chiếu:

ISO/IEEE 29148 cho Software Requirements Specification.
RFC 2119 cho ý nghĩa MUST/SHALL/SHOULD/MAY.
INCOSE cho yêu cầu hoàn chỉnh, khả thi và khả năng kiểm chứng.