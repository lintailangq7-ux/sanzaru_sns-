import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'api_client.dart'; // baseUrl・ApiClient・ApiException・UploadFile を使う
import 'post_card.dart'; // ホームと同じ投稿カード
import 'result_bottom_bar.dart';
import 'wav_recorder.dart';

/// テキスト検索 (GET /api/search?q=...)
Future<List<Map<String, dynamic>>> searchPosts(String keyword) async {
  if (ApiClient.token == null) {
    throw ApiException('ログインが必要です');
  }

  final uri = Uri.parse('$baseUrl/api/search')
      .replace(queryParameters: {'q': keyword});
  final http.Response res;
  try {
    res = await http.get(uri, headers: {
      'Authorization': 'Bearer ${ApiClient.token}',
    });
  } catch (_) {
    throw ApiException('サーバーに接続できませんでした');
  }
  final dynamic data;
  try {
    data = jsonDecode(utf8.decode(res.bodyBytes));
  } catch (_) {
    throw ApiException('サーバーでエラーが起きました (${res.statusCode})');
  }
  if (res.statusCode != 200) {
    throw ApiException(
        ((data as Map)['error'] ?? '検索に失敗しました') as String);
  }
  return (data as List).cast<Map<String, dynamic>>();
}

/// 検索結果画面:テキスト・画像・音声のどれでも検索できて、検索し直せる
class SearchResultPage extends StatefulWidget {
  final bool showBottomBar; // MainShell の中では false
  final String keyword; // テキスト検索のキーワード
  final UploadFile? image; // 画像検索に使う画像
  final UploadFile? audio; // 音声検索に使う音声
  const SearchResultPage({
    super.key,
    this.showBottomBar = true,
    this.keyword = '',
    this.image,
    this.audio,
  });

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.keyword);
  final WavRecorder _recorder = WavRecorder();
  bool _recording = false;

  UploadFile? _image; // 検索に使っている画像
  UploadFile? _audio; // 検索に使っている音声
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _image = widget.image;
    _audio = widget.audio;
    _future = _run();
  }

  @override
  void dispose() {
    _recorder.dispose();
    _controller.dispose();
    super.dispose();
  }

  // 今の状態に合った検索を実行する(画像 → 音声 → テキストの順)
  Future<List<Map<String, dynamic>>> _run() {
    if (_image != null) return ApiClient.searchByImage(_image!);
    if (_audio != null) return ApiClient.searchByAudio(_audio!);
    return searchPosts(_controller.text.trim());
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // 文字を入れて検索:画像・音声はバーから外して、テキスト検索にする
  void _submitText() {
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _image = null;
      _audio = null;
      _future = _run();
    });
  }

  // 画像をバーに入れて、検索し直す
  void _setImage(UploadFile file) {
    _controller.clear();
    setState(() {
      _image = file;
      _audio = null;
      _future = _run();
    });
  }

  // 音声をバーに入れて、検索し直す
  void _setAudio(UploadFile file) {
    _controller.clear();
    setState(() {
      _audio = file;
      _image = null;
      _future = _run();
    });
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return; // キャンセル
    final bytes = await x.readAsBytes();
    if (!mounted) return;
    _setImage(UploadFile(bytes, x.name));
  }

  // Chrome:音声ファイルを選ぶ / アプリ:マイクで録音(押すたびに 開始 / 停止)
  Future<void> _onAudioTap() async {
    try {
      if (kIsWeb) {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['wav', 'mp3', 'm4a', 'aac', 'ogg'],
        );
        if (files.isEmpty) return;
        final bytes = await files.first.readAsBytes();
        if (!mounted) return;
        _setAudio(UploadFile(bytes, files.first.name));
        return;
      }

      if (!_recording) {
        final ok = await _recorder.start();
        if (!ok) {
          _showMessage('マイクが使えません。許可してください');
          return;
        }
        setState(() => _recording = true);
        _showMessage('録音中...もう一度マイクのボタンを押すと検索します');
        return;
      }

      setState(() => _recording = false);
      final wav = await _recorder.stop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (wav == null) {
        _showMessage('録音が短すぎます。1秒以上録音してください');
        return;
      }
      _setAudio(wav);
    } catch (e) {
      if (!mounted) return;
      setState(() => _recording = false);
      _showMessage('エラー: $e');
    }
  }

  // ---------- 検索バー(虫めがね + 画像/音声 + 入力 + 画像・マイクのボタン) ----------
  Widget _buildSearchBar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.blueGrey.shade200),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 20),
          const SizedBox(width: 6),

          // 検索に使っている画像(小さく表示。✕で外す)
          if (_image != null)
            _AttachChip(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.memory(_image!.bytes,
                    width: 26, height: 26, fit: BoxFit.cover),
              ),
              onRemove: () => setState(() => _image = null),
            ),

          // 検索に使っている音声(名前を表示。✕で外す)
          if (_audio != null)
            _AttachChip(
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mic, size: 18, color: Colors.blue),
                  const SizedBox(width: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 70),
                    child: Text(
                      _audio!.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              onRemove: () => setState(() => _audio = null),
            ),

          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submitText(),
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'テキスト検索',
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),

          // 画像で検索し直す
          IconButton(
            tooltip: '画像で検索',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: const Icon(Icons.image_outlined, size: 22),
            onPressed: _pickImage,
          ),
          // 音声で検索し直す
          IconButton(
            tooltip: kIsWeb ? '音声ファイルで検索' : (_recording ? '録音を止めて検索' : 'マイクで検索'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(
              _recording ? Icons.stop_circle : Icons.mic_none,
              size: 22,
              color: _recording ? Colors.red : null,
            ),
            onPressed: _onAudioTap,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        title: _buildSearchBar(), // 戻る矢印は、AppBarが自動で付ける
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () {}, // ★メニューができたら、ここに処理を書く
          ),
        ],
      ),
      bottomNavigationBar: !widget.showBottomBar ? null :const ResultBottomBar(),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('${snap.error}'));
          }
          final posts = snap.data!;
          if (posts.isEmpty) {
            return const Center(child: Text('見つかりませんでした'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: posts.length,
            itemBuilder: (context, i) => PostCard(post: posts[i]),
          );
        },
      ),
    );
  }
}

/// バーの中に入る、検索に使った画像・音声の小さな表示(右端の✕で外す)
class _AttachChip extends StatelessWidget {
  final Widget leading;
  final VoidCallback onRemove;
  const _AttachChip({required this.leading, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 2),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}