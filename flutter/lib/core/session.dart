import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api.dart';

const _hostedDashboard = 'https://www.teachersathi.xyz';

/// A saved school takes precedence over the build's dashboard address.
const defaultServerUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: _hostedDashboard,
);

String? dashboardUrl(String input) {
  final origin = _dashboardOrigin(input);
  // The apex returns 308 for POSTs. Use the known destination before sending
  // an email, code or marks. Other schools keep their own origin.
  if (origin == 'https://teachersathi.xyz' ||
      origin == 'http://teachersathi.xyz' ||
      origin == 'http://www.teachersathi.xyz') {
    return _hostedDashboard;
  }
  return origin;
}

String? _dashboardOrigin(String input) {
  final uri = Uri.tryParse(input.trim());
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.port <= 0 ||
      uri.port > 65535 ||
      uri.host.contains('%') ||
      (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http'))) {
    return null;
  }
  final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
  if (path.isNotEmpty && path != '/api/app') return null;
  return uri.origin;
}

/// Who is logged in on this phone. The token lives in Android's encrypted
/// storage; name and email in preferences. A ChangeNotifier so the router can
/// send the teacher to the login screen the moment it changes.
class Session extends ChangeNotifier {
  Session(this._prefs, this._secure, this.token);
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  /// Null when nobody is logged in, or the server asked for a new login.
  String? token;

  String get email => _prefs.getString('email') ?? '';
  String get name => _prefs.getString('name') ?? '';
  String get serverUrl =>
      dashboardUrl(_prefs.getString('serverUrl') ?? defaultServerUrl) ?? '';
  String get dataServer => _prefs.getString('dataServer') ?? serverUrl;
  bool changesOwner(String nextEmail) =>
      email.isNotEmpty &&
      (email.toLowerCase() != nextEmail.toLowerCase() ||
          dashboardUrl(dataServer) != serverUrl);
  bool get loggedIn => token != null;
  bool get seenGuide => _prefs.getBool('seenGuide') ?? false;

  static Future<Session> load(SharedPreferences prefs) async {
    const secure = FlutterSecureStorage();
    String? token;
    try {
      token = await secure.read(key: 'token');
    } catch (_) {
      token = null; // storage reset (e.g. app data restored): log in again
    }
    final session = Session(prefs, secure, token);
    // Older versions didn't persist the host when using the build default.
    // Never forward a token to a newly configured default after an upgrade.
    if (session.email.isNotEmpty && !prefs.containsKey('dataServer')) {
      final previous = prefs.getString('serverUrl') ?? 'http://localhost:3000';
      await prefs.setString(
        'dataServer',
        _dashboardOrigin(previous) ?? previous,
      );
    }
    // An alias keeps the same teacher's offline data, but a token must only
    // ever go to the exact origin that issued it.
    if (session.serverUrl.isEmpty ||
        session.email.isEmpty ||
        session.dataServer != session.serverUrl) {
      session.token = null;
    }
    return session;
  }

  Api? _api;
  Api api() {
    if (serverUrl.isEmpty) {
      throw const ApiException(0, 'Set the school server address first.');
    }
    return _api ??= Api(serverUrl, token: token);
  }

  void _resetClient() {
    _api?.close();
    _api = null;
  }

  Future<void> loggedInAs(
    ({String token, String name, String email}) r, {
    required Future<void> Function() clearLocalData,
  }) async {
    if (changesOwner(r.email)) {
      await clearLocalData();
      await _prefs.remove('lastSynced');
    }
    await _prefs.setString('dataServer', serverUrl);
    await _prefs.setString('email', r.email);
    await _prefs.setString('name', r.name);
    await _secure.write(key: 'token', value: r.token);
    _resetClient();
    token = r.token;
    notifyListeners();
  }

  /// The server no longer accepts the token. Work on the phone stays; the
  /// teacher logs in again with the same email.
  Future<void> expired() async {
    token = null;
    _resetClient();
    await _secure.delete(key: 'token');
    notifyListeners();
  }

  Future<void> loggedOut({
    required Future<void> Function() clearLocalData,
  }) async {
    if (!loggedIn) return;
    final client = api();
    token = null;
    _api = null;
    // Stop accepting responses immediately, even if the school is offline.
    final remote = client
        .logout()
        .catchError((_) {})
        .whenComplete(client.close);
    await _secure.delete(key: 'token');
    await clearLocalData();
    await _prefs.remove('lastSynced');
    await _prefs.remove('dataServer');
    await _prefs.remove('email');
    await _prefs.remove('name');
    notifyListeners();
    await remote;
  }

  Future<void> setServerUrl(String url) async {
    final next = dashboardUrl(url);
    if (next == null || loggedIn) {
      throw StateError('Invalid school server change');
    }
    if (email.isNotEmpty && !_prefs.containsKey('dataServer')) {
      await _prefs.setString('dataServer', serverUrl);
    }
    _resetClient();
    await _prefs.setString('serverUrl', next);
    notifyListeners();
  }

  Future<void> guideSeen() async {
    await _prefs.setBool('seenGuide', true);
    notifyListeners();
  }

  @override
  void dispose() {
    _resetClient();
    super.dispose();
  }
}

/// Overridden in main() once loaded.
final sessionProvider = ChangeNotifierProvider<Session>(
  (ref) => throw UnimplementedError(),
);

final apiProvider = Provider<Api>((ref) => ref.watch(sessionProvider).api());
