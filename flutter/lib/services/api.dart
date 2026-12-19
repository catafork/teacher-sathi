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
  String toString() =>
      'No connection to the school server. Your work is saved on this phone '
      'and is sent when the phone is online.';
}

/// Talks to /api/app on the school's dashboard server.
class Api {
  Api(this.baseUrl, {this.token, http.Client? client})
    : _client = client ?? http.Client();
  final String baseUrl;
  final String? token;
  final http.Client _client;
  static const _timeout = Duration(seconds: 30);

  void close() => _client.close();

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/api/app$path');

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _send(
    Future<http.Response> Function() call, {
    Duration timeout = _timeout,
  }) async {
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
    if (r.statusCode == 307 || r.statusCode == 308) {
      throw ApiException(
        r.statusCode,
        'The school server redirected this request. Check the school server '
        'address and use the final dashboard URL.',
      );
    }
    String message;
    try {
      message =
          (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['error'] as String;
    } catch (_) {
      message =
          'The school server had a problem (${r.statusCode}). Try again later.';
    }
    throw ApiException(r.statusCode, message);
  }

  Map<String, dynamic> _json(http.Response r) {
    try {
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      if (data is Map<String, dynamic>) return data;
    } on FormatException {
      // A URL pointing at a web page often returns HTML with status 200.
    }
    throw const ApiException(
      502,
      'Unexpected response. Check the school server address.',
    );
  }

  Future<void> requestCode(String email) async {
    final r = _json(
      await _send(
        () => _client.post(
          _uri('/login/code'),
          headers: _headers,
          body: jsonEncode({'email': email}),
        ),
      ),
    );
    if (r['sent'] != true) {
      throw const ApiException(
        502,
        'The school server did not confirm sending a code.',
      );
    }
  }

  /// Returns the session token and the teacher's name.
  Future<({String token, String name, String email})> login(
    String email,
    String code,
  ) async {
    final r = _json(
      await _send(
        () => _client.post(
          _uri('/login'),
          headers: _headers,
          body: jsonEncode({'email': email, 'code': code}),
        ),
      ),
    );
    final t = r['teacher'] as Map<String, dynamic>;
    return (
      token: r['token'] as String,
      name: t['name'] as String,
      email: t['email'] as String,
    );
  }

  Future<void> logout() =>
      _send(() => _client.post(_uri('/logout'), headers: _headers));

  Future<Map<String, dynamic>> sync(Map<String, Object?> changes) async {
    final uri = _uri('/sync');
    final lists = <String, List>{
      for (final key in ['exams', 'deletedExams', 'marks'])
        if (changes[key] case final List rows when rows.isNotEmpty) key: rows,
    };
    if (lists.isEmpty) {
      return _json(await _send(() => _client.get(uri, headers: _headers)));
    }
    Future<Map<String, dynamic>> push(Map<String, Object?> body) async => _json(
      await _send(
        () => _client.post(uri, headers: _headers, body: jsonEncode(body)),
      ),
    );

    // parsePush limits each list to 5000. Upload all exams before their marks.
    const limit = 5000;
    if (lists.values.every((rows) => rows.length <= limit)) {
      return push(changes);
    }
    final rejected = <dynamic>[];
    late Map<String, dynamic> snapshot;
    for (final entry in lists.entries) {
      for (var i = 0; i < entry.value.length; i += limit) {
        snapshot = await push({
          entry.key: entry.value.skip(i).take(limit).toList(),
        });
        rejected.addAll(snapshot['rejected'] as List? ?? const []);
      }
    }
    return {...snapshot, 'rejected': rejected};
  }

  /// The school server reads a scanned sheet (images as JPEG bytes).
  Future<Map<String, dynamic>> read({
    required int classId,
    required double fullMarks,
    Uint8List? page,
    Uint8List? marks,
    Uint8List? roll,
    Uint8List? name,
  }) async => _json(
    await _send(
      () => _client.post(
        _uri('/read'),
        headers: _headers,
        body: jsonEncode({
          'classId': classId,
          'fullMarks': fullMarks,
          if (page != null) 'page': base64Encode(page),
          if (marks != null) 'marks': base64Encode(marks),
          if (roll != null) 'roll': base64Encode(roll),
          if (name != null) 'name': base64Encode(name),
        }),
      ),
      // the server may read twice and retry when busy
      timeout: const Duration(seconds: 120),
    ),
  );

  Future<Uint8List> templatePhoto(int classId) async => (await _send(
    () => _client.get(_uri('/classes/$classId/template'), headers: _headers),
  )).bodyBytes;

  /// Returns the server's time for the setup and who it names as having made it.
  Future<({DateTime updatedAt, String by})> putTemplate(
    int classId,
    Uint8List photo,
    Map<String, String> boxes,
  ) async {
    final r = _json(
      await _send(
        () => _client.put(
          _uri('/classes/$classId/template'),
          headers: _headers,
          body: jsonEncode({'photo': base64Encode(photo), ...boxes}),
        ),
      ),
    );
    return (
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (r['updatedAt'] as num).toInt(),
      ),
      by: r['by'] as String? ?? '',
    );
  }
}
