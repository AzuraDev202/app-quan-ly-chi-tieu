# App quản lý chi tiêu

Ứng dụng iPhone bằng SwiftUI để ghi chi phí từng căn trọ theo ngày và xem tổng chi theo tháng. Ứng dụng dùng tiếng Việt, hiển thị số tiền bằng VND và lưu dữ liệu trên thiết bị bằng SwiftData.

## Sử dụng

- Chọn ngày trên **Lịch chi phí**. Số trên ô lịch cho biết có bao nhiêu khoản chi theo bộ lọc hiện tại.
- Khi một ngày có nhiều khoản, lịch hiện 3 khoản ghi gần nhất. Chọn **Xem cả … khoản chi** để xem danh sách theo căn, xem tổng từng căn và tìm theo nội dung hoặc tên căn.
- Nhấn **Thêm khoản chi** rồi chọn hoặc nhập tên căn/phòng, nội dung và số tiền. Ngày chi mặc định là ngày đang chọn trên lịch.
- Lọc theo một căn/phòng để xem các khoản chi và tổng chi ngày, tổng chi tháng của căn đó. Chọn **Tất cả căn / phòng** để xem tổng chung.
- Chạm vào khoản chi để sửa hoặc vuốt sang trái để xóa. Khoản đã lưu từ phiên bản trước nằm ở mục **Chưa gán căn** cho đến khi bạn gán vào một căn/phòng.

## Chạy trên iPhone

1. Mở `ChiTieu.xcodeproj` trong Xcode 15 trở lên trên máy Mac.
2. Chọn scheme **ChiTieu** và một iPhone Simulator chạy iOS 17 trở lên, rồi nhấn **Run**.
3. Khi chạy trên iPhone thật, chọn tài khoản Apple của bạn trong **Signing & Capabilities → Team**, chọn iPhone làm thiết bị đích và nhấn **Run**.
