import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'auth_store.dart';   
import 'package:http/http.dart' as http;

const useServer = true;  // サーバー使うとき:true / ローカル:false

String get baseUrl {
  if (useServer) {
    return 'http://10.22.107.227:8080/SaruSNS';  
  } else {
    if (kIsWeb) return 'http://localhost:8080/SaruSNS';
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080/SaruSNS';
    return 'http://localhost:8080/SaruSNS';
  }
}

/// 画面に出してよいエラー
class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// 送るファイル(中身と名前)
class UploadFile {
  final Uint8List bytes;
  final String name;
  UploadFile(this.bytes, this.name);
}

class ApiClient {
  static String? token;
  static Map<String, dynamic>? currentUser;

  static Future<Map<String, dynamic>> _authenticate(
      String path, Map<String, String> body, int okStatus) async {
    final http.Response res;
    try {
      res = await http.post(Uri.parse('$baseUrl$path'), body: body); // フォーム形式で送る
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('サーバーでエラーが起きました (${res.statusCode})');
    }
    if (res.statusCode != okStatus) {
      throw ApiException((data['error'] ?? 'エラーが発生しました') as String);
    }
    token = data['token'] as String;
    currentUser = data['user'] as Map<String, dynamic>;
    await AuthStore.save(token!, currentUser!); 
    return currentUser!;
  }

  //ログイン
  static Future<Map<String, dynamic>> login(String email, String password) =>
      _authenticate('/api/login', {'email': email, 'password': password}, 200);


    /// ログイン確認
  static Future<bool> checkLogin() async {
    final saved = await AuthStore.getToken();
    final user = await AuthStore.getUser();
    if (saved == null || saved.isEmpty || user == null) return false;

    token = saved;        
    currentUser = user;   

    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/posts?limit=1'), 
        headers: {'Authorization': 'Bearer $saved'},
      ).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) return true;
      await logout(); 
      return false;
    } catch (_) {
      token = null;
      currentUser = null;
      return false; 
    }
  }

  // 変わったときに、新しいタイプのキー("mizaru" など)が入る
static final ValueNotifier<String?> typeChanged = ValueNotifier(null);

