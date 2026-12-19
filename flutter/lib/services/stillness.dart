import 'dart:typed_data';

enum StillnessEvent { none, moving, capture }

/// Decides when a new sheet has been placed and is lying still, from small
/// grayscale thumbnails of the preview (~5 per second). Pure Dart.
///
/// capture fires once per sheet: the picture must first change, then stay
/// still, and differ from the last captured sheet.
class StillnessDetector {
  StillnessDetector({
    this.stillFrames = 3,
    this.moveThreshold = 6,
    this.newSheetThreshold = 3,
  });

  final int stillFrames;

  /// Mean grey-level difference (0-255) between frames that counts as motion.
  final double moveThreshold;

  /// Difference from the last captured sheet needed to count as a new one. Low on
  /// purpose: two sheets with the same printed cover look much alike (about 7 in
  /// the same spot), and re-reading one sheet is harmless while skipping one is not.
  final double newSheetThreshold;

  Uint8List? _previous;
  Uint8List? _captured;
  int _still = 0;
  bool _movedSinceCapture = true;

  StillnessEvent add(Uint8List thumb) {
    final prev = _previous;
    _previous = thumb;
    if (prev == null || prev.length != thumb.length) return StillnessEvent.none;
    if (difference(prev, thumb) > moveThreshold) {
      _still = 0;
      _movedSinceCapture = true;
      return StillnessEvent.moving;
    }
    if (++_still < stillFrames || !_movedSinceCapture) return StillnessEvent.none;
    _movedSinceCapture = false;
    final last = _captured;
    if (last != null && difference(last, thumb) < newSheetThreshold) {
      return StillnessEvent.none; // a hand passed over the same sheet
    }
    _captured = thumb;
    return StillnessEvent.capture;
  }

  /// Look at the current sheet again (after an unusable photo).
  void retry() {
    _captured = null;
    _still = 0;
    _movedSinceCapture = true;
  }

  /// Brightness-corrected mean absolute difference, so auto-exposure drift is
  /// not mistaken for motion.
  static double difference(Uint8List a, Uint8List b) {
    var sa = 0, sb = 0;
    for (var i = 0; i < a.length; i++) {
      sa += a[i];
      sb += b[i];
    }
    final shift = (sa - sb) / a.length;
    var d = 0.0;
    for (var i = 0; i < a.length; i++) {
      d += (a[i] - b[i] - shift).abs();
    }
    return d / a.length;
  }

  /// Shrinks a camera luminance plane to a [w] x [h] thumbnail.
  static Uint8List thumbnail(
      Uint8List plane, int width, int height, int rowStride,
      {int w = 64, int h = 48}) {
    final out = Uint8List(w * h);
    final sx = width / w, sy = height / h;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0;
        for (var k = 0; k < 4; k++) {
          final px = ((x + (k & 1) * 0.5 + 0.25) * sx).toInt();
          final py = ((y + (k >> 1) * 0.5 + 0.25) * sy).toInt();
          sum += plane[py * rowStride + px];
        }
        out[y * w + x] = sum >> 2;
      }
    }
    return out;
  }
}
