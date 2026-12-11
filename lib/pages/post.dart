import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import '../media_config.dart';
import 'dart:typed_data';
import '../Search.Dart' as search;
import 'home_page.dart';   
import '../api_client.dart';

void main(){
  runApp(const MaterialApp(debugShowCheckedModeBanner: false,
  home: PostPage(),),);
}


class PostData{
  final String text;
  final String visibility;
  final List<XFile> images;
  final List<PlatformFile> audios;

  PostData({
    required this.text,
    required this.visibility,
    required this.images,
    required this.audios,
  });
}


class PostMedia {
  final String type;
  final String fileName;

  PostMedia({required this.type, required this.fileName});

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
      type: json['type'] as String,
      fileName: json['fileName'] as String,
    );
  }
}

class Post {
  final int id;
  final int userId;
  final String? content;
  final String? text;
  final DateTime createdAt;
  final String authorName;
  final String authorMail;
  final String authorType; // "mizaru" / "iwazaru" / "kikazaru"
  final int likeCount;
  final bool liked;
  final int replyCount;
  final List<PostMedia> media;

  Post({
    required this.id,
    required this.userId,
    this.content,
    this.text,
    required this.createdAt,
    required this.authorName,
    required this.authorMail,
    required this.authorType,
    required this.likeCount,
    required this.liked,
    required this.replyCount,
    required this.media,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    var mediaList = (json['media'] as List)
        .map((m) => PostMedia.fromJson(m as Map<String, dynamic>))
        .toList();
    return Post(
      id: json['id'] as int,
      userId: json['userId'] as int,
      content: json['content'] as String?,
      text: json['text'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      authorName: json['authorName'] as String,
      authorMail: json['authorMail'] as String,
      authorType: json['authorType'] as String? ?? 'unknown',
      likeCount: json['likeCount'] as int,
      liked: json['liked'] as bool,
      replyCount: json['replyCount'] as int,
      media: mediaList,
    );
  }
}
class PostPage extends StatefulWidget {
  final Map<String, dynamic>? postToEdit; 
  const PostPage({super.key, this.postToEdit});
  
  @override
  State<PostPage> createState() => _PostPageState();

}
  
  //公開範囲
  class _PostPageState extends State<PostPage>{
    String visibility = 'public';
    final Map<String, String> visibilityLabels = {
      'public': '全体に公開',
      'followers': 'フォロワーのみ',
      'private': '自分のみ',
    };

  bool _isPosting = false;
  String? _errorMessage;

  List<Map<String, dynamic>> existingMedia = [];
  List<String> removedMediaFileNames = [];
  
   // テキスト入力
  final TextEditingController postController =
      TextEditingController();
  
// 選択した画像
final List<XFile> selectedImages = [];

// 選択した音声
final List<PlatformFile> selectedAudios = [];

// 音声再生
final AudioPlayer audioPlayer = AudioPlayer();

int? playingAudioIndex;
bool isPlaying = false;

bool get isEditing => widget.postToEdit != null;

@override
void initState() {
  super.initState();

  // 編集モードの場合、初期値を入れる
  if (isEditing) {
    final post = widget.postToEdit!;
    postController.text = (post['content'] ?? post['text'] ?? '').toString();
    visibility = (post['visibility'] ?? 'public').toString();

    // 既存メディアを取り出す
    final mediaList = post['media'];
    if (mediaList is List) {
      existingMedia = mediaList
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
  }
}

 // ハッシュタグ追加
  void addHashtag() {
    final hashtagController = TextEditingController();
 showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('ハッシュタグを追加'),
          content: Column(
           mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      '※先頭に「#」を自動で付けます',
      style: TextStyle(
        color: Colors.grey,
        fontSize: 12,
      ),
    ),
    const SizedBox(height: 8),
    TextField(
      controller: hashtagController,
      maxLength: 50,
      decoration: const InputDecoration(
        hintText: '例：旅行',
        hintStyle: TextStyle(
          color: Colors.grey,
          fontSize: 12,
        ),
      ),
    ),
  ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style:TextButton.styleFrom(
                foregroundColor: Colors.blue,//ボタンの文字の色
                overlayColor: Colors.blue.withValues(alpha:0.2),//カーソル置いたとき,クリックしたとき
              ),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () {
                String tag = hashtagController.text.trim();

                if (tag.isEmpty) {
                  return;
                }

                tag = '#${tag.replaceAll(RegExp(r'^#+'), '')}';

                final currentText = postController.text;
                final separator =
                    currentText.isNotEmpty &&
                    !currentText.endsWith('\n')
                        ? '\n'
                        : '';

                postController.text =
                    '$currentText$separator$tag ';

                Navigator.pop(context);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
                overlayColor: Colors.blue.withValues(alpha: 0.2),
              ),
              child: const Text('追加'),
            ),
          ],
        );
      },
    );
  }
  // 画像追加
