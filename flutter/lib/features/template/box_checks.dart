import 'dart:ui';

import '../../core/format.dart';
import '../../services/decode.dart';
import '../../services/matcher.dart';

/// What the setup screen tells the teacher about one box, in plain words.
enum Verdict { good, unsure, bad }

class BoxCheck {
  const BoxCheck(this.verdict, this.said, [this.advice = '']);
  final Verdict verdict;

  /// What the app read, e.g. "Reads 15 out of 20."
  final String said;

  /// What to change, empty when nothing needs changing.
  final String advice;
}

/// The three boxes, in the order the teacher places them.
enum BoxKind { marks, roll, name }

/// Where each box starts on a new photo, as 0-1 fractions. Most covers have the
/// marks circle at the top left and the name above the roll number.
const startBoxes = {
  BoxKind.marks: Rect.fromLTRB(0.03, 0.02, 0.22, 0.15),
  BoxKind.name: Rect.fromLTRB(0.30, 0.15, 0.80, 0.20),
  BoxKind.roll: Rect.fromLTRB(0.58, 0.19, 0.82, 0.24),
};

/// A box this share of the page or bigger usually holds more than the answer.
const _bigMarks = 0.06, _bigRoll = 0.04, _bigName = 0.06;

double _area(Rect r) => r.width * r.height;

BoxCheck checkMarks(MarksReading m, Rect box) {
  final big = _area(box) > _bigMarks;
  const fit = 'Fit the red box around the marks circle only. Leave out the logo and printed words.';
  final reads = m.obtained == null
      ? ''
      : 'Reads ${formatMarks(m.obtained!)}${m.full == null ? '' : ' out of ${formatMarks(m.full!)}'}';
  if (m.obtained == null) {
    if (m.flags.contains('layout')) {
      return const BoxCheck(
        Verdict.bad,
        'Cannot tell the marks from the full marks.',
        'Include the whole circle: both numbers and the line between them.',
      );
    }
    return BoxCheck(
      Verdict.bad,
      'No marks found in this box.',
      '${big ? 'The box is much bigger than the circle. ' : ''}$fit '
          'If this sheet has no marks yet, that is fine: tap Next.',
    );
  }
  if (m.flags.contains('obtained>full')) {
    return BoxCheck(
      Verdict.unsure,
      '$reads, more than full marks.',
      'Check the box covers the marks and not other numbers.',
    );
  }
  if (m.flags.contains('leftover_ink')) {
    return BoxCheck(
      Verdict.unsure,
      '$reads, but there is other writing in the box.',
      'Make the box smaller so only the marks are inside.',
    );
  }
  if (m.flags.contains('low_confidence') || big) {
    return BoxCheck(
      Verdict.unsure,
      '$reads, but not surely.',
      big
          ? 'The box is big. $fit'
          : 'If that is wrong, try a closer, sharper photo. Sheets the app is unsure about '
                'go to Review for you to check.',
    );
  }
  return BoxCheck(Verdict.good, '$reads. Is that what is written?');
}

BoxCheck checkRoll(Map<int, double> rolls, Rect box, List<StudentRef> students) {
  const fit =
      'Fit the green box around the roll number only, not the words "Roll No". '
      'If the roll number has letters, like PUR080BEL016, cover only the last digits (016).';
  if (rolls.isEmpty) {
    return const BoxCheck(Verdict.bad, 'No number found in this box.', fit);
  }
  final best = rolls.entries.reduce((a, b) => b.value > a.value ? b : a);
  final student = students.where((s) => s.roll == best.key).firstOrNull;
  if (student == null) {
    return BoxCheck(
      Verdict.unsure,
      'Reads ${best.key}, but no student in this class has roll number ${best.key}.',
      fit,
    );
  }
  if (best.value < 0.5 || _area(box) > _bigRoll) {
    return BoxCheck(
      Verdict.unsure,
      'Reads ${best.key} (${student.name}), but not surely.',
      'Make the box fit the number more closely.',
    );
  }
  return BoxCheck(Verdict.good, 'Reads ${best.key}: ${student.name}.');
}

BoxCheck checkName(String text, Rect box, List<StudentRef> students) {
  const fit = 'Fit the blue box around the written name, on its line. Leave out the word "Name".';
  final read = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normaliseName(read).replaceAll(' ', '').length < 3) {
    return const BoxCheck(Verdict.bad, 'No name found in this box.', fit);
  }
  final said = 'Reads "$read".';
  final scored = [
    for (final s in students)
      (s: s, score: nameSimilarity(normaliseName(read), normaliseName(s.name))),
  ]..sort((a, b) => b.score.compareTo(a.score));
  final best = scored.firstOrNull;
  if (best != null && best.score >= 0.7) {
    return BoxCheck(
      _area(box) > _bigName ? Verdict.unsure : Verdict.good,
      '$said Closest student: ${best.s.name}.',
      _area(box) > _bigName ? 'The box is big. $fit' : '',
    );
  }
  return BoxCheck(
    Verdict.unsure,
    '$said Untidy is fine: the roll number matters most.',
    'If the name is cut off, make the box wider.',
  );
}
