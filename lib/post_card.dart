import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'api_client.dart';
import 'media_config.dart';
import 'user_profile_page.dart';
import 'search_result.dart';
import 'user_avatar.dart';
import 'user_avatar.dart';
import 'UserList.dart';
import 'dart:async'; 
import 'package:audioplayers/audioplayers.dart';



class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool showBottomBar;

  const PostCard({
    super.key,
    required this.post,
    this.showBottomBar = true,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final List<TapGestureRecognizer> _tagRecognizers = [];
  final Set<String> _failedImageUrls = {};

  @override
  void dispose() {
    for (final r in _tagRecognizers) {
      r.dispose();
    }
    super.dispose();
  }

  // ハッシュタグを青字にしてタップで検索
  Widget buildPostText(BuildContext context, String content) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'[#＃][^\r\n]*');
    int last = 0;
    for (final m in regex.allMatches(content)) {
      if (m.start > last) {
        spans.add(TextSpan(text: content.substring(last, m.start)));
      }
      final tag = m.group(0)!;
      final word = tag.substring(1).trim();
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (word.isEmpty) return;
          // 検索結果画面へ（インポートが必要）
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SearchResultPage(keyword: word),
            ),
          );
        };
      _tagRecognizers.add(recognizer);
      spans.add(TextSpan(
        text: tag,
        style: const TextStyle(color: Colors.blue),
        recognizer: recognizer,
      ));
      last = m.end;
    }
    if (last < content.length) {
      spans.add(TextSpan(text: content.substring(last)));
    }
    return Text.rich(TextSpan(children: spans));
  }

  // 投稿者の種類ごとの絵文字
  String monkeyEmoji(String? type) {
    switch (type) {
      case 'admin': return '🐵';
      case 'verified': return '🐒';
      default: return '';
    }
  }

  // 投稿日時の表示
  String formatPostTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'たった今';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}分前';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}時間前';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}日前';
    } else {
      return '${dateTime.year}/'
          '${dateTime.month.toString().padLeft(2, '0')}/'
          '${dateTime.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _tagRecognizers) {
      r.dispose();
    }
    _tagRecognizers.clear();

    final post = widget.post;

    final mediaList = (post['media'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final images = mediaList.where((m) => m['type'] == 'image').toList();
    final audios = mediaList.where((m) => m['type'] == 'audio').toList();
    
    final userName = post['authorName']?.toString() ?? '不明';
    final content = post['content']?.toString() ?? post['text']?.toString() ?? '';
    final createdAt = DateTime.fromMillisecondsSinceEpoch((post['createdAt'] as int?) ?? 0);
    final textHidden = post['textHidden'] == true;
    final postUserId = (post['userId'] as int?) ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFFF6FAFF),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ユーザー名 + アイコン
            Row(
              children: [
                InkWell(
                  onTap: () => openUserProfile(context, postUserId),
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    children: [
                      UserAvatar(userId: postUserId, iconName: post['authorIcon']?.toString()),
                      const SizedBox(width: 10),
                      Text(
                        userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 6),
                      Text(monkeyEmoji(post['authorType']?.toString())),
                    ],
                  ),
                ),
              ],
            ),

            // 本文
            if (textHidden) ...[
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '🙊 あなたは本文を見ることができません',
                  style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                ),
              ),
            ] else if (content.isNotEmpty) ...[
              const SizedBox(height: 10),
              buildPostText(context, content),
            ],

            // 画像
            if (images.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: images.map((img) {
                  final bool blocked = img['blocked'] == true;
                  final mediaId = img['id'];

                  if (blocked) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        '🙈 あなたは画像を見ることができません',
                        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                      ),
                    );
                  }

                  final imageUrl = mediaUrlOf(img, mediaId);

                  return GestureDetector(
                    onTap: _failedImageUrls.contains(imageUrl)
                        ? null
                        : () => showDialog(
                            context: context,
                            builder: (dialogContext) => GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.pop(dialogContext),
                              child: Material(
                                color: Colors.black87,
                                child: Stack(
                                  children: [
                                    Center(
                                      child: GestureDetector(
                                        onTap: () {},
                                        child: InteractiveViewer(
                                          minScale: 1.0,
                                          maxScale: 5.0,
                                          child: Image.network(imageUrl, fit: BoxFit.contain),
                                        ),
                                      ),
                                    ),
                                    SafeArea(
                                      child: Align(
                                        alignment: Alignment.topRight,
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: IconButton(
                                            style: IconButton.styleFrom(
                                              backgroundColor: Colors.black54,
                                            ),
                                            icon: const Icon(Icons.close, color: Colors.white, size: 28),
                                            onPressed: () => Navigator.pop(dialogContext),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        imageUrl,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const SizedBox(
                            width: 100, height: 100,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          _failedImageUrls.add(imageUrl);
                          return const SizedBox(
                            width: 100, height: 100,
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // 音声
            if (audios.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...audios.asMap().entries.map((e) {
                final audio = e.value;
                final bool blocked = audio['blocked'] == true;
                final mediaId = audio['id'];

                if (blocked) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '🙉 あなたは音声を聞くことができません',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  );
                }

                final audioUrl = mediaUrlOf(audio, mediaId);
                return _AudioPlayerTile(
                  fileName: '音声 ${e.key + 1}',
                  audioUrl: audioUrl,
                );
              })
            ],

            const SizedBox(height: 8),

            // 投稿日時
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                formatPostTime(createdAt),
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // いいね・コメント
            PostActions(
              postId: (post['id'] as int?) ?? 0,
              createdAt: createdAt,
              initialLikeCount: (post['likeCount'] as int?) ?? 0,
              initialCommentCount: (post['replyCount'] as int?) ?? 0,
            ),
          ],
        ),
      ),
    );
  }
}

String formatPostTime(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inMinutes < 1) {
    return 'たった今';
  } else if (difference.inHours < 1) {
    return '${difference.inMinutes}分前';
  } else if (difference.inDays < 1) {
    return '${difference.inHours}時間前';
  } else if (difference.inDays < 7) {
    return '${difference.inDays}日前';
  } else {
    return '${dateTime.year}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.day.toString().padLeft(2, '0')}';
  }
}

class PostActions extends StatefulWidget {
  final int postId;
  final DateTime createdAt;
  final int initialLikeCount;
  final int initialCommentCount;

  const PostActions({
    super.key,
    required this.postId,
    required this.createdAt,
    this.initialLikeCount = 0,
    this.initialCommentCount = 0,
  });

  @override
  State<PostActions> createState() => _PostActionsState();
}

class _PostActionsState extends State<PostActions> {
  bool isLiked = false;
  bool showComments = false;

  late int likeCount;
  late int commentCount;

  // サーバーから取得したコメント
  List<Map<String, dynamic>> comments = [];
  bool _commentsLoading = false;
  bool _sending = false;
  String? _commentsError;

  final TextEditingController commentController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    likeCount = widget.initialLikeCount;
    commentCount = widget.initialCommentCount;
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  // コメント一覧を読み込む
  Future<void> _loadComments() async {
    setState(() {
      _commentsLoading = true;
      _commentsError = null;
    });
    try {
      final result = await ApiClient.fetchComments(widget.postId);
      if (!mounted) return;
      setState(() {
        comments = result;
        commentCount = result.length;
        _commentsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _commentsError = e.toString().replaceFirst('Exception: ', '');
        _commentsLoading = false;
      });
    }
  }

  // コメント追加(サーバーへ送って、一覧を読み直す)
  Future<void> addComment() async {
    final text = commentController.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      await ApiClient.postComment(widget.postId, text);
      if (!mounted) return;
      commentController.clear();
      setState(() => _sending = false);
      await _loadComments();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),

        // 投稿日時
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            formatPostTime(widget.createdAt),
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ),

        const SizedBox(height: 8),

        // いいね・コメント
        Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  isLiked = !isLiked;
                  likeCount += isLiked ? 1 : -1;
                });
              },
              icon: Icon(
                isLiked
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: isLiked ? Colors.red : Colors.grey,
              ),
            ),

            Text('$likeCount'),

            const SizedBox(width: 20),

            IconButton(
              onPressed: () {
                setState(() {
                  showComments = !showComments;
                });
                // 開いたときに、サーバーから読み込む
                if (showComments) _loadComments();
              },
              icon: const Icon(
                Icons.comment_outlined,
                color: Colors.blue,
              ),
            ),

            Text('$commentCount'),
          ],
        ),

        // コメント欄
        if (showComments) ...[
          const Divider(),

          if (_commentsLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_commentsError != null)
            Column(
              children: [
                Text(_commentsError!),
                TextButton(
                  onPressed: _loadComments,
                  child: const Text('再読み込み'),
                ),
              ],
            )
          else
            ...comments.map((comment) {
              final userName = comment['userName']?.toString() ?? '不明';
              final body = comment['body']?.toString() ?? '';
              final timeAgo = comment['timeAgo']?.toString() ?? '';
              final likes = (comment['likeCount'] as int?) ?? 0;
              final liked = comment['liked'] == true;

              return ListTile(
                dense: true,
                // ★変更: コメントしたユーザーのアイコンを表示
                leading: UserAvatar(
                  userId: (comment['userId'] as int?) ?? 0,
                  iconName: (comment['userIcon'] ?? comment['authorIcon'])?.toString(),
                ),
                title: Text(
                  userName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('$body\n$timeAgo'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      size: 16,
                      color: liked ? Colors.red : Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text('$likes'),
                  ],
                ),
              );
            }),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ★追加: 自分のアイコン
              UserAvatar(
                userId: ApiClient.currentUser?['id'] as int? ?? 0,
                iconName: ApiClient.currentUser?['iconPath']?.toString(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: commentController,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText: 'コメントを入力...',
                    border: OutlineInputBorder(),
                    isDense: true,
                    counterText: '',
                  ),
                ),
              ),

              IconButton(
                onPressed: _sending ? null : addComment,
                icon: const Icon(
                  Icons.send,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  
}

class _AudioPlayerTile extends StatefulWidget {
  final String fileName;
  final String audioUrl;

  const _AudioPlayerTile({
    required this.fileName,
    required this.audioUrl,
  });

  @override
  State<_AudioPlayerTile> createState() => _AudioPlayerTileState();
}


class _AudioPlayerTileState extends State<_AudioPlayerTile> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isLoading = false;

  // ★追加: YouTube風の再生バー用
  bool _sourceSet = false; // 音声をセット済みか(一時停止→再開で位置を保つため)
  bool _dragging = false; // バーをドラッグ中か
  double _dragMs = 0; // ドラッグ中の位置
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _posSub = _audioPlayer.onPositionChanged.listen((p) {
      // ドラッグ中はバーを勝手に動かさない
      if (mounted && !_dragging) setState(() => _position = p);
    });
    _durSub = _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
          _sourceSet = false; // 最後まで再生したら、次は最初から
        });
      }
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ★追加: 時間を 00:00 の形にする
  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ★追加: 何秒か進める・戻す(10秒)
  Future<void> _seekBy(int seconds) async {
    if (!_sourceSet) return;
    var target = _position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    await _audioPlayer.seek(target);
    if (mounted) setState(() => _position = target);
  }

  // ★変更: 停止ではなく「一時停止」にして、位置を保つ
  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (!_sourceSet) {
        await _audioPlayer.setSource(UrlSource(widget.audioUrl));
        _sourceSet = true;
      }
      await _audioPlayer.resume();
      setState(() {
        _isPlaying = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('音声の再生に失敗しました: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _duration.inMilliseconds.toDouble();
    final max = maxMs > 0 ? maxMs : 1.0;
    final curMs = (_dragging ? _dragMs : _position.inMilliseconds.toDouble())
        .clamp(0.0, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isPlaying ? Icons.pause_circle : Icons.play_circle,
                    color: Colors.blue,
                    size: 32,
                  ),
            onPressed: _isLoading ? null : _togglePlay,
          ),
          title: Text(
            widget.fileName,
            overflow: TextOverflow.ellipsis,
          ),
          // ★追加: 10秒戻す・10秒進める
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '10秒戻る',
                icon: const Icon(Icons.replay_10),
                onPressed: _sourceSet ? () => _seekBy(-10) : null,
              ),
              IconButton(
                tooltip: '10秒進む',
                icon: const Icon(Icons.forward_10),
                onPressed: _sourceSet ? () => _seekBy(10) : null,
              ),
            ],
          ),
          dense: true,
        ),
        // ★追加: 再生バー(タップ・ドラッグで好きな位置へ移動できる)
        Row(
          children: [
            Text(_fmt(_dragging
                ? Duration(milliseconds: _dragMs.toInt())
                : _position),
                style: const TextStyle(fontSize: 11)),
            Expanded(
              child: Slider(
                value: curMs,
                max: max,
                onChangeStart: maxMs > 0
                    ? (v) => setState(() {
                          _dragging = true;
                          _dragMs = v;
                        })
                    : null,
                onChanged: maxMs > 0
                    ? (v) => setState(() => _dragMs = v)
                    : null,
                onChangeEnd: maxMs > 0
                    ? (v) async {
                        await _audioPlayer
                            .seek(Duration(milliseconds: v.toInt()));
                        if (mounted) {
                          setState(() {
                            _position = Duration(milliseconds: v.toInt());
                            _dragging = false;
                          });
                        }
                      }
                    : null,
              ),
            ),
            Text(_fmt(_duration), style: const TextStyle(fontSize: 11)),
          ],
        ),
      ],
    );
  }
}
