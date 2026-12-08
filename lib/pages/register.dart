
import 'package:flutter/material.dart';
import '../api_client.dart';
import 'reveal_page.dart';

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

  String? error;
  bool busy = false;
  bool showPassword = false;
  bool showConfirmPassword = false;

  // 新規登録
  Future<void> register() async {
    if ([user, email, password, confirmPassword]
        .any((c) => c.text.trim().isEmpty)) {
      setState(() => error = 'すべての項目を入力してください');
      return;
    }

    if (password.text != confirmPassword.text) {
      setState(() => error = 'パスワードが一致しません');
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final result = await ApiClient.register(
        email.text.trim(),
        user.text.trim(),
        password.text,
      );

      if (!mounted) return;

      if (result.containsKey('token')) {
        ApiClient.token = result['token'] as String?;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RevealPage()),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = '通信エラーが発生しました');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    user.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  // 入力欄
  Widget input(String label, TextEditingController controller,
      {bool obscure = false, Widget? icon,
      TextInputType type = TextInputType.text}) {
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
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 4,
              ),
              suffixIcon: icon,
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
            ),
          ),
        ),
      ],
    );
  }

  // パスワード表示ボタン
  Widget eyeButton(bool visible, VoidCallback onTap) {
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
      onPressed: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: SizedBox(
              width: 390,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 25, 0, 30),
                child: Column(
                  children: [
                    // タイトル
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.black,
                          ),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'さんさるトーク!!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),

                    const SizedBox(height: 5),

                    // アイコン画像（ログイン画面と同じ）
                    Container(
                      width: 170,
                      height: 108,
                      margin: const EdgeInsets.only(bottom: 19),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CA632),
                        border: Border.all(
                          color: const Color(0xFF315C26),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/treeMonkey.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    // 新規登録タイトル
                    const Text(
                      '新規登録',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // エラー表示
                    if (error != null)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(
                            color: Colors.red.shade300,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          error!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    const SizedBox(height: 18),

                    // 入力フォーム
                    SizedBox(
                      width: 290,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          input('ユーザ名', user),
                          const SizedBox(height: 10),

                          input(
                            'メールアドレス',
                            email,
                            type: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 10),

                          input(
                            'パスワード',
                            password,
                            obscure: !showPassword,
                            icon: eyeButton(showPassword, () {
                              setState(() {
                                showPassword = !showPassword;
                              });
                            }),
                          ),
                          const SizedBox(height: 10),

                          input(
                            'パスワード(確認用)',
                            confirmPassword,
                            obscure: !showConfirmPassword,
                            icon: eyeButton(showConfirmPassword, () {
                              setState(() {
                                showConfirmPassword =
                                    !showConfirmPassword;
                              });
                            }),
                          ),
                          const SizedBox(height: 15),

                          // 新規登録ボタン
                          SizedBox(
                            width: double.infinity,
                            height: 29,
                            child: ElevatedButton(
                              onPressed: busy ? null : register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFFF24),
                                foregroundColor: Colors.red,
                                elevation: 0,
                                padding: EdgeInsets.zero,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                              ),
                              child: Text(
                                busy ? '登録中...' : '新規登録',
                                style: const TextStyle(fontSize: 13),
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
        ),
      ),
    );
  }
}
