import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'Search.Dart';
import 'pages/home_page.dart';
import 'profile_page.dart';
import 'api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'user_avatar.dart';

void main(){
  runApp(const MaterialApp(debugShowCheckedModeBanner: false,
  home: ProfileEditPage(),),);
}

class ProfileEditPage extends StatefulWidget {
  final String initialName;
  final String initialBio;
  final DateTime? initialBirthday;

  // 保存時の処理
  final Function(
    String name,
    String bio,
    DateTime? birthday,
    Uint8List? iconImage,
    Uint8List? backgroundImage,
  )? onSave;

  // 下部メニューの遷移処理
  final Function(int)? onNavigate;

  const ProfileEditPage({
    super.key,
    this.initialName = '',
    this.initialBio = '',
    this.initialBirthday,
    this.onSave,
    this.onNavigate,
  });

  @override
  
  State<ProfileEditPage> createState() => _ProfileEditPageState();
  
  }

class _ProfileEditPageState extends State<ProfileEditPage> {
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _bioController;

  DateTime? _birthday;
  bool _isBirthdayPickerOpen = false;

  Uint8List? _iconImage;
  Uint8List? _backgroundImage;
Widget bottomIcon(IconData icon, double size, String name) {
  return IconButton(
    onPressed: () {
      if (name == '検索') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SearchPage(),
          ),
        );
      } else if (name == 'ホーム') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const HomePage(),
          ),
        );
      } else if (name == 'マイページ') {
        Navigator.pop(context);
      }
    },
    icon: Icon(icon, size: size),
  );
}
  @override
  void initState() {
    debugPrint('ログイン情報：${ApiClient.currentUser}');
    super.initState();

   // ログイン中のユーザー情報を取得
  final user = ApiClient.currentUser;

   //名前
   _nameController = TextEditingController(
    text: user?['displayName']?.toString() ?? '',
  ); 
   //自己紹介
  _bioController = TextEditingController(
    text: user?['bio']?.toString() ?? widget.initialBio,
  );
  //誕生日
  _birthday = widget.initialBirthday;
}

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();

    super.dispose();
  }

  // 画像選択
  Future<void> _pickImage(bool isIcon) async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
    );

    if (image == null) return;

    final Uint8List bytes = await image.readAsBytes();

    setState(() {
      if (isIcon) {
        _iconImage = bytes;
      } else {
        _backgroundImage = bytes;
      }
    });
  }

  // 生年月日選択
  Future<void> _selectBirthday() async {
    setState(() {
      _isBirthdayPickerOpen = true;
    });

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: '生年月日を選択',
      
      builder: (context,child){
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary:Color(0xFF267BCB),onPrimary: Colors.white,
        ),),
         child: child!,
         );
      },
    );

    if(!mounted) return;
    setState(() {
      _isBirthdayPickerOpen = false;
    

    if (picked != null) {
      
        _birthday = picked;
      
    }
    });
  }

  // 生年月日の表示
  String _birthdayText() {
    if (_birthday == null) {
      return '生年月日を選択';
    }

    return '${_birthday!.year}年'
        '${_birthday!.month}月'
        '${_birthday!.day}日';
  }

  // 保存
  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final bio = _bioController.text.trim();

    // 入力チェック
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名前を入力してください')),
      );
      return;
    }
    if (name.length > 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名前は50文字までです')),
      );
      return;
    }
    if (bio.length > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('自己紹介は300文字までです')),
      );
      return;
    }

    try {
      // API呼び出し
      await ApiClient.updateProfile(
        name: name,
        bio: bio,
        birthday: _birthday, 
        iconBytes: _iconImage, 
        iconName: _iconImage != null ? 'icon.png' : null, 
        backgroundBytes: _backgroundImage,
        backgroundName: _backgroundImage != null ? 'bg.jpg' : null,
      );
      // ログイン中のユーザー情報も更新
if (ApiClient.currentUser != null) {
  ApiClient.currentUser!['displayName'] = name;
}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('プロフィールを保存しました'),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存に失敗しました: $e')),
        );
      }
    }
  }
  
   

  //戻るボタン・タイトル
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
  backgroundColor: Colors.white,//背景色
  surfaceTintColor: Colors.white,//スクロールしても色の変化を抑えるため
  scrolledUnderElevation: 0,//スクロール時の影をなくす
  leading: IconButton(
    tooltip: 'back',
    icon: const Icon(
      Icons.arrow_back,
      color: Colors.black,
      size: 28,
    ),
    onPressed: () {
      Navigator.pop(context);
    },
  ),
  title: const Text(
    'プロフィール編集',
    style: TextStyle(color: Colors.black),
  ),
  iconTheme: const IconThemeData(color: Colors.black),
),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                 

                    _buildHeader(),

                    const SizedBox(height: 20),

                    _buildNameField(),
                    _buildBioField(),
                    _buildBirthdayField(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

     
      // 保存・キャンセルボタンと下部メニュー
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
         // 保存・キャンセルボタン
LayoutBuilder(
  builder: (context, constraints) {
    final isWide = constraints.maxWidth >= 600;

    return Padding(
      padding: const EdgeInsets.only(
        left: 20,
        right: 20,
        top: 2,
        bottom: 20,
      ),
      child: isWide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 200,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('保存する'),
                  ),
                ),
                const SizedBox(width: 15),
                SizedBox(
                  width: 200,
                  height: 45,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.blue,
                      side: const BorderSide(
                        color: Colors.blue,
                        width: 1.5,
                      ),
                    ),
                    child: const Text('キャンセル'),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                SizedBox(
                  width: 200,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('保存する'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 200,
                  height: 45,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.blue,
                      side: const BorderSide(
                        color: Colors.blue,
                        width: 1.5,
                      ),
                    ),
                    child: const Text('キャンセル'),
                  ),
                ),
              ],
            ),
    );
  },
),
          // 下部メニュー
          BottomNavigationBar(
            backgroundColor: Colors.white,
            type: BottomNavigationBarType.fixed,
            currentIndex: 2,
            selectedItemColor: const Color(0xFF267BCB),
            unselectedItemColor: Colors.grey,
            onTap: (index) {
              if (index == 0) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SearchPage(),
                  ),
                );
              } else if (index == 1) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HomePage(),
                  ),
                );
              } else if (index == 2) {
                Navigator.pop(context);
              }
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.search),
                label: '検索',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'ホーム',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'マイページ',
              ),
            ],
          ),
        ],
      ),
 
    );
  }

  // 上部背景・戻る・保存
  Widget _buildHeader() {
    final user = ApiClient.currentUser;
    final backgroundPath = user?['backgroundPath']?.toString();
    final iconPath = user?['iconPath']?.toString();
    debugPrint('現在のアイコンパス：$iconPath');
    debugPrint('現在のユーザー情報：$user');
    debugPrint('アイコンURL: $baseUrl/media/icons/$iconPath');
    debugPrint('背景画像URL: $baseUrl/media/backgrounds/$backgroundPath');

    return SizedBox(
      height: 300,
      child: Stack(
      clipBehavior: Clip.none,
      children: [
// 背景画像
  Positioned(
    top: 0,
    left: 0,
    right: 0,
    height: 250,
    child: Stack(
    children: [
      // 背景画像（枠全体をタップして変更）
      Positioned.fill(
        child:MouseRegion(
          cursor: SystemMouseCursors.click,
        
        child: GestureDetector(
          onTap: () => _pickImage(false),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFEFF7FF),
              border: Border.all(
                color: Colors.black,
                width: 1,
              ),
            ),
            child: _backgroundImage != null
                ? Image.memory(
                    _backgroundImage!,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  )
                : (backgroundPath != null &&
                        backgroundPath.isNotEmpty)
                    ? Image.network(
                        '$baseUrl/media/backgrounds/$backgroundPath',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('背景画像読み込み失敗：$error');
                          return const Icon(
                            Icons.camera_alt,
                            size: 75,
                            color: Color(0xFF64A9E8),
                          );
                        },
                      )
                    : const Icon(
                        Icons.camera_alt,
                        size: 75,
                        color: Color(0xFF64A9E8),
                      ),
          ),
        ),
      ),
      ),
     
    ],
  ),
),
          
