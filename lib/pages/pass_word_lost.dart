import 'package:flutter/material.dart';
import 'register.dart';
import '../api_client.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final email = TextEditingController();

  // 入力欄の共通デザイン(ログイン画面と同じ)
  InputDecoration inputStyle() {
    return const InputDecoration(
      contentPadding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      border: OutlineInputBorder(borderRadius: BorderRadius.zero),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Color(0xFF17394A), width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Color(0xFF4CA632), width: 2),
      ),
    );
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  // メール送信ボタンの処理
  Future<void> _sendMail() async {
    final mail = email.text.trim();

    if (mail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('メールアドレスを入力してください')),
      );
      return;
    }

    try {
      // POST /api/password にメールアドレスを送る
      await ApiClient.sendResetMail(mail);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('登録されているメールアドレスの場合、再設定メールを送信しました'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  // 青文字リンクの共通デザイン
  Widget blueLink(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF5799ED),
          fontSize: 14,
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
            final screenWidth = constraints.maxWidth;
            final contentWidth = screenWidth < 390 ? screenWidth : 390.0;
            final iconWidth = contentWidth * 0.526;
            final formWidth = contentWidth * 0.744;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: SizedBox(
                  width: contentWidth,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ロゴ画像(ログイン画面と同じ)
                      SizedBox(
                        width: contentWidth,
                        height: 22 + 28 + iconWidth * 0.634 + 19,
                        child: Image.asset(
                          'assets/images/sansalutalk_logo_head_text_transparent.png',
                          fit: BoxFit.contain,
                          // 画像が読めないときは、元の文字を出す
                          errorBuilder: (context, error, stack) => const Center(
                            child: Text(
                              'さんさるトーク!!',
                              style: TextStyle(fontSize: 18),
                            ),
                          ),
                        ),
                      ),

                      const Text(
                        'パスワードを忘れた方',
                        style: TextStyle(fontSize: 26),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        width: formWidth,
                        child: const Text(
                          '登録したメールアドレスを入力してください。'
                          'パスワード再設定用のメールをお送りします。',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // メールアドレス入力欄
                      SizedBox(
                        width: formWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'メールアドレス',
                              style: TextStyle(fontSize: 17),
                            ),
                            const SizedBox(height: 5),
                            SizedBox(
                              height: 33,
                              child: TextField(
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: inputStyle(),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      // メール送信ボタン
                      SizedBox(
                        width: formWidth,
                        height: 29,
                        child: ElevatedButton(
                          onPressed: _sendMail,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFFF24),
                            foregroundColor: Colors.red,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                          ),
                          child: const Text(
                            'メール送信',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ログインに戻る
                      blueLink('ログインに戻る', () {
                        Navigator.pop(context);
                      }),

                      const SizedBox(height: 13),

                      // 新規登録
                      blueLink('新規登録', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RegisterPage(),
                          ),
                        );
                      }),
                    ],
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