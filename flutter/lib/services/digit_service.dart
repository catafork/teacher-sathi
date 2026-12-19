import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';

/// The digit model trained in ml/digit_model. Runs inside the reading isolate.
class DigitModel {
  DigitModel(Uint8List modelBytes) : _interpreter = Interpreter.fromBuffer(modelBytes);

  static const labels = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '/', 'x'];
  static const slash = 10;
  final Interpreter _interpreter;

  /// [glyph] is 28x28 from normalizeGlyph; returns one probability per label.
  Float32List predict(Float32List glyph) {
    final out = [List.filled(labels.length, 0.0)];
    _interpreter.run(glyph.buffer.asUint8List(), out);
    return Float32List.fromList(out.first);
  }

  void close() => _interpreter.close();
}