// プロフィールアイコン
Positioned(
  top: 190,
  left: 10,
  child: Stack(
    clipBehavior: Clip.none,
    children: [
      // プロフィール画像
      MouseRegion(
        cursor: SystemMouseCursors.click,
      
      child: GestureDetector(
        onTap: () => _pickImage(true),
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: const Color(0xFFDCEEFF),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF757575),
              width: 1.5,
            ),
          ),
          child: ClipOval(
            child: _iconImage != null
                ? Image.memory(
                    _iconImage!,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  )
                : (iconPath != null && iconPath.isNotEmpty)
                    ? Image.network(
                        '$baseUrl/media/icons/$iconPath',
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('アイコン読み込み失敗：$error');
                          return const Icon(
                            Icons.person,
                            size: 45,
                            color: Color(0xFF267BCB),
                          );
                        },
                      )
                    : const Icon(
                        Icons.person,
                        size: 55,
                        color: Color(0xFF267BCB),
                      ),
          ),
        ),
      ),
      ),
     
    ],
  ),
),
        ],
      ),
    );
  }

  // 名前
  Widget _buildNameField() {
    return Container(
       margin: const EdgeInsets.only(top: 30),
      height: 120,
      width: double.infinity,
      padding: const EdgeInsets.only(
        left: 20,
        right: 20,
        top: 10,
      ),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey),
          bottom: BorderSide(color: Colors.grey),
        ),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 70,
             child: Padding(
             padding: EdgeInsets.only(top: 0 ),
             child: Text('名前',textAlign: TextAlign.left,),

          ),
          ),
          Expanded(
            child:Padding(
            padding: const EdgeInsets.only(
              top: 14,
              bottom: 0,
              ),
            child: TextField(
              controller: _nameController,
              maxLength: 50, //最大５０文字
                textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '名前を入力',
              //入力していない場合
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFFB7D5F0),
                ),
              ),
              //入力の枠
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF267BCB),
                  width: 1.5,
                ),
              ),
              //文字数カウンターの高さ・余白
              counterStyle: const TextStyle(
                height: 1.5,
              ) 
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }

  // 自己紹介
  Widget _buildBioField() {
    return Container(
      height: 120,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 10,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey),
        ),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 70,
            child: Padding(
              padding: EdgeInsets.only(top: 0),
              child: Text('自己紹介',textAlign: TextAlign.left,),
            ),
          ),

          Expanded(
            child: TextField(
              controller: _bioController,
              maxLength: 300, //最大３００文字
              maxLines: 5,//最大５行表示
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '自己紹介を入力',
                //入力していない場合
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFFB7D5F0),
                  ),
                ),
                //入力中
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFF267BCB),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 生年月日
  Widget _buildBirthdayField() {
    return Container(
      height: 120,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey),
        ),
      ),

      child: Row(
        children: [
          const SizedBox(
            width: 70,
            child: Text('生年月日',textAlign: TextAlign.left,),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
          
          child: GestureDetector(
              onTap: _selectBirthday,
              child: Container(
                width: 200,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
          decoration: BoxDecoration(
            border: Border.all(
            color: _isBirthdayPickerOpen
            ? const Color(0xFF267BCB)
            : const Color(0xFFB7D5F0),
             width: _isBirthdayPickerOpen ? 1.5 : 1.0,
             ),
          borderRadius: BorderRadius.circular(8),
          ),
                child: Row(
                  children: [
                    Text(_birthdayText()),

                    const SizedBox(width: 10),

                    const Icon(
                      Icons.calendar_month,
                      color:  Color(0xFF267BCB),//カレンダーアイコン
                    ),
                  ],
                ),
              ),
            ),
          ),
      
        ],
          ),
    
      );
    
  }

  }