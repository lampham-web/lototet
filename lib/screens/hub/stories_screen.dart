import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/settings_service.dart';
import '../../widgets/common.dart';

class ComicPanel {
  final String speaker;
  final String text;
  final bool isNarration;
  const ComicPanel(this.text, {this.speaker = '', this.isNarration = false});
}

class StoryItem {
  final String title;
  final String category;
  final String summary;
  final String? assetImage;
  final List<Color> coverColors;
  final String coverEmoji;
  final List<ComicPanel> panels;
  final String? officialReadUrl;

  const StoryItem({
    required this.title,
    required this.category,
    required this.summary,
    this.assetImage,
    required this.coverColors,
    required this.coverEmoji,
    required this.panels,
    this.officialReadUrl,
  });

  String get fullText => panels.map((p) => p.speaker.isEmpty ? p.text : '${p.speaker} nói: ${p.text}').join(' ');
}

const _comicStories = [
  StoryItem(
    title: 'Thám Tử Lừng Danh Conan – Đối Đầu Kaito Kid',
    category: 'Truyện Tranh • Conan',
    summary: 'Màn đấu trí ngoạn mục dưới ánh trăng giữa Thám tử nhí và Siêu trộm áo trắng.',
    assetImage: 'assets/comics/comic_conan.jpg',
    coverColors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
    coverEmoji: '🔍',
    officialReadUrl: 'https://www.google.com/search?q=doc+truyen+tranh+tham+tu+lung+danh+conan+nxb+kim+dong',
    panels: [
      ComicPanel(
        'Đêm trăng tròn tại bảo tàng Beika. Lá thư báo trước của Siêu trộm Kaito Kid (1412) vừa được gửi tới, tuyên bố sẽ lấy đi viên đá quý Ánh Trăng Xanh đúng 12 giờ đêm.',
        isNarration: true,
      ),
      ComicPanel(
        'Hừm... Ánh đèn hành lang vừa chớp tắt đúng 3 giây. Hắn không đi từ cửa chính, hắn đã trà trộn sẵn vào đội bảo vệ!',
        speaker: 'Conan',
      ),
      ComicPanel(
        'Thật đáng khen cho cậu nhóc đeo kính! Nhưng trò ảo thuật mới chỉ bắt đầu thôi...',
        speaker: 'Kaito Kid',
      ),
      ComicPanel(
        'Bằng đôi giày tăng lực và suy luận sắc bén, Conan vạch trần chiếc gương phản chiếu giấu viên đá quý. Kaito Kid mỉm cười tung cánh diều lượn trắng bay vút lên bầu trời đêm!',
        isNarration: true,
      ),
      ComicPanel('Sự thật luôn chỉ có một!', speaker: 'Conan'),
    ],
  ),
  StoryItem(
    title: 'Shin – Cậu Bé Bút Chì: Đại Náo Siêu Thị',
    category: 'Truyện Tranh • Shin',
    summary: 'Những màn đối đáp "ông cụ non" cực hài của cậu bé 5 tuổi cùng cún Bạch Tuyết.',
    assetImage: 'assets/comics/comic_shin.jpg',
    coverColors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
    coverEmoji: '🐶',
    officialReadUrl: 'https://www.google.com/search?q=doc+truyen+tranh+shin+cau+be+but+chi+nxb+kim+dong',
    panels: [
      ComicPanel(
        'Cuối tuần, mẹ Misae dẫn Shin và chú cún Bạch Tuyết đi siêu thị săn đồ giảm giá 50%.',
        isNarration: true,
      ),
      ComicPanel('Mẹ ơi! Bánh gấu Chocobi hôm nay đang nhìn con cười kìa! Mua cho con đi mẹ!', speaker: 'Shin'),
      ComicPanel('Không được đâu Shin, tuần này con ăn 3 hộp rồi đó nha!', speaker: 'Mẹ Misae'),
      ComicPanel('Gâu gâu! (Bạch Tuyết cũng gật gù đồng ý đòi mua bánh!)', speaker: 'Bạch Tuyết'),
      ComicPanel(
        'Cuối cùng Shin ngoan ngoãn giúp mẹ đẩy xe hàng và nhặt rau củ nên được thưởng ngay 1 hộp bánh gấu Chocobi phiên bản đặc biệt!',
        isNarration: true,
      ),
    ],
  ),
  StoryItem(
    title: 'Doraemon – Đêm Trước Ngày Cưới Nobita',
    category: 'Truyện Tranh • Doraemon',
    summary: 'Tập truyện cảm động về Cánh cửa thần kỳ và lời dặn của bố Shizuka.',
    coverColors: [Color(0xFF0284C7), Color(0xFF38BDF8)],
    coverEmoji: '🚪',
    officialReadUrl: 'https://www.google.com/search?q=doc+truyen+tranh+doraemon+nxb+kim+dong',
    panels: [
      ComicPanel(
        'Doraemon và Nobita mở Cánh cửa thần kỳ đi đến tương lai đúng một đêm trước lễ cưới của Nobita và Shizuka.',
        isNarration: true,
      ),
      ComicPanel('Doraemon ơi, tớ lo quá... Liệu tớ có làm Shizuka hạnh phúc được không?', speaker: 'Nobita'),
      ComicPanel('Cứ yên tâm đi Nobita, hãy nghe những gì bố Shizuka sắp nói kìa!', speaker: 'Doraemon'),
      ComicPanel(
        'Bố hoàn toàn yên tâm khi giao con cho Nobita. Cậu ấy biết vui với niềm vui của người khác, và biết buồn với nỗi buồn của người khác. Đó là phẩm chất quý giá nhất!',
        speaker: 'Bố Shizuka',
      ),
      ComicPanel(
        'Nghe xong, Nobita rưng rưng nước mắt và tự hứa sẽ cố gắng học hành, sống thật tử tế để xứng đáng với niềm tin yêu ấy.',
        isNarration: true,
      ),
    ],
  ),
  StoryItem(
    title: 'Doraemon – Bộ Sưu Tập Bảo Bối Thần Kỳ',
    category: 'Truyện Tranh • Doraemon',
    summary: 'Khám phá Cánh cửa thần kỳ, Chong chóng tre và Bánh mì giúp trí nhớ.',
    coverColors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
    coverEmoji: '🚁',
    officialReadUrl: 'https://www.google.com/search?q=doc+truyen+tranh+doraemon+bao+boi+than+ky',
    panels: [
      ComicPanel('Từ chiếc túi không gian 4 chiều trước bụng, Doraemon lấy ra hàng loạt bảo bối kỳ diệu:', isNarration: true),
      ComicPanel('Tèn ten ten! Cánh cửa thần kỳ – mở ra là đi đến bất cứ đâu trên thế giới!', speaker: 'Doraemon'),
      ComicPanel('Tuyệt quá! Thế còn Chong chóng tre để bay trên bầu trời thì sao?', speaker: 'Nobita'),
      ComicPanel('Gắn lên đầu là bay vi vu ngay! Nhưng nhớ đừng ỷ lại vào bảo bối mà quên tự mình cố gắng nhé!', speaker: 'Doraemon'),
    ],
  ),
];

