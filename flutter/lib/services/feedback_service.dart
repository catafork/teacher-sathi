import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/settings.dart';

enum Beep { ok, check, duplicate }

/// Beep + voice, so the teacher never has to look at the phone.
class FeedbackService {
  FeedbackService(this._ref);
  final Ref _ref;
  final _player = AudioPlayer();
  final _tts = FlutterTts();
  String? _language;

  Future<void> announce(Beep beep, String text) async {
    final s = _ref.read(settingsProvider);
    try {
      if (s.beep) {
        await _player.stop();
        await _player.play(AssetSource('sounds/${beep.name}.wav'));
      }
      if (s.voice) await speak(text);
    } catch (_) {
      // Sound is a convenience; a phone without a voice must still scan.
    }
  }

  Future<void> speak(String text) async {
    final lang = _ref.read(settingsProvider).voiceLanguage;
    if (_language != lang) {
      final available = await _tts.isLanguageAvailable(lang) == true;
      await _tts.setLanguage(available ? lang : 'en-US');
      await _tts.setSpeechRate(0.5);
      _language = lang;
    }
    await _tts.stop(); // a new sheet interrupts the previous announcement
    await _tts.speak(text);
  }

  void dispose() {
    _player.dispose();
    _tts.stop();
  }
}

final feedbackProvider = Provider<FeedbackService>((ref) {
  final f = FeedbackService(ref);
  ref.onDispose(f.dispose);
  return f;
});
