import 'dart:async'; // ★追加: シークバー用(StreamSubscription)
import 'package:flutter/material.dart';
// ★★★★★ 追加ここから: ＃タップ(TapGestureRecognizer)用 ★★★★★
import 'package:flutter/gestures.dart';
// ★★★★★ 追加ここまで ★★★★★
import '../api_client.dart';
import '../media_config.dart';
import 'package:audioplayers/audioplayers.dart';
import 'post.dart';
import '../user_profile_page.dart' ;
import '../Search.Dart' as search;
import '../profile_page.dart' as prof;
import '../user_avatar.dart';
import '../main_shell.dart';
// ★★★★★ 追加ここから: ＃タップで検索結果画面(SearchResultPage)へ移動するため ★★★★★
import '../search_result.dart';





class HomePage extends StatefulWidget {
 
  final bool showBottomBar;
  const HomePage({super.key, this.showBottomBar = true});
  @override
  State<HomePage> createState() => _HomePageState();
}


class _HomePageState extends State<HomePage> {

  //投稿一覧のスクロール管理
  final ScrollController _scrollController = ScrollController();

  // ★★★★★ 追加ここから: ＃(ハッシュタグ)検索用 ★★★★★
  String? _searchWord; // 検索中の言葉(null = 検索していない)
  final List<TapGestureRecognizer> _tagRecognizers = []; // ＃のタップ検出(後で片づける用)
  // ★★★★★ 追加ここまで ★★★★★

  @override
  void dispose(){
    MainShell.tabIndex.removeListener(_onTabChanged);
    _scrollController.dispose();
    // ★★★★★ 追加ここから ★★★★★
    for (final r in _tagRecognizers) {
      r.dispose();
    }
    // ★★★★★ 追加ここまで ★★★★★
    super.dispose();
  }
  //検索画面へ遷移
  Future<void> openSearchPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const search.SearchPage(),
      ),
    );
    if (mounted) setState(() => selectedIndex = 1); // 戻ってきたらホームの表示にする
  }
//マイページへ遷移
Future<void> openProfilePage() async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const prof.ProfilePage(),),);
  if (!mounted) return;
  setState(() => selectedIndex = 1); // 戻ってきたらホームの表示にする
  _loadPosts(); // 名前やアイコンを変えたかもしれないので、読み込み直す
}
 //選択中のタブ(おすすめ、フォロー中)
   int selectedTab = 0;

