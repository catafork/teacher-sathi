import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_sathi/services/marks_reader.dart';

void main() {
  // Connected components of a stacked mark, with a slightly tilted bar.
  const stats = [
    [0, 0, 276, 263, 66000], // Background
    [87, 62, 10, 62, 360],
    [113, 61, 41, 62, 700],
    [74, 131, 102, 10, 600], // Fraction bar
    [81, 146, 41, 61, 700],
    [128, 149, 44, 58, 750],
  ];

  test('the line between the two parts of a mark survives cleanup', () {
    final keep = List.filled(stats.length, true);
    expect(fractionBars(stats, keep, 276, 263), {3});
  });

  test('a rule spanning the crop is removed even between two numbers', () {
    final ruled = [...stats]..[3] = [0, 131, 276, 5, 1380];
    expect(fractionBars(ruled, List.filled(stats.length, true), 276, 263), isEmpty);
  });

  test('an underline, weak specks and unrelated rows are not separators', () {
    final keep = [false, true, true, true, false, false];
    expect(fractionBars(stats, keep, 276, 263), isEmpty);
    final other = [...stats.take(4), [215, 148, 32, 60, 610], [95, 149, 5, 5, 18]];
    expect(fractionBars(other, List.filled(other.length, true), 276, 263), isEmpty);
  });
}
