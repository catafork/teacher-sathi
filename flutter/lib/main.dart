import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/session.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'features/classes/class_screen.dart';
import 'features/classes/exam_screen.dart';
import 'features/classes/home_screen.dart';
import 'features/export/export_screen.dart';
import 'features/guide/guide_screen.dart';
import 'features/login/login_screen.dart';
import 'features/register/register_screen.dart';
import 'features/review/review_screen.dart';
import 'features/scan/scan_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/template/template_screen.dart';
import 'services/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final session = await Session.load(prefs);
  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      sessionProvider.overrideWith((_) => session),
    ],
    child: TeacherSathiApp(session),
  ));
}

/// Nobody logged in: the login screen. Just logged in for the first time: the guide.
GoRouter buildRouter(Session session) {
  int id(GoRouterState s) => int.parse(s.pathParameters['id']!);
  return GoRouter(
      refreshListenable: session,
      redirect: (_, state) {
        final at = state.matchedLocation;
        if (!session.loggedIn) return at == '/login' ? null : '/login';
        if (at == '/login') return session.seenGuide ? '/' : '/guide';
        return null;
      },
      routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/guide', builder: (_, _) => const GuideScreen()),
    GoRoute(path: '/', builder: (_, _) => const HomeScreen(), routes: [
      GoRoute(path: 'settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
          path: 'class/:id',
          builder: (_, s) => ClassScreen(id(s)),
          routes: [
            GoRoute(path: 'register', builder: (_, s) => RegisterScreen(id(s))),
            GoRoute(path: 'template', builder: (_, s) => TemplateScreen(id(s))),
          ]),
      GoRoute(
          path: 'exam/:id',
          builder: (_, s) => ExamScreen(id(s)),
          routes: [
            GoRoute(path: 'scan', builder: (_, s) => ScanScreen(id(s))),
            GoRoute(path: 'review', builder: (_, s) => ReviewScreen(id(s))),
            GoRoute(path: 'export', builder: (_, s) => ExportScreen(id(s))),
          ]),
    ]),
  ]);
}

class TeacherSathiApp extends ConsumerStatefulWidget {
  const TeacherSathiApp(this.session, {super.key});
  final Session session;
  @override
  ConsumerState<TeacherSathiApp> createState() => _TeacherSathiAppState();
}

class _TeacherSathiAppState extends ConsumerState<TeacherSathiApp> with WidgetsBindingObserver {
  late final _router = buildRouter(widget.session);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back in the app: send what waits, fetch what changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(syncProvider.notifier).sync();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncProvider, (_, _) {}); // keeps syncing alive while the app runs
    return MaterialApp.router(
        title: 'Teacher Sathi',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: _router,
      );
  }
}