const _folkStories = [
  StoryItem(
    title: 'Sự Tích Bánh Chưng, Bánh Dày',
    category: 'Cổ tích Việt Nam',
    summary: 'Hoàng tử Lang Liêu và nguồn gốc hai món bánh thiêng ngày Tết cổ truyền.',
    coverColors: [Color(0xFF15803D), Color(0xFF22C55E)],
    coverEmoji: '🧧',
    panels: [
      ComicPanel(
        'Đời vua Hùng thứ sáu, nhà vua mở cuộc thi tìm lễ vật dâng tổ tiên vừa ngon vừa ý nghĩa nhất để truyền ngôi báu.',
        isNarration: true,
      ),
      ComicPanel(
        'Trong trời đất không gì quý bằng hạt gạo. Hãy lấy gạo nếp làm bánh hình vuông tượng trưng cho Đất, hình tròn tượng trưng cho Trời.',
        speaker: 'Vị Thần trong mơ',
      ),
      ComicPanel(
        'Lang Liêu dùng lá dong gói gạo nếp, đỗ xanh, thịt lợn thành Bánh Chưng vuông và giã xôi nặn Bánh Dày tròn dâng lên vua cha. Nhà vua vô cùng cảm động và truyền ngôi cho chàng.',
        isNarration: true,
      ),
    ],
  ),
  StoryItem(
    title: 'Cây Tre Trăm Đốt',
    category: 'Cổ tích Việt Nam',
    summary: 'Chàng Khoai hiền lành và câu thần chú "Khắc nhập, khắc xuất".',
    coverColors: [Color(0xFF0F766E), Color(0xFF059669)],
    coverEmoji: '🎋',
    panels: [
      ComicPanel(
        'Phú ông keo kiệt lật lọng, bắt chàng Khoai tìm được cây tre có đúng 100 đốt mới chịu gả con gái.',
        isNarration: true,
      ),
      ComicPanel('Con hãy chặt đủ một trăm đốt tre rồi đọc "Khắc nhập" để nối liền, "Khắc xuất" để tách ra!', speaker: 'Ông Bụt'),
      ComicPanel(
        'Khoai mang về trị cho phú ông một bài học nhớ đời bằng câu thần chú, cuối cùng chàng cưới được cô gái và sống hạnh phúc.',
        isNarration: true,
      ),
    ],
  ),
  StoryItem(
    title: 'Thầy Bói Xem Voi',
    category: 'Truyện ngụ ngôn',
    summary: 'Bài học sâu sắc về việc nhìn nhận sự việc một cách toàn diện.',
    coverColors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    coverEmoji: '🐘',
    panels: [
      ComicPanel('Năm ông thầy bói mù rủ nhau đi xem voi, mỗi ông sờ một bộ phận khác nhau rồi cãi nhau ầm ĩ:', isNarration: true),
      ComicPanel('Con voi sun sun như con đỉa!', speaker: 'Ông sờ vòi'),
      ComicPanel('Không phải, nó bè bè như cái quạt thóc!', speaker: 'Ông sờ tai'),
      ComicPanel('Nó sừng sững như cái cột đình mới đúng!', speaker: 'Ông sờ chân'),
      ComicPanel('Bài học: Muốn hiểu đúng sự vật, hãy nhìn nhận toàn diện từ nhiều góc độ!', isNarration: true),
    ],
  ),
];

