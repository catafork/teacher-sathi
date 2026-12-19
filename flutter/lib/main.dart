// Temporary offline preview. The complete Teacher Sathi entry point replaces it at step 12.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'features/guide/guide_screen.dart';

import 'package:drift/native.dart';

import 'core/settings.dart';
import 'data/database.dart';
import 'data/sync_store.dart';
import 'features/classes/home_screen.dart';
import 'features/classes/class_screen.dart';
import 'features/classes/exam_screen.dart';
import 'features/register/register_screen.dart';

Future<AppDatabase> previewDatabase() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.applySnapshot({
    'classes': [
      {
        'id': 1,
        'name': 'Grade 6',
        'section': 'A',
        'subjects': ['Maths'],
        'students': [
          {'id': 101, 'rollNo': 12, 'roll': '012', 'name': 'Mira Rai'},
          {'id': 102, 'rollNo': 13, 'roll': '013', 'name': 'Arun Das'},
        ],
      },
    ],
    'exams': [],
    'marks': [],
  }, await db.pendingChanges());
  await db.addExam(1, 'Maths', 'Quiz', 20);
  return db;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setPrefix('sathiPreview.');
  final prefs = await SharedPreferences.getInstance();
  final session = Session(prefs, const FlutterSecureStorage(), null);
  final db = await previewDatabase();
  int id(GoRouterState s) => int.parse(s.pathParameters['id']!);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/guide', builder: (_, _) => const GuideScreen()),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Settings opens in step 12')),
        ),
      ),
      GoRoute(path: '/class/:id', builder: (_, s) => ClassScreen(id(s))),
      GoRoute(
        path: '/class/:id/register',
        builder: (_, s) => RegisterScreen(id(s)),
      ),
      GoRoute(path: '/exam/:id', builder: (_, s) => ExamScreen(id(s))),
      GoRoute(
        path: '/class/:id/template',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Template opens in step 8')),
        ),
      ),
      GoRoute(
        path: '/exam/:id/scan',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Scan opens in step 9')),
        ),
      ),
      GoRoute(
        path: '/exam/:id/review',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Review opens in step 10')),
        ),
      ),
      GoRoute(
        path: '/exam/:id/export',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Export opens in step 11')),
        ),
      ),
    ],
  );
  runApp(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith((_) => session),
        dbProvider.overrideWithValue(db),
        prefsProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp.router(
        title: 'Teacher Sathi',
        theme: buildTheme(),
        routerConfig: router,
      ),
    ),
  );
}