//共通メニューの選択状態
   int selectedIndex = 1;
   

  // ★ここから追加: サーバーから取得した投稿
  // 投稿一覧
  List<Map<String, dynamic>> serverPosts = [];
  List<Map<String, dynamic>> _pinned = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    MainShell.tabIndex.addListener(_onTabChanged);
  }

  void _onTabChanged(){
    if(!widget.showBottomBar && MainShell.tabIndex.value ==1) _loadPosts();
  }



    int _requestId = 0; // 最新の読み込みだけを使うための番号

  // ★★★★★ 追加: 読み込みに失敗した(壊れた)画像のURLを覚えておく。壊れた画像は拡大させないため ★★★★★
  final Set<String> _failedImageUrls = {};

  Future<void> _loadPosts() async {
    final myRequest = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // フォロー中タブのときは、フォローしている人の投稿だけ
      final result = await ApiClient.fetchPosts(homeOnly: selectedTab == 1);
      if (!mounted || myRequest != _requestId) return;
      setState(() {
        serverPosts = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || myRequest != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || myRequest != _requestId) return;
      setState(() {
        _error = '投稿の読み込みに失敗しました';
        _loading = false;
      });
    }
  }

  // 投稿画面を開く。投稿できたら、その投稿を一番上に出す
  Future<void> openPostPage() async {
    final newId = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (context) => const PostPage()),
    );
    if (newId == null) return; // 投稿しなかったとき
    try {
      final mine = await ApiClient.fetchPost(newId);
      if (!mounted) return;
      setState(() => _pinned = [mine, ..._pinned]);
    } catch (_) {
      // 取れなくても、一覧の読み込みは続ける
    }
    _loadPosts();
  }

  // ★★★★★ 追加ここから: 投稿文の＃から改行までを青字にして、タップで検索結果画面へ移動する ★★★★★
  Widget buildPostText(String content) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'[#＃][^\r\n]*'); // ＃(全角・半角)から改行の手前まで
    int last = 0;
    for (final m in regex.allMatches(content)) {
      if (m.start > last) {
        spans.add(TextSpan(text: content.substring(last, m.start)));
      }
      final tag = m.group(0)!;
      final word = tag.substring(1).trim(); // ＃を除いた言葉
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (word.isEmpty) return; // 「＃」だけのときは検索しない
          // ★★★★★ 変更ここから: ホーム画面内の絞り込みをやめて、検索結果画面へ移動する ★★★★★
          // ▼元のコード
          // setState(() => _searchWord = word);
          // ▼新しいコード(Search.dartの_search()と同じ移動のしかた)
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SearchResultPage(keyword: word),
            ),
          );
          // ★★★★★ 変更ここまで ★★★★★
        };
      _tagRecognizers.add(recognizer);
      spans.add(TextSpan(
        text: tag,
        style: const TextStyle(color: Colors.blue),
        recognizer: recognizer,
      ));
      last = m.end;
    }
    if (last < content.length) {
      spans.add(TextSpan(text: content.substring(last)));
    }
    return Text.rich(TextSpan(children: spans));
  }
  // ★★★★★ 追加ここまで ★★★★★


  @override
  Widget build(BuildContext context) {
    // ★★★★★ 追加ここから: 前回作った＃のタップ検出を片づける(作り直すため) ★★★★★
    for (final r in _tagRecognizers) {
      r.dispose();
    }
    _tagRecognizers.clear();
    // ★★★★★ 追加ここまで ★★★★★

    // 投稿した直後の自分の投稿を一番上に。一覧にも同じ投稿が来たときは、重ねない
    // ★★★★★ 変更ここから: ＃検索で絞り込めるようにする ★★★★★
    // ▼元のコード
    // final shown = [
    //   ..._pinned,
    //   ...serverPosts.where((p) => !_pinned.any((q) => q['id'] == p['id'])),
    // ];
    // ▼新しいコード
    final allShown = [
      ..._pinned,
      ...serverPosts.where((p) => !_pinned.any((q) => q['id'] == p['id'])),
    ];
    final shown = _searchWord == null
        ? allShown
        : allShown.where((p) {
            final text = (p['content'] ?? p['text'])?.toString() ?? '';
            return text.contains(_searchWord!);
          }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(

        // ★★★★★ 変更ここから: 文字「さんさるトーク」を画像にする(高さは元の文字と同じくらいの24) ★★★★★
        // ▼元のコード
        // title: const Text('さんさるトーク'),
        // ▼新しいコード(画像: assets/images/sansaru_talk.png)
        title: Image.asset(
          'assets/images/transparent_sansalutalk_text_logo.png',
          height: 100,
          fit: BoxFit.contain,
          // 画像が読めないときは、元の文字を出す
          errorBuilder: (context, error, stack) => const Text('さんさるトーク'),
        ),
        // ★★★★★ 変更ここまで ★★★★★

        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      
      // 投稿作成ボタン（ホーム画面のみ表示）
      floatingActionButton: selectedIndex == 1
          ? FloatingActionButton(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              tooltip: '投稿作成',
              onPressed: openPostPage,
              child: const Icon(
                Icons.add,
                size: 30,
              ),
            )
          : null,

      // メニューバーの上に配置
      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,

      body: 
          ListView(
            children: [

            
          
        //タブボタン
        Row(children: [Expanded(child: ElevatedButton(onPressed:(){
          if (selectedTab == 0) return; // すでにおすすめなら何もしない
          setState(() { selectedTab = 0; _pinned = []; });
          _loadPosts(); // おすすめの投稿を読み込み直す
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: 
          selectedTab == 0 ? Colors.blue : Colors.grey[300],
          foregroundColor: 
          selectedTab == 0 ? Colors.white : Colors.black,
        ),
        child: const Text('おすすめ'),
        ),
        ),
        const SizedBox(width: 8),
        Expanded(child: ElevatedButton(
          onPressed: (){
            if (selectedTab == 1) return; // すでにフォロー中なら何もしない
            setState(() { selectedTab = 1; _pinned = []; });
            _loadPosts(); // ← 追加:フォロー中の投稿を読み込み直す
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: 
            selectedTab == 1 ? Colors.blue : Colors.grey[300],
            foregroundColor: 
            selectedTab == 1 ? Colors.white : Colors.black,
          ),
          child: const Text('フォロー中'),
          
        ),
        ),

        ],
        ),
          
            
          

          const SizedBox(height: 16),

          // ★★★★★ 追加ここから: ＃検索中の表示と解除ボタン ★★★★★
          if (_searchWord != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '「$_searchWord」で検索中',
                      style: const TextStyle(color: Colors.blue),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _searchWord = null),
                    child: const Text('検索を解除'),
                  ),
                ],
              ),
            ),
          // ★★★★★ 追加ここまで ★★★★★

          // ★サーバーから取得した投稿
                    if (_loading && shown.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && shown.isEmpty)
            Column(
              children: [
                Text(_error!),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _loadPosts,
                  child: const Text('再読み込み'),
                ),
              ],
            )
          else if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  selectedTab == 1
                      ? 'フォローしている人の投稿はまだありません'
                      : 'まだ投稿がありません',
                ),
              ),
            )
          else
