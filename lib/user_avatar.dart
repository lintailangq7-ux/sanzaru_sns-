import 'package:flutter/material.dart';

import 'api_client.dart';

/// ユーザーのアイコン。アイコンがある人だけサーバーに取りに行き、無い人は人の形の標準アイコン
class UserAvatar extends StatelessWidget {
  final int? userId;
  final String? iconName; // サーバーが返す authorIcon / iconPath(未設定は null)
  final double radius;
  const UserAvatar({
    super.key,
    required this.userId,
    required this.iconName,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(Icons.person, size: radius * 1.2);
    final name = iconName;
    if (userId == null || userId == 0 || name == null || name.isEmpty || ApiClient.token == null) {
      return CircleAvatar(radius: radius, child: fallback);
    }
    // v= にファイル名を付けておくと、アイコンを変えたとき、別のURLになる(古い画像が残らない)
    final url = '$baseUrl/api/icon/$userId?token=${ApiClient.token}&v=$name';
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade300,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => fallback,
        ),
      ),
    );
  }
}