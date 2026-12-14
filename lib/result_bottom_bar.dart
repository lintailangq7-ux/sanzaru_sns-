import 'package:flutter/material.dart';
import 'pages/home_page.dart';

import 'Search.Dart';

import 'profile_page.dart';


/// 検索結果画面の下部バー(検索 / ホーム / マイページ)
class ResultBottomBar extends StatelessWidget {
  const ResultBottomBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      backgroundColor: Colors.white,//背景色
      type: BottomNavigationBarType.fixed,
      currentIndex: 0, // この画面は「検索」の続き
      selectedItemColor: const Color(0xFF267BCB),//選択中のメニュー
      unselectedItemColor: Colors.grey,//未選択のメニュー
      onTap: (index) {
        switch (index) {
          case 0: // 検索:検索画面に戻る
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const SearchPage()),
              (route) => false,
            );
            break;
          case 1: // ホーム
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
              (route) => false,
            );
            break;
          case 2: // マイページ
           Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder:(_) => const ProfilePage(),
           ),
           (route) => false,
           );
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.search), label: '検索'),
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'ホーム'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'マイページ'),
      ],
    );
  }
}