import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart'; // 画像を選ぶ
import 'package:file_picker/file_picker.dart'; // 音声を選ぶ
import 'post.dart';
import 'search_result.dart';
import 'pages/home_page.dart';
import 'api_client.dart';
import 'media_search_result_page.dart';
import 'wav_recorder.dart';
import 'History.dart'; // ★あとで絶対削除(履歴画面への遷移用)// ★あとで絶対削除(履歴画面への遷移用)
import 'profile_page.dart';
import 'search_history_api.dart'; // ★追加:サーバーの検索履歴
import 'main_shell.dart';

void main() => runApp(const MyApp());

// ============================================================
// 【1】文字：画面に出す文字はここだけ書き換えればOK
// ============================================================
class Texts {
  static const placeholder = 'テキスト検索';
  static const imageSearch1 = 'ここで';
  static const imageSearch2 = '画像検索';
  static const voiceSearch1 = 'マイクで';
  static const voiceSearch2 = '音声検索';
  static const candidateTitle = '検索画像候補';
  static const appTitle = '検索画面';
}

// ============================================================
// 【2】色：色はここだけ書き換えればOK
// ============================================================
class Palette {
  static const Color line = Colors.black; // 枠線
  static const Color text = Colors.black; // 文字
  static const Color bg = Colors.white; // 背景
  static const Color imageMissing = Color(0xFFE0E0E0); // 画像が読めないときの灰色
}

// ============================================================
// 【2-2】画像：使う画像はここだけ書き換えればOK
//   (assets/images フォルダのファイル名。大文字小文字も同じにする)
// ============================================================
class Images {
  static const String _dir = 'assets/images/';

  // 画像検索ボタンの画像
  static const String imageSearchBox = '${_dir}Yama.png';

  // 履歴の「画像」行の画像
  static const String historyImageBox = '${_dir}MrDOG.png';

  // 検索画像候補の画像(9個。数を変えたら中身も増減する)
  static const List<Map<String, String>> candidates = [
    {'path': '${_dir}food.jpg', 'keyword': '料理'},
    {'path': '${_dir}sports.jpg', 'keyword': 'スポーツ'},
    {'path': '${_dir}ryokou.jpg', 'keyword': '旅行'},
    {'path': '${_dir}news.jpg', 'keyword': 'ニュース'},
    {'path': '${_dir}game.jpg', 'keyword': 'ゲーム'},
    {'path': '${_dir}entame.jpg', 'keyword': 'エンタメ'},
    {'path': '${_dir}tpicJapan.jpg', 'keyword': 'トレンド'},
    {'path': '${_dir}Yama.png', 'keyword': '山'},
    {'path': '${_dir}PayPayDome.png', 'keyword': '野球'},
  ];
}

// ============================================================
// 【3】サイズ：大きさ・すき間はここだけ書き換えればOK
// ============================================================
class Sizes {
  // 全体
  static const double gap = 16; // 横のすき間
  static const double mainLeft = gap; // メイン領域の左位置(ツールバー削除後)

  // 検索バー
  static const double searchBarHeight = 68;
  static const double backButtonWidth = 56;
  static const double backButtonHeight = 40;
  static const double searchIcon = 36;
  static const double dropdownWidth = 44;
  static const double dropdownHeight = 36;

  // 履歴リスト
  static const double historyTop = 12 + 44; // 検索バーの下
  static const double historyLeft = mainLeft + backButtonWidth + gap + 48;
  static const double historyRight = gap + 48;
  static const double historyRowHeight = 34;
  static const double historyImageWidth = 28; // 「画像」行の画像
  static const double historyImageHeight = 32;

  // 画像検索 / 音声検索ボタン
  static const double modeIconWidth = 86; // 画像検索ボタンの画像
  static const double modeIconHeight = 100;
  static const double modeButtonRadius = 32;

  // 検索画像候補
  static const int candidateColumns = 3; // 横に並べる数
  static const double candidateSpacing = 12;
  static const double candidateAspect = 140 / 150; // 横÷縦
  static const double candidateRadius = 2;
}

// ============================================================
// 【4】データ：履歴・下部メニューの中身はここで書き換える
// ============================================================
enum HistoryKind { text, voice, image }

class HistoryItem {
  final HistoryKind kind;
  final String sub; // 左の小さい文字(音声の時間など)
  final String label; // 表示する文字
  const HistoryItem(this.kind, this.sub, this.label);
}

