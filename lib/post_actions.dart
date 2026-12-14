import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import 'api_client.dart';
import 'user_avatar.dart';
import 'wav_recorder.dart';
import 'post_card.dart' show AudioPlayerTile, formatPostTime, monkeyEmoji;

/// いいね・コメント欄(ホームとプロフィールで共通)
class PostActions extends StatefulWidget {
  final int postId;
  final DateTime createdAt;
  final int initialLikeCount;
  final int initialCommentCount;
  final bool initialLiked;
  final void Function(bool liked, int likeCount)? onLikeChanged;

  const PostActions({
    super.key,
    required this.postId,
    required this.createdAt,
    this.initialLikeCount = 0,
    this.initialCommentCount = 0,
    this.initialLiked = false,
    this.onLikeChanged,
  });

  @override
  State<PostActions> createState() => _PostActionsState();
}

String monkeyEmoji(String? type) {
  switch (type) {
    case 'mizaru':
      return '🙈';
    case 'iwazaru':
      return '🙊';
    case 'kikazaru':
      return '🙉';
    default:
      return '';
  }
}

class _PostActionsState extends State<PostActions> {
  late bool isLiked = widget.initialLiked;
  bool _liking = false;
  bool showComments = false;
  late int likeCount = widget.initialLikeCount;
  late int commentCount = widget.initialCommentCount;

  List<Map<String, dynamic>> comments = [];
  bool _loading = false;
  bool _sending = false;
  String? _error;

  final _controller = TextEditingController();
  final List<UploadFile> _images = [];
  final List<UploadFile> _audios = [];

  // 一覧を読み込み直したら、サーバーの値に合わせる
  @override
  void didUpdateWidget(PostActions old) {
    super.didUpdateWidget(old);
    if (old.initialLiked != widget.initialLiked ||
        old.initialLikeCount != widget.initialLikeCount) {
      isLiked = widget.initialLiked;
      likeCount = widget.initialLikeCount;
    }
  }

