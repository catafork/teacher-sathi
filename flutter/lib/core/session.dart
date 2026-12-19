import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api.dart';

/// Where the school's dashboard runs. Set at build time with
/// --dart-define=SERVER_URL=https://..., and changeable in Settings.
const defaultServerUrl =
    String.fromEnvironment('SERVER_URL', defaultValue: 'http://localhost:3000');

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
  String get serverUrl => _prefs.getString('serverUrl') ?? defaultServerUrl;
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
    return Session(prefs, secure, token);
  }

  Api api() => Api(serverUrl, token: token);

  /// Returns true when a different teacher logged in, so this phone's data must go.
  Future<bool> loggedInAs(({String token, String name, String email}) r) async {
    final changed = email.isNotEmpty && email.toLowerCase() != r.email.toLowerCase();
    await _secure.write(key: 'token', value: r.token);
    await _prefs.setString('email', r.email);
    await _prefs.setString('name', r.name);
    token = r.token;
    notifyListeners();
    return changed;
  }

  /// The server no longer accepts the token. Work on the phone stays; the
  /// teacher logs in again with the same email.
  Future<void> expired() async {
    token = null;
    await _secure.delete(key: 'token');
    notifyListeners();
  }

  Future<void> loggedOut() async {
    token = null;
    await _secure.delete(key: 'token');
    await _prefs.remove('email');
    await _prefs.remove('name');
    notifyListeners();
  }

  Future<void> setServerUrl(String url) async {
    await _prefs.setString('serverUrl', url.trim());
    notifyListeners();
  }

  Future<void> guideSeen() async {
    await _prefs.setBool('seenGuide', true);
    notifyListeners();
  }
}

/// Overridden in main() once loaded.
final sessionProvider = ChangeNotifierProvider<Session>((ref) => throw UnimplementedError());

final apiProvider = Provider<Api>((ref) => ref.watch(sessionProvider).api());
