// Temporary offline preview. The complete Teacher Sathi entry point replaces it at step 12.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'features/guide/guide_screen.dart';
import 'core/widgets.dart';

import 'package:drift/native.dart';

import 'core/settings.dart';
import 'data/database.dart';
import 'data/sync_store.dart';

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
  final roster = await db.getStudents(1);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/guide', builder: (_, _) => const GuideScreen()),
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: const Text('Teacher Sathi')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ActionCard(
                icon: Icons.help_outline,
                title: 'How the app works',
                detail: 'Open the four-step guide',
                onTap: () => context.push('/guide'),
              ),
              const ListTile(title: Text('Grade 6 A')),
              for (final student in roster)
                ListTile(
                  leading: Text(student.rollLabel),
                  title: Text(student.name),
                ),
            ],
          ),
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