// ▼▼▼【仮置きデータ】サーバーの検索履歴に置き換えたので、今は使っていない ▼▼▼
const List<HistoryItem> historyItems = [
  HistoryItem(HistoryKind.text, '', 'イタリアンレストラン'),
  HistoryItem(HistoryKind.voice, '1:20', '音声'),
  HistoryItem(HistoryKind.image, '', '画像'),
];
// ▲▲▲【仮置きデータ】ここまで ▲▲▲

// 下部メニュー(ホーム画面と同じ並び。順番を変えたら _onNavTap の番号も合わせる)
class NavIndex {
  static const int search = 0;
  static const int home = 1;
  static const int myPage = 2;

  static const int current = search; // この画面で選ばれている項目
}

const List<BottomNavigationBarItem> bottomNavItems = [
  BottomNavigationBarItem(icon: Icon(Icons.search), label: '検索'),
  BottomNavigationBarItem(icon: Icon(Icons.home), label: 'ホーム'),
  BottomNavigationBarItem(icon: Icon(Icons.person), label: 'マイページ'),
];

// ============================================================
// アプリ本体
// ============================================================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: Texts.appTitle,
      theme: ThemeData(
        scaffoldBackgroundColor: Palette.bg,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: Palette.text,
              displayColor: Palette.text,
            ),
      ),
      home: const MainShell(),
    );
  }
}

// ============================================================
// 検索画面
// ============================================================
class SearchPage extends StatefulWidget {
  final bool showBottomBar;
  const SearchPage({super.key, this.showBottomBar = true});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _historyOpen = false;
  final WavRecorder _recorder = WavRecorder();
  bool _recording = false;

  XFile? _selectedImage; // 選んだ画像(画像検索用)
  PlatformFile? _selectedAudio; // 選んだ音声(音声検索用)

  bool get _hasText => _controller.text.isNotEmpty;

  // ============================================================
  // ★追加:サーバーに保存された検索履歴(予測変換に出す)
  // ============================================================
  List<HistoryItem> _history = [];

  // 入力中の言葉を含む文字履歴だけ表示する(音声・画像の履歴は常に表示)
  List<HistoryItem> get _visibleHistory {
    final q = _controller.text.trim();
    return _history
        .where((h) => h.kind != HistoryKind.text || h.label.contains(q))
        .toList();
  }

  // サーバーから履歴を読み込む(失敗しても、画面は止めない)
  Future<void> _loadHistory() async {
    try {
      final rows = await SearchHistoryApi.fetch();
      if (!mounted) return;
      setState(() => _history = rows.map(_toHistoryItem).toList());
    } catch (e) {
      debugPrint('検索履歴の読み込みに失敗: $e');
    }
  }

  // サーバーの1行 → 画面の HistoryItem
  HistoryItem _toHistoryItem(Map<String, dynamic> r) {
    final type = r['type'];
    if (type == 'voice') {
      final d = r['durationSec'];
      return HistoryItem(HistoryKind.voice,
          d is int ? SearchHistoryApi.formatDuration(d) : '', '音声');
    }
    if (type == 'image') {
      return const HistoryItem(HistoryKind.image, '', '画像');
    }
    return HistoryItem(HistoryKind.text, '', r['keyword']?.toString() ?? '');
  }

  // 履歴を保存して、一覧を読み直す(失敗しても、検索は止めない)
  void _saveHistory(Future<bool> save) {
    save.then((_) {
      if (mounted) _loadHistory();
    });
  }

  @override
  void initState() {
    super.initState();
    _loadHistory(); // ★追加:画面を開いたとき、履歴を読み込む
    // 入力したら▼と履歴を出す／空に戻したら隠す(見かけだけの動き)
    _controller.addListener(() {
      setState(() => _historyOpen = _hasText);
    });
  }

