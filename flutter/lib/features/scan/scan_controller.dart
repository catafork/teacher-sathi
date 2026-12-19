import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/settings.dart';
import '../../data/database.dart';
import '../../services/cloud_reader.dart';
import '../../services/feedback_service.dart';
import '../../services/matcher.dart';
import '../../services/ocr_service.dart';
import '../../services/sheet_reader.dart';
import '../template/template_screen.dart';

/// [sameSheet]: the sheet just read is still lying there. Not worth a beep.
/// [offline]: no connection, and no answer-sheet setup for the phone to read
/// it alone, so nothing was saved.
enum ScanKind { ok, flagged, duplicate, sameSheet, noSheet, offline }

class ScanOutcome {
  const ScanOutcome(
    this.kind, {
    this.student,
    this.marks,
    this.flags = const {},
    this.entryId,
    this.fullMarks,
    this.earlier,
    this.written = '',
    this.byPhone = false,
    this.readerUnavailable = false,
  });
  final ScanKind kind;
  final StudentRef? student;
  final double? marks;
  final Set<String> flags;

  /// The row the teacher confirms or corrects. For [ScanKind.duplicate], the
  /// student's existing row, which had [earlier] marks.
  final int? entryId;
  final double? fullMarks;
  final double? earlier;

  /// Read by the phone alone (no connection): less sure than the server.
  final bool byPhone;
  final bool readerUnavailable;

  /// The name and roll as written on the sheet: "Dipak Kumar Pasman · PUR080BEL015".
  final String written;

  /// A student was written on the sheet, but nobody in this class fits.
  bool get notInClass => student == null && written.isNotEmpty;

  bool get complete => student != null && marks != null &&
      validMarks(marks!, fullMarks ?? 1000);

  String get _marks {
    if (marks == null) return 'marks not readable';
    final full = fullMarks;
    return full == null
        ? formatMarks(marks!)
        : '${formatMarks(marks!)} out of ${formatMarks(full)}';
  }

  /// What the phone says: "Roll 15, Dipak Kumar Pasman, 15 out of 20".
  String get speech {
    final s = student;
    final who = s != null
        ? 'Roll ${s.roll}, ${s.name}'
        : notInClass
        ? 'Not in this class. The sheet says ${written.split(' · ').first}'
        : 'Student not recognised';
    return switch (kind) {
      ScanKind.ok => '$who, $_marks',
      ScanKind.flagged => 'Please check. $who, $_marks',
      ScanKind.duplicate =>
        earlier == null || earlier == marks
            ? '$who, already scanned'
            : '$who, already scanned with ${formatMarks(earlier!)}. This sheet says $_marks',
      ScanKind.offline => readerUnavailable
          ? 'Automatic reading unavailable. This sheet was not saved'
          : 'No internet. This sheet was not read',
      ScanKind.sameSheet || ScanKind.noSheet => '',
    };
  }
}

/// Photo in, saved row and announcement out. Shared by the live camera and by
/// photos picked from the gallery.
///
/// The school server reads the whole photo with an AI model first. The phone's
/// own reading (digit model and text recognition in the boxes of the class's
/// answer-sheet setup) is only the fallback when there is no connection.
class SheetScanner {
  SheetScanner(this._ref, this.examId);
  final Ref _ref;
  final int examId;
  (int?, double?)? _previous; // student and marks of the last sheet

