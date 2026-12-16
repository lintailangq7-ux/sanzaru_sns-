import 'package:flutter/material.dart';
import 'register.dart';
import 'pass_word_lost.dart';   // ← 追加
import '../api_client.dart';
import 'home_page.dart';
import 'welcome_page.dart';   // ★追加:ようこそ画面
void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: LoginPage(),
  ));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool showPassword = false;

  final email = TextEditingController();
  final password = TextEditingController();

  // 入力欄の共通デザイン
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

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // 最大幅390px、画面幅より大きくしない
            final screenWidth = constraints.maxWidth;
            final contentWidth =
                screenWidth < 390 ? screenWidth : 390.0;

            // 画面幅に合わせて各部分を調整
            final iconWidth = contentWidth * 0.526;
            final formWidth = contentWidth * 0.744;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                ),
                child: SizedBox(
                  width: contentWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      0, 25, 0, 40,
                    ),
                    child: Column(
                      children: [
                        // ★★★★★ 変更ここから: タイトル文字と緑の図形(サル)を、ロゴ画像1枚にする ★★★★★
                        //   大きさは、元の「タイトル(22) + すき間(28) + 緑の図形(iconWidth*0.634) + 下の余白(19)」と同じ範囲
                        //   画像: assets/images/sansalutalk_logo_head_text_transparent.png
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

                        // ▼元のコード(タイトル文字)
                        // const Text(
                        //   'さんさるトーク!!',
                        //   style: TextStyle(fontSize: 18),
                        // ),
                        //
                        // const SizedBox(height: 28),
                        //
                        // ▼元のコード(緑の図形 + サルの画像)
                        // Container(
                        //   width: iconWidth,
                        //   height: iconWidth * 0.634,
                        //   margin: const EdgeInsets.only(
                        //     bottom: 19,
                        //   ),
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
                        //       'assets/images/treeMonkey.png',
                        //       fit: BoxFit.cover,
                        //     ),
                        //   ),
                        // ),
                        // ★★★★★ 変更ここまで ★★★★★

                        // ログインタイトル
                        const Text(
                          'ログイン',
                          style: TextStyle(fontSize: 32),
                        ),

                        const SizedBox(height: 14),

                        // 入力欄・ボタン
                        SizedBox(
                          width: formWidth,
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              // メールアドレス
                              const Text(
                                'メールアドレス',
                                style: TextStyle(fontSize: 17),
                              ),

                              const SizedBox(height: 5),

                              SizedBox(
                                height: 33,
                                child: TextField(
                                  controller: email,
                                  keyboardType:
                                      TextInputType.emailAddress,
                                  decoration: inputStyle(),
                                ),
                              ),

                              const SizedBox(height: 15),

                              // パスワード
                              const Text(
                                'パスワード',
                                style: TextStyle(fontSize: 17),
                              ),

                              const SizedBox(height: 5),

                              SizedBox(
                                height: 40,
                                child: TextField(
                                  controller: password,
                                  obscureText: !showPassword,
                                  enableInteractiveSelection: true,
                                  decoration: inputStyle(
                                    icon: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints:
                                          const BoxConstraints(
                                        minWidth: 35,
                                        minHeight: 35,
                                      ),
                                      icon: Icon(
                                        showPassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: Colors.black,
                                        size: 22,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          showPassword =
                                              !showPassword;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 25),

                              // ログインボタン
                              SizedBox(
                                width: double.infinity,
                                height: 29,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    final mail = email.text.trim();
                                    final pass = password.text.trim();

                                    try {
                                      await ApiClient.login(
                                        mail,
                                        pass,
                                      );
                                      if (!mounted) return;

                                      // ★変更:ホームの前に「ようこそ」画面を挟む
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => WelcomePage(
                                            next: const HomePage(),
                                            userName: ApiClient.currentUser?['userName']?.toString(),
                                          ),
                                        ),
                                      );

                                      // ▼▼▼元のコード(ようこそ画面なしで、直接ホームへ) ▼▼▼
                                      // Navigator.pushReplacement(
                                      //   context,
                                      //   MaterialPageRoute(
                                      //     builder: (context) =>
                                      //         const HomePage(),
                                      //   ),
                                      // );
                                      // ▲▲▲元のコードここまで ▲▲▲
                                    } on ApiException catch (e) {
                                      if (!mounted) return;

                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(e.message),
                                        ),
                                      );
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFFFFFF24),
                                    foregroundColor: Colors.red,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape:
                                        const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.zero,
                                    ),
                                  ),
                                  child: const Text(
                                    'ログイン',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // パスワードを忘れた方
                              // パスワードを忘れた方
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ForgotPasswordPage(),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'パスワードを忘れた方',
                                  style: TextStyle(
                                    color: Color(0xFF5799ED),
                                    fontSize: 14,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 13),

                              // 新規登録
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterPage(),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'アカウントを作成する',
                                  style: TextStyle(
                                    color: Color(0xFF5799ED),
                                    fontSize: 14,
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

  // リンクの共通デザイン
  Widget link(String text) {
    return GestureDetector(
      onTap: () => debugPrint('$text をクリック'),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF5799ED),
          fontSize: 14,
        ),
      ),
    );
  }
}