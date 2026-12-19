import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// The phone's copy of the teacher's classes, plus what they scanned. Classes
/// and students come from the school's server (SyncService); exams, marks and
/// answer sheet setups are made here and sent up. Rows with dirty = true have
/// changes the server has not got yet.
class ClassRooms extends Table {
  /// The server's id.
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get section => text().withDefault(const Constant(''))();

  /// The subjects this teacher teaches to this class, one per line.
  TextColumn get subjects => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

class Students extends Table {
  /// The server's id.
  IntColumn get id => integer()();
  IntColumn get classId =>
      integer().references(ClassRooms, #id, onDelete: KeyAction.cascade)();

  /// The number the app reads off the sheet: the digits at the end of the roll.
  IntColumn get roll => integer()();

  /// The roll as the school writes it, e.g. PUR080BEL016.
  TextColumn get rollLabel => text().withDefault(const Constant(''))();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One answer-copy cover per class: a reference photo plus three boxes stored
/// as 0-1 fractions of it. Shared by every teacher of the class.
class SheetTemplates extends Table {
  IntColumn get classId =>
      integer().references(ClassRooms, #id, onDelete: KeyAction.cascade)();
  BlobColumn get reference => blob()();
  TextColumn get nameBox => text()();
  TextColumn get rollBox => text()();
  TextColumn get marksBox => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Who set it up, as the server says.
  TextColumn get setBy => text().withDefault(const Constant(''))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {classId};
}

class Exams extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Made here, so an exam created offline keeps its id on the server.
  TextColumn get remoteId => text().unique()();
  IntColumn get classId =>
      integer().references(ClassRooms, #id, onDelete: KeyAction.cascade)();
  TextColumn get subject => text()();
  TextColumn get title => text()();
  RealColumn get fullMarks => real()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
}

enum MarkStatus { ok, flagged, edited, absent }

/// Same whole and half marks as nextjs/lib/sync.ts.
bool validMarks(double marks, double full) =>
    marks.isFinite && marks >= 0 && marks <= full && marks * 2 == (marks * 2).roundToDouble();

/// The dashboard accepts null for a flagged reading that needs a correction.
double? checkedReading(double? marks, double full, Set<String> flags) {
  if (marks == null) {
    flags.add('unreadable');
    return null;
  }
  if (validMarks(marks, full)) return marks;
  flags.add(marks > full ? 'obtained>full' : 'low_confidence');
  return null;
}

class MarkEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get examId =>
      integer().references(Exams, #id, onDelete: KeyAction.cascade)();

  /// Null while the app could not tell whose sheet this is. Such rows stay on
  /// the phone until the teacher picks the student in Review.
  IntColumn get studentId => integer()
      .nullable()
      .references(Students, #id, onDelete: KeyAction.cascade)();
  RealColumn get obtained => real().nullable()();
  RealColumn get confidence => real().withDefault(const Constant(1))();

  /// Comma-separated reasons the row needs a look.
  TextColumn get flags => text().withDefault(const Constant(''))();
  TextColumn get status => textEnum<MarkStatus>()();

  /// What was on the paper, so the teacher can check without finding the sheet.
  BlobColumn get marksCrop => blob().nullable()();
  BlobColumn get nameCrop => blob().nullable()();
  BlobColumn get rollCrop => blob().nullable()();

  /// The whole cover, small, for reading on the school server later.
  BlobColumn get page => blob().nullable()();

  /// Not yet read by the school server (offline at scan time): read at sync.
  BoolColumn get toRead => boolean().withDefault(const Constant(false))();

  /// What the server's reader saw, e.g. "Dipak Kumar Pasman · PUR080BEL015".
  TextColumn get readNote => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {examId, studentId}
      ];
}

/// Deletions the server has not heard about yet.
class PendingDeletes extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// "exam" or "mark"
  TextColumn get kind => text()();
  TextColumn get examRemoteId => text()();
  IntColumn get studentId => integer().nullable()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();
}

class ExamProgress {
  const ExamProgress(this.exam, this.students, this.done, this.flagged);
  final Exam exam;
  final int students;
  final int done;
  final int flagged;
}

/// One line of the review list: a student with or without marks, or a scanned
/// sheet nobody has been matched to yet.
class ReviewRow {
  const ReviewRow(this.student, this.entry);
  final Student? student;
  final MarkEntry? entry;
  bool get flagged => entry?.status == MarkStatus.flagged;
  bool get missing => entry == null;
}

enum SaveResult { saved, alreadyScanned }

/// A random UUID (version 4) for new exams.
String newId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

List<String> subjectsOf(ClassRoom c) =>
    c.subjects.split('\n').where((s) => s.isNotEmpty).toList();

@DriftDatabase(tables: [ClassRooms, Students, SheetTemplates, Exams, MarkEntries, PendingDeletes])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'teacher_sathi'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        // Version 1 kept classes the teacher typed in, which the school's
        // server does not know. They cannot be matched up, so start afresh.
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await customStatement('PRAGMA foreign_keys = OFF');
            for (final t in ['mark_entries', 'exams', 'sheet_templates', 'students', 'class_rooms']) {
              await customStatement('DROP TABLE IF EXISTS $t');
            }
            await m.createAll();
            return;
          }
          if (from < 3) {
            await m.addColumn(markEntries, markEntries.page);
            await m.addColumn(markEntries, markEntries.toRead);
            await m.addColumn(markEntries, markEntries.readNote);
          }
        },
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );

  // ------------------------------------------------------------- classes
  Stream<List<ClassRoom>> watchClasses() => (select(classRooms)
        ..orderBy([(c) => OrderingTerm(expression: c.name), (c) => OrderingTerm(expression: c.section)]))
      .watch();
  Stream<ClassRoom?> watchClass(int id) =>
      (select(classRooms)..where((c) => c.id.equals(id))).watchSingleOrNull();
  Future<ClassRoom?> getClass(int id) =>
      (select(classRooms)..where((c) => c.id.equals(id))).getSingleOrNull();

  // ------------------------------------------------------------ register
  Stream<List<Student>> watchStudents(int classId) => (select(students)
        ..where((s) => s.classId.equals(classId))
        ..orderBy([(s) => OrderingTerm(expression: s.roll)]))
      .watch();
  Future<List<Student>> getStudents(int classId) => (select(students)
        ..where((s) => s.classId.equals(classId))
        ..orderBy([(s) => OrderingTerm(expression: s.roll)]))
      .get();

  // ------------------------------------------------------------ template
  Stream<SheetTemplate?> watchTemplate(int classId) =>
      (select(sheetTemplates)..where((t) => t.classId.equals(classId)))
          .watchSingleOrNull();
  Future<SheetTemplate?> getTemplate(int classId) =>
      (select(sheetTemplates)..where((t) => t.classId.equals(classId)))
          .getSingleOrNull();

  /// The teacher's own setup: goes to the server at the next sync.
  Future<void> saveTemplate(SheetTemplatesCompanion t) => into(sheetTemplates).insertOnConflictUpdate(
      t.copyWith(updatedAt: Value(DateTime.now()), dirty: const Value(true), setBy: const Value('')));

  // --------------------------------------------------------------- exams
  Future<int> addExam(int classId, String subject, String title, double full) =>
      into(exams).insert(ExamsCompanion.insert(
          remoteId: newId(), classId: classId, subject: subject, title: title, fullMarks: full));
  Future<void> deleteExam(int id) => transaction(() async {
        final e = await getExam(id);
        await (delete(pendingDeletes)..where((d) => d.examRemoteId.equals(e.remoteId))).go();
        await into(pendingDeletes)
            .insert(PendingDeletesCompanion.insert(kind: 'exam', examRemoteId: e.remoteId));
        await (delete(exams)..where((x) => x.id.equals(id))).go();
      });
  Future<Exam> getExam(int id) =>
      (select(exams)..where((e) => e.id.equals(id))).getSingle();

  static const _progressSql = '''
    SELECT e.*,
      (SELECT COUNT(*) FROM students s WHERE s.class_id = e.class_id) AS n,
      (SELECT COUNT(*) FROM mark_entries m WHERE m.exam_id = e.id
         AND m.student_id IS NOT NULL) AS done,
      (SELECT COUNT(*) FROM mark_entries m WHERE m.exam_id = e.id
         AND m.status = 'flagged') AS flagged
    FROM exams e''';

  ExamProgress _progress(QueryRow r) => ExamProgress(
      exams.map(r.data), r.read<int>('n'), r.read<int>('done'), r.read<int>('flagged'));

  Stream<List<ExamProgress>> watchExams(int classId) => customSelect(
          '$_progressSql WHERE e.class_id = ? ORDER BY e.id DESC',
          variables: [Variable.withInt(classId)],
          readsFrom: {exams, students, markEntries})
      .watch()
      .map((rows) => rows.map(_progress).toList());

  Stream<ExamProgress?> watchExam(int examId) => customSelect(
          '$_progressSql WHERE e.id = ?',
          variables: [Variable.withInt(examId)],
          readsFrom: {exams, students, markEntries})
      .watch()
      .map((rows) => rows.isEmpty ? null : _progress(rows.first));

  // --------------------------------------------------------------- marks
  /// Saves a scanned sheet. A student keeps one row: a second scan never
  /// overwrites the first, but if it reads different marks the row is flagged.
  Future<SaveResult> saveScan({
    required int examId,
    int? studentId,
    double? obtained,
    required double confidence,
    required Set<String> flags,
    Uint8List? marksCrop,
    Uint8List? nameCrop,
    Uint8List? rollCrop,
    Uint8List? page,
    bool toRead = false,
    String readNote = '',
  }) async =>
      (await saveScanEntry(
              examId: examId,
              studentId: studentId,
              obtained: obtained,
              confidence: confidence,
              flags: flags,
              marksCrop: marksCrop,
              nameCrop: nameCrop,
              rollCrop: rollCrop,
              page: page,
              toRead: toRead,
              readNote: readNote))
          .result;

  /// [saveScan], also telling which row holds the student's marks now, so the
  /// teacher can confirm or correct it, and the marks it had before (if any).
  Future<({SaveResult result, int entryId, double? earlier})> saveScanEntry({
    required int examId,
    int? studentId,
    double? obtained,
    required double confidence,
    required Set<String> flags,
    Uint8List? marksCrop,
    Uint8List? nameCrop,
    Uint8List? rollCrop,
    Uint8List? page,
    bool toRead = false,
    String readNote = '',
  }) =>
      transaction(() async {
        final exam = await getExam(examId);
        flags = {...flags, if (studentId == null) 'unknown_student'};
        obtained = checkedReading(obtained, exam.fullMarks, flags);
        if (studentId != null) {
          await _cancelDeletion(exam.remoteId, studentId);
          final old = await (select(markEntries)
                ..where((m) =>
                    m.examId.equals(examId) & m.studentId.equals(studentId)))
              .getSingleOrNull();
          if (old != null) {
            if (old.obtained != obtained || old.status == MarkStatus.absent) {
              await (update(markEntries)..where((m) => m.id.equals(old.id)))
                  .write(MarkEntriesCompanion(
                      status: const Value(MarkStatus.flagged),
                      flags: Value({...splitFlags(old.flags), 'duplicate'}.join(',')),
                      updatedAt: Value(DateTime.now()),
                      dirty: const Value(true)));
            }
            return (result: SaveResult.alreadyScanned, entryId: old.id, earlier: old.obtained);
          }
        }
        final id = await into(markEntries).insert(MarkEntriesCompanion.insert(
          examId: examId,
          studentId: Value(studentId),
          obtained: Value(obtained),
          confidence: Value(confidence),
          flags: Value(flags.join(',')),
          status: flags.isEmpty ? MarkStatus.ok : MarkStatus.flagged,
          marksCrop: Value(marksCrop),
          nameCrop: Value(nameCrop),
          rollCrop: Value(rollCrop),
          page: Value(toRead ? page : null),
          toRead: Value(toRead),
          readNote: Value(readNote),
          updatedAt: Value(DateTime.now()),
        ));
        return (result: SaveResult.saved, entryId: id, earlier: null);
      });

  /// The row holding a student's marks in an exam, if any.
  Future<MarkEntry?> markOf(int examId, int studentId) => (select(markEntries)
        ..where((m) => m.examId.equals(examId) & m.studentId.equals(studentId)))
      .getSingleOrNull();

  /// Sheets scanned offline, still to be read by the school server.
  Future<List<MarkEntry>> sheetsToRead({int limit = 20}) => (select(markEntries)
        ..where((m) => m.toRead.equals(true))
        ..orderBy([(m) => OrderingTerm(expression: m.id)])
        ..limit(limit))
      .get();

  /// The server's reading of a sheet scanned offline. The teacher's own
  /// decisions win; a student who already has marks is never overwritten.
  Future<void> applyReading(int entryId,
          {int? studentId, double? obtained, required Set<String> flags, String readNote = ''}) =>
      transaction(() async {
        final e = await (select(markEntries)..where((m) => m.id.equals(entryId))).getSingleOrNull();
        if (e == null) return;
        final done = MarkEntriesCompanion(toRead: const Value(false), page: const Value(null));
        if (e.status == MarkStatus.edited || e.status == MarkStatus.absent) {
          await (update(markEntries)..where((m) => m.id.equals(e.id))).write(done);
          return;
        }
        var who = studentId ?? e.studentId;
        var why = {...flags};
        final exam = await getExam(e.examId);
        obtained = checkedReading(obtained, exam.fullMarks, why);
        if (who == null) why.add('unknown_student');
        if (who != null && who != e.studentId) {
          final other = await (select(markEntries)
                ..where((m) => m.examId.equals(e.examId) & m.studentId.equals(who!)))
              .getSingleOrNull();
          if (other != null) {
            // That student already has a sheet: keep this one apart for the teacher.
            who = e.studentId;
            why = {...why, 'duplicate'};
          }
        }
        if (e.studentId != null && who != e.studentId) {
          // Marks may have gone to the server under the student first guessed.
          await _queueDeletion(exam.remoteId, e.studentId!);
        }
        if (who != null) await _cancelDeletion(exam.remoteId, who);
        await (update(markEntries)..where((m) => m.id.equals(e.id))).write(done.copyWith(
          studentId: Value(who),
          obtained: Value(obtained),
          confidence: Value(why.isEmpty ? 1.0 : 0.5),
          flags: Value(why.join(',')),
          status: Value(why.isEmpty ? MarkStatus.ok : MarkStatus.flagged),
          readNote: Value(readNote),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        ));
      });

  /// The teacher's decision for a row. [obtained] null means absent.
  /// Throws [StateError] when the student already has another row.
  Future<void> setMark(
          {required int examId,
          int? entryId,
          required int studentId,
          double? obtained}) =>
      transaction(() async {
        final exam = await getExam(examId);
        if (obtained != null && !validMarks(obtained, exam.fullMarks)) {
          throw StateError('Use whole or half marks within the exam total');
        }
        final existing = await (select(markEntries)
              ..where((m) =>
                  m.examId.equals(examId) & m.studentId.equals(studentId)))
            .getSingleOrNull();
        if (existing != null && existing.id != entryId) {
          throw StateError('This student already has marks');
        }
        if (entryId != null) {
          final old = await (select(markEntries)..where((m) =>
              m.id.equals(entryId) & m.examId.equals(examId))).getSingleOrNull();
          if (old == null) throw StateError('This sheet is no longer available');
          if (old.studentId != null && old.studentId != studentId) {
            await _queueDeletion(exam.remoteId, old.studentId!);
          }
        }
        await _cancelDeletion(exam.remoteId, studentId);
        final values = MarkEntriesCompanion(
          examId: Value(examId),
          studentId: Value(studentId),
          obtained: Value(obtained),
          confidence: const Value(1),
          flags: const Value(''),
          toRead: const Value(false),
          page: const Value(null),
          status: Value(obtained == null ? MarkStatus.absent : MarkStatus.edited),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        );
        if (entryId == null) {
          await into(markEntries).insert(values);
        } else {
          await (update(markEntries)..where((m) => m.id.equals(entryId)))
              .write(values);
        }
      });

  Future<void> _cancelDeletion(String remoteId, int studentId) =>
      (delete(pendingDeletes)..where((d) => d.kind.equals('mark') &
          d.examRemoteId.equals(remoteId) & d.studentId.equals(studentId))).go();

  Future<void> _queueDeletion(String remoteId, int studentId) async {
    await _cancelDeletion(remoteId, studentId);
    await into(pendingDeletes).insert(PendingDeletesCompanion.insert(
        kind: 'mark', examRemoteId: remoteId, studentId: Value(studentId), at: Value(DateTime.now())));
  }

  Future<void> deleteMark(int id) => transaction(() async {
        final m = await (select(markEntries)..where((x) => x.id.equals(id))).getSingleOrNull();
        if (m == null) return;
        if (m.studentId != null) {
          final e = await getExam(m.examId);
          await _queueDeletion(e.remoteId, m.studentId!);
        }
        await (delete(markEntries)..where((x) => x.id.equals(id))).go();
      });

  Stream<List<ReviewRow>> watchReview(int examId) async* {
    final exam = await getExam(examId);
    final q = select(students).join([
      leftOuterJoin(
          markEntries,
          markEntries.studentId.equalsExp(students.id) &
              markEntries.examId.equals(examId)),
    ])
      ..where(students.classId.equals(exam.classId))
      ..orderBy([OrderingTerm(expression: students.roll)]);
    await for (final rows in q.watch()) {
      final orphans = await (select(markEntries)
            ..where((m) => m.examId.equals(examId) & m.studentId.isNull()))
          .get();
      yield [
        for (final o in orphans) ReviewRow(null, o),
        for (final r in rows)
          ReviewRow(r.readTable(students), r.readTableOrNull(markEntries)),
      ];
    }
  }

  // ---------------------------------------------------------------- sync
  /// Local sheets that cannot be included in the server's marks list yet.
  Stream<int> watchUnmatched() => customSelect(
      'SELECT COUNT(*) AS n FROM mark_entries WHERE student_id IS NULL',
      readsFrom: {markEntries}).watchSingle().map((r) => r.read<int>('n'));

  /// How many changes are waiting for the server.
  Stream<int> watchPending() => customSelect('''
      SELECT (SELECT COUNT(*) FROM mark_entries WHERE dirty AND student_id IS NOT NULL)
           + (SELECT COUNT(*) FROM exams WHERE dirty)
           + (SELECT COUNT(*) FROM sheet_templates WHERE dirty)
           + (SELECT COUNT(*) FROM pending_deletes) AS n''',
          readsFrom: {markEntries, exams, sheetTemplates, pendingDeletes})
      .watchSingle()
      .map((r) => r.read<int>('n'));

  /// Removes everything: used when a different teacher logs in on this phone.
  Future<void> wipe() => transaction(() async {
        for (final TableInfo t in [pendingDeletes, markEntries, exams, sheetTemplates, students, classRooms]) {
          await delete(t).go();
        }
      });
}

Set<String> splitFlags(String s) => s.isEmpty ? {} : s.split(',').toSet();
