import 'package:flutter/material.dart';
import 'pages/login.dart';
import 'package:srusns_frontend/pages/home_page.dart';
import 'api_client.dart';
import 'account_type_ui.dart';

// どこからでもログイン画面に飛ばせるようにする
final navigatorKey = GlobalKey<NavigatorState>();

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    ApiClient.typeChanged.addListener(_onTypeChanged);
  }

  void _onTypeChanged() {
    final type = ApiClient.typeChanged.value;
    if (type == null) return;
    final ctx = navigatorKey.currentContext;
    if (ctx != null) showTypeChangedDialog(ctx, type);
    ApiClient.typeChanged.value = null; // 次の変更に備えて戻す
  }

  @override
  void dispose() {
    ApiClient.typeChanged.removeListener(_onTypeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: navigatorKey,
        home: const AuthGate(),
      );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<bool> _future = ApiClient.checkLogin();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return snap.data == true ? const HomePage() : const LoginPage();
      },
    );
  }
}