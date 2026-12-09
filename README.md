# App quản lý chi tiêu

Ứng dụng iPhone bằng SwiftUI để ghi khoản chi theo ngày và xem tổng chi tháng. Ứng dụng dùng tiếng Việt, hiển thị số tiền bằng VND và lưu dữ liệu trên thiết bị bằng SwiftData.

## Sử dụng

- Nhấn **Thêm khoản chi** rồi nhập nội dung, số tiền nguyên dương và ngày chi.
- Danh sách nhóm các khoản chi theo ngày và hiển thị tổng của mỗi ngày.
- Dùng hai mũi tên trên thẻ tổng chi để xem tháng trước hoặc tháng sau. Tổng tháng cập nhật sau mỗi lần thêm, sửa hoặc xóa.
- Chạm vào khoản chi để sửa, hoặc vuốt sang trái để xóa.

## Chạy trên iPhone

1. Mở `ChiTieu.xcodeproj` trong Xcode 15 trở lên trên máy Mac.
2. Chọn scheme **ChiTieu** và một iPhone Simulator chạy iOS 17 trở lên, rồi nhấn **Run**.
3. Khi chạy trên iPhone thật, chọn tài khoản Apple của bạn trong **Signing & Capabilities → Team**, chọn iPhone làm thiết bị đích và nhấn **Run**.
