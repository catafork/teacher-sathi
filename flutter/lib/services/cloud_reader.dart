import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/session.dart';
import '../core/settings.dart';
import '../data/database.dart';
import 'api.dart';
import 'sheet_reader.dart';

/// What the school server's reader made of a sheet.
class CloudReading {
  const CloudReading(this.studentId, this.obtained, this.flags, this.note);
  final int? studentId;
  final double? obtained;
  final Set<String> flags;

  /// What it saw, for Review: "Dipak Kumar Pasman · PUR080BEL015".
  final String note;

  factory CloudReading.fromJson(Map<String, dynamic> j) => CloudReading(
        (j['studentId'] as num?)?.toInt(),
        (j['obtained'] as num?)?.toDouble(),
        {for (final f in (j['flags'] as List? ?? const [])) f as String},
        [j['nameWritten'], j['rollWritten']]
            .whereType<String>()
            .where((s) => s.trim().isNotEmpty)
            .join(' · '),
      );
}

/// Sends sheets to the school server, which reads them with an AI model.
/// Far better at handwriting than the phone; the phone's own reading is the
/// fallback when there is no connection.
class CloudReader {
  CloudReader(this._ref);
  final Ref _ref;

  /// Null when the phone is offline, logged out or the server cannot read now.
  Future<CloudReading?> read({
    required int classId,
    required double fullMarks,
    required Uint8List page,
    Uint8List? marks,
    Uint8List? roll,
    Uint8List? name,
    bool rethrowLogout = false,
    void Function(String)? unavailable,
  }) async {
    final session = _ref.read(sessionProvider);
    if (!session.loggedIn) return null;
    final token = session.token;
    try {
      final r = await session.api().read(
            classId: classId,
            fullMarks: fullMarks,
            page: page,
            marks: marks == null ? null : await enlargeForReading(marks),
            roll: roll == null ? null : await enlargeForReading(roll),
            name: name == null ? null : await enlargeForReading(name),
          );
      return CloudReading.fromJson(r);
    } on OfflineException {
      return null;
    } on ApiException catch (e) {
      if (e.loggedOut && token == session.token) {
        if (rethrowLogout) rethrow;
        await session.expired();
      }
      unavailable?.call(e.message);
      return null;
    }
  }

  /// Reads the sheets scanned while offline. Stops at the first one the
  /// server cannot read now, and tries again at the next sync.
  Future<void> readWaiting(bool Function() active) async {
    final db = _ref.read(dbProvider);
    for (final e in await db.sheetsToRead()) {
      if (!active()) return;
      final exam = await db.getExam(e.examId);
      if (!active()) return;
      final page = e.page;
      if (page == null) {
        await db.applyReading(e.id,
            studentId: e.studentId, obtained: e.obtained, flags: splitFlags(e.flags));
        continue;
      }
      final r = await read(
          classId: exam.classId,
          fullMarks: exam.fullMarks,
          page: page,
          marks: e.marksCrop,
          roll: e.rollCrop,
          name: e.nameCrop,
          rethrowLogout: true);
      if (r == null || !active()) return;
      await db.applyReading(e.id,
          studentId: r.studentId, obtained: r.obtained, flags: r.flags, readNote: r.note);
    }
  }
}

final cloudReaderProvider = Provider<CloudReader>(CloudReader.new);