  // 先に画面を変えて、サーバーへの保存に失敗したら元に戻す
  Future<void> _toggleLike() async {
    if (_liking) return;
    final oldLiked = isLiked;
    final oldCount = likeCount;
    setState(() {
      _liking = true;
      isLiked = !oldLiked;
      likeCount = oldCount + (isLiked ? 1 : -1);
    });
    try {
      final r = await ApiClient.setLike(widget.postId, isLiked);
      if (!mounted) return;
      setState(() {
        isLiked = r.liked;
        likeCount = r.likeCount;
      });
      widget.onLikeChanged?.call(r.liked, r.likeCount);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLiked = oldLiked;
        likeCount = oldCount;
      });
      _snack(e);
    } finally {
      _liking = false;
    }
  }

  WavRecorder? _recorder; // 録音するときに初めて作る
  bool _recording = false;

  @override
  void dispose() {
    _recorder?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _snack(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(e.toString())));
  }

  Future<void> _loadComments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ApiClient.fetchComments(widget.postId);
      if (!mounted) return;
      setState(() {
        comments = result;
        commentCount = result.length;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    for (final x in picked) {
      if (_images.length >= 4) break;
      _images.add(UploadFile(await x.readAsBytes(), x.name));
    }
    if (mounted) setState(() {});
  }

  // Chrome:音声ファイルを選ぶ / アプリ:マイクで録音(押すたびに 開始 / 停止)
  Future<void> _onAudioTap() async {
    try {
      if (kIsWeb) {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['wav', 'mp3', 'm4a', 'aac', 'ogg'],
        );
        for (final f in files) {
          if (_audios.length >= 2) break;
          _audios.add(UploadFile(await f.readAsBytes(), f.name));
        }
        if (mounted) setState(() {});
        return;
      }

      if (!_recording) {
        if (_audios.length >= 2) {
          _snack('音声は2つまでです');
          return;
        }
        _recorder ??= WavRecorder();
        final ok = await _recorder!.start();
        if (!mounted) return;
        if (!ok) {
          _snack('マイクが使えません。許可してください');
          return;
        }
        setState(() => _recording = true);
        _snack('録音中...もう一度マイクのボタンを押すと追加します');
        return;
      }

      setState(() => _recording = false);
      final wav = await _recorder!.stop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (wav == null) {
        _snack('録音が短すぎます。1秒以上録音してください');
        return;
      }
      setState(() => _audios.add(wav));
    } catch (e) {
      if (!mounted) return;
      setState(() => _recording = false);
      _snack('エラー: $e');
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (_recording) {
      _snack('先に録音を止めてください');
      return;
    }
    if (_sending || (text.isEmpty && _images.isEmpty && _audios.isEmpty)) return;

    setState(() => _sending = true);
    try {
      await ApiClient.postComment(widget.postId, text,
          images: _images, audios: _audios);
      if (!mounted) return;
      _controller.clear();
      _images.clear();
      _audios.clear();
      await _loadComments();
    } catch (e) {
      _snack(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _url(dynamic id) =>
      '$baseUrl/api/media/comment/$id?token=${ApiClient.token}';

  Widget _blocked(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      );

  void _showImage(String url) {
    showDialog(
      context: context,
      builder: (dialogContext) => GestureDetector(
        onTap: () => Navigator.pop(dialogContext),
        child: InteractiveViewer(child: Image.network(url)),
      ),
    );
  }

  Widget _media(Map<String, dynamic> m, int number) {
    final isImage = m['type'] == 'image';
    if (m['blocked'] == true) {
      return _blocked(
          isImage ? '🙈 あなたは画像を見ることができません' : '🙉 あなたは音声を聞くことができません');
    }
    final url = _url(m['id']);
    if (!isImage) {
      return AudioPlayerTile(
          key: ValueKey(url), fileName: '音声 $number', audioUrl: url);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        onTap: () => _showImage(url),
        child: Image.network(
          url,
          width: 100,
          height: 100,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.broken_image, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _comment(Map<String, dynamic> c) {
    final body = c['body']?.toString() ?? '';
    final media = ((c['media'] as List?) ?? []).cast<Map<String, dynamic>>();
    return Padding(
      key: ValueKey(c['id']),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
              userId: (c['userId'] as int?) ?? 0,
              iconName: c['userIcon']?.toString()),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${c['userName'] ?? '不明'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    Text(monkeyEmoji(c['authorType']?.toString())),
                  ],
                ),
                if (body.isNotEmpty) Text(body),
                for (var i = 0; i < media.length; i++) _media(media[i], i + 1),
                Text('${c['timeAgo'] ?? ''}',
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          Icon(c['liked'] == true ? Icons.favorite : Icons.favorite_border,
              size: 16, color: c['liked'] == true ? Colors.red : Colors.grey),
          Text(' ${c['likeCount'] ?? 0}'),
        ],
      ),
    );
  }

  // ---------- 入力欄(画像/音声 + 入力 + 画像・マイクのボタン) ----------
  Widget _buildInputBar() {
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
          // 付けた画像・音声(多いときは横にスクロール。✕で外す)
          if (_images.isNotEmpty || _audios.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in _images)
                      _AttachChip(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.memory(f.bytes,
                              width: 26, height: 26, fit: BoxFit.cover),
                        ),
                        onRemove: () => setState(() => _images.remove(f)),
                      ),
                    for (final f in _audios)
                      _AttachChip(
                        leading: Row(
                          children: [
                            const Icon(Icons.mic, size: 18, color: Colors.blue),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 70),
                              child: Text(f.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        onRemove: () => setState(() => _audios.remove(f)),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              maxLength: 500,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'コメントを入力...',
                border: InputBorder.none,
                isDense: true,
                counterText: '',
              ),
            ),
          ),
          IconButton(
            tooltip: '画像を追加',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: const Icon(Icons.image_outlined, size: 22),
            onPressed: _sending ? null : _pickImages,
          ),
          IconButton(
            tooltip: kIsWeb ? '音声ファイルを追加' : (_recording ? '録音を止める' : 'マイクで録音'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(
              _recording ? Icons.stop_circle : Icons.mic_none,
              size: 22,
              color: _recording ? Colors.red : null,
            ),
            onPressed: _sending ? null : _onAudioTap,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Align(
          alignment: Alignment.centerRight,
          child: Text(formatPostTime(widget.createdAt),
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ),
        Row(
          children: [
            IconButton(
              onPressed: _toggleLike,
              icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : Colors.grey),
            ),
            Text('$likeCount'),
            const SizedBox(width: 20),
            IconButton(
              onPressed: () {
                setState(() => showComments = !showComments);
                if (showComments) _loadComments();
              },
              icon: const Icon(Icons.comment_outlined, color: Colors.blue),
            ),
            Text('$commentCount'),
          ],
        ),
                if (showComments) ...[
          const Divider(),
          // ① 入力欄(一番上)
          Row(
            children: [
              UserAvatar(
                userId: ApiClient.currentUser?['id'] as int? ?? 0,
                iconName: ApiClient.currentUser?['iconPath']?.toString(),
              ),
              const SizedBox(width: 8),
              Expanded(child: _buildInputBar()),
              IconButton(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send, color: Colors.blue),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // ② コメント一覧(新しい順)
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            TextButton(onPressed: _loadComments, child: Text('$_error 再読み込み'))
          else
            ...comments.map(_comment),
        ],
      ],
    );
  }
}

/// 入力欄の中の、画像・音声の小さな表示(右端の✕で外す)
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