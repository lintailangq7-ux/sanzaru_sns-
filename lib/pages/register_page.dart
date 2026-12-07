
import 'package:flutter/material.dart';
import '../api_client.dart';
import 'reveal_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _username = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  String? _error;
  bool _busy = false;

  bool showPassword = false;
  bool showConfirmPassword = false;

  // 入力欄の共通デザイン
  InputDecoration inputStyle(String label, {Widget? icon}) {
    return InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 8,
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
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: Colors.red,
          width: 1,
        ),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: Colors.red,
          width: 2,
        ),
      ),
      suffixIcon: icon,
    );
  }

  // 登録処理
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ApiClient.register(
        _username.text.trim(),
        _displayName.text.trim(),
        _password.text,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const RevealPage(),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // 最大幅390px
            final screenWidth = constraints.maxWidth;
            final contentWidth =
                screenWidth < 390 ? screenWidth : 390.0;

            final iconWidth = contentWidth * 0.526;
            final formWidth = contentWidth * 0.82;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: SizedBox(
                  width: contentWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      0, 25, 0, 40,
                    ),
                    child: Column(
                      children: [
                        // タイトル
                        const Text(
                          'さんさるトーク!!',
                          style: TextStyle(fontSize: 18),
                        ),

                        const SizedBox(height: 28),

                        // アイコン画像
                        Container(
                          width: iconWidth,
                          height: iconWidth * 0.634,
                          margin: const EdgeInsets.only(
                            bottom: 19,
                          ),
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

                        // 見出し
                        const Text(
                          '新規登録',
                          style: TextStyle(fontSize: 32),
                        ),

                        const SizedBox(height: 20),

                        // 入力フォーム
                        SizedBox(
                          width: formWidth,
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // ユーザー名
                                TextFormField(
                                  controller: _username,
                                  decoration: inputStyle(
                                    'ユーザー名（英数字と_ 3〜20文字）',
                                  ),
                                  validator: (v) {
                                    return RegExp(
                                      r'^[a-zA-Z0-9_]{3,20}$',
                                    ).hasMatch((v ?? '').trim())
                                        ? null
                                        : '英数字と_で3〜20文字にしてください';
                                  },
                                ),

                                const SizedBox(height: 18),

                                // 表示名
                                TextFormField(
                                  controller: _displayName,
                                  maxLength: 50,
                                  decoration: inputStyle(
                                    '表示名（省略するとユーザー名）',
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // パスワード
                                TextFormField(
                                  controller: _password,
                                  obscureText: !showPassword,
                                  decoration: inputStyle(
                                    'パスワード（8文字以上）',
                                    icon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          showPassword =
                                              !showPassword;
                                        });
                                      },
                                      icon: Icon(
                                        showPassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                  validator: (v) {
                                    return (v ?? '').length >= 8
                                        ? null
                                        : '8文字以上にしてください';
                                  },
                                ),

                                const SizedBox(height: 18),

                                // パスワード確認
                                TextFormField(
                                  controller: _confirm,
                                  obscureText: !showConfirmPassword,
                                  decoration: inputStyle(
                                    'パスワード（確認）',
                                    icon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          showConfirmPassword =
                                              !showConfirmPassword;
                                        });
                                      },
                                      icon: Icon(
                                        showConfirmPassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                  validator: (v) {
                                    return v == _password.text
                                        ? null
                                        : 'パスワードが一致しません';
                                  },
                                ),

                                const SizedBox(height: 20),

                                // エラー表示
                                if (_error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 12,
                                    ),
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),

                                // 登録ボタン
                                SizedBox(
                                  width: double.infinity,
                                  height: 35,
                                  child: ElevatedButton(
                                    onPressed:
                                        _busy ? null : _register,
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
                                    child: Text(
                                      _busy ? '登録中...' : '登録する',
                                      style: const TextStyle(
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // ログイン画面に戻る
                                Center(
                                  child: GestureDetector(
                                    onTap: () {
                                      Navigator.pop(context);
                                    },
                                    child: const Text(
                                      'ログイン画面に戻る',
                                      style: TextStyle(
                                        color: Color(0xFF5799ED),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
