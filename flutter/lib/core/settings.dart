import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';

final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Overridden in main() once loaded.
final prefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());

class AppSettings {
  const AppSettings({
    this.voice = true,
    this.beep = true,
    this.voiceLanguage = 'en-IN',
    this.minConfidence = 0.8,
    this.confirmEach = true,
  });
  final bool voice;
  final bool beep;
  final String voiceLanguage;

  /// Below this, a reading goes to Review instead of being accepted.
  final double minConfidence;

  /// After each scanned sheet, the teacher taps Correct or Fix.
  final bool confirmEach;

  AppSettings copyWith(
          {bool? voice, bool? beep, String? voiceLanguage, double? minConfidence, bool? confirmEach}) =>
      AppSettings(
        voice: voice ?? this.voice,
        beep: beep ?? this.beep,
        voiceLanguage: voiceLanguage ?? this.voiceLanguage,
        minConfidence: minConfidence ?? this.minConfidence,
        confirmEach: confirmEach ?? this.confirmEach,
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final p = ref.read(prefsProvider);
    const d = AppSettings();
    return AppSettings(
      voice: p.getBool('voice') ?? d.voice,
      beep: p.getBool('beep') ?? d.beep,
      voiceLanguage: p.getString('voiceLanguage') ?? d.voiceLanguage,
      minConfidence: p.getDouble('minConfidence') ?? d.minConfidence,
      confirmEach: p.getBool('confirmEach') ?? d.confirmEach,
    );
  }

  void set(AppSettings s) {
    state = s;
    ref.read(prefsProvider)
      ..setBool('voice', s.voice)
      ..setBool('beep', s.beep)
      ..setString('voiceLanguage', s.voiceLanguage)
      ..setDouble('minConfidence', s.minConfidence)
      ..setBool('confirmEach', s.confirmEach);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
