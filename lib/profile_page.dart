
import 'package:flutter/material.dart';

import 'api_client.dart';
import 'user_avatar.dart';
import 'post_card.dart';
import 'pages/post.dart';
import 'profile_edit_page.dart';
import 'post_card.dart';
import 'user_avatar.dart';

class ProfilePage extends StatefulWidget {
  final bool showBottomBar;

  const ProfilePage({
    super.key,
    this.showBottomBar = true,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}




/// アカウントの種類の絵文字
String monkeyEmoji(String? type) {
  switch (type) {
    case 'mizaru':
      return '🙈';
    case 'iwazaru':
      return '🙊';
    case 'kikazaru':
      return '🙉';
    default:
      return '';
  }
}

/// アカウントの種類の名前
String monkeyLabel(String? type) {
  switch (type) {
    case 'mizaru':
      return '見ざる画像が見えません';
    case 'iwazaru':
      return '言わざる文字が見えません';
    case 'kikazaru':
      return '聞かざる音が聞こえません';
    default:
      return '';
  }
}

int _count(Map<String, dynamic> user, String key) =>
      (user[key] as num?)?.toInt() ?? 0;



class _ProfilePageState extends State<ProfilePage> {
  static const green = Color(0xFF4CA632);
  static const line = Color(0xFF17394A);
 

  late Future<Map<String, dynamic>> _future;

  double slideOffset = 0;
  bool isDragging = false;

  int get _myId {
    final id = ApiClient.currentUser?['id'];
    if (id is num) return id.toInt();
    return int.tryParse(id?.toString() ?? '') ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _future = ApiClient.fetchProfile(_myId);
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }


  List<Map<String, dynamic>> _toPosts(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((post) => Map<String, dynamic>.from(post))
        .toList();
  }



Future<void> _reload() async {
  setState(() {
    _future = ApiClient.fetchProfile(_myId);
  });
}



  // アイコン
  Widget avatar(double size, user) {
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: green,
        shape: BoxShape.circle,
        border: Border.all(color: line, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: UserAvatar(userId: _myId, iconName: user['iconPath']?.toString(), radius: size,) 
          
    );
  }

  // メニュー
  Widget menuItem(IconData icon, String text) {
    return InkWell(
      onTap: () => debugPrint(text),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 40, color: Colors.black54),
            const SizedBox(width: 18),
            Text(text, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

// プロフィール編集




  // メッセージ表示
  void _snack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }


  Future<void> editProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileEditPage(),
      ),
    );

    if (saved == true) {
      await _reload();
    }
  }

  // 投稿編集
  Future<void> _editPost(Map<String, dynamic> post) async {
    final id = _toInt(post['id']);

    if (id == 0) {
      _snack('投稿IDを取得できませんでした');
      return;
    }

    final controller = TextEditingController(
      text: (post['content'] ?? post['text'] ?? '').toString(),
    );

    final newBody = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('投稿編集'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: '投稿内容を入力してください',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text);
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    

    controller.dispose();

    if (newBody == null) return;

    try {
      await ApiClient.editPost(id, newBody);
      _snack('投稿を編集しました');
      await _reload();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('投稿の編集に失敗しました: $e');
    }

  }
  // 投稿削除
  Future<void> _deletePost(Map<String, dynamic> post) async {
    final id = _toInt(post['id']);

    if (id == 0) {
      _snack('投稿IDを取得できませんでした');
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('投稿を削除しますか？'),
          content: const Text('削除した投稿は元に戻せません。'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                '削除',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (ok != true) return;

    try {
      await ApiClient.deletePost(id);
      _snack('投稿を削除しました');
      await _reload();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('投稿の削除に失敗しました: $e');
    }
  }

  // 投稿追加
  Future<void> _createPost() async {
    final controller = TextEditingController();

    final body = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('新しい投稿'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: '投稿内容を入力してください',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text);
              },
              child: const Text('投稿'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (body == null || body.trim().isEmpty) return;

    try {
      await ApiClient.createPost(
        body: body.trim(),
        visibility: 'public',
      );

      _snack('投稿しました');
      await _reload();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('投稿に失敗しました: $e');
    }
  }

  // 投稿者の種類ごとの絵文字
  String _monkeyEmoji(String? type) {
    switch (type) {
      case 'admin':
        return '🐵';
      case 'verified':
        return '🐒';
      default:
        return '';
    }
  }

  // プロフィール表示
  Widget profileContent(
    Map<String, dynamic> user,
    List<Map<String, dynamic>> posts,
  ) {
    final userId = _toInt(user['id']);
    final displayName =
        (user['displayName'] ?? user['name'] ?? '').toString();

    final bio = (user['bio'] ?? '').toString();
    final iconPath = user['iconPath']?.toString();
    final bgPath = user['backgroundPath']?.toString();
    final type = user['type']?.toString();

    final followingCount = _toInt(user['followingCount']);
    final followerCount = _toInt(user['followerCount']);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 戻るボタン
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(
                  Icons.arrow_back,
                  size: 28,
                ),
              ),
            ),
          ),

