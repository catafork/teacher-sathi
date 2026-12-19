import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teacher_sathi/core/theme.dart';
import 'package:teacher_sathi/features/guide/guide_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:teacher_sathi/main.dart';
import 'package:teacher_sathi/data/database.dart';
import 'package:teacher_sathi/data/sync_store.dart';
import 'package:teacher_sathi/services/decode.dart';
import 'package:teacher_sathi/services/matcher.dart';
import 'package:teacher_sathi/services/stillness.dart';

void main() {
  testWidgets('The introduction starts on the first page', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: buildTheme(), home: const GuideScreen()),
      ),
    );
    expect(find.text('Step 1 of 4'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 4'), findsOneWidget);
  });

  test('The first mark survives a conflicting second scan', () async {
    final db = await previewDatabase();
    addTearDown(db.close);
    expect((await db.getStudents(1)).length, 2);
    final id = (await db.watchExams(1).first).single.exam.id;
    Future<SaveResult> save(double mark) => db.saveScan(
      examId: id,
      studentId: 101,
      obtained: mark,
      confidence: 1,
      flags: {},
    );
    expect(await save(17), SaveResult.saved);
    expect(await save(15), SaveResult.alreadyScanned);
    final row = (await db.markOf(id, 101))!;
    expect(row.obtained, 17);
    expect(splitFlags(row.flags), contains('duplicate'));
    expect((await db.pendingChanges()).marks.length, 1);
  });

  test('Half marks and the exam limit', () {
    DigitToken digit(int x) => DigitToken(List<double>.filled(10, 0)..[x] = 1);
    expect(
      decode(
        [digit(7), const PointToken(), digit(5)],
        [],
        fullMarks: 10,
      ).obtained,
      7.5,
    );
    expect(
      decode([digit(9)], [], fullMarks: 8).flags,
      contains('obtained>full'),
    );
  });

  test('Roll number and name agree', () {
    final m = matchStudent(
      rollProbs: {12: 0.99},
      nameText: 'Mira Rai',
      students: const [
        StudentRef(101, 12, 'Mira Rai'),
        StudentRef(102, 13, 'Arun Das'),
      ],
    );
    expect(m.student?.id, 101);
    expect(m.flags, isEmpty);
  });

  test('A still sheet is captured only once', () {
    final detector = StillnessDetector();
    final events = List.generate(9, (_) => detector.add(Uint8List(4)));
    expect(events.where((e) => e == StillnessEvent.capture).length, 1);
  });
}
