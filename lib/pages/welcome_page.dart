import 'dart:async';

import 'package:flutter/material.dart';

/// ログイン・新規登録のあとに挟む「ようこそ」画面。
/// 数秒表示したあと、next(ホーム画面など)に自動で進む。
class WelcomePage extends StatefulWidget {
  /// このあとに表示する画面(例: const HomePage())
  final Widget next;

  /// ようこその下に出す名前(省略するとメッセージだけ)
  final String? userName;

  /// 表示する時間
  final Duration duration;

  const WelcomePage({
    super.key,
    required this.next,
    this.userName,
    this.duration = const Duration(milliseconds: 2500),
  });

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // ふわっと表示する
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    // 一定時間たったら、次の画面へ(戻るボタンでここに戻れないように置き換える)
    _timer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => widget.next,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        // 画面をタップしたら、待たずに次へ進める
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _timer?.cancel();
          _goNext();
        },
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ロゴ画像。assets/images/logo.png を置くと表示される
                // (ファイルがないときは、アイコンの代わりが出る)
                Image.asset(
                  'assets/images/sansalutalk_logo_head_text_transparent.png',
                  width: 240,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => const Icon(
                    Icons.chat_bubble_rounded,
                    size: 120,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'ようこそ',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                if (widget.userName != null && widget.userName!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${widget.userName} さん',
                    style: const TextStyle(fontSize: 18),
                  ),
                ],
                const SizedBox(height: 32),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.orange,
                  ),
                ),

                // ★追加:ぐるぐるの下の Topic
                const SizedBox(height: 32),
                const Text(
                  'Topic',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 8),

                // ★追加:薄いオレンジの四角形と文字
                Container(
                  width: 260,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE0B2), // 薄いオレンジ
                  ),
                  child: const Text(
                    '今日のトピックがここに表示されます',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF8A4B00),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}