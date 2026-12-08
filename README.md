# Lô Tô Online (Flutter + Firebase)

Ứng dụng chơi lô tô trực tuyến đầy đủ tính năng:

- **Chơi lô tô online thời gian thực**: Tìm trận nhanh, tạo phòng riêng/công khai, vào bằng mã phòng 6 số, mời bạn bè trực tiếp, chế độ luyện tập offline.
- **Giọng đọc tiếng Việt (TTS)**: Rao lô tô có vần điệu, tùy chỉnh tốc độ, cao độ, tự động dò số.
- **Nhiều mẫu giấy lô tô**: 9 mẫu giấy (Đỏ Truyền Thống, Xanh Biển, Vàng Hoàng Kim, Hồng Đào Tết, Ngọc Bích, Dải Ngân Hà, Đêm Huyền Bí, Hoàng Hôn, Rồng Vàng), có thể mở khóa bằng xu.
- **Tài khoản & Xu**: Đăng ký (tặng ngay **50.000 xu**), đăng nhập, quên mật khẩu qua email, đổi mật khẩu, cửa hàng nạp xu (VietQR + duyệt đơn).
- **Bạn bè & Nhắn tin (giống Facebook/Messenger)**: Tìm kiếm theo tên/email, gửi/nhận lời mời kết bạn, nhắn tin realtime, gửi ảnh, gửi lời mời vào phòng chơi, hiển thị **đang hoạt động** (chấm xanh) và **hoạt động X phút/giờ trước** khi offline.
- **Khoảnh khắc (giống Locket)**: Đăng ảnh (camera/thư viện) hoặc trạng thái nền gradient, thả cảm xúc emoji và bình luận realtime.
- **Trang Quản Trị Admin**: Quản lý tất cả người dùng (cộng/sửa xu, khóa/mở khóa, phân quyền, xóa), duyệt/từ chối đơn nạp xu, quản lý phòng chơi, quản lý bài đăng, cấu hình tài khoản ngân hàng VietQR.

---

## Hướng dẫn cấu hình Firebase để chạy Online thật

1. Tạo một project mới tại [Firebase Console](https://console.firebase.google.com/).
2. Bật 3 dịch vụ miễn phí (Spark plan):
   - **Authentication** → Sign-in method → bật **Email/Password**.
   - **Cloud Firestore** → Create database (chọn khu vực `asia-southeast1`).
   - **Realtime Database** → Create database (dùng cho trạng thái online/offline tức thì).
3. Cài đặt FlutterFire CLI và liên kết project:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Lệnh này sẽ tự động cập nhật `lib/firebase_options.dart` với thông tin project Firebase của bạn.
4. Dán nội dung file `firestore.rules` vào **Firestore → Rules** và `database.rules.json` vào **Realtime Database → Rules**, sau đó bấm **Publish**.
5. Chạy ứng dụng:
   ```bash
   flutter run
   ```

### Tài khoản Admin mặc định
- Đăng ký tài khoản với email `admin@lototet.com` để tự động có quyền **ADMIN** (có thể đổi email này trong `lib/core/constants.dart` và `firestore.rules`).