  Future<ScanOutcome> scan(Uint8List photo, {bool announce = true}) async {
    final session = _ref.read(sessionProvider);
    final token = session.token;
    final db = _ref.read(dbProvider);
    final exam = await db.getExam(examId);
    final template = await db.getTemplate(exam.classId);
    final students = [
      for (final s in await db.getStudents(exam.classId))
        StudentRef(s.id, s.roll, s.name),
    ];

    // Both at once: the server reads while the phone lines the sheet up.
    final whole = await prepareReference(photo);
    if (token == null || session.token != token) return const ScanOutcome(ScanKind.noSheet);
    var readerUnavailable = false;
    final (cloud, reading) = await (
      _ref
          .read(cloudReaderProvider)
          .read(classId: exam.classId, fullMarks: exam.fullMarks, page: whole,
              unavailable: (_) => readerUnavailable = true),
      template == null
          ? Future<SheetReading?>.value(null)
          : readSheet(
              SheetJob(
                photo: photo,
                reference: template.reference,
                nameBox: FracBox.parse(template.nameBox),
                rollBox: FracBox.parse(template.rollBox),
                marksBox: FracBox.parse(template.marksBox),
                model: await _ref.read(modelProvider.future),
                fullMarks: exam.fullMarks,
                minConfidence: _ref.read(settingsProvider).minConfidence,
              ),
            ).catchError((Object _) => null),
    ).wait;

    final StudentRef? student;
    final double? obtained;
    final Set<String> flags;
    if (cloud != null) {
      // Nothing written was found: an empty table, a hand, not a sheet.
      if (cloud.studentId == null &&
          cloud.obtained == null &&
          cloud.note.isEmpty) {
        return const ScanOutcome(ScanKind.noSheet);
      }
      student = students.where((s) => s.id == cloud.studentId).firstOrNull;
      obtained = cloud.obtained;
      flags = cloud.flags;
    } else if (reading != null) {
      final name = await _ref.read(ocrProvider).readName(reading.nameCrop);
      final match = matchStudent(
        rollProbs: reading.rolls,
        nameText: name,
        students: students,
      );
      student = match.student;
      obtained = reading.marks.obtained;
      flags = {...reading.marks.flags, ...match.flags};
    } else {
      final outcome = ScanOutcome(
        template == null ? ScanKind.offline : ScanKind.noSheet,
        readerUnavailable: readerUnavailable,
      );
      if (announce && outcome.kind == ScanKind.offline) {
        _ref.read(feedbackProvider).announce(Beep.check, outcome.speech);
      }
      return outcome;
    }

    if (session.token != token) return const ScanOutcome(ScanKind.noSheet);
    if (student == null) flags.add('unknown_student');
    checkedReading(obtained, exam.fullMarks, flags);
    final saved = await db.saveScanEntry(
      examId: examId,
      studentId: student?.id,
      obtained: obtained,
      confidence: cloud == null
          ? reading!.marks.confidence
          : (flags.isEmpty ? 1 : 0.5),
      flags: flags,
      marksCrop: reading?.marksCrop,
      nameCrop: reading?.nameCrop,
      rollCrop: reading?.rollCrop,
      page: reading?.page,
      toRead: cloud == null,
      readNote: cloud?.note ?? '',
    );
    final sheet = (student?.id, obtained);
    final same = sheet == _previous;
    _previous = sheet;
    final outcome = ScanOutcome(
      saved.result == SaveResult.alreadyScanned
          ? (same ? ScanKind.sameSheet : ScanKind.duplicate)
          : flags.isEmpty
          ? ScanKind.ok
          : ScanKind.flagged,
      student: student,
      marks: obtained,
      flags: flags,
      entryId: saved.entryId,
      fullMarks: exam.fullMarks,
      earlier: saved.earlier,
      written: cloud?.note ?? '',
      byPhone: cloud == null,
    );
    if (announce && outcome.kind != ScanKind.sameSheet) {
      _ref.read(feedbackProvider).announce(switch (outcome.kind) {
        ScanKind.ok => Beep.ok,
        ScanKind.duplicate => Beep.duplicate,
        _ => Beep.check,
      }, outcome.speech);
    }
    return outcome;
  }

  /// The teacher says the reading is right, or gives the right student and
  /// marks. Final: later readings never overwrite it. When another row holds
  /// that student already, it is replaced only if [replace] is true.
  Future<void> confirm(
    ScanOutcome o, {
    StudentRef? student,
    double? marks,
    bool replace = false,
  }) async {
    final db = _ref.read(dbProvider);
    final who = student ?? o.student;
    final m = marks ?? o.marks;
    if (who == null || m == null || !validMarks(m, o.fullMarks ?? 1000)) {
      throw StateError('Choose the student and type the marks');
    }
    // A duplicate's row belongs to the student first scanned; a sheet that is
    // really someone else's gets a row of its own.
    var entryId = o.kind == ScanKind.duplicate && who.id != o.student?.id
        ? null
        : o.entryId;
    final holder = await db.markOf(examId, who.id);
    if (holder != null && holder.id != entryId) {
      if (!replace) throw DuplicateStudent(who, holder.obtained);
      if (entryId == null) {
        entryId = holder.id;
      } else {
        await db.deleteMark(holder.id);
      }
    }
    await db.setMark(
      examId: examId,
      entryId: entryId,
      studentId: who.id,
      obtained: m,
    );
    _previous = (who.id, m);
  }
}

/// The student chosen already has marks in this exam.
class DuplicateStudent implements Exception {
  const DuplicateStudent(this.student, this.marks);
  final StudentRef student;
  final double? marks;
}

final scannerProvider = Provider.family<SheetScanner, int>(
  (ref, examId) => SheetScanner(ref, examId),
);
