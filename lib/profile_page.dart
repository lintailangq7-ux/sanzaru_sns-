import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
<<<<<<< HEAD
import 'Search.dart';
import 'pages/home_page.dart';
import 'profile_edit_page.dart';
import 'api_client.dart';
import 'user_avatar.dart';
import 'post_card.dart';
=======
import 'profile_edit_page.dart';
>>>>>>> fb744c7ab6bfa18f7784055869da93cac55aab20

class ProfilePage extends StatefulWidget {
  final bool showBottomBar; 
  const ProfilePage({super.key, this.showBottomBar = true});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}


Uint8List? profileImage;
  Uint8List? postImage;

  String accountName = 'アカウント名';
  String profileMessage = '🐵 言わ猿 文字が見えません';
  String postText = '～～～～～～～～～～～～～～～～';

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
      return '見ざる';
    case 'iwazaru':
      return '言わざる';
    case 'kikazaru':
      return '聞かざる';
    default:
      return '';
  }
}

int _count(Map<String, dynamic> user, String key) =>
      (user[key] as num?)?.toInt() ?? 0;

Widget _buildHeader(Map<String, dynamic> user) {
    final type = user['type']?.toString();
    final bio = (user['bio'] ?? '').toString();
    final iconPath = user['iconPath']?.toString();
    final bgPath = user['backgroundPath']?.toString(); // ✅ 追加

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ✅ 背景画像エリア 追加
        SizedBox(
          height: 160,
          width: double.infinity,
          child: bgPath != null && bgPath.isNotEmpty
              ? Image.network(
                  '$baseUrl/media/backgrounds/$bgPath',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(color: const Color(0xFFE8F5E9));
                  },
                )
              : Container(color: const Color(0xFFE8F5E9)),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Transform.translate(
                    offset: const Offset(0, -40), // 背景に重ねて上に出す
                    child: UserAvatar(
                      userId: (user['id'] as num?)?.toInt(),
                      iconName: iconPath,
                      radius: 36,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (user['displayName'] ?? '').toString(),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text('${monkeyEmoji(type)} ${monkeyLabel(type)}'),
                      ],
                    ),
                  ),
                ],
              ),
              if (bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(bio),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('投稿 ${_count(user, 'postCount')}'),
                  const SizedBox(width: 16),
                  Text('フォロー中 ${_count(user, 'followingCount')}'),
                  const SizedBox(width: 16),
                  Text('フォロワー ${_count(user, 'followerCount')}'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

class _ProfilePageState extends State<ProfilePage> {
  static const green = Color(0xFF4CA632);
  static const line = Color(0xFF17394A);

  
  int get _myId => (ApiClient.currentUser?['id'] as num?)?.toInt() ?? 0;

  late Future<Map<String, dynamic>> _future;


  @override
  void initState() {
    super.initState();
    _future = ApiClient.fetchProfile(_myId); 
  }
  final picker = ImagePicker();



  Future<void> _reload() async {
    setState(() => _future = ApiClient.fetchProfile(_myId));
    await _future.catchError((_) => <String, dynamic>{});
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
Future<void> editProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProfileEditPage()),
    );
    if (saved == true) _reload();
  }


// 投稿削除
void deletePost() {
  setState(() {
    //あとで追加
  });
}
// 投稿編集
void editPost() {
  final controller = TextEditingController(text: postText);

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('投稿編集'),
      content: TextField(
        controller: controller,
        maxLines: 5,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('キャンセル'),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              postText = controller.text;
            });
            Navigator.pop(dialogContext);
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );
}
  // 投稿欄
  Widget postWidget(Map<String, dynamic> user, List<Map<String, dynamic>> posts) {

    final type = user['type']?.toString();
    final bio = (user['bio'] ?? '').toString();
    final iconPath = user['iconPath']?.toString();
    final bgPath = user['backgroundPath']?.toString();
    
    
    if (posts.isEmpty) return const SizedBox.shrink();
    
        
  
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar(40, user),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(user),
              const SizedBox(height: 40),
                if (posts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('まだ投稿がありません')),
                  )
                else
                  ...posts.map(
                    (p) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: PostCard(post: p),
                    ),
                  ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: deletePost,
                    child: const Text(
                      '削除',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                  TextButton(
                    onPressed: editPost,
                    child: const Text(
                      '編集',
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 中央プロフィール欄
  Widget profileContent(user, posts) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, size: 30),
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    child: avatar(70, user),
                  ),
                  const SizedBox(height: 5),
                  Text(accountName, style: const TextStyle(fontSize: 12)),
                ],
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: editProfile,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black, width: 1.5),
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

          const SizedBox(height: 12),
          Text(profileMessage, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 15),

          const Row(
            children: [
              Text('0 フォロー中', style: TextStyle(fontSize: 12)),
              SizedBox(width: 15),
              Text('0 フォロワー', style: TextStyle(fontSize: 12)),
            ],
          ),

          const SizedBox(height: 12),
          const Text('ポスト', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 15),
          const Divider(thickness: 1, color: Colors.grey),
          const SizedBox(height: 15),

          postWidget(user, posts),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context,) {
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(  // ✅ 追加：FutureBuilderで包む
        future: _future,  // ✅ あなたの変数名に合わせてください
        builder: (context, snap) {
          // ✅ ここから！データ取得状況をチェック
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('${snap.error}'));
          }

          final data = snap.data!;
          final user = (data['user'] as Map).cast<String, dynamic>();
          final posts = ((data['posts'] as List?) ?? []).cast<Map<String, dynamic>>();

          return Row(
          children: [
            // 左側：メニュー
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    menuItem(Icons.home_outlined, 'ホーム'),
                    menuItem(Icons.search, '検索'),
                    menuItem(Icons.person_outline, 'プロフィール'),
                    menuItem(Icons.bookmark_border, '履歴'),

                    const Spacer(),

                    Row(
                      children: [
                        avatar(40, user),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profileMessage,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.blue,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 18),
                              
                              Wrap(
                                spacing: 8,
                                children: [
                                  Text(
                                    accountName,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  GestureDetector(
                                    onTap: () => debugPrint('ログアウト'),
                                    child: const Text(
                                      'ログアウト',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.grey,
            ),

            // 中央：プロフィール
            Expanded(
              flex: 4,
              child: profileContent(user, posts),
            ),

            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.grey,
            ),

            // 右側：広告
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      border: Border.all(color: line, width: 1.5),
                    ),
                    child: const Center(
                      child: Text('広告とか？', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ),
              ),
            ),
          ],
          );
        },
        ),
      ),

      // 投稿追加ボタン
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.cyan,
        onPressed: () {},
        child: const Icon(Icons.add, color: Colors.yellow, size: 35),
      ),
    );
  }
}