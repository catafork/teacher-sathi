import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// ML Kit's bundled on-device text reader. Used for names, never for marks.
class OcrService {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Reads a cropped name. Returns '' when nothing is legible or OCR fails:
  /// matching then relies on the roll number.
  Future<String> readName(Uint8List jpg) async {
    final file = File(p.join((await getTemporaryDirectory()).path, 'name.jpg'));
    try {
      await file.writeAsBytes(jpg, flush: true);
      final r = await _recognizer.processImage(InputImage.fromFilePath(file.path));
      return r.text.replaceAll('\n', ' ').trim();
    } catch (_) {
      return '';
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  void dispose() => _recognizer.close();
}

final ocrProvider = Provider<OcrService>((ref) {
  final s = OcrService();
  ref.onDispose(s.dispose);
  return s;
});
