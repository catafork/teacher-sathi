import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// The school's server said no; [message] is written to be shown as it is.
class ApiException implements Exception {
  const ApiException(this.status, this.message);
  final int status;
  final String message;
  bool get loggedOut => status == 401;
  @override
  String toString() => message;
}

/// The server could not be reached: no internet, or the server is down.
class OfflineException implements Exception {
  const OfflineException();
  @override
  String toString() => 'No connection to the school server. Your work is saved on this phone '
      'and is sent when the phone is online.';
}

/// Talks to /api/app on the school's dashboard server.
class Api {
  Api(this.baseUrl, {this.token, http.Client? client}) : _client = client ?? http.Client();
  final String baseUrl;
  final String? token;
  final http.Client _client;
  static const _timeout = Duration(seconds: 30);

  Uri _uri(String path) => Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/api/app$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<http.Response> _send(Future<http.Response> Function() call, {Duration timeout = _timeout}) async {
    final http.Response r;
    try {
      r = await call().timeout(timeout);
    } on SocketException {
      throw const OfflineException();
    } on TimeoutException {
      throw const OfflineException();
    } on http.ClientException {
      throw const OfflineException();
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    String message;
    try {
      message = (jsonDecode(r.body) as Map)['error'] as String;
    } catch (_) {
      message = 'The school server had a problem (${r.statusCode}). Try again later.';
    }
    throw ApiException(r.statusCode, message);
  }

  Future<Map<String, dynamic>> _json(http.Response r) async =>
      jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;

  Future<void> requestCode(String email) =>
      _send(() => _client.post(_uri('/login/code'), headers: _headers, body: jsonEncode({'email': email})));

  /// Returns the session token and the teacher's name.
  Future<({String token, String name, String email})> login(String email, String code) async {
    final r = await _json(await _send(() => _client.post(_uri('/login'),
        headers: _headers, body: jsonEncode({'email': email, 'code': code}))));
    final t = r['teacher'] as Map<String, dynamic>;
    return (token: r['token'] as String, name: t['name'] as String, email: t['email'] as String);
  }

  Future<void> logout() => _send(() => _client.post(_uri('/logout'), headers: _headers));

  Future<Map<String, dynamic>> sync(Map<String, Object?> changes) async => _json(
      await _send(() => _client.post(_uri('/sync'), headers: _headers, body: jsonEncode(changes))));

  /// The school server reads a scanned sheet (images as JPEG bytes).
  Future<Map<String, dynamic>> read({
    required int classId,
    required double fullMarks,
    Uint8List? page,
    Uint8List? marks,
    Uint8List? roll,
    Uint8List? name,
  }) async =>
      _json(await _send(() => _client.post(_uri('/read'),
          headers: _headers,
          body: jsonEncode({
            'classId': classId,
            'fullMarks': fullMarks,
            if (page != null) 'page': base64Encode(page),
            if (marks != null) 'marks': base64Encode(marks),
            if (roll != null) 'roll': base64Encode(roll),
            if (name != null) 'name': base64Encode(name),
          })),
          // the server may read twice and retry when busy
          timeout: const Duration(seconds: 60)));

  Future<Uint8List> templatePhoto(int classId) async =>
      (await _send(() => _client.get(_uri('/classes/$classId/template'), headers: _headers))).bodyBytes;

  /// Returns the server's time for the setup and who it names as having made it.
  Future<({DateTime updatedAt, String by})> putTemplate(
      int classId, Uint8List photo, Map<String, String> boxes) async {
    final r = await _json(await _send(() => _client.put(_uri('/classes/$classId/template'),
        headers: _headers, body: jsonEncode({'photo': base64Encode(photo), ...boxes}))));
    return (
      updatedAt: DateTime.fromMillisecondsSinceEpoch((r['updatedAt'] as num).toInt()),
      by: r['by'] as String? ?? '',
    );
  }
}
