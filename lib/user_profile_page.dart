import 'package:flutter/material.dart';
import 'api_client.dart';
import 'post_card.dart';
import 'user_avatar.dart';
import 'search_result.dart';
import 'follow_button.dart';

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

/// アイコンや名前を押したとき、その人のプロフィール画面を開く
void openUserProfile(BuildContext context, int? userId) {
  if (userId == null || userId == 0) return;

  // ✅ 現在開いている画面の中から、同じユーザーのプロフィールを探す
  bool alreadyOpen = false;
  Navigator.popUntil(context, (route) {
    if (route.settings.name == '/profile/$userId') {
      alreadyOpen = true;
      return false; // 見つかったらそこで止める = 古い方を閉じる
    }
    return true;
  });

  // ✅ すでに開かれていなかったら、新しく開く
  if (!alreadyOpen) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfilePage(userId: userId),
        settings: RouteSettings(name: '/profile/$userId'),
      ),
    );
  }
}


/// ほかの人(または自分)のプロフィールと、過去の投稿を見る画面
class UserProfilePage extends StatefulWidget {
  final int userId;
  const UserProfilePage({super.key, required this.userId});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late Future<Map<String, dynamic>> _future =
      ApiClient.fetchProfile(widget.userId);

  Future<void> _reload() async {
    setState(() => _future = ApiClient.fetchProfile(widget.userId));
    await _future.catchError((_) => <String, dynamic>{});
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
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  // ← Expanded の外に置くと、右端に寄る
                  if (widget.userId != ApiClient.currentUser?['id'])
                    FollowButton(
                      userId: widget.userId,
                      followed: user['followed'] == true,
                      onChanged: (followed, count) => setState(() {
                        user['followed'] = followed;
                        user['followerCount'] = count;
                      }),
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
                  Text('${_count(user, 'followingCount')} フォロー中', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 16),
                  Text('${_count(user, 'followerCount')} フォロワー', style: TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,//タイトル、戻るボタンの色
        elevation: 0,
        surfaceTintColor: Colors.white,
        
        title: const Text('プロフィール')),
      

      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}'),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: _reload, child: const Text('再読み込み')),
                ],
              ),
            );
          }
          final data = snap.data!;
          final user =
              (data['user'] as Map).cast<String, dynamic>();
          final posts =
              ((data['posts'] as List?) ?? []).cast<Map<String, dynamic>>();

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _buildHeader(user),
                const Divider(height: 1),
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
              ],
            ),
          );
        },
      ),
    );
  }
}