  @override
  void dispose() {
    _recorder.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------- テキスト検索を実行 ----------
  void _search() {
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) return;
    _saveHistory(SearchHistoryApi.saveText(keyword)); // ★追加:検索履歴に保存
    _focusNode.unfocus();
    setState(() => _historyOpen = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultPage(keyword: keyword),
      ),
    );
  }

  // ---------- 画像検索：画像を選ぶ(post.dart の addImage と同じ方法) ----------
  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return; // キャンセルしたときは何もしない
    setState(() => _selectedImage = image);
    _showMessage('画像を選びました: ${image.name}');
    _searchByImage();
  }

    // ---------- 音声検索(Chrome用):WAVファイルを選ぶ ----------
  Future<void> _pickAudio() async {
        final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['wav', 'mp3', 'm4a', 'aac', 'ogg'],
    );
    if (files.isEmpty) return; // キャンセルしたときは何もしない
    setState(() => _selectedAudio = files.first);
    await _searchByVoice();
  }

  
   // ---------- 画像検索: ----------
  Future<void> _searchByImage() async {
    final image = _selectedImage;
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    _saveHistory(SearchHistoryApi.saveImage()); // ★追加:検索履歴に保存
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultPage(image: UploadFile(bytes, image.name)),
      ),
    );
  }
  // ---------- 音声検索の実行 ----------
   Future<void> _searchByVoice() async {
    final audio = _selectedAudio;
    if (audio == null) return;
    final bytes = await audio.readAsBytes();
    if (!mounted) return;
    _saveHistory(SearchHistoryApi.saveVoice()); // ★追加:検索履歴に保存
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultPage(audio: UploadFile(bytes, audio.name)),
      ),
    );
  }

  // ---------- 音声検索ボタン:Chromeはファイルを選ぶ / アプリはマイクで録音 ----------
  void _onVoiceTap() {
    if (kIsWeb) {
      _pickAudio();
    } else {
      _recordAndSearch();
    }
  }

  // ---------- マイクで録音して音声検索(押すたびに 開始 / 停止) ----------
  Future<void> _recordAndSearch() async {
    try {
      if (!_recording) {
        final ok = await _recorder.start();
        if (!ok) {
          _showMessage('マイクが使えません。許可してください');
          return;
        }
        setState(() => _recording = true);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text('録音中...もう一度マイクのボタンを押すと検索します'),
            duration: Duration(minutes: 2),
          ));
        return;
      }

      setState(() => _recording = false);
      final wav = await _recorder.stop();
      if (wav == null) {
        _showMessage('録音が短すぎます。1秒以上録音してください');
        return;
      }
      if (!mounted) return;
      _saveHistory(SearchHistoryApi.saveVoice()); // ★追加:検索履歴に保存
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SearchResultPage(audio: wav)),
      );
    } catch (e) {
      debugPrint('音声検索エラー: $e');
      if (mounted) setState(() => _recording = false);
      _showMessage('エラー: $e');
    }
  }
  // ---------- 画面の下にメッセージを出す(見た目は変えない) ----------
  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- 投稿作成画面へ移動 ----------
  Future<void> _openPostPage() async {
    await Navigator.push<PostData>(
      context,
      MaterialPageRoute(builder: (context) => PostPage(userName: 'exampleUser')),
    );
  }

 

  // ---------- 下部メニューを押したとき ----------
  void _onNavTap(int index) {
    switch (index) {
      // 他の画面ができたら、ここに移動の処理を足す
      case NavIndex.search:

        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const SearchPage()));
        //検索画面なので何もしない

        break;
      case NavIndex.home:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomePage()));
        break;
      case NavIndex.myPage:
       Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (_) => const ProfilePage()),
  );
        break;
    }
  }

  // ---------- 画面全体の組み立て ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:Colors.white,
      body: SafeArea(
        child: GestureDetector(
          // 検索欄の外をタップしたら履歴を閉じる
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (_historyOpen) setState(() => _historyOpen = false);
            _focusNode.unfocus();
          },
          child: Stack(
            children: [
              // メイン領域
              Positioned.fill(
                left: Sizes.mainLeft,
                right: Sizes.gap,
                child: _buildMain(),
              ),
              // 履歴リスト(検索バーの下に重ねる)
              // ★変更:仮置きの固定データ → サーバーの検索履歴
              if (_historyOpen && _hasText)
                Positioned(
                  top: Sizes.historyTop,
                  left: Sizes.historyLeft,
                  right: Sizes.historyRight,
                  child: _HistoryList(
                    items: _visibleHistory,
                    // ★追加:文字の履歴をタップ → その言葉で検索する
                    onTextTap: (word) {
                      _controller.text = word;
                      _search();
                    },
                  ),
                  // ▼【元のコード】
                  // child: _HistoryList(items: historyItems),
                ),
            ],
          ),
        ),
      ),

      
