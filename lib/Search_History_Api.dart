import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'api_client.dart';

/// 検索履歴のAPI(サーバーの /api/search-history を呼ぶ)
/// 履歴の保存に失敗しても、検索そのものは止めない(エラーは握りつぶす)
class SearchHistoryApi {
  static Uri _uri([String path = '', Map<String, String>? query]) {
    return Uri.parse('$baseUrl/api/search-history$path').replace(
      queryParameters: {'token': '${ApiClient.token}', ...?query},
    );
  }

  /// 履歴の一覧(新しい順)。失敗したら例外
  static Future<List<Map<String, dynamic>>> fetch({int limit = 20}) async {
    final res = await http.get(_uri('', {'limit': '$limit'}));
    if (res.statusCode != 200) {
      throw Exception('検索履歴の取得に失敗しました (${res.statusCode})');
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  /// 文字検索を保存
  static Future<bool> saveText(String keyword) =>
      _post({'type': 'text', 'keyword': keyword});

  /// 音声検索を保存(durationSec は、分かるときだけ)
  static Future<bool> saveVoice({int? durationSec, String? filePath}) => _post({
        'type': 'voice',
        if (durationSec != null) 'durationSec': '$durationSec',
        if (filePath != null) 'filePath': filePath,
      });

  /// 画像検索を保存
  static Future<bool> saveImage({String? filePath}) => _post({
        'type': 'image',
        if (filePath != null) 'filePath': filePath,
      });

  /// 履歴を1件消す
  static Future<bool> delete(int id) async {
    try {
      final res = await http.delete(_uri('/$id'));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('検索履歴の削除に失敗: $e');
      return false;
    }
  }

  /// 履歴を全部消す
  static Future<bool> deleteAll() async {
    try {
      final res = await http.delete(_uri());
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('検索履歴の全削除に失敗: $e');
      return false;
    }
  }

  /// 秒を 1:20 の形にする
  static String formatDuration(int sec) =>
      '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

  static Future<bool> _post(Map<String, String> body) async {
    try {
      // Map を渡すと、文字コード UTF-8 のフォーム形式で送られる
      final res = await http.post(_uri(), body: body);
      return res.statusCode == 201;
    } catch (e) {
      debugPrint('検索履歴の保存に失敗: $e');
      return false;
    }
  }
}