...shown.map((post) {

  final mediaList = (post['media'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
  final images = mediaList.where((m) => m['type'] == 'image').toList();
  final audios = mediaList.where((m) => m['type'] == 'audio').toList();
  
  final userName = post['authorName']?.toString() ?? '不明';
  final content = post['content']?.toString() ?? post['text']?.toString() ?? '';
  final createdAt = DateTime.fromMillisecondsSinceEpoch((post['createdAt'] as int?) ?? 0);
  final textHidden = post['textHidden'] == true;
  // ✅ 自分のIDを正しく取得
  final myUserId = ApiClient.currentUser?['id'] as int? ?? 0;
  final postUserId = (post['userId'] as int?) ?? 0;
  
 
  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    color: const Color(0xFFF6FAFF),
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [


        // ユーザー名(アイコン・名前を押すとプロフィール)
          Row(
            children: [
              InkWell(
                onTap: () => openUserProfile(context, postUserId),
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  children: [
                    UserAvatar(userId: postUserId, iconName: post['authorIcon']?.toString()),
                    const SizedBox(width: 10),
                    Text(
                      userName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 6),
                    Text(monkeyEmoji(post['authorType']?.toString())),
                  ],
                ),
              ),
            ],
          ),


          // 本文
         


if (textHidden) ...[
  const SizedBox(height: 10),
  const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Text(
      '🙊 あなたは本文を見ることができません',
      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
    ),
  ),
] else if (content.isNotEmpty) ...[
  const SizedBox(height: 10),
  // ★★★★★ 変更ここから: ＃を青字にしてタップで検索できる表示にする ★★★★★
  // ▼元のコード
  // Text(content),
  // ▼新しいコード
  buildPostText(content),
  // ★★★★★ 変更ここまで ★★★★★
],



          // ✅ 画像表示：サーバーの blocked を使う
          if (images.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: images.map((img) {
                final bool blocked = img['blocked'] == true;
                final mediaId = img['id'];

                if (blocked) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '🙈 あなたは画像を見ることができません',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  );
                }

                // ============================================================
                // ★【サーバー版】サーバーのApache(/media/)から画像を読む
                //   APIが filePath を返していないときは、自動でAPI経由に戻る
                // ============================================================
                final imageUrl = mediaUrlOf(img, mediaId);

                // ------------------------------------------------------------
                // ▼▼▼【ローカルDB版】元のコード(ローカルのDB・APIで動かすときはこちら) ▼▼▼
                // final imageUrl = '$baseUrl/api/media/$mediaId?token=${ApiClient.token}';
                // ▲▲▲【ローカルDB版】ここまで ▲▲▲
                // ------------------------------------------------------------
                // ★追加: タップで拡大表示(画像以外をタップ or 右上の×で閉じる)
                return GestureDetector(
                  // ★★★★★ 変更ここから: 壊れた画像のときは、タップしても拡大しない(null = 何も起きない) ★★★★★
                  // ▼元のコード
                  // onTap: () => showDialog(
                  // ▼1回目の変更(うまく動かなかった: 画面を作る時点で判定していたため、後から壊れたと分かっても反映されない)
                  // onTap: _failedImageUrls.contains(imageUrl) ? null : () => showDialog(
                  // ▼新しいコード(タップした瞬間に判定する。壊れた画像なら何もしない)
                  onTap: () => _failedImageUrls.contains(imageUrl) ? null : showDialog(
                  // ★★★★★ 変更ここまで ★★★★★
                    context: context,
                    builder: (dialogContext) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // 画像以外の場所をタップしたら閉じる
                      onTap: () => Navigator.pop(dialogContext),
                      child: Material(
                        color: Colors.black87,
                        child: Stack(
                          children: [
                            Center(
                              child: GestureDetector(
                                // 画像そのものをタップしても閉じない
                                onTap: () {},
                                child: InteractiveViewer( // ピンチで拡大もできる
                                  minScale: 1.0,
                                  maxScale: 5.0,
                                  child: Image.network(imageUrl, fit: BoxFit.contain),
                                ),
                              ),
                            ),
                            // 右上の×ボタン
                            SafeArea(
                              child: Align(
                                alignment: Alignment.topRight,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: IconButton(
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.black54,
                                    ),
                                    icon: const Icon(Icons.close, color: Colors.white, size: 28),
                                    onPressed: () => Navigator.pop(dialogContext),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imageUrl,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        width: 100, height: 100,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      // ★★★★★ 変更ここから: サルの画像はやめて、元の壊れた画像アイコンに戻す。あわせて壊れた画像のURLを覚える ★★★★★
                      _failedImageUrls.add(imageUrl);
                      // ▼サルの画像(使わない)
                      // return Image.asset(
                      //   'assets/monkey_misenai.png',
                      //   width: 100,
                      //   height: 100,
                      //   fit: BoxFit.contain,
                      // );
                      // ▼元のコード(壊れた画像アイコン)
                      return const SizedBox(
                        width: 100, height: 100,
                        child: Icon(Icons.broken_image, color: Colors.grey),
                      );
                      // ★★★★★ 変更ここまで ★★★★★
                    },
                  ),
                  ),
                );
              }).toList(),
            ),
          ],

          // ✅ 音声表示：同じく blocked を使う
          if (audios.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...audios.asMap().entries.map((e) {
              final audio = e.value;
              final bool blocked = audio['blocked'] == true;
              final mediaId = audio['id'];

              if (blocked) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '🙉 あなたは音声を聞くことができません',
                    style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                  ),
                );
              }

              // ============================================================
              // ★【サーバー版】サーバーのApache(/media/)から音声を読む
              //   APIが filePath を返していないときは、自動でAPI経由に戻る
              // ============================================================
                final audioUrl = mediaUrlOf(audio, mediaId);

              // ------------------------------------------------------------
              // ▼▼▼【ローカルDB版】元のコード(ローカルのDB・APIで動かすときはこちら) ▼▼▼
              // final audioUrl = '$baseUrl/api/media/$mediaId?token=${ApiClient.token}';
              // ▲▲▲【ローカルDB版】ここまで ▲▲▲
              // ------------------------------------------------------------
              return _AudioPlayerTile(
                fileName: '音声 ${e.key + 1}',
                audioUrl: audioUrl,
              );
            })
          ],

          const SizedBox(height: 8),
          // ★コメント: postId とコメント数を渡す(コメントはサーバーから読む)
          PostActions(
            postId: (post['id'] as int?) ?? 0,
            createdAt: createdAt,
            initialLikeCount: (post['likeCount'] as int?) ?? 0,
            initialCommentCount: (post['replyCount'] as int?) ?? 0,
          ),
        ],
      ),
    ),
  );
}),


            
            
        ],
      ),
      
      

      // 下部メニュー
      bottomNavigationBar: !widget.showBottomBar ? null : BottomNavigationBar(
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        selectedItemColor:  const Color (0xFF267BCB),
        unselectedItemColor: Colors.grey,
        elevation: 12,
        //現在選択しているメニュー
        currentIndex: selectedIndex,
        //メニューを押したときの処理
        onTap: (index) {
          setState(() {
            selectedIndex = index;  // 先に更新
          });
          if (index == 0) {
            openSearchPage();  // 検索
           
          } else if (index == 1) {//ホーム画面
          
          } else if (index == 2) {//マイページ
            openProfilePage();

          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: '検索',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'ホーム',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'マイページ',
          ),
        ],
      ),
    );
  }
}

