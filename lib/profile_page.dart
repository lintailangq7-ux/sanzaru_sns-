
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
    final image = await picker.pickImage(
      source: ImageSource.gallery,
    );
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

  // プロフィール編集
  void editProfile() {
    final controller = TextEditingController(text: accountName);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プロフィール編集'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: changeProfileImage,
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
              controller.dispose();
            },
            child: const Text('保存'),
          ),
        ],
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
            onPressed: () {
              Navigator.pop(dialogContext);
              controller.dispose();
            },
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              setState(() => postText = controller.text);
              Navigator.pop(dialogContext);
              controller.dispose();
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
              ? Image.memory(postImage!, fit: BoxFit.cover)
              : null,
        ),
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
  Widget postWidget() {
    if (postText.isEmpty && postImage == null) {
      return const SizedBox.shrink();
    }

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
              if (postText.isNotEmpty)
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

  // プロフィール画面
  Widget profileContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 戻るボタン
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back, size: 30),
            ),
          ),

          // プロフィール情報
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
                  Text(
                    accountName,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              const Spacer(),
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

          const SizedBox(height: 12),

          Text(
            profileMessage,
            style: const TextStyle(fontSize: 12),
          ),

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

  // 下部メニュー
  Widget bottomItem(
    IconData icon,
    String text, {
    bool selected = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () => debugPrint('$text をクリック'),
        child: SizedBox(
          height: 55,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? Colors.deepPurple : Colors.grey,
              ),
              Text(
                text,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? Colors.deepPurple : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      // プロフィール表示
      body: SafeArea(
        child: profileContent(),
      ),

      // 画面下部メニュー
      bottomNavigationBar: SafeArea(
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
              bottomItem(Icons.search, '検索'),
              bottomItem(Icons.home, 'ホーム'),
              bottomItem(
                Icons.person,
                'マイページ',
                selected: true,
              ),
            ],
          ),
        ),
      ),

      // 投稿追加ボタン
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.cyan,
        onPressed: changePostImage,
        child: const Icon(
          Icons.add,
          color: Colors.yellow,
          size: 35,
        ),
      ),
    );
  }
}
