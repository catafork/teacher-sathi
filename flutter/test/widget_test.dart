import 'dart:async';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teacher_sathi/core/settings.dart';
import 'package:teacher_sathi/core/session.dart';
import 'package:teacher_sathi/data/database.dart';
import 'package:teacher_sathi/data/sync_store.dart';
import 'package:teacher_sathi/main.dart';
import 'package:teacher_sathi/services/api.dart';
import 'package:teacher_sathi/services/sync_service.dart';
import 'package:teacher_sathi/services/matcher.dart';
import 'package:teacher_sathi/services/decode.dart';
import 'package:teacher_sathi/features/scan/scan_controller.dart';

final snapshot = <String, dynamic>{
  'classes': [
    {
      'id': 1,
      'name': 'Class 1',
      'subjects': ['Math'],
      'students': [
        {'id': 1, 'name': 'Student', 'rollNo': 1, 'roll': '1'},
      ],
    },
  ],
  'exams': [
    {
      'id': 'test',
      'classId': 1,
      'subject': 'Math',
      'title': 'Final',
      'fullMarks': 20,
      'updatedAt': 1700000000000,
    },
  ],
  'marks': [],
};

// In-memory API for observing the login flow and delivering delayed responses.
class SlowApi extends Api {
  SlowApi() : super('https://example.invalid');
  final started = Completer<void>();
  final requests = <Map<String, Object?>>[];
  @override
  Future<void> requestCode(String email) async {}
  @override
  Future<void> logout() async {}
  @override
  Future<({String token, String name, String email})> login(
    String email,
    String code,
  ) async => (token: 'new', name: 'Teacher', email: email);

  final request = Completer<Map<String, dynamic>>();
  @override
  Future<Map<String, dynamic>> sync(Map<String, Object?> changes) {
    requests.add(changes);
    if (!started.isCompleted) started.complete();
    return request.future;
  }
}

class SchoolSession extends Session {
  SchoolSession(SharedPreferences p)
    : super(p, const FlutterSecureStorage(), 'mock');
  final slow = SlowApi();
  @override
  Api api() => slow;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late AppDatabase db;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'email': 'teacher@example.invalid',
      'serverUrl': 'https://first.invalid',
    });
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    await db.applySnapshot(snapshot, await db.pendingChanges());
  });
  tearDown(() => db.close());
  test('the hosted default never inherits a local session or its marks', () async {
    await prefs.remove('serverUrl');
    await prefs.setString('dataServer', 'http://127.0.0.1:3000');
    FlutterSecureStorage.setMockInitialValues({'token': 'local-only'});
    final session = await Session.load(prefs);
    addTearDown(session.dispose);
    expect(session.serverUrl, 'https://www.teachersathi.xyz');
    expect(session.loggedIn, isFalse);
    expect(session.changesOwner(session.email), isTrue);
    expect(session.dataServer, 'http://127.0.0.1:3000');
  });

  test('the hosted alias preserves marks without forwarding a token', () async {
    await prefs.setString('serverUrl', 'https://teachersathi.xyz/');
    await prefs.setString('dataServer', 'https://teachersathi.xyz');
    FlutterSecureStorage.setMockInitialValues({'token': 'apex-only'});
    final session = await Session.load(prefs);
    addTearDown(session.dispose);
    expect(session.api().baseUrl, 'https://www.teachersathi.xyz');
    expect(session.api().token, isNull);
    expect(session.changesOwner(session.email), isFalse);
    expect(session.changesOwner('other@example.invalid'), isTrue);
    await session.loggedInAs(
      (token: 'fresh', name: 'Teacher', email: session.email),
      clearLocalData: () async => fail('Same school should retain local data'),
    );
    expect(session.dataServer, 'https://www.teachersathi.xyz');
    expect(session.api().token, 'fresh');
  });

  test('a 401 expires the session and keeps offline marks for the same teacher', () async {
    final session = SchoolSession(prefs);
    await db.setMark(examId: 1, studentId: 1, obtained: 14.5);
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      sessionProvider.overrideWith((_) => session),
      dbProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    final controller = container.read(syncProvider.notifier);
    await session.slow.started.future.timeout(const Duration(seconds: 2));
    final running = controller.sync();
    session.slow.request.completeError(const ApiException(401, 'Please log in again.'));
    await running;
    expect(session.loggedIn, isFalse);
    expect(session.changesOwner('Teacher@example.invalid'), isFalse);
    expect((await db.markOf(1, 1))?.obtained, 14.5);
    expect(await db.watchPending().first, 1);
  });

  testWidgets('login renders with correct session and providers', (
    tester,
  ) async {
    final session = await Session.load(prefs);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith((_) => session),
          dbProvider.overrideWithValue(db),
        ],
        child: TeacherSathiApp(session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Teacher Sathi'), findsOneWidget);
    expect(find.text('Email me a code'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
  testWidgets(
    'login after a server change does not upload the prior school marks',
    (tester) async {
      final session = SchoolSession(prefs);
      await db.setMark(examId: 1, studentId: 1, obtained: 12);
      await session.expired();
      await session.setServerUrl('https://second.invalid');
      session.slow.request.complete(snapshot);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prefsProvider.overrideWithValue(prefs),
            sessionProvider.overrideWith((_) => session),
            dbProvider.overrideWithValue(db),
          ],
          child: TeacherSathiApp(session),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Email me a code'));
      await tester.pumpAndSettle();
      expect(find.text('Switch school or teacher?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      final showGuide = find
          .text('How Teacher Sathi works')
          .evaluate()
          .isNotEmpty;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
      expect(showGuide, isTrue);
      expect(session.slow.requests, isNotEmpty);
      expect(session.slow.requests.first['marks'], isEmpty);
    },
  );
  test('a sync response arriving after logout should not restore the previous roster', () async {
    final session = SchoolSession(prefs);
    final c = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith((_) => session),
        dbProvider.overrideWithValue(db),
      ],
    );
    addTearDown(c.dispose);
    final controller = c.read(syncProvider.notifier);
    await session.slow.started.future.timeout(const Duration(seconds: 2));
    final running = controller.sync();
    await session.loggedOut(clearLocalData: db.wipe);
    session.slow.request.complete(snapshot);
    await running;
    expect(await db.getClass(1), isNull);
  });
  test('confirmation should not allow 26 out of 20', () async {
    final c = ProviderContainer(overrides: [dbProvider.overrideWithValue(db)]);
    addTearDown(c.dispose);
    DigitToken digit(int n) =>
        DigitToken(List<double>.generate(10, (i) => i == n ? 1 : 0));
    final r = decode([digit(2), digit(6)], [], fullMarks: 20);
    final row = await db.saveScanEntry(
      examId: 1,
      studentId: 1,
      obtained: r.obtained,
      flags: r.flags,
      confidence: r.confidence,
    );
    final o = ScanOutcome(
      ScanKind.flagged,
      student: const StudentRef(1, 1, 'Student'),
      marks: r.obtained,
      fullMarks: 20,
      flags: r.flags,
      entryId: row.entryId,
    );
    expect(o.complete, isFalse);
    await expectLater(c.read(scannerProvider(1)).confirm(o), throwsStateError);
    final result = (await db.markOf(1, 1))!;
    expect(result.status, MarkStatus.flagged);
    expect(result.obtained, isNull);
  });
}