static void _checkTypeChange(http.Response res) {
  final key = res.headers['x-account-type-changed'];
  if (key != null) {
    currentUser?['accountType'] = key; // キー名は実際のJSONに合わせる
    if (currentUser != null) AuthStore.saveUser(currentUser!);
    typeChanged.value = key;
  }
}

  /// ログアウト
  static Future<void> logout() async {
    token = null;
    currentUser = null;
    await AuthStore.clear();
  }

  //新規登録
  static Future<Map<String, dynamic>> register(
          String email, String displayName, String password) =>
      _authenticate('/api/register',
          {'email': email, 'displayName': displayName, 'password': password}, 201);

   /// 投稿一覧を取得
  static Future<List<Map<String, dynamic>>> fetchPosts({bool homeOnly = false}) async {
    final uri = Uri.parse('$baseUrl/api/posts')
        .replace(queryParameters: {'homeOnly': homeOnly.toString()});
    final http.Response res;
    try {
      res = await http.get(uri, headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      });
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode == 401) {
      throw ApiException('ログインの有効期限が切れました。ログインし直してください');
    }
    if (res.statusCode != 200) {
      throw ApiException('投稿の取得に失敗しました (${res.statusCode})');
    }
    try {
      final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return (data['posts'] as List).cast<Map<String, dynamic>>();
    } catch (_) {
      throw ApiException('投稿データの読み込みに失敗しました');
    }
  }

  ///投稿を作成
  static Future<int> createPost({
    required String body,
    required String visibility,
    List<UploadFile> images = const [],
    List<UploadFile> audios = const [],
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/posts'));
    req.headers['Authorization'] = 'Bearer $token';
    req.fields['body'] = body;
    req.fields['visibility'] = visibility;
    for (final f in images) {
      req.files.add(http.MultipartFile.fromBytes('images', f.bytes, filename: f.name));
    }
    for (final f in audios) {
      req.files.add(http.MultipartFile.fromBytes('audios', f.bytes, filename: f.name));
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await req.send());
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('サーバーでエラーが起きました (${res.statusCode})');
    }
    if (res.statusCode != 201) {
      throw ApiException((data['error'] ?? '投稿に失敗しました') as String);
    }   
    debugPrint('投稿の返事: $data'); // id の形を確認する
    return int.tryParse('${data['id']}') ?? 0;
  }

   /// 投稿を削除 (DELETE /api/posts/{id})。自分の投稿だけ
  static Future<void> deletePost(int id) async {
    final http.Response res;
    try {
      res = await http.delete(
        Uri.parse('$baseUrl/api/posts/$id'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode != 200) {
      throw ApiException(_errorOf(res, '削除できませんでした'));
    }
  }

  /// 投稿の本文を編集 (POST /api/posts/{id})。自分の投稿だけ
  static Future<void> editPost(int id, String body) async {
    final http.Response res;
    try {
      res = await http.post(
        Uri.parse('$baseUrl/api/posts/$id'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
        body: {'body': body}, // フォーム形式で送る
      );
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode != 200) {
      throw ApiException(_errorOf(res, '編集できませんでした'));
    }
  }

  /// エラーの返事から、画面に出す文を取り出す
  static String _errorOf(http.Response res, String fallback) {
    try {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is Map && data['error'] != null) return data['error'].toString();
    } catch (_) {}
    return fallback;
  }


static Future<void> updatePost(int id, {
  required String body,
  String? visibility,
  List<int> removeMediaIds = const [],
  List<UploadFile> images = const [],
  List<UploadFile> audios = const [],
}) async {
  final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/posts/$id'));
  if (token != null) req.headers['Authorization'] = 'Bearer $token';
  req.fields['body'] = body;
  if (visibility != null) req.fields['visibility'] = visibility;
  req.fields['removeMediaIds'] = removeMediaIds.join(',');
  for (final f in images) {
    req.files.add(http.MultipartFile.fromBytes('images', f.bytes, filename: f.name));
  }
  for (final f in audios) {
    req.files.add(http.MultipartFile.fromBytes('audios', f.bytes, filename: f.name));
  }
  final http.Response res;
  try {
    res = await http.Response.fromStream(await req.send());
  } catch (_) {
    throw ApiException('サーバーに接続できませんでした');
  }
  if (res.statusCode != 200) throw ApiException(_errorOf(res, '編集できませんでした'));
}
  
  /// テキスト検索 (SearchServlet)  SearchMode: テキスト=1 画像=2 音声=3
  static Future<List<Map<String, dynamic>>> searchPosts(String keyword) async {
    final uri = Uri.parse('$baseUrl/SearchServlet').replace(
        queryParameters: {'SearchText': keyword, 'SearchMode': '1'});
    final http.Response res;
    try {
      res = await http.get(uri, headers: {
        if (token != null) 'Authorization': 'Bearer $token',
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

  

  /// 画像で検索(似た画像の投稿)
  static Future<List<Map<String, dynamic>>> searchByImage(UploadFile image) =>
      _searchByFile('/api/search/image', 'image', image);

  /// 音声で検索(録音した音に、音色が近い投稿)。WAV を送る
  static Future<List<Map<String, dynamic>>> searchByAudio(UploadFile audio) =>
      _searchByFile('/api/search/audio', 'audio', audio);

  static Future<List<Map<String, dynamic>>> _searchByFile(
      String path, String field, UploadFile file) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    req.headers['Authorization'] = 'Bearer $token';
    req.files.add(http.MultipartFile.fromBytes(field, file.bytes, filename: file.name));
    final http.Response res;
    try {
      res = await http.Response.fromStream(await req.send());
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
      throw ApiException(((data as Map)['error'] ?? '検索に失敗しました') as String);
    }
    return (data as List).cast<Map<String, dynamic>>();
  }

    /// 画像・音声の中身を取る(トークン付き)。contentType は音声の再生に使う
  static Future<({Uint8List bytes, String contentType})> fetchMedia(int mediaId) async {
    final http.Response res;
    try {
      res = await http.get(
        Uri.parse('$baseUrl/api/media/$mediaId'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode == 403) throw ApiException('このアカウントでは見られません');
    if (res.statusCode != 200) throw ApiException('読み込めませんでした (${res.statusCode})');
    return (bytes: res.bodyBytes, contentType: res.headers['content-type'] ?? '');
  }

  /// 履歴を取得 (/api/history)  mode: 閲覧=1 いいね=2 ブックマーク=3
  static Future<List<Map<String, dynamic>>> fetchHistory({
    required int userId, // もう使わないが、呼び出し側を変えなくて済むよう残す
    required int mode,
  }) async {
    final uri = Uri.parse('$baseUrl/api/history?HistoryMode=$mode');

    final http.Response res;
    try {
      res = await http.get(uri, headers: {
        if (token != null) 'Authorization': 'Bearer $token',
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
          ((data as Map)['error'] ?? '履歴の取得に失敗しました') as String);
    }

    // {"posts":[...]} の形で返ってくる
    return ((data as Map)['posts'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  /// コメント一覧(古い順)
  static Future<List<Map<String, dynamic>>> fetchComments(int postId) async {
    final http.Response res;
    try {
      res = await http.get(
        Uri.parse('$baseUrl/api/comment?Post_id=$postId'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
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
          ((data as Map)['error'] ?? 'コメントの読み込みに失敗しました') as String);
    }
    return (data as List).cast<Map<String, dynamic>>();
  }

  /// コメントを投稿(user_id はサーバーがトークンから決める)
  static Future<void> postComment(int postId, String body,
    {List<UploadFile> images = const [], List<UploadFile> audios = const []}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/comment'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['Post_id'] = '$postId';
      req.fields['body'] = body;
      for (final f in images) {
        req.files.add(http.MultipartFile.fromBytes('images', f.bytes, filename: f.name));
      }
      for (final f in audios) {
        req.files.add(http.MultipartFile.fromBytes('audios', f.bytes, filename: f.name));
      }
      final http.Response res;
      try {
        res = await http.Response.fromStream(await req.send());
      } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode != 201) throw ApiException(_errorOf(res, 'コメントを送れませんでした'));
}

//いいねの登録
static Future<({bool liked, int likeCount})> setLike(int postId, bool liked) async {
  final http.Response res;
  try {
    res = await http.post(
      Uri.parse('$baseUrl/api/like'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
      body: {'postId': '$postId', 'liked': '$liked'},
    );
  } catch (_) {
    throw ApiException('サーバーに接続できませんでした');
  }
  if (res.statusCode != 200) throw ApiException(_errorOf(res, 'いいねできませんでした'));
  final data = jsonDecode(utf8.decode(res.bodyBytes));
  return (liked: data['liked'] == true, likeCount: (data['likeCount'] as num).toInt());
}
  //フォローをする
  static Future<({bool followed, int followerCount})> setFollow(int userId, bool following) async {
    final http.Response res;
    try {
      res = await http.post(
        Uri.parse('$baseUrl/api/follow'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
        body: {'userId': '$userId', 'following': '$following'},
      );
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode != 200) throw ApiException(_errorOf(res, 'フォローを変更できませんでした'));
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return (followed: data['followed'] == true, followerCount: (data['followerCount'] as num).toInt());
  }
  


  /// 投稿一覧を1ページ分取得。before より古い投稿を limit 件(hasMore は、続きがあるか)
  static Future<({List<Map<String, dynamic>> posts, bool hasMore})> fetchPostsPage({
    bool homeOnly = false,
    int before = 0,
    int limit = 20,
  }) async {
    final uri = Uri.parse('$baseUrl/api/posts').replace(queryParameters: {
      'homeOnly': homeOnly.toString(),
      'limit': '$limit',
      if (before > 0) 'before': '$before',
    });
    final http.Response res;
    try {
      res = await http.get(uri, headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      });
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode == 401) {
      throw ApiException('ログインの有効期限が切れました。ログインし直してください');
    }
    if (res.statusCode != 200) {
      throw ApiException('投稿の取得に失敗しました (${res.statusCode})');
    }
    try {
      final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
      return (
        posts: (data['posts'] as List).cast<Map<String, dynamic>>(),
        hasMore: data['hasMore'] == true,
      );
    } catch (_) {
      throw ApiException('投稿データの読み込みに失敗しました');
    }
  }
  /// 投稿を1件取得 (GET /api/posts/{id})
  static Future<Map<String, dynamic>> fetchPost(int id) async {
    final http.Response res;
    try {
      res = await http.get(
        Uri.parse('$baseUrl/api/posts/$id'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
    } catch (_) {
      throw ApiException('サーバーに接続できませんでした');
    }
    if (res.statusCode == 404) throw ApiException('投稿が見つかりません');
    if (res.statusCode != 200) throw ApiException('投稿を取得できませんでした (${res.statusCode})');
    try {
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('投稿データの読み込みに失敗しました');
    }
  }
  
   /// ユーザーのプロフィールと投稿一覧 (GET /api/mypage/{id})
  static Future<Map<String, dynamic>> fetchProfile(int userId) async {
    final http.Response res;
    try {
      res = await http.get(
        Uri.parse('$baseUrl/api/mypage/$userId'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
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
          ((data as Map)['error'] ?? 'プロフィールを読み込めませんでした') as String);
    }
    return data as Map<String, dynamic>;
  }



    /// プロフィールを保存 (POST /api/mypage)。アイコンがあるときだけ multipart で送る
 static Future<Map<String, dynamic>> updateProfile({
  required String name,
  required String bio,
  DateTime? birthday, 
  Uint8List? iconBytes,
  String? iconName,
  Uint8List? backgroundBytes,
  String? backgroundName,
}) async {
  final http.Response res;
  try {
    final hasIcon = iconBytes != null;
    final hasBackground = backgroundBytes != null;


    if (iconBytes == null && backgroundBytes == null) {
      // 文字だけ:フォーム形式
      res = await http.post(
        Uri.parse('$baseUrl/api/mypage'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
        body: {
          'displayName': name,
          'bio': bio,
          if (birthday != null) 'birthday': birthday.toIso8601String(), // ✅ 追加
        },
      );
    } else {
      // アイコン付き:multipart
      final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/mypage'));
      req.headers['Authorization'] = 'Bearer $token';
      req.fields['displayName'] = name;
      req.fields['bio'] = bio;
      if (birthday != null) { // ✅ 追加
        req.fields['birthday'] = birthday.toIso8601String();
      }
      // ✅ アイコン画像
      if (hasIcon) {
        req.files.add(http.MultipartFile.fromBytes(
          'icon', 
          iconBytes!,
          filename: iconName ?? 'icon.png'
        ));
      }
      
      // ✅ 背景画像を追加
      if (hasBackground) {
        req.files.add(http.MultipartFile.fromBytes(
          'background', 
          backgroundBytes!,
          filename: backgroundName ?? 'background.jpg'
        ));
      }
      res = await http.Response.fromStream(await req.send());
    }
  } catch (_) {
    throw ApiException('サーバーに接続できませんでした');
  }
  final Map<String, dynamic> data;
  try {
    data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  } catch (_) {
    throw ApiException('サーバーでエラーが起きました (${res.statusCode})');
  }
  if (res.statusCode != 200) {
    throw ApiException((data['error'] ?? '保存に失敗しました') as String);
  }
  currentUser = data['user'] as Map<String, dynamic>;
  await AuthStore.saveUser(currentUser!);
  return currentUser!;
}
  // パスワード再設定メールを送る
static Future<void> sendResetMail(String email) async {
  final res = await http.post(
    Uri.parse('$baseUrl/api/password'),
    body: {'email': email},
  );
  print('status=${res.statusCode} body=${res.body}');   // ← 確認用
  if (res.statusCode != 200) {
    throw ApiException('メールの送信に失敗しました (${res.statusCode})');
  }
}
}