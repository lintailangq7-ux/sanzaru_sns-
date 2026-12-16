import 'package:flutter/material.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final user = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool showPassword = false;
  bool showConfirmPassword = false;

  @override
  void dispose() {
    user.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  // 入力欄のデザイン
  InputDecoration inputStyle({Widget? icon}) {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: Color(0xFF17394A),
          width: 2,
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: Color(0xFF4CA632),
          width: 2,
        ),
      ),
      suffixIcon: icon,
    );
  }

  // パスワード表示ボタン
  Widget eyeButton(bool visible, VoidCallback onPressed) {
    return IconButton(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: 35,
        minHeight: 35,
      ),
      icon: Icon(
        visible ? Icons.visibility_off : Icons.visibility,
        color: Colors.black,
        size: 25,
      ),
      onPressed: onPressed,
    );
  }

  // 入力欄
  Widget inputField(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    Widget? icon,
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 5),
        SizedBox(
          height: 35,
          child: TextField(
            controller: controller,
            keyboardType: type,
            obscureText: obscure,
            decoration: inputStyle(icon: icon),
          ),
        ),
      ],
    );
  }

  // メッセージ表示
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // 新規登録チェック
  void register() {
    if (user.text.isEmpty ||
        email.text.isEmpty ||
        password.text.isEmpty ||
        confirmPassword.text.isEmpty) {
      showMessage('すべての項目を入力してください');
    } else if (password.text != confirmPassword.text) {
      showMessage('パスワードが一致しません');
    } else {
      // ここに登録処理を追加
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < 390
                ? constraints.maxWidth
                : 390.0;

            return Center(
              child: SingleChildScrollView(
                child: SizedBox(
                  width: width,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 20, 15, 30),
                    child: Column(
                      children: [
                        // ★★★★★ 変更ここから: タイトル文字とアイコン画像を、ロゴ画像1枚にする ★★★★★
                        //   ログイン画面と同じ画像: assets/images/sansalutalk_logo_head_text_transparent.png
                        //   戻るボタンは、そのまま残す

                        // 戻るボタン(元のコードの、タイトル以外の部分)
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () =>
                                  Navigator.maybePop(context),
                            ),
                          ],
                        ),

                        // ロゴ画像(大きさは、ログイン画面と同じ考え方)
                        SizedBox(
                          width: width,
                          height: 22 + 28 + (width * 0.526) * 0.634 + 19,
                          child: Image.asset(
                            'assets/images/sansalutalk_logo_head_text_transparent.png',
                            fit: BoxFit.contain,
                            // 画像が読めないときは、元の文字を出す
                            errorBuilder: (context, error, stack) => const Center(
                              child: Text(
                                'さんさるトーク!!',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                        ),

                        // ▼▼▼元のコード(戻るボタンとタイトル) ▼▼▼
                        // Row(
                        //   children: [
                        //     IconButton(
                        //       icon: const Icon(Icons.arrow_back),
                        //       onPressed: () =>
                        //           Navigator.maybePop(context),
                        //     ),
                        //     const Expanded(
                        //       child: Text(
                        //         'さんさるトーク!!',
                        //         textAlign: TextAlign.center,
                        //         style: TextStyle(fontSize: 20),
                        //       ),
                        //     ),
                        //     const SizedBox(width: 48),
                        //   ],
                        // ),
                        //
                        // const SizedBox(height: 15),
                        //
                        // ▼▼▼元のコード(アイコン画像) ▼▼▼
                        // Container(
                        //   width: width * 0.526,
                        //   height: width * 0.526 * 0.635,
                        //   decoration: BoxDecoration(
                        //     color: const Color(0xFF4CA632),
                        //     border: Border.all(
                        //       color: const Color(0xFF315C26),
                        //       width: 2,
                        //     ),
                        //     borderRadius: BorderRadius.circular(100),
                        //   ),
                        //   child: ClipOval(
                        //     child: Image.asset(
                        //       'assets/images/icon.png',
                        //       fit: BoxFit.cover,
                        //     ),
                        //   ),
                        // ),
                        // ★★★★★ 変更ここまで ★★★★★

                        const SizedBox(height: 15),

                        // 見出し
                        const Text(
                          '新規登録',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 25),

                        // 入力フォーム
                        SizedBox(
                          width: width * 0.744,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              inputField('ユーザ名', user),
                              const SizedBox(height: 15),

                              inputField(
                                'メールアドレス',
                                email,
                                type: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 15),

                              inputField(
                                'パスワード',
                                password,
                                obscure: !showPassword,
                                icon: eyeButton(
                                  showPassword,
                                  () => setState(
                                    () => showPassword = !showPassword,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 15),

                              inputField(
                                'パスワード(確認用)',
                                confirmPassword,
                                obscure: !showConfirmPassword,
                                icon: eyeButton(
                                  showConfirmPassword,
                                  () => setState(
                                    () => showConfirmPassword =
                                        !showConfirmPassword,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 25),

                              // 新規登録ボタン
                              SizedBox(
                                width: double.infinity,
                                height: 40,
                                child: ElevatedButton(
                                  onPressed: register,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFFFFFF24),
                                    foregroundColor: Colors.red,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.zero,
                                    ),
                                  ),
                                  child: const Text(
                                    '新規登録',
                                    style: TextStyle(fontSize: 15),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}