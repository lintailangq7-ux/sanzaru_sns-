import 'package:flutter/material.dart';
import 'api_client.dart';

/// フォロー / フォロー中 のボタン
class FollowButton extends StatefulWidget {
  final int userId;
  final bool followed;
  final void Function(bool followed, int followerCount) onChanged;

  const FollowButton({
    super.key,
    required this.userId,
    required this.followed,
    required this.onChanged,
  });

  @override
  State<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<FollowButton> {
  bool _busy = false;

  Future<void> _toggle() async {
    setState(() => _busy = true);
    try {
      final r = await ApiClient.setFollow(widget.userId, !widget.followed);
      if (!mounted) return;
      widget.onChanged(r.followed, r.followerCount);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

    @override
  Widget build(BuildContext context) {
    final onPressed = _busy ? null : _toggle;
    const bold = TextStyle(fontWeight: FontWeight.bold);
    return widget.followed
        // フォロー中:白地にオレンジの枠
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange, width: 1.5),
            ),
            child: const Text('フォロー中', style: bold),
          )
        // 未フォロー:オレンジで塗りつぶし
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('フォローする', style: bold),
          );
  }
}