          // 背景画像
          SizedBox(
            width: double.infinity,
            height: 160,
            child: bgPath != null && bgPath.isNotEmpty
                ? Image.network(
                    '$baseUrl/media/backgrounds/$bgPath',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFE8F5E9),
                      );
                    },
                  )
                : Container(
                    color: const Color(0xFFE8F5E9),
                  ),
          ),

          // プロフィール情報
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -30),
                      child: UserAvatar(
                        userId: userId,
                        iconName: iconPath,
                        radius: 36,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (type != null && type.isNotEmpty)
                              Text(
                                _monkeyEmoji(type),
                                style: const TextStyle(fontSize: 14),
                              ),
                          ],
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: editProfile,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        side: const BorderSide(
                          color: Colors.black,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'プロフィール編集',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),

                // 自己紹介
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    bio,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],

                const SizedBox(height: 18),

                // フォロー数
                Row(
                  children: [
                    Text(
                      '$followingCount フォロー中',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(width: 18),
                    Text(
                      '$followerCount フォロワー',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                const Text(
                  'ポスト',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),
                const Divider(
                  thickness: 1,
                  color: Colors.grey,
                ),

                // 投稿一覧
                if (posts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text(
                        'まだ投稿がありません',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ...posts.map((post) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        PostCard(
                          post: post,
                          showBottomBar: false,
                        ),

                        // 投稿編集・削除
                        Padding(
                          padding: const EdgeInsets.only(
                            right: 8,
                            bottom: 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => _editPost(post),
                                child: const Text('編集'),
                              ),
                              TextButton(
                                onPressed: () => _deletePost(post),
                                child: const Text(
                                  '削除',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Divider(),
                      ],
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // FutureBuilder
  Widget profileFuture() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('プロフィールを取得できませんでした'),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _reload,
                  child: const Text('再読み込み'),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data ?? {};
        final nestedUser = _toMap(data['user']);
        final user = nestedUser.isNotEmpty ? nestedUser : data;

        final posts = _toPosts(
          data['posts'] ?? user['posts'],
        );

        return profileContent(user, posts);
      },
    );
  }

  

  // 左側メニュー
  Widget menuContent() {
    final currentUser = ApiClient.currentUser ?? {};

    final name = (
      currentUser['displayName'] ??
      currentUser['name'] ??
      ''
    ).toString();

    final iconPath = currentUser['iconPath']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        menuItem(Icons.home_outlined, 'ホーム'),
        menuItem(Icons.search, '検索'),
        menuItem(Icons.person_outline, 'プロフィール'),
        menuItem(Icons.history, '履歴'),
        const Spacer(),
        const Divider(),

        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              UserAvatar(
                userId: _myId,
                iconName: iconPath,
                radius: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () {
                  debugPrint('ログアウト');
                },
                child: const Text(
                  'ログアウト',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // メニューを閉じる
  void closeMenu() {
    setState(() {
      slideOffset = 0;
    });
  }

  // スワイプ開始
  void startDrag(DragStartDetails details) {
    setState(() {
      isDragging = true;
    });
  }

  // スワイプ中
  void updateDrag(
    DragUpdateDetails details,
    double menuWidth,
  ) {
    setState(() {
      slideOffset = (slideOffset + details.delta.dx)
          .clamp(0.0, menuWidth);
    });
  }

  // スワイプ終了
  void endDrag(
    DragEndDetails details,
    double menuWidth,
  ) {
    final velocity = details.primaryVelocity ?? 0;

    setState(() {
      isDragging = false;

      if (velocity > 500) {
        slideOffset = menuWidth;
      } else if (velocity < -500) {
        slideOffset = 0;
      } else if (slideOffset > menuWidth * 0.35) {
        slideOffset = menuWidth;
      } else {
        slideOffset = 0;
      }
    });
  }

  // 下部ナビゲーション項目
  Widget bottomItem(
    IconData icon,
    String text, {
    bool selected = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () {
          debugPrint('$text をクリック');
        },
        child: SizedBox(
          height: 55,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? green : Colors.grey,
              ),
              Text(
                text,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? green : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  
  // 下部ナビゲーション
  Widget buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        height: 55,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Colors.grey,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            bottomItem(
              Icons.search,
              '検索',
            ),
            bottomItem(
              Icons.home_outlined,
              'ホーム',
            ),
            bottomItem(
              Icons.person_outline,
              'マイページ',
              selected: true,
            ),
          ],
        ),
      ),
    );
  }


  // PC・タブレット用レイアウト（広告エリアなし）
  Widget desktopLayout() {
    final currentUser = ApiClient.currentUser ?? {};

    return Row(
      children: [
        // 左側：メニュー 2
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                menuItem(Icons.home_outlined, 'ホーム'),
                menuItem(Icons.search, '検索'),
                menuItem(Icons.person_outline, 'プロフィール'),
                menuItem(Icons.history, '履歴'),
                const Spacer(),
                const Divider(),
                Row(
                  children: [
                    UserAvatar(
                      userId: _myId,
                      iconName: currentUser['iconPath']?.toString(),
                      radius: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (
                          currentUser['displayName'] ??
                          currentUser['name'] ??
                          ''
                        ).toString(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const VerticalDivider(
          width: 1,
          thickness: 1,
          color: Colors.grey,
        ),

        // 中央：プロフィール 8
        Expanded(
          flex: 8,
          child: profileFuture(),
        ),
      ],
    );

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSmartphone = constraints.maxWidth < 600;

            // PC・タブレット
            if (!isSmartphone) {
              return desktopLayout();
            }


            // スマホ
            final menuWidth = constraints.maxWidth * 0.65;

            return ClipRect(
              child: Stack(
                children: [
                  // 背面のスライドメニュー
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: menuWidth,
                    child: Container(
                      color: Colors.white,
                      child: menuContent(),
                    ),
                  ),

                  // プロフィール画面
                  AnimatedSlide(
                    offset: Offset(
                      constraints.maxWidth == 0
                          ? 0
                          : slideOffset / constraints.maxWidth,
                      0,
                    ),
                    duration: isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    child: GestureDetector(
                      onHorizontalDragStart: startDrag,
                      onHorizontalDragUpdate: (details) {
                        updateDrag(details, menuWidth);
                      },
                      onHorizontalDragEnd: (details) {
                        endDrag(details, menuWidth);
                      },
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        child: Material(
                          color: Colors.white,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: profileFuture(),
                              ),

                              // 投稿追加ボタン
                              Positioned(
                                right: 16,
                                bottom: 16,
                                child: FloatingActionButton(
                                  mini: true,
                                  backgroundColor: Colors.cyan,
                                  onPressed: _createPost,
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.yellow,
                                    size: 35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),

      // 下部メニュー固定
      bottomNavigationBar: widget.showBottomBar
          ? buildBottomBar()
          : null,
    );
  }
}
