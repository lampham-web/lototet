/// Các hằng số cấu hình toàn ứng dụng.
class AppConstants {
  AppConstants._();

  static const String appName = 'Lô Tô Online';

  /// Số xu mặc định cho mỗi tài khoản mới.
  static const int defaultCoins = 50000;

  /// Email nào đăng ký sẽ tự động trở thành ADMIN.
  /// (Phải khớp với danh sách trong firestore.rules)
  static const List<String> adminEmails = ['admin@lototet.com'];

  /// Các mức cược cho phòng chơi.
  static const List<int> betOptions = [1000, 2000, 5000, 10000, 20000, 50000];

  /// Tốc độ gọi số (giây / số).
  static const List<int> callIntervals = [4, 6, 8, 10];

  static const int maxPlayersLimit = 20;

  /// Số người tối thiểu để bắt đầu ván.
  static const int minPlayersToStart = 2;

  /// Thời gian chờ tự bắt đầu ở phòng tìm trận nhanh (giây).
  static const int quickMatchAutoStartSeconds = 15;

  /// Các biểu cảm cho khoảnh khắc.
  static const List<String> reactions = ['❤️', '😂', '😍', '😮', '😢', '🔥', '👍'];
}

/// Gói xu trong cửa hàng.
class CoinPackage {
  final String id;
  final int coins;
  final int price; // VND
  final String label;
  final bool hot;
  const CoinPackage(this.id, this.coins, this.price, this.label, {this.hot = false});

  static const List<CoinPackage> all = [
    CoinPackage('p1', 50000, 10000, 'Gói Khởi Động'),
    CoinPackage('p2', 150000, 25000, 'Gói Tiết Kiệm'),
    CoinPackage('p3', 500000, 75000, 'Gói Phổ Biến', hot: true),
    CoinPackage('p4', 1200000, 150000, 'Gói Đại Gia'),
    CoinPackage('p5', 3000000, 300000, 'Gói Siêu Cấp', hot: true),
  ];
}
