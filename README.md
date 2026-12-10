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

## Mở trên trình duyệt

Phiên bản web (HTML/CSS/JavaScript) được đặt tại [docs/index.html](docs/index.html), với giao diện lịch, thêm/sửa/xóa và lọc khoản chi theo căn/phòng. Bản web lưu dữ liệu theo tài khoản Supabase. Bản SwiftUI gốc vẫn lưu riêng bằng SwiftData.

Khi GitHub Pages được kích hoạt từ **Settings → Pages → Build and deployment → Source: GitHub Actions**, website sẽ được triển khai tự động khi có commit mới trên nhánh `main`:

**[🌐 Mở ứng dụng quản lý chi tiêu](https://azuradev202.github.io/app-quan-ly-chi-tieu/)**

> Lưu ý: Repository hiện ở chế độ private. Khả năng xuất bản GitHub Pages từ repo private tùy thuộc gói GitHub và cài đặt repository; cần bật Pages để liên kết trên hoạt động.

### Tự động cập nhật phiên bản

GitHub Actions đóng dấu commit SHA vào website và tạo `version.json` khi triển khai. Trang web đang mở kiểm tra phiên bản mỗi 30 giây, khi quay lại tab hoặc kết nối Internet trở lại. Nếu có phiên bản mới, trang tự tải lại sau khi đóng hộp thoại nhập khoản chi. Dữ liệu đã lưu trong Supabase và dữ liệu cũ trong localStorage không bị xóa. Cần mở phiên bản đã triển khai có tính năng này ít nhất một lần để nhận các lần cập nhật tiếp theo. Các thay đổi SwiftUI không tự chuyển thành tính năng web.

## Tài khoản và database online

- Mở website, đăng ký bằng email và mật khẩu (ít nhất 8 ký tự), xác nhận email nếu được yêu cầu rồi đăng nhập.
- Trong Supabase Authentication → URL Configuration, đặt Site URL và thêm Redirect URL là `https://azuradev202.github.io/app-quan-ly-chi-tieu/`.
- Dữ liệu được lưu ở bảng `public.expenses`, được bảo vệ bằng RLS theo `user_id`. Website chỉ sử dụng publishable key.
- Nhấn **Nhập dữ liệu cũ** để chuyển khoản chi localStorage của trình duyệt hiện tại vào tài khoản đã đăng nhập. Bản gốc được giữ lại; không nhập dữ liệu trên thiết bị dùng chung nếu không thuộc về bạn.
- Web kiểm tra dữ liệu mới mỗi 15 giây khi tab hiển thị, hoặc khi nhấn Đồng bộ. Cần Internet để ghi dữ liệu.
- Có thể mở website trên Safari iPhone, chọn Chia sẻ → Thêm vào màn hình chính để sử dụng cùng database. Bản SwiftUI gốc chưa tích hợp đồng bộ.
