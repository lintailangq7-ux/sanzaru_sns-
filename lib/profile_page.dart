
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

  // スライドメニュー
  double slideOffset = 0;
  bool isDragging = false;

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
              onTap: () => changeProfileImage(),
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
            onPressed: () {
              controller.dispose();
              Navigator.pop(dialogContext);
            },
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              setState(() => accountName = controller.text);
              controller.dispose();
              Navigator.pop(dialogContext);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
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
            onPressed: () {
              controller.dispose();
              Navigator.pop(dialogContext);
            },
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                postText = controller.text;
              });
              controller.dispose();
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
              if (postImage != null || postText.isNotEmpty)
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

  // 左側のスライドメニュー
  Widget menuContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),

        // プロフィール
        ListTile(
          leading: const Icon(Icons.person_outline, size: 30),
          title: const Text('プロフィール'),
          onTap: closeMenu,
        ),

        // 履歴
        ListTile(
          leading: const Icon(Icons.bookmark_border, size: 30),
          title: const Text('履歴'),
          onTap: () {
            closeMenu();
            debugPrint('履歴をクリック');
          },
        ),

        const Spacer(),

        // アカウント情報
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              avatar(40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileMessage,
                      style: const TextStyle(fontSize: 10),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      accountName,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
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

  // スライド開始・終了
  void startDrag(DragStartDetails details) {
    isDragging = true;
  }

  void updateDrag(DragUpdateDetails details, double menuWidth) {
    setState(() {
      slideOffset = (slideOffset + details.delta.dx)
          .clamp(0.0, menuWidth);
    });
  }

  void endDrag(DragEndDetails details, double menuWidth) {
    final velocity = details.primaryVelocity ?? 0;

    setState(() {
      isDragging = false;

      if (velocity > 500 || slideOffset > menuWidth * 0.35) {
        slideOffset = menuWidth;
      } else {
        slideOffset = 0;
      }
    });
  }

  // 下部メニュー
  Widget bottomItem(IconData icon, String text,
      {bool selected = false}) {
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

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // スマホだけスライド機能を有効にする
            final isSmartphone = constraints.maxWidth < 600;

            // メニューの幅
            final menuWidth = constraints.maxWidth * 0.65;

            // PC・タブレットではスライドしない
            final offset = isSmartphone ? slideOffset : 0.0;

            return ClipRect(
              child: Stack(
                children: [
                  // 左側メニュー
                  if (isSmartphone)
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
                          : offset / constraints.maxWidth,
                      0,
                    ),
                    duration: isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    child: GestureDetector(
                      onHorizontalDragStart:
                          isSmartphone ? startDrag : null,
                      onHorizontalDragUpdate: isSmartphone
                          ? (details) => updateDrag(
                                details,
                                menuWidth,
                              )
                          : null,
                      onHorizontalDragEnd: isSmartphone
                          ? (details) => endDrag(
                                details,
                                menuWidth,
                              )
                          : null,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        child: Material(
                          color: Colors.white,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: profileContent(),
                              ),

                              // 投稿追加ボタン
                              Positioned(
                                right: 16,
                                bottom: 16,
                                child: FloatingActionButton(
                                  mini: true,
                                  backgroundColor: Colors.cyan,
                                  onPressed: changePostImage,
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

      // 下部メニューは固定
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
    );
  }
}