void main() {
  runApp(const MaterialApp(home: HomePage()));
}

//投稿日時の表示
String formatPostTime(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inMinutes < 1) {
    return 'たった今';
  } else if (difference.inHours < 1) {
    return '${difference.inMinutes}分前';
  } else if (difference.inDays < 1) {
    return '${difference.inHours}時間前';
  } else if (difference.inDays < 7) {
    return '${difference.inDays}日前';
  } else {
    return '${dateTime.year}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.day.toString().padLeft(2, '0')}';
  }
}
//いいね・コメント機能


class PostActions extends StatefulWidget {
  final int postId;
  final DateTime createdAt;
  final int initialLikeCount;
  final int initialCommentCount;

  const PostActions({
    super.key,
    required this.postId,
    required this.createdAt,
    this.initialLikeCount = 0,
    this.initialCommentCount = 0,
  });

  @override
  State<PostActions> createState() => _PostActionsState();
}

class _PostActionsState extends State<PostActions> {
  bool isLiked = false;
  bool showComments = false;

  late int likeCount;
  late int commentCount;

  // サーバーから取得したコメント
  List<Map<String, dynamic>> comments = [];
  bool _commentsLoading = false;
  bool _sending = false;
  String? _commentsError;

  final TextEditingController commentController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    likeCount = widget.initialLikeCount;
    commentCount = widget.initialCommentCount;
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  // コメント一覧を読み込む
  Future<void> _loadComments() async {
    setState(() {
      _commentsLoading = true;
      _commentsError = null;
    });
    try {
      final result = await ApiClient.fetchComments(widget.postId);
      if (!mounted) return;
      setState(() {
        comments = result;
        commentCount = result.length;
        _commentsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _commentsError = e.toString().replaceFirst('Exception: ', '');
        _commentsLoading = false;
      });
    }
  }

