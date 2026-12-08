import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../game/practice_screen.dart';
import 'action_games_screen.dart';
import 'bomber_online_screen.dart';
import 'mini_games_screen.dart';
import 'multiplayer_room_wrapper.dart';
import 'music_theater_screen.dart';
import 'stories_screen.dart';
import 'strategy_games_screen.dart';

class _HubGameItem {
  final String title;
  final String subtitle;
  final String category; // 'multiplayer' | 'action' | 'chill' | 'puzzle'
  final String badge;
  final String imageUrl;
  final Color fallbackColor;
  final bool multiplayer;
  final Widget Function() builder;
  const _HubGameItem({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.badge,
    required this.imageUrl,
    required this.fallbackColor,
    this.multiplayer = false,
    required this.builder,
  });
}

/// Sảnh Trò Chơi Khác & Giải Trí chuyên nghiệp (Ảnh bìa thật sắc nét + Đặt Bom Online + 11 Game).
class EntertainmentHubScreen extends StatefulWidget {
  const EntertainmentHubScreen({super.key});

  @override
  State<EntertainmentHubScreen> createState() => _EntertainmentHubScreenState();
}

class _EntertainmentHubScreenState extends State<EntertainmentHubScreen> {
  String _cat = 'all';

  static final _games = <_HubGameItem>[
    _HubGameItem(
      title: 'Đặt Bom Online',
      subtitle: '6 nhân vật • 4 bản đồ • Tạo phòng chơi cùng bạn bè',
      category: 'multiplayer',
      badge: 'CHƠI CÙNG BẠN BÈ',
      imageUrl: 'https://images.unsplash.com/photo-1550745165-9bc0b252726f?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF1E3A8A),
      multiplayer: true,
      builder: () => const BomberOnlineScreen(),
    ),
    _HubGameItem(
      title: 'Đua Xe Siêu Tốc',
      subtitle: 'Cao tốc đêm 3 làn • Kích hoạt Nitro vượt đối thủ',
      category: 'action',
      badge: 'HOT',
      imageUrl: 'https://images.unsplash.com/photo-1503376780353-7e6692767b70?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF991B1B),
      builder: () => const RacingGameScreen(),
    ),
    _HubGameItem(
      title: 'Câu Cá Đại Dương',
      subtitle: 'Săn cá hiếm, kho báu & nâng cấp cần câu vàng',
      category: 'chill',
      badge: 'MỚI',
      imageUrl: 'https://images.unsplash.com/photo-1544551763-46a013bb70d5?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF0C4A6E),
      builder: () => const FishingGameScreen(),
    ),
    _HubGameItem(
      title: 'Xây Nhà Chọc Trời',
      subtitle: 'Xếp tầng chuẩn xác tạo chuỗi Combo hoàn hảo',
      category: 'chill',
      badge: 'MỚI',
      imageUrl: 'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF312E81),
      builder: () => const TowerBuilderGameScreen(),
    ),
    _HubGameItem(
      title: 'Sinh Tồn Đêm Tối',
      subtitle: 'Né quái & Boss • Lên cấp chọn kỹ năng chiến đấu',
      category: 'action',
      badge: 'HOT',
      imageUrl: 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF064E3B),
      builder: () => const SurvivalGameScreen(),
    ),
    _HubGameItem(
      title: 'Bắn Phi Thuyền',
      subtitle: 'Bảo vệ dải ngân hà • Bắn tia laser đôi 60fps',
      category: 'action',
      badge: 'MỚI',
      imageUrl: 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF1E1B4B),
      builder: () => const SpaceShooterGameScreen(),
    ),
    _HubGameItem(
      title: 'Cờ Caro Đối Kháng',
      subtitle: 'Chơi 2 người trên cùng máy hoặc đấu máy thông minh',
      category: 'multiplayer',
      badge: '2 NGƯỜI',
      imageUrl: 'https://images.unsplash.com/photo-1611996575749-79a3a250f948?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF0F766E),
      multiplayer: true,
      builder: () => const CaroGameScreen(),
    ),
    _HubGameItem(
      title: '2048 Neon',
      subtitle: 'Ghép ô số trí tuệ hiện đại, phá kỷ lục điểm số',
      category: 'puzzle',
      badge: 'TRÍ TUỆ',
      imageUrl: 'https://images.unsplash.com/photo-1550684848-fac1c5b4e853?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF9A3412),
      builder: () => const Game2048Screen(),
    ),
    _HubGameItem(
      title: 'Lật Thẻ Trí Nhớ',
      subtitle: 'Ghép cặp biểu tượng Tết Việt rèn luyện trí nhớ',
      category: 'puzzle',
      badge: 'THƯ GIÃN',
      imageUrl: 'https://images.unsplash.com/photo-1513151233558-d860c5398176?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF1D4ED8),
      builder: () => const MemoryMatchScreen(),
    ),
    _HubGameItem(
      title: 'Đố Vui Dân Gian',
      subtitle: 'Kho câu đố vui và kiến thức văn hóa Việt Nam',
      category: 'puzzle',
      badge: 'VUI NHỘN',
      imageUrl: 'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF9D174D),
      builder: () => const QuizGameScreen(),
    ),
    _HubGameItem(
      title: 'Đoán Số Bí Mật',
      subtitle: 'Thử tài suy luận tìm nhanh con số bí mật 1–100',
      category: 'puzzle',
      badge: 'NHANH',
      imageUrl: 'https://images.unsplash.com/photo-1509228468518-180dd4864904?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF581C87),
      builder: () => const GuessNumberScreen(),
    ),
    _HubGameItem(
      title: 'Luyện Tập Lô Tô',
      subtitle: 'Chơi thử lô tô offline miễn phí có giọng đọc thật',
      category: 'chill',
      badge: 'MIỄN PHÍ',
      imageUrl: 'https://images.unsplash.com/photo-1518893063132-36e46dbe2428?auto=format&fit=crop&w=900&q=80',
      fallbackColor: const Color(0xFF14532D),
      builder: () => const PracticeScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _cat == 'all'
        ? _games
        : (_cat == 'multiplayer'
            ? _games.where((g) => g.multiplayer).toList()
            : _games.where((g) => g.category == _cat).toList());
    final w = MediaQuery.of(context).size.width;
    final cols = w >= 960 ? 3 : 2;
    final ratio = w >= 720 ? 1.48 : 0.96;

    return Scaffold(
      appBar: AppBar(title: const Text('Trò chơi khác & Giải trí')),
      body: GradientBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            const SectionTitle('Giải trí Nổi bật'),
            Row(children: [
              Expanded(
                child: _photoFeatureBanner(
                  context,
                  title: 'Rạp Chiếu Nhạc 3D',
                  sub: 'Xem YouTube & tải video xem chung cùng bạn bè',
                  imageUrl:
                      'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1000&q=80',
                  tag: 'LIVE 3D • CÙNG BẠN BÈ',
                  page: const MusicTheaterScreen(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _photoFeatureBanner(
                  context,
                  title: 'Thư Viện Truyện Tranh',
                  sub: 'Conan, Doraemon, Shin & nghe đọc giọng Việt',
                  imageUrl:
                      'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&w=1000&q=80',
                  tag: 'TRANH ẢNH • AUDIO',
                  page: const StoriesScreen(),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            Row(children: [
              const Text('Kho Trò Chơi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const Spacer(),
              Text('${filtered.length} trò chơi',
                  style: const TextStyle(color: AppColors.textDim, fontSize: 12.5)),
            ]),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _catChip('all', 'Tất cả'),
                const SizedBox(width: 8),
                _catChip('multiplayer', '👥 Chơi cùng bạn bè'),
                const SizedBox(width: 8),
                _catChip('action', 'Hành động'),
                const SizedBox(width: 8),
                _catChip('chill', 'Thư giãn & Xây dựng'),
                const SizedBox(width: 8),
                _catChip('puzzle', 'Trí tuệ'),
              ]),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: ratio,
              ),
              itemCount: filtered.length,
              itemBuilder: (_, i) => _photoGameCard(context, filtered[i]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _catChip(String id, String label) {
    final active = _cat == id;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : const Color(0xFF0F172A),
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
      selected: active,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      onSelected: (_) => setState(() => _cat = id),
    );
  }

  Widget _photoFeatureBanner(
    BuildContext context, {
    required String title,
    required String sub,
    required String imageUrl,
    required String tag,
    required Widget page,
  }) =>
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: const Color(0xFF0F172A),
          child: InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
            child: SizedBox(
              height: 136,
              child: Stack(fit: StackFit.expand, children: [
                Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: const Color(0xFF1E293B)),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.15),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                        ),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _photoGameCard(BuildContext context, _HubGameItem g) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: g.fallbackColor,
            child: InkWell(
              onTap: () {
                final page = g.title == 'Đặt Bom Online'
                    ? g.builder()
                    : MultiplayerGameLauncher(
                        gameId: g.title.toLowerCase().replaceAll(' ', '_'),
                        gameTitle: g.title,
                        coverUrl: g.imageUrl,
                        gameBuilder: g.builder,
                      );
                Navigator.push(context, MaterialPageRoute(builder: (_) => page));
              },
              child: Stack(fit: StackFit.expand, children: [
                // Ảnh bìa thật sắc nét
                Image.network(
                  g.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: g.fallbackColor),
                ),
                // Lớp phủ tối chân ảnh giúp chữ nổi rõ chuyên nghiệp
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.08),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.88),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: g.multiplayer
                                ? const Color(0xFF059669).withValues(alpha: 0.92)
                                : Colors.black.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            g.badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.play_arrow_rounded,
                              color: Color(0xFF0F172A), size: 16),
                        ),
                      ]),
                      const Spacer(),
                      Text(
                        g.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        g.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}
