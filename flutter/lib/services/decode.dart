import 'dart:math';

/// Turns per-digit probabilities into a number that obeys the exam's rules.
/// Pure Dart; mirrors candidates() and decode() in read_marks.py.
sealed class Token {
  const Token();
}

class PointToken extends Token {
  const PointToken();
}

class DigitToken extends Token {
  const DigitToken(this.probs);

  /// Probability of 0-9. The sum may be below 1: the rest is "not a digit".
  final List<double> probs;
}

class MarksReading {
  const MarksReading(this.obtained, this.full, this.confidence, this.flags);
  final double? obtained;
  final double? full;
  final double confidence;
  final Set<String> flags;
}

/// Every reading from the top [k] guesses per digit, most likely first.
List<(double, double)> candidates(List<Token> tokens, {int k = 3}) {
  if (tokens.isEmpty) return [];
  var cands = [('', 1.0)];
  for (final t in tokens) {
    switch (t) {
      case PointToken():
        cands = [for (final (s, p) in cands) ('$s.', p)];
      case DigitToken(:final probs):
        final top = List.generate(10, (i) => i)
          ..sort((a, b) => probs[b].compareTo(probs[a]));
        cands = [
          for (final (s, p) in cands)
            for (final d in top.take(k))
              // drop hopeless readings now: a long scribble would give millions
              if (p * probs[d] >= 1e-4) ('$s$d', p * probs[d])
        ];
    }
  }
  final out = <double, double>{};
  for (final (s, p) in cands) {
    final v = double.tryParse(s);
    if (v != null) out[v] = (out[v] ?? 0) + p;
  }
  // Below one in a thousand is not a reading, just the model's rounding.
  return [for (final e in out.entries) if (e.value >= 0.001) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

/// A full-marks reading at least this likely, and not the known full marks, is a
/// real mismatch (for example 25 written on a 20-mark exam).
const clearlyOther = 0.5;

/// Confidence is the probability of the digits chosen, so when a rule overrules
/// the model's favourite the result is uncertain, not certain.
///
/// [fullOk]: the bottom number was checked separately and can be [fullMarks].
MarksReading decode(List<Token> top, List<Token> bottom,
    {double? fullMarks, bool fullOk = false}) {
  final flags = <String>{};
  final obtained = candidates(top);
  var full = candidates(bottom);
  if (full.isNotEmpty && fullMarks != null) {
    final match =
        fullOk ? [(fullMarks, 1.0)] : full.where((c) => c.$1 == fullMarks).toList();
    if (match.isNotEmpty) {
      full = match;
    } else if (full.first.$2 >= clearlyOther) {
      flags.add('full_marks_mismatch');
    } else {
      // Full marks are written fast and often touch the line: an unclear
      // reading is no evidence against the full marks the app knows.
      full = [(fullMarks, 1.0)];
    }
  }
  final fullValue = full.isEmpty ? null : full.first.$1;
  final limit = fullMarks ?? fullValue;
  final valid = obtained.where((c) =>
      (limit == null || c.$1 <= limit) && c.$1 * 2 == (c.$1 * 2).roundToDouble());
  if (valid.isEmpty) {
    return obtained.isEmpty
        ? MarksReading(null, fullValue, 0, {...flags, 'unreadable'})
        : MarksReading(obtained.first.$1, fullValue, 0, {...flags, 'obtained>full'});
  }
  return MarksReading(valid.first.$1, fullValue, min(1, valid.first.$2), flags);
}

/// Probability of each whole roll number.
Map<int, double> rollProbabilities(List<Token> tokens) => {
      for (final (v, p) in candidates(tokens.whereType<DigitToken>().toList()))
        if (v > 0) v.toInt(): min(1, p),
    };