  // コメント追加(サーバーへ送って、一覧を読み直す)
  Future<void> addComment() async {
    final text = commentController.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      await ApiClient.postComment(widget.postId, text);
      if (!mounted) return;
      commentController.clear();
      setState(() => _sending = false);
      await _loadComments();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),

        // 投稿日時
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            formatPostTime(widget.createdAt),
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ),

        const SizedBox(height: 8),

        // いいね・コメント
        Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  isLiked = !isLiked;
                  likeCount += isLiked ? 1 : -1;
                });
              },
              icon: Icon(
                isLiked
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: isLiked ? Colors.red : Colors.grey,
              ),
            ),

            Text('$likeCount'),

            const SizedBox(width: 20),

            IconButton(
              onPressed: () {
                setState(() {
                  showComments = !showComments;
                });
                // 開いたときに、サーバーから読み込む
                if (showComments) _loadComments();
              },
              icon: const Icon(
                Icons.comment_outlined,
                color: Colors.blue,
              ),
            ),

            Text('$commentCount'),
          ],
        ),

        // コメント欄
        if (showComments) ...[
          const Divider(),

          if (_commentsLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_commentsError != null)
            Column(
              children: [
                Text(_commentsError!),
                TextButton(
                  onPressed: _loadComments,
                  child: const Text('再読み込み'),
                ),
              ],
            )
          else
            ...comments.map((comment) {
              final userName = comment['userName']?.toString() ?? '不明';
              final body = comment['body']?.toString() ?? '';
              final timeAgo = comment['timeAgo']?.toString() ?? '';
              final likes = (comment['likeCount'] as int?) ?? 0;
              final liked = comment['liked'] == true;

              return ListTile(
                dense: true,
                // ★変更: コメントしたユーザーのアイコンを表示
                leading: UserAvatar(
                  userId: (comment['userId'] as int?) ?? 0,
                  iconName: (comment['userIcon'] ?? comment['authorIcon'])?.toString(),
                ),
                title: Text(
                  userName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('$body\n$timeAgo'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      size: 16,
                      color: liked ? Colors.red : Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text('$likes'),
                  ],
                ),
              );
            }),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ★追加: 自分のアイコン
              UserAvatar(
                userId: ApiClient.currentUser?['id'] as int? ?? 0,
                iconName: ApiClient.currentUser?['iconPath']?.toString(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: commentController,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText: 'コメントを入力...',
                    border: OutlineInputBorder(),
                    isDense: true,
                    counterText: '',
                  ),
                ),
              ),

              IconButton(
                onPressed: _sending ? null : addComment,
                icon: const Icon(
                  Icons.send,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  
}

// ✅ 音声再生用ウィジェット
class _AudioPlayerTile extends StatefulWidget {
  final String fileName;
  final String audioUrl;

  const _AudioPlayerTile({
    required this.fileName,
    required this.audioUrl,
  });

  @override
  State<_AudioPlayerTile> createState() => _AudioPlayerTileState();
}

class _AudioPlayerTileState extends State<_AudioPlayerTile> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isLoading = false;

  // ★追加: YouTube風の再生バー用
  bool _sourceSet = false; // 音声をセット済みか(一時停止→再開で位置を保つため)
  bool _dragging = false; // バーをドラッグ中か
  double _dragMs = 0; // ドラッグ中の位置
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _posSub = _audioPlayer.onPositionChanged.listen((p) {
      // ドラッグ中はバーを勝手に動かさない
      if (mounted && !_dragging) setState(() => _position = p);
    });
    _durSub = _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
          _sourceSet = false; // 最後まで再生したら、次は最初から
        });
      }
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ★追加: 時間を 00:00 の形にする
  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ★追加: 何秒か進める・戻す(10秒)
  Future<void> _seekBy(int seconds) async {
    if (!_sourceSet) return;
    var target = _position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    await _audioPlayer.seek(target);
    if (mounted) setState(() => _position = target);
  }

  // ★変更: 停止ではなく「一時停止」にして、位置を保つ
  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (!_sourceSet) {
        await _audioPlayer.setSource(UrlSource(widget.audioUrl));
        _sourceSet = true;
      }
      await _audioPlayer.resume();
      setState(() {
        _isPlaying = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('音声の再生に失敗しました: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _duration.inMilliseconds.toDouble();
    final max = maxMs > 0 ? maxMs : 1.0;
    final curMs = (_dragging ? _dragMs : _position.inMilliseconds.toDouble())
        .clamp(0.0, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isPlaying ? Icons.pause_circle : Icons.play_circle,
                    color: Colors.blue,
                    size: 32,
                  ),
            onPressed: _isLoading ? null : _togglePlay,
          ),
          title: Text(
            widget.fileName,
            overflow: TextOverflow.ellipsis,
          ),
          // ★追加: 10秒戻す・10秒進める
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '10秒戻る',
                icon: const Icon(Icons.replay_10),
                onPressed: _sourceSet ? () => _seekBy(-10) : null,
              ),
              IconButton(
                tooltip: '10秒進む',
                icon: const Icon(Icons.forward_10),
                onPressed: _sourceSet ? () => _seekBy(10) : null,
              ),
            ],
          ),
          dense: true,
        ),
        // ★追加: 再生バー(タップ・ドラッグで好きな位置へ移動できる)
        Row(
          children: [
            Text(_fmt(_dragging
                ? Duration(milliseconds: _dragMs.toInt())
                : _position),
                style: const TextStyle(fontSize: 11)),
            Expanded(
              child: Slider(
                value: curMs,
                max: max,
                onChangeStart: maxMs > 0
                    ? (v) => setState(() {
                          _dragging = true;
                          _dragMs = v;
                        })
                    : null,
                onChanged: maxMs > 0
                    ? (v) => setState(() => _dragMs = v)
                    : null,
                onChangeEnd: maxMs > 0
                    ? (v) async {
                        await _audioPlayer
                            .seek(Duration(milliseconds: v.toInt()));
                        if (mounted) {
                          setState(() {
                            _position = Duration(milliseconds: v.toInt());
                            _dragging = false;
                          });
                        }
                      }
                    : null,
              ),
            ),
            Text(_fmt(_duration), style: const TextStyle(fontSize: 11)),
          ],
        ),
      ],
    );
  }
}