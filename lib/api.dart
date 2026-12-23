// API client: <apiUrl>?r=<route> with the X-App-Key header. Every answer is also saved on the phone.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'core.dart';

class ApiError implements Exception {
  ApiError(this.message, {this.refused = false});
  final String message;

  /// The server answered and said no: do not hide that behind saved data.
  final bool refused;
  @override
  String toString() => message;
}

class Api {
  static http.Client client = http.Client();
  static final _memory = <String, Object?>{};
  static Directory? _dir;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      _dir = Directory('${(await getApplicationCacheDirectory()).path}/ofa-api');
      await _dir!.create(recursive: true);
      final files = _dir!.listSync().whereType<File>().toList();
      if (files.length > 250) {
        files.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
        for (final f in files.take(100)) {
          f.deleteSync();
        }
      }
    } catch (_) {
      _dir = null; // the app still works, only without saved data
    }
  }

  static Uri _uri(String route, Map<String, String> params) => Uri.parse(Config.apiUrl).replace(queryParameters: {
        'r': route,
        for (final e in params.entries)
          if (e.value.isNotEmpty) e.key: e.value,
      });
  static File? _file(String key) => _dir == null ? null : File('${_dir!.path}/${base64Url.encode(utf8.encode(key)).replaceAll('=', '')}.json');

  static Future<Object?> _send(Uri uri, {Json? body}) async {
    final headers = {
      'X-App-Key': Config.appKey,
      'X-Device-Id': app.deviceId,
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    final res = await (body == null ? client.get(uri, headers: headers) : client.post(uri, headers: headers, body: jsonEncode(body))).timeout(const Duration(seconds: 15));
    Object? json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw ApiError('HTTP ${res.statusCode}');
    }
    final ok = json is Map && json['ok'] == true && res.statusCode < 300;
    if (!ok) {
      final text = json is Map ? str(asMap(json['data'])['error']) : '';
      throw ApiError(text.isEmpty ? 'HTTP ${res.statusCode}' : text, refused: res.statusCode < 500);
    }
    return json['data'];
  }

  /// The saved copy, or null. Used to show a page at once.
  static Object? peek(String route, [Map<String, String> params = const {}]) {
    final key = _uri(route, params).query;
    if (_memory.containsKey(key)) return _memory[key];
    try {
      final f = _file(key);
      if (f == null || !f.existsSync()) return null;
      return _memory[key] = jsonDecode(f.readAsStringSync());
    } catch (_) {
      return null;
    }
  }

  static Future<Object?> get(String route, [Map<String, String> params = const {}]) async {
    final uri = _uri(route, params), key = uri.query;
    try {
      final data = await _send(uri);
      _memory[key] = data;
      app.setOffline(false);
      _file(key)?.writeAsString(jsonEncode(data)).ignore();
      return data;
    } catch (e) {
      final saved = e is ApiError && e.refused ? null : peek(route, params);
      if (saved == null) rethrow;
      app.setOffline(true);
      return saved;
    }
  }

  static Future<Object?> post(String route, Json body) => _send(_uri(route, const {}), body: body);
}
