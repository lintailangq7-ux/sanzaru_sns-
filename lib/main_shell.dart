import 'package:flutter/material.dart';

import 'Search.Dart' as search;
import 'pages/home_page.dart';
import 'profile_page.dart';

///下部バーの土台
class MainShell extends StatelessWidget{
  const MainShell({super.key});

  ///(0=検索、1=ホーム、2=マイページ)
  static final ValueNotifier<int> tabIndex = ValueNotifier<int>(1);

  ///積んである画面を全部閉じて、指定タブに切り替える
  static void goToTab(BuildContext context, int index){
    tabIndex.value = index;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: tabIndex, builder: (context, index, _) => PopScope(
        //ホーム以外のタブで「戻る」を押したら、ホームのタブに戻る
        canPop: index == 1,
        onPopInvokedWithResult: (didPop, result){
          if(!didPop) tabIndex.value = 1;
        },
        child: Scaffold(
          // 3つの画面を作ったまま重ねて、1つだけ見せる
          body: IndexedStack(
            index: index,
            children: const [
              search.SearchPage(showBottomBar: false),
              HomePage(showBottomBar: false),
              
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: index,
            onTap: (i) => tabIndex.value = i,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.search), label: '検索'),
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'ホーム'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'マイページ'),
            ],
          ),
        )
      ),
    );
  }
}