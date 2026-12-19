import 'package:material_ui/material_ui.dart';

/// Ink blue for actions, red pen for "look at this", green for done.
abstract final class Tone {
  static const primary = Color(0xFF2E3A8C);
  static const ok = Color(0xFF12724F);
  static const flag = Color(0xFFC4262E);
  static const amber = Color(0xFF9A5B00);
  static const line = Color(0xFFDDE0EA);
  static const muted = Color(0xFF5A6072);
  static const paper = Color(0xFFF6F7FB);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Tone.primary,
    primary: Tone.primary,
    error: Tone.flag,
    surface: Colors.white,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const tall = Size(64, 52); // big targets: teachers work fast and one-handed
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Tone.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: Tone.paper,
      foregroundColor: Color(0xFF1B2038),
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1B2038)),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: tall, shape: shape)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: tall, shape: shape)),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: shape.copyWith(side: const BorderSide(color: Tone.line)),
      clipBehavior: Clip.antiAlias,
    ),
  );
}