// 下部メニュー
   bottomNavigationBar: !widget.showBottomBar
    ? null
    : BottomNavigationBar(
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        currentIndex: NavIndex.current,
        selectedItemColor:  const Color (0xFF267BCB),
        unselectedItemColor: Colors.grey,
        onTap: _onNavTap,
        items: bottomNavItems,
      ),
    );
  }

  // ---------- メイン(スクロールで流れる部分) ----------
  Widget _buildMain() {
    // 文字入力中(履歴が開いている間)は、検索バーと履歴だけ表示する
    final typing = _historyOpen && _hasText;

    return CustomScrollView(
      slivers: [
        // 検索バー：スクロールしても上に張り付く
        SliverPersistentHeader(
          pinned: true,
          delegate: _StickyHeaderDelegate(
            height: Sizes.searchBarHeight,
            child: _buildSearchRow(),
          ),
        ),

        if (!typing) ...[
          // 画像検索 / 音声検索ボタン
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _ModeRow(
                onImageTap: _pickImage, // 画像検索ボタン → 画像を選ぶ
                onVoiceTap: _onVoiceTap, // 音声検索ボタン → Chromeはファイル、アプリはマイク
              ),
            ),
          ),
          // 「検索画像候補」の見出し
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 24, 0, 8),
              child: Text(
                Texts.candidateTitle,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),

         

          // 検索画像候補(画像)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: Sizes.candidateColumns,
                mainAxisSpacing: Sizes.candidateSpacing,
                crossAxisSpacing: Sizes.candidateSpacing,
                childAspectRatio: Sizes.candidateAspect,
              ),
             delegate: SliverChildBuilderDelegate(
              (context, i) {
                final item = Images.candidates[i];
                final path = item['path']!;
                final keyword = item['keyword']!;
                return InkWell(
                  onTap: () {
                    _controller.text = keyword;
                    _search();
                  },
                  borderRadius: BorderRadius.circular(Sizes.candidateRadius),
                  child: ImageBox(
                    path: path,
                    radius: Sizes.candidateRadius,
                  ),
                );
              },
              childCount: Images.candidates.length,
            ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------- 検索バー(戻る + 検索欄) ----------
  Widget _buildSearchRow() {
    return Container(
      color: Palette.bg,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // 戻るボタン：投稿作成画面(post.dart の AppBar)と同じ標準の矢印。
          // 押すと前の画面に戻る(戻る先がなければ何もしない)
          const SizedBox(
            width: Sizes.backButtonWidth,
            height: Sizes.backButtonHeight,
            child: BackButton(color: Palette.text),
          ),
          const SizedBox(width: Sizes.gap),
          Expanded(child: _buildSearchField()),
        ],
      ),
    );
  }

  // ---------- 検索欄(虫めがね + 入力 + ▼) ----------
  Widget _buildSearchField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          // 虫めがね：押すとテキスト検索を実行
          GestureDetector(
            onTap: _search,
            child: const _SearchIcon(size: Sizes.searchIcon),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textInputAction: TextInputAction.search, // キーボードの「検索」キー
              onSubmitted: (_) => _search(), // Enter / 検索キーで実行
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(
                hintText: Texts.placeholder,
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          // ▼ボタン：文字が入ると出る。押すと履歴を開閉
          if (_hasText)
            InkWell(
              onTap: () => setState(() => _historyOpen = !_historyOpen),
              child: Container(
                width: Sizes.dropdownWidth,
                height: Sizes.dropdownHeight,
                decoration: BoxDecoration(
                  border: Border.all(color: Palette.line),
                  color: Palette.bg,
                ),
                alignment: Alignment.center,
                child: CustomPaint(
                  size: const Size(36, 30),
                  painter: _TrianglePainter(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// 画面の部品
// ============================================================

/// 入力中の履歴リスト(予測変換)。文字の履歴は、タップするとその言葉で検索する
class _HistoryList extends StatelessWidget {
  final List<HistoryItem> items;
  final void Function(String word)? onTextTap; // ★追加:文字の履歴をタップしたとき
  const _HistoryList({required this.items, this.onTextTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.bg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in items)
            _HistoryRow(
              item: item,
              // ★追加:文字の履歴だけ、タップできる(音声・画像は、見るだけ)
              onTap: item.kind == HistoryKind.text && onTextTap != null
                  ? () => onTextTap!(item.label)
                  : null,
            ),
        ],
      ),
    );
  }
}

/// 履歴の1行
class _HistoryRow extends StatelessWidget {
  final HistoryItem item;
  final VoidCallback? onTap; // ★追加
  const _HistoryRow({required this.item, this.onTap});

  // 行の左側のアイコン部分
  Widget _leading() {
    switch (item.kind) {
      case HistoryKind.text:
        return const _SearchIcon(size: 26);
      case HistoryKind.voice:
        return Row(
          children: [
            const _MicIcon(width: 18, height: 24, stroke: 9),
            const SizedBox(width: 4),
            Text(item.sub, style: const TextStyle(fontSize: 11)),
          ],
        );
      case HistoryKind.image:
        return const ImageBox(
          path: Images.historyImageBox,
          width: Sizes.historyImageWidth,
          height: Sizes.historyImageHeight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // ★変更:タップできるように、InkWell で包む(見た目は同じ)
    return InkWell(
      onTap: onTap,
      child: Container(
        height: Sizes.historyRowHeight,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Palette.line)),
        ),
        child: Row(
          children: [
            SizedBox(width: 44, child: _leading()),
            const SizedBox(width: 10),
            Text(
              item.label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

/// 画像検索 / 音声検索ボタンの行
class _ModeRow extends StatelessWidget {
  final VoidCallback onImageTap; // 画像検索ボタンを押したとき
  final VoidCallback onVoiceTap; // 音声検索ボタンを押したとき
  const _ModeRow({required this.onImageTap, required this.onVoiceTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ModeButton(
            icon: const ImageBox(
              path: Images.imageSearchBox,
              width: Sizes.modeIconWidth,
              height: Sizes.modeIconHeight,
            ),
            label1: Texts.imageSearch1,
            label2: Texts.imageSearch2,
            onTap: onImageTap,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _ModeButton(
            icon: const _MicIcon(width: 80, height: 100, stroke: 7),
            label1: Texts.voiceSearch1,
            label2: Texts.voiceSearch2,
            onTap: onVoiceTap,
          ),
        ),
      ],
    );
  }
}

/// 画像検索 / 音声検索ボタン1つ
class _ModeButton extends StatelessWidget {
  final Widget icon;
  final String label1;
  final String label2;
  final VoidCallback onTap; // 押したときの処理
  const _ModeButton({
    required this.icon,
    required this.label1,
    required this.label2,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Sizes.modeButtonRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Palette.bg,
          border: Border.all(color: Palette.line),
          borderRadius: BorderRadius.circular(Sizes.modeButtonRadius),
        ),
        child: Column(
          children: [
            SizedBox(height: Sizes.modeIconHeight, child: Center(child: icon)),
            Text(
              '$label1\n$label2',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                height: 1.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 画像(assets/images のファイルを表示する)
/// 画像が読めないときは灰色の四角形になる。
/// 使っている場所はすべてこの部品を通る。
class ImageBox extends StatelessWidget {
  final String path; // 例: 'assets/images/food.jpg'
  final double? width; // 省略すると、置かれた場所いっぱいに広がる
  final double? height;
  final double radius;
  const ImageBox({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.radius = 0,
  });

 

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          width: width,
          height: height,
          color: Palette.imageMissing,
        ),
      ),
    );
  }
}

/// スクロールしても上に張り付くヘッダー
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;
  _StickyHeaderDelegate({required this.height, required this.child});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      child;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate old) =>
      old.child != child || old.height != height;
}

// ============================================================
// アイコン(SVGの代わりにCustomPaint)
// ============================================================

/// 虫めがね
class _SearchIcon extends StatelessWidget {
  final double size;
  const _SearchIcon({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _SearchPainter());
}

class _SearchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40; // viewBox 40x40
    final p = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(16 * s, 16 * s), 11 * s, p..strokeWidth = 3.5 * s);
    canvas.drawLine(
        Offset(24 * s, 24 * s), Offset(36 * s, 36 * s), p..strokeWidth = 4 * s);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// マイク
class _MicIcon extends StatelessWidget {
  final double width;
  final double height;
  final double stroke;
  const _MicIcon({
    required this.width,
    required this.height,
    required this.stroke,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _MicPainter(stroke: stroke),
      );
}

class _MicPainter extends CustomPainter {
  final double stroke;
  _MicPainter({required this.stroke});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 80; // viewBox 80x100
    final sy = size.height / 100;
    canvas.save();
    canvas.scale(sx, sy);

    // マイク本体
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 4, 26, 52),
        const Radius.circular(13),
      ),
      Paint()..color = Colors.black,
    );

    // 受け口・スタンド
    final line = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(10, 42)
      ..arcToPoint(
        const Offset(70, 42),
        radius: const Radius.circular(30),
        clockwise: false,
      )
      ..moveTo(40, 72)
      ..lineTo(40, 90)
      ..moveTo(22, 92)
      ..lineTo(58, 92);
    canvas.drawPath(path, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MicPainter old) => old.stroke != stroke;
}

/// ▼
class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 34);
    final path = Path()
      ..moveTo(2, 2)
      ..lineTo(38, 2)
      ..lineTo(20, 32)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.black);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}