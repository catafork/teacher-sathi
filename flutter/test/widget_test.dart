import 'dart:convert';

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
import 'package:flutter/services.dart';
import 'package:teacher_sathi/services/sheet_reader.dart';
import 'package:teacher_sathi/services/cloud_reader.dart';
import 'package:teacher_sathi/features/classes/home_screen.dart';
import 'package:teacher_sathi/features/template/box_editor.dart';
import 'package:teacher_sathi/features/template/box_checks.dart';
import 'package:teacher_sathi/features/scan/scan_controller.dart';
import 'package:teacher_sathi/services/export_service.dart';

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

  test('Template coordinates and model asset', () async {
    const box = FracBox(.1, .2, .45, .6);
    expect(FracBox.parse(box.toString()).right, .45);
    expect(
      (await rootBundle.load('assets/models/digits_int8.tflite')).lengthInBytes,
      85768,
    );
  });

  test('Server results retain handwritten roll and name for review', () {
    final r = CloudReading.fromJson({
      'studentId': 101,
      'obtained': 17,
      'nameWritten': 'Mira Rai',
      'rollWritten': '012',
      'flags': ['low_confidence'],
    });
    expect(r.note, 'Mira Rai · 012');
    expect(r.obtained, 17);
    expect(r.flags, contains('low_confidence'));
  });

  test('Class title and exam progress use the synced roster', () async {
    final db = await previewDatabase();
    addTearDown(db.close);
    expect(classTitle((await db.getClass(1))!), 'Grade 6 A');
    final progress = (await db.watchExams(1).first).single;
    expect(progress.students, 2);
    expect(progress.done, 0);
  });

  test('Moving a template box keeps it on the cover', () {
    final moved = BoxGrab(0)
        .drag(startBoxes[BoxKind.marks]!, const Offset(-1, -1));
    expect(moved.topLeft, Offset.zero);
    expect(checkRoll({}, moved, []).verdict, Verdict.bad);
  });

  test('Scan feedback speaks the roll, name, marks and total', () {
    const result = ScanOutcome(
      ScanKind.ok,
      student: StudentRef(101, 12, 'Mira Rai'),
      marks: 17,
      fullMarks: 20,
    );
    expect(result.speech, 'Roll 12, Mira Rai, 17 out of 20');
  });

  test('An absence is distinct from a missing mark', () async {
    final db = await previewDatabase();
    addTearDown(db.close);
    final id = (await db.watchExams(1).first).single.exam.id;
    await db.setMark(examId: id, studentId: 101);
    final rows = await db.watchReview(id).first;
    expect(rows.first.entry?.status, MarkStatus.absent);
    expect(rows.last.missing, isTrue);
  });

  test('CSV writes AB and leaves missing marks empty', () async {
    final db = await previewDatabase();
    addTearDown(db.close);
    final exam = (await db.watchExams(1).first).single.exam;
    await db.setMark(examId: exam.id, studentId: 101);
    final rows = await db.watchReview(exam.id).first;
    final csv = utf8.decode(buildCsv(rows));
    expect(csv, contains('12,Mira Rai,AB,012'));
    expect(csv, contains('13,Arun Das,,013'));
    expect(buildExcel((await db.getClass(1))!, exam, rows), isNotEmpty);
  });
}
