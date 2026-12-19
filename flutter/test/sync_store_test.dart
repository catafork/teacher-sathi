import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_sathi/data/database.dart';
import 'package:teacher_sathi/data/sync_store.dart';
import 'package:teacher_sathi/services/export_service.dart';

void main() {
  late AppDatabase db;
  const exam = {
    'id': 'test',
    'classId': 1,
    'subject': 'Math',
    'title': 'Final',
    'fullMarks': 20,
    'updatedAt': 1700000000000,
  };
  Map<String, dynamic> mark(int student, double value, int time) => {
    'examId': 'test',
    'studentId': student,
    'marks': value,
    'status': 'flagged',
    'updatedAt': time,
  };
  Map<String, dynamic> snapshot(List<Map<String, dynamic>> marks) => {
    'classes': [
      {
        'id': 1,
        'name': 'Class 1',
        'subjects': ['Math'],
        'students': [
          for (final s in [1, 2])
            {'id': s, 'name': 'Student $s', 'rollNo': s, 'roll': '$s'},
        ],
      },
    ],
    'exams': [exam],
    'marks': marks,
  };
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.applySnapshot(snapshot([]), await db.pendingChanges());
  });
  tearDown(() => db.close());
  test('a delayed snapshot cannot restore a deleted mark', () async {
    final original = snapshot([mark(1, 13, 1700000000000)]);
    await db.applySnapshot(original, await db.pendingChanges());
    final sent = await db.pendingChanges();
    await db.deleteMark((await db.markOf(1, 1))!.id);
    await db.applySnapshot(original, sent);
    expect(await db.markOf(1, 1), isNull);
    expect(await db.watchPending().first, 1);
  });

  test(
    'the dashboard accepts only whole and half marks within range',
    () async {
      for (final n in [-1.0, 4.25, 20.5, double.nan, double.infinity]) {
        await expectLater(
          db.setMark(examId: 1, studentId: 1, obtained: n),
          throwsStateError,
        );
      }
      expect(await db.markOf(1, 1), isNull);
    },
  );
  test('normal mark, duplicate, and exports', () async {
    await db.setMark(examId: 1, studentId: 1, obtained: 16.5);
    await db.setMark(examId: 1, studentId: 2);
    expect(
      await db.saveScan(
        examId: 1,
        studentId: 1,
        obtained: 12,
        flags: {},
        confidence: 1,
      ),
      SaveResult.alreadyScanned,
    );
    final rows = await db.watchReview(1).first;
    expect(rows.first.flagged, true);
    expect(
      utf8.decode(buildCsv(rows)),
      contains('1,Student 1,16.5\r\n2,Student 2,AB'),
    );
    final book = Excel.decodeBytes(
      buildExcel((await db.getClass(1))!, await db.getExam(1), rows),
    );
    expect(book.tables['Marks']!.rows[1][2]!.value.toString(), '16.5');
    expect(book.tables['Marks']!.rows[2][2]!.value.toString(), 'AB');
    expect(book.tables['Info']!.rows[2][1]!.value.toString(), 'Math');
  });
  test('reassign previously synced mark to student 2 and sync again', () async {
    final first = mark(1, 12, 1700000000000);
    await db.applySnapshot(snapshot([first]), await db.pendingChanges());
    final id = (await db.markOf(1, 1))!.id;
    await db.setMark(examId: 1, entryId: id, studentId: 2, obtained: 12);
    final sent = await db.pendingChanges();
    final server = {1: first};
    for (final m in sent.body['marks'] as List) {
      if (m['deleted'] == true) {
        server.remove(m['studentId']);
      } else {
        server[m['studentId'] as int] = Map<String, dynamic>.from(m);
      }
    }
    await db.applySnapshot(snapshot(server.values.toList()), sent);
    expect((await db.markOf(1, 2))?.obtained, 12);
    expect((await db.markOf(1, 1))?.obtained, isNull);
  });
  test('rescan after removal should send only one current value', () async {
    await db.setMark(examId: 1, studentId: 1, obtained: 11);
    await db.deleteMark((await db.markOf(1, 1))!.id);
    await db.saveScan(
      examId: 1,
      studentId: 1,
      obtained: 15,
      flags: {},
      confidence: 1,
    );
    final sent = await db.pendingChanges();
    expect(sent.body['marks'], hasLength(1));
  });
  test(
    'local-only unknown student must register as unsaved before logout',
    () async {
      await db.saveScan(
        examId: 1,
        obtained: 12,
        flags: {'unknown_student'},
        page: Uint8List.fromList([1]),
        confidence: .8,
        toRead: true,
      );
      expect(await db.sheetsToRead(), hasLength(1));
      expect(await db.watchUnmatched().first, 1);
    },
  );
  test(
    'an edit made while waiting for a sync response survives that response',
    () async {
      await db.setMark(examId: 1, studentId: 1, obtained: 11);
      final sent = await db.pendingChanges();
      final m = (sent.body['marks'] as List).single;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await db.setMark(
        examId: 1,
        studentId: 1,
        entryId: (await db.markOf(1, 1))!.id,
        obtained: 18,
      );
      await db.applySnapshot(snapshot([Map<String, dynamic>.from(m)]), sent);
      expect((await db.markOf(1, 1))?.obtained, 18);
      expect(await db.watchPending().first, 1);
    },
  );
}
