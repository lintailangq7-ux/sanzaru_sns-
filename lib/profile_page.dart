import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'Search.dart';
import 'pages/home_page.dart';
import 'profile_edit_page.dart';
import 'api_client.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const green = Color(0xFF4CA632);
  static const line = Color(0xFF17394A);

  final picker = ImagePicker();

  Uint8List? profileImage;
  Uint8List? postImage;

  String accountName = 'アカウント名';
  String profileMessage = '🐵 言わ猿 文字が見えません';
  String postText = '～～～～～～～～～～～～～～～～';

  // 画像選択
  Future<Uint8List?> pickImage() async {
    final image = await picker.pickImage(source: ImageSource.gallery);
    return image == null ? null : await image.readAsBytes();
  }

  // プロフィール画像変更
  Future<void> changeProfileImage() async {
    final bytes = await pickImage();
    if (bytes != null && mounted) {
      setState(() => profileImage = bytes);
    }
  }

  // 投稿画像変更
  Future<void> changePostImage() async {
    final bytes = await pickImage();
    if (bytes != null && mounted) {
      setState(() => postImage = bytes);
    }
  }

  // アイコン
  Widget avatar(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: green,
        shape: BoxShape.circle,
        border: Border.all(color: line, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: profileImage != null
          ? Image.memory(profileImage!, fit: BoxFit.cover)
          : null,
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
  void editProfile() {
    final controller = TextEditingController(text: accountName);

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) => AlertDialog(
          title: const Text('プロフィール編集'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () async {
                  await changeProfileImage();
                  dialogSetState(() {});
                },
                child: Column(
                  children: [
                    avatar(70),
                    const SizedBox(height: 8),
                    const Text('画像を変更'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'アカウント名',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                setState(() => accountName = controller.text);
                Navigator.pop(dialogContext);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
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
              setState(() => postText = controller.text);
              Navigator.pop(dialogContext);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  // 投稿削除
  void deletePost() {
    setState(() {
      postText = '';
      postImage = null;
    });
  }

  // 投稿画像
  Widget postImageWidget() {
    return Center(
      child: GestureDetector(
        onTap: changePostImage,
        child: Container(
          width: 240,
          height: 166,
          decoration: BoxDecoration(
            color: green,
            border: Border.all(color: line, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: postImage != null
              ? Image.memory(
                  postImage!,
                  fit: BoxFit.cover,
                )
              : null,
        ),
      ),
    );
  }

  // 投稿欄
  Widget postWidget() {
    if (postText.isEmpty) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar(40),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(accountName, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 40),
              Text(postText, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 15),
              postImageWidget(),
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
  Widget profileContent() {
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
                    onTap: changeProfileImage,
                    child: avatar(70),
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

          postWidget(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Row(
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
                        avatar(40),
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
              child: profileContent(),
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
        ),
      ),

      // 投稿追加ボタン
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.cyan,
        onPressed: changePostImage,
        child: const Icon(Icons.add, color: Colors.yellow, size: 35),
      ),
    );
  }
}