Future<void> addImage() async {
  final images = await ImagePicker().pickMultiImage();
  if (images.isEmpty || !mounted) return;
  final room = 4 - selectedImages.length;
  if (room <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('画像は4枚までです')),
    );
    return;
  }
  setState(() => selectedImages.addAll(images.take(room)));
  if (images.length > room) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('画像は4枚までなので、超えた分は追加しませんでした')),
    );
  }
}

// 画像削除
void removeImage(int index) {
  setState(() {
    selectedImages.removeAt(index);
  });
}

// 音声追加(2つまで。WAV以外も、サーバーがffmpegで変換して検索できるようにする)
Future<void> addAudio() async {
  final files = await FilePicker.pickFiles(
    type: FileType.audio,
  );
  if (files.isEmpty || !mounted) return;
  final room = 2 - selectedAudios.length;
  if (room <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('音声は2つまでです')),
    );
    return;
  }
  setState(() => selectedAudios.addAll(files.take(room)));
}


// 音声削除
Future<void> removeAudio(int index) async {
  if (playingAudioIndex == index) {
    await audioPlayer.stop();
    playingAudioIndex = null;
    isPlaying = false;
  }

  setState(() {
    selectedAudios.removeAt(index);
  });
}
// 音声再生
Future<void> toggleAudio(int index) async {
  if (playingAudioIndex == index && isPlaying) {
    await audioPlayer.pause();

    setState(() {
     isPlaying = false;
  });
  return;
  }
//音声ファイルを読み込む
  final audio = selectedAudios[index];
  final bytes = await audio.readAsBytes();

 

  await audioPlayer.stop();
  await audioPlayer.setSourceBytes(bytes);
  await audioPlayer.resume();

  setState(() {
    playingAudioIndex = index;
    isPlaying = true;
  });
}
// 公開範囲ごとのアイコン
IconData _visibilityIcon(String value) {
  switch (value) {
    case 'public':
      return Icons.public;
    case 'followers':
      return Icons.people;
    case 'private':
      return Icons.lock;
    default:
      return Icons.public;
  }
}
  @override
  Widget build(BuildContext context) {
    print('ログイン情報: ${ApiClient.currentUser}');
    final userName = ApiClient.currentUser?['displayName']?.toString()?? '不明';


    return Scaffold(
      backgroundColor: Colors.white,
 
      //上部メニュー
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'back',
          icon: const Icon(
            Icons.arrow_back,
          color:Colors.black,
          size:28,
          ),
          onPressed:(){
            Navigator.pop(context);
          },
          ),
          
          title:  Text(  
            isEditing ? '投稿編集' : '投稿作成',
            style: const TextStyle(color: Colors.black),
          ),
        iconTheme: const IconThemeData(color: Colors.black),
      

      ),
        // 画面本体
      body: Padding(
        padding: const EdgeInsets.all(16),
        child:SingleChildScrollView(

        
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

           // アカウント表示
Row(
  children: [
    CircleAvatar(
      radius: 22,
      backgroundColor: Colors.grey.shade300,
      backgroundImage:
          ApiClient.currentUser?['iconPath'] != null &&
                  ApiClient.currentUser!['iconPath'].toString().isNotEmpty
              ? NetworkImage(
                  '$baseUrl/media/icons/${ApiClient.currentUser!['iconPath']}',
                )
              : null,
      child:
          ApiClient.currentUser?['iconPath'] == null ||
                  ApiClient.currentUser!['iconPath'].toString().isEmpty
              ? const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 26,
                )
              : null,
    ),
    const SizedBox(width: 10),
    Text(userName),
  ],
),

          //ユーザー名と公開範囲の間の余白
          const SizedBox(height: 20),
           // 公開範囲
Theme(
  data: Theme.of(context).copyWith(
    canvasColor: Colors.white,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.blue.withValues(alpha: 0.08),
    focusColor: Colors.transparent,
   
  ),
  child:Padding(padding: const EdgeInsets.only(left: 8),
  child: DropdownButton<String>(
    value: visibility,
    menuWidth: 220,
    // メニュー背景
    dropdownColor: Colors.white,

    // 下線を表示
    underline: Container(
      height: 1,
      color: Colors.grey.shade400,
    ),

    // フォーカス時の色
    focusColor: Colors.transparent,

    borderRadius: BorderRadius.circular(10),

    icon: const Icon(
      Icons.arrow_drop_down,
      color: Colors.grey,
    ),

    // 選択肢
    items: visibilityLabels.entries.map((e) {
      final isSelected = visibility == e.key;

      return DropdownMenuItem<String>(
        value: e.key,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFEAF4FF)
                : Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(
                _visibilityIcon(e.key),
                color: isSelected
                    ? Colors.blue
                    : Colors.grey,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.value,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF267BCB)
                        : Colors.black,
                    fontSize: 14,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check,
                  color: Color(0xFF267BCB),
                  size: 20,
                ),
            ],
          ),
        ),
      );
    }).toList(),

    // 選択後の表示
    selectedItemBuilder: (context) {
      return visibilityLabels.entries.map((e) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _visibilityIcon(e.key),
              color: Colors.blue,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              e.value,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 14,
              ),
            ),
          ],
        );
      }).toList();
    },

    onChanged: (value) {
      if (value != null) {
        setState(() {
          visibility = value;
        });
      }
    },
  ),
),
),
            const SizedBox(height: 20),
          

          
            // テキスト入力欄
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey.shade400,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // テキスト入力
                    Expanded(
                      child: TextField(
                        controller: postController,
                        minLines: 3,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        //入力前に表示される例文
                        decoration: const InputDecoration(
                          hintText: '今何をしていますか？',
                          hintStyle: TextStyle(color:Color(0xFFBDBDBD),),
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    // ハッシュタグ追加ボタン
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: OutlinedButton.icon(
                        onPressed: addHashtag,
                        style: OutlinedButton.styleFrom(
                          overlayColor: Colors.blue.withValues(alpha: 0.2),
                        ),
                        icon: const Icon(
                          Icons.add,
                          color: Colors.blue,
                        ),
                        label: const Text(
                          'ハッシュタグ追加',
                          style: TextStyle(
                            color: Colors.blue,
                          ),
                        ),
                       
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 画像追加エリア
            const SizedBox(height: 15),
Container(
  width: double.infinity,
  margin: const EdgeInsets.symmetric(horizontal: 5),
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    border: Border.all(color: Colors.grey.shade400),
    borderRadius: BorderRadius.circular(10),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // 追加ボタン
      SizedBox(
        width: double.infinity,
        height: 55,
        child: OutlinedButton.icon(
          onPressed: () {
            final totalImages = existingMedia.where((m) => m['type'] == 'image').length + selectedImages.length;
            if (totalImages >= 4) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('画像は4枚までです')),
              );
              return;
            }
            addImage();
          },
          style: OutlinedButton.styleFrom(
            overlayColor: Colors.blue.withValues(alpha: 0.2),
          ),
          icon: const Icon(Icons.add_photo_alternate, color: Colors.blue),
          label: const Text('画像を追加', style: TextStyle(color: Colors.blue)),
        ),
      ),

      // ===== 既存画像 =====
      if (existingMedia.any((m) => m['type'] == 'image')) ...[
        const SizedBox(height: 12),
        const Text('現在の画像', style: TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: existingMedia
              .where((m) => m['type'] == 'image')
              .map((img) {
            final fileName = img['fileName']?.toString() ?? '';
            final mediaId = img['id'];
            return Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                   mediaUrlOf(img, mediaId),
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        existingMedia.remove(img);
                        removedMediaFileNames.add(fileName);
                      });
                    },
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],

      // ===== 新規選択した画像 =====
      if (selectedImages.isNotEmpty) ...[
        const SizedBox(height: 12),
        const Text('追加する画像', style: TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: selectedImages.asMap().entries.map((entry) {
            final index = entry.key;
            final image = entry.value;
            return Stack(
              children: [
                FutureBuilder(
                  future: image.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          snapshot.data!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      );
                    }
                    return const SizedBox(
                      width: 100,
                      height: 100,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () => removeImage(index),
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    ],
  ),
),


            // 音声追加エリア
             const SizedBox(height: 15),

Container(
  width: double.infinity,
  margin: const EdgeInsets.symmetric(horizontal: 5),
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    border: Border.all(color: Colors.grey.shade400),
    borderRadius: BorderRadius.circular(10),
  ),
  child: Column(
    children: [
      // 音声追加ボタン
      SizedBox(
        width: double.infinity,
        height: 55,
        child: OutlinedButton.icon(
          onPressed: addAudio,
          style: OutlinedButton.styleFrom(
            overlayColor: Colors.blue.withValues(alpha: 0.2),
          ),
          icon: const Icon(
            Icons.mic,
            color: Colors.blue,
          ),
          label: const Text(
            '音声を追加',
            style: TextStyle(color: Colors.blue),
          ),
        ),
      ),

            // ===== 既存音声 =====
      if (existingMedia.any((m) => m['type'] == 'audio')) ...[
        const SizedBox(height: 12),
        const Text('現在の音声', style: TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 8),
        ...existingMedia
            .where((audio) => audio['type'] == 'audio')
            .toList()
            .asMap()
            .entries
           .map((e) {
          final index = e.key;
          final audio = e.value;
          final fileName = audio['fileName']?.toString() ?? '';
          final mediaId = audio['id'];
 // ✅ ここ！

            return Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    mediaUrlOf(audio, mediaId),
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        existingMedia.remove(audio);
                        removedMediaFileNames.add(fileName);
                      });
                    },
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        
      ],

      // ===== 新規選択した音声 =====
      if (selectedImages.isNotEmpty) ...[
        const SizedBox(height: 12),
        const Text('追加する音声', style: TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: selectedImages.asMap().entries.map((entry) {
            final index = entry.key;
            final image = entry.value;
            return Stack(
              children: [
                FutureBuilder(
                  future: image.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          snapshot.data!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      );
                    }
                    return const SizedBox(
                      width: 100,
                      height: 100,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () => removeImage(index),
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    ],
  ),
),
          ],
        ),
 ),
      ),
 // 下部の投稿ボタン
bottomNavigationBar: SafeArea(
  child:Padding(padding: const EdgeInsets.only(bottom: 25),
  child: SizedBox(
    height: 65,
    child: Center(
      child: SizedBox(
        width: 200,
        height: 45,
        child: ElevatedButton(
          onPressed: _isPosting
    ? null
    : () async {
        if (postController.text.trim().isEmpty &&
            selectedImages.isEmpty &&
            selectedAudios.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('投稿内容を入力してください')),
          );
          return;
        }

        setState(() {
          _isPosting = true;
          _errorMessage = null;
        });

        try {
          final images = <UploadFile>[];
          for (final x in selectedImages) {
            images.add(UploadFile(await x.readAsBytes(), x.name));
          }
          final audios = <UploadFile>[];
          for (final a in selectedAudios) {
            audios.add(UploadFile(await a.readAsBytes(), a.name));
          }

          if (isEditing) {
            // ========== 編集 ==========
            final id = (widget.postToEdit!['id'] as num).toInt();
            await ApiClient.editPost(
              id,
              postController.text.trim(),
              // 必要なら visibility や media も渡せるように ApiClient を拡張
            );
          } else {
            // ========== 新規作成 ==========
            await ApiClient.createPost(
              body: postController.text.trim(),
              visibility: visibility,
              images: images,
              audios: audios,
            );
          }

          if (!mounted) return;
          final messenger = ScaffoldMessenger.of(context);
          Navigator.pop(context, true); // 成功したことを返す
          messenger.showSnackBar(
            SnackBar(
              content: Text(isEditing ? '投稿を編集しました' : '投稿しました！'),
            ),
          );
        } on ApiException catch (e) {
          setState(() => _errorMessage = e.message);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        } catch (e) {
          setState(() => _errorMessage = '通信エラーが発生しました');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('通信エラーが発生しました')),
          );
        } finally {
          if (mounted) setState(() => _isPosting = false);
        }
      },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.black,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            isEditing ? '編集する':'投稿する',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
            ),
          ),
        ),
      ),
    ),
  ),
),

),

);


}

@override
  void dispose() {
    postController.dispose();
    audioPlayer.dispose();
    super.dispose();
} 
}    