/// Thư viện Truyện Tranh Minh Họa (có ảnh bìa thật + khung thoại truyện tranh + nghe đọc).
class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Thư viện Truyện Tranh'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.auto_stories_rounded, size: 18), text: 'Conan, Shin, Doraemon'),
            Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'Cổ tích Việt Nam'),
          ]),
        ),
        body: GradientBackground(
          child: TabBarView(children: [
            _storyGrid(_comicStories),
            _storyGrid(_folkStories),
          ]),
        ),
      ),
    );
  }

  Widget _storyGrid(List<StoryItem> list) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth > 760 ? 2 : 1;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              mainAxisExtent: 154,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final st = list[i];
              return GlassCard(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => _StoryReaderScreen(story: st))),
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  // Ảnh bìa truyện tranh thật
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 112,
                      height: double.infinity,
                      child: st.assetImage != null
                          ? Image.asset(st.assetImage!, fit: BoxFit.cover)
                          : Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    colors: st.coverColors,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight),
                              ),
                              alignment: Alignment.center,
                              child: Text(st.coverEmoji, style: const TextStyle(fontSize: 44)),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: st.coverColors.first.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(st.category,
                              style: TextStyle(
                                  color: st.coverColors.first,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(height: 6),
                        Text(st.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(st.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
                ]),
              );
            },
          );
        },
      );
}

class _StoryReaderScreen extends StatefulWidget {
  final StoryItem story;
  const _StoryReaderScreen({required this.story});

  @override
  State<_StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<_StoryReaderScreen> {
  double _fontSize = 16;
  bool _reading = false;

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  void _toggleRead() {
    if (_reading) {
      TtsService.instance.stop();
      setState(() => _reading = false);
    } else {
      setState(() => _reading = true);
      TtsService.instance.speak('${widget.story.title}. ${widget.story.fullText}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.story;
    return Scaffold(
      appBar: AppBar(
        title: Text(st.title, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: _reading ? 'Dừng đọc' : 'Nghe đọc truyện',
            onPressed: _toggleRead,
            icon: Icon(
              _reading ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
              color: _reading ? Colors.redAccent : AppColors.primary,
            ),
          ),
          IconButton(
            tooltip: 'Giảm cỡ chữ',
            onPressed: () => setState(() => _fontSize = (_fontSize - 1.5).clamp(13, 22)),
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          IconButton(
            tooltip: 'Tăng cỡ chữ',
            onPressed: () => setState(() => _fontSize = (_fontSize + 1.5).clamp(13, 22)),
            icon: const Icon(Icons.text_increase_rounded),
          ),
        ],
      ),
      body: GradientBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                // Tranh minh họa lớn đầu chương
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: st.assetImage != null
                        ? InteractiveViewer(
                            child: Image.asset(st.assetImage!, fit: BoxFit.cover),
                          )
                        : Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: st.coverColors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight),
                            ),
                            alignment: Alignment.center,
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(st.coverEmoji, style: const TextStyle(fontSize: 64)),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Text(st.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900)),
                              ),
                            ]),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // Các khung truyện tranh & bong bóng thoại nhân vật
                for (var i = 0; i < st.panels.length; i++) ...[
                  _comicPanelBox(st.panels[i], i, st.coverColors.first),
                  const SizedBox(height: 12),
                ],

                if (st.officialReadUrl != null) ...[
                  const SizedBox(height: 6),
                  GradientButton(
                    text: 'TÌM ĐỌC BẢN TRANH ĐẦY ĐỦ CHÍNH CHỦ',
                    icon: Icons.open_in_new_rounded,
                    gradient: LinearGradient(colors: st.coverColors),
                    onPressed: () => TtsService.instance.openUrl(st.officialReadUrl!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _comicPanelBox(ComicPanel p, int index, Color accent) {
    if (p.isNarration) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
        ),
        child: Text(
          p.text,
          style: TextStyle(
              fontSize: _fontSize,
              height: 1.6,
              fontStyle: FontStyle.italic,
              color: const Color(0xFF78350F)),
        ),
      );
    }
    final isRight = index.isOdd;
    return Align(
      alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isRight ? 20 : 4),
            bottomRight: Radius.circular(isRight ? 4 : 20),
          ),
          border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.8),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(p.speaker,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
          ),
          const SizedBox(height: 8),
          Text(
            '"${p.text}"',
            style: TextStyle(
                fontSize: _fontSize,
                height: 1.55,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark),
          ),
        ]),
      ),
    );
  }
}
