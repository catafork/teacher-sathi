import 'dart:math';

/// Picks the student a sheet belongs to, from the roll number the digit model
/// read and the (often imperfect) name the OCR read. Pure Dart, no plugins.
class StudentRef {
  const StudentRef(this.id, this.roll, this.name);
  final int id;
  final int roll;
  final String name;
}

class MatchResult {
  const MatchResult(this.student, this.confidence, this.flags);
  final StudentRef? student;
  final double confidence;
  final Set<String> flags;
}

abstract final class MatchFlag {
  static const unknownStudent = 'unknown_student';
  static const unsureStudent = 'unsure_student';
  static const conflict = 'roll_name_conflict';
}

/// [rollProbs]: probability of each roll number, from the digit model.
MatchResult matchStudent({
  required Map<int, double> rollProbs,
  required String nameText,
  required List<StudentRef> students,
}) {
  if (students.isEmpty) {
    return const MatchResult(null, 0, {MatchFlag.unknownStudent});
  }
  final name = normaliseName(nameText);
  final hasName = name.replaceAll(' ', '').length >= 3;
  final scored = [
    for (final s in students)
      (
        s: s,
        roll: rollProbs[s.roll] ?? 0.0,
        name: hasName ? nameSimilarity(name, normaliseName(s.name)) : 0.0,
      ),
  ];
  double total(({StudentRef s, double roll, double name}) c) =>
      hasName ? 0.6 * c.roll + 0.4 * c.name : c.roll;
  scored.sort((a, b) => total(b).compareTo(total(a)));
  final best = scored.first;

  // The best name among the *other* students: does the name point elsewhere?
  final otherName = scored.skip(1).fold(0.0, (m, c) => max(m, c.name));
  final rollRead = rollProbs.values.fold(0.0, max);

  if (best.roll < 0.3 && best.name < 0.7) {
    return const MatchResult(null, 0, {MatchFlag.unknownStudent});
  }
  if (best.roll >= 0.5 && otherName >= 0.85 && best.name < 0.65) {
    return MatchResult(best.s, 0.3, const {MatchFlag.conflict});
  }
  // "Sita Sharma" also fits "Sita Kumari Sharma": without a roll that is a guess.
  final fitsOther = hasName &&
      scored.skip(1).any((c) => _covered(name, normaliseName(c.s.name)) >= 0.9);
  final both = best.roll >= 0.5 && best.name >= 0.75;
  final rollOnly = best.roll >= 0.9;
  final nameOnly =
      rollRead < 0.5 && best.name >= 0.9 && best.name - otherName >= 0.1 && !fitsOther;
  final confidence = both
      ? max(best.roll, best.name)
      : rollOnly
          ? best.roll
          : nameOnly
              ? best.name
              : min(0.7, total(best));
  return MatchResult(best.s, confidence,
      both || rollOnly || nameOnly ? const {} : const {MatchFlag.unsureStudent});
}

String normaliseName(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z ]'), ' ')
    .replaceAll(RegExp(r'\bname\b'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// 0..1. Compares word by word so a missing middle name costs little, and the
/// whole string so run-together OCR ("sitasharma") still matches.
double nameSimilarity(String read, String registered) {
  if (read.isEmpty || registered.isEmpty) return 0;
  final words = read.split(' ');
  var sum = 0.0, weight = 0;
  for (final t in registered.split(' ')) {
    sum += words.map((w) => jaroWinkler(w, t)).reduce(max) * t.length;
    weight += t.length;
  }
  final whole =
      jaroWinkler(read.replaceAll(' ', ''), registered.replaceAll(' ', ''));
  return max(sum / weight, whole);
}

/// How well every word that was read is found in [registered].
double _covered(String read, String registered) {
  final theirs = registered.split(' ');
  final words = read.split(' ');
  return words.map((w) => theirs.map((t) => jaroWinkler(w, t)).reduce(max)).reduce((a, b) => a + b) /
      words.length;
}

double jaroWinkler(String a, String b) {
  if (a == b) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final range = max(0, max(a.length, b.length) ~/ 2 - 1);
  final usedB = List.filled(b.length, false);
  final matchA = <String>[];
  for (var i = 0; i < a.length; i++) {
    for (var j = max(0, i - range); j < min(b.length, i + range + 1); j++) {
      if (!usedB[j] && a[i] == b[j]) {
        usedB[j] = true;
        matchA.add(a[i]);
        break;
      }
    }
  }
  if (matchA.isEmpty) return 0;
  final matchB = [
    for (var j = 0; j < b.length; j++)
      if (usedB[j]) b[j]
  ];
  var swaps = 0;
  for (var i = 0; i < matchA.length; i++) {
    if (matchA[i] != matchB[i]) swaps++;
  }
  final m = matchA.length;
  final jaro = (m / a.length + m / b.length + (m - swaps / 2) / m) / 3;
  var prefix = 0;
  while (prefix < min(4, min(a.length, b.length)) && a[prefix] == b[prefix]) {
    prefix++;
  }
  return jaro + prefix * 0.1 * (1 - jaro);
}
