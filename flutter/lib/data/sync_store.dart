import 'package:drift/drift.dart';

import 'database.dart';

/// What one sync sent, so only those exact versions are marked as uploaded:
/// a mark changed again while the request was on its way stays dirty.
class SentChanges {
  SentChanges(this.body, this.exams, this.marks, this.deleteIds);

  /// The JSON for POST /api/app/sync.
  final Map<String, Object?> body;

  /// remoteId -> updatedAt that was sent
  final Map<String, DateTime> exams;

  /// "examRemoteId/studentId" -> updatedAt that was sent
  final Map<String, DateTime> marks;
  final List<int> deleteIds;
}

/// The server's answer, already decoded.
typedef Snapshot = Map<String, dynamic>;

int _ms(DateTime d) => d.millisecondsSinceEpoch;
DateTime _date(Object? ms) => DateTime.fromMillisecondsSinceEpoch((ms as num).toInt());

extension SyncStore on AppDatabase {
  /// Everything waiting for the server.
  Future<SentChanges> pendingChanges() => transaction(_collectChanges);

  Future<SentChanges> _collectChanges() async {
    final dirtyExams = await (select(exams)..where((e) => e.dirty)).get();
    final allExams = {for (final e in await select(exams).get()) e.id: e};
    final dirtyMarks = await (select(markEntries)
          ..where((m) => m.dirty & m.studentId.isNotNull()))
        .get();
    final deletes = await select(pendingDeletes).get();

    final sentExams = {for (final e in dirtyExams) e.remoteId: e.updatedAt};
    final sentMarks = <String, DateTime>{};
    final marks = <Map<String, Object?>>[];
    for (final m in dirtyMarks) {
      final e = allExams[m.examId]!;
      sentMarks['${e.remoteId}/${m.studentId}'] = m.updatedAt;
      marks.add({
        'examId': e.remoteId,
        'studentId': m.studentId,
        'marks': m.obtained,
        'status': m.status.name,
        'updatedAt': _ms(m.updatedAt),
      });
    }
    for (final d in deletes.where((d) => d.kind == 'mark')) {
      marks.add({'examId': d.examRemoteId, 'studentId': d.studentId, 'deleted': true, 'updatedAt': _ms(d.at)});
    }
    return SentChanges(
      {
        'exams': [
          for (final e in dirtyExams)
            {
              'id': e.remoteId,
              'classId': e.classId,
              'subject': e.subject,
              'title': e.title,
              'fullMarks': e.fullMarks,
              'updatedAt': _ms(e.updatedAt),
            }
        ],
        'deletedExams': [for (final d in deletes.where((d) => d.kind == 'exam')) d.examRemoteId],
        'marks': marks,
      },
      sentExams,
      sentMarks,
      [for (final d in deletes) d.id],
    );
  }

  /// Takes in the server's answer to [sent]. Returns the classes whose answer
  /// sheet photo must be downloaded, and messages about refused changes.
  Future<({List<int> fetchTemplates, List<String> refused})> applySnapshot(
          Snapshot snap, SentChanges sent) =>
      transaction(() async {
        final refused = <String>[];
        final rejected = <String>{};
        for (final r in (snap['rejected'] as List? ?? const [])) {
          rejected.add('${r['kind']}:${r['id']}');
          refused.add('${r['reason']}');
        }

        // 1. What the server took is no longer dirty, if unchanged since.
        for (final e in sent.exams.entries) {
          await (update(exams)
                ..where((x) => x.remoteId.equals(e.key) & x.updatedAt.equals(e.value)))
              .write(const ExamsCompanion(dirty: Value(false)));
        }
        final examIdByRemote = {for (final e in await select(exams).get()) e.remoteId: e.id};
        for (final m in sent.marks.entries) {
          final [remote, student] = m.key.split('/');
          final examId = examIdByRemote[remote];
          if (examId == null) continue;
          await (update(markEntries)
                ..where((x) =>
                    x.examId.equals(examId) &
                    x.studentId.equals(int.parse(student)) &
                    x.updatedAt.equals(m.value)))
              .write(const MarkEntriesCompanion(dirty: Value(false)));
        }
        await (delete(pendingDeletes)..where((d) => d.id.isIn(sent.deleteIds))).go();
        // A teacher may delete a row while a request is on the wire.
        final pending = await select(pendingDeletes).get();
        final deletedExams = {for (final d in pending) if (d.kind == 'exam') d.examRemoteId};
        final deletedMarks = {
          for (final d in pending)
            if (d.kind == 'mark') '${d.examRemoteId}/${d.studentId}'
        };

        // 2. Classes and students: the server's list is the truth.
        final classes = (snap['classes'] as List).cast<Map<String, dynamic>>();
        final classIds = [for (final c in classes) c['id'] as int];
        await (delete(classRooms)..where((c) => c.id.isNotIn(classIds))).go();
        final fetch = <int>[];
        for (final c in classes) {
          final id = c['id'] as int;
          await into(classRooms).insertOnConflictUpdate(ClassRoomsCompanion.insert(
            id: Value(id),
            name: c['name'] as String,
            section: Value(c['section'] as String? ?? ''),
            subjects: Value((c['subjects'] as List).join('\n')),
          ));
          final list = (c['students'] as List).cast<Map<String, dynamic>>();
          await (delete(students)
                ..where((s) => s.classId.equals(id) & s.id.isNotIn([for (final s in list) s['id'] as int])))
              .go();
          for (final s in list) {
            await into(students).insertOnConflictUpdate(StudentsCompanion.insert(
              id: Value(s['id'] as int),
              classId: id,
              roll: s['rollNo'] as int,
              rollLabel: Value(s['roll'] as String),
              name: s['name'] as String,
            ));
          }

          // 3. Sheet setup: download a newer one unless the teacher changed theirs.
          final tpl = c['template'] as Map<String, dynamic>?;
          if (tpl != null) {
            final mine = await getTemplate(id);
            final at = _date(tpl['updatedAt']);
            if (mine == null || (!mine.dirty && mine.updatedAt.isBefore(at))) {
              fetch.add(id);
            } else if (!mine.dirty) {
              await (update(sheetTemplates)..where((t) => t.classId.equals(id)))
                  .write(SheetTemplatesCompanion(setBy: Value(tpl['by'] as String? ?? '')));
            }
          }
        }

        // 4. Exams: newer side wins; exams the server no longer has go,
        // unless they are new here and not uploaded yet.
        final serverExams = (snap['exams'] as List).cast<Map<String, dynamic>>();
        final serverIds = {for (final e in serverExams) e['id'] as String};
        for (final e in serverExams) {
          if (deletedExams.contains(e['id'])) continue;
          final at = _date(e['updatedAt']);
          final mine = await (select(exams)..where((x) => x.remoteId.equals(e['id'] as String))).getSingleOrNull();
          final row = ExamsCompanion(
            classId: Value(e['classId'] as int),
            subject: Value(e['subject'] as String),
            title: Value(e['title'] as String),
            fullMarks: Value((e['fullMarks'] as num).toDouble()),
            updatedAt: Value(at),
            dirty: const Value(false),
          );
          if (mine == null) {
            await into(exams).insert(row.copyWith(remoteId: Value(e['id'] as String)));
          } else if (!(mine.dirty && mine.updatedAt.isAfter(at))) {
            await (update(exams)..where((x) => x.id.equals(mine.id))).write(row);
          }
        }
        await (delete(exams)..where((x) => x.remoteId.isNotIn(serverIds) & x.dirty.not())).go();
        for (final key in rejected.where((k) => k.startsWith('exam:'))) {
          // Refused for good (e.g. the subject was taken away): stop sending it.
          await (delete(exams)..where((x) => x.remoteId.equals(key.substring(5)))).go();
        }

        // 5. Marks, the same way. Sheets not matched to a student stay here.
        final localExams = {for (final e in await select(exams).get()) e.remoteId: e.id};
        final serverMarks = <String, Map<String, dynamic>>{
          for (final m in (snap['marks'] as List).cast<Map<String, dynamic>>())
            '${m['examId']}/${m['studentId']}': m
        };
        for (final m in serverMarks.values) {
          if (deletedMarks.contains('${m['examId']}/${m['studentId']}')) continue;
          final examId = localExams[m['examId']];
          if (examId == null) continue;
          final studentId = m['studentId'] as int;
          final at = _date(m['updatedAt']);
          final status = MarkStatus.values.byName(m['status'] as String);
          final mine = await (select(markEntries)
                ..where((x) => x.examId.equals(examId) & x.studentId.equals(studentId)))
              .getSingleOrNull();
          if (mine != null && mine.dirty && mine.updatedAt.isAfter(at)) continue;
          final row = MarkEntriesCompanion(
            obtained: Value((m['marks'] as num?)?.toDouble()),
            status: Value(status),
            updatedAt: Value(at),
            dirty: const Value(false),
          );
          if (mine == null) {
            await into(markEntries).insert(row.copyWith(
                examId: Value(examId), studentId: Value(studentId), confidence: const Value(1)));
          } else {
            await (update(markEntries)..where((x) => x.id.equals(mine.id))).write(row.copyWith(
                flags: status == MarkStatus.flagged && mine.status == MarkStatus.flagged
                    ? const Value.absent()
                    : const Value('')));
          }
        }
        for (final row in await (select(markEntries)
              ..where((x) => x.studentId.isNotNull() & x.dirty.not()))
            .get()) {
          final remote = (await (select(exams)..where((e) => e.id.equals(row.examId))).getSingle()).remoteId;
          final key = '$remote/${row.studentId}';
          if (!serverMarks.containsKey(key) && !rejected.contains('mark:$key')) {
            await (delete(markEntries)..where((x) => x.id.equals(row.id))).go();
          }
        }
        return (fetchTemplates: fetch, refused: refused);
      });

  /// A photo downloaded from the server: not dirty, so it is not sent back.
  Future<void> storeServerTemplate(int classId, Uint8List photo, Map<String, dynamic> tpl) =>
      into(sheetTemplates).insertOnConflictUpdate(SheetTemplatesCompanion.insert(
        classId: Value(classId),
        reference: photo,
        marksBox: tpl['marksBox'] as String,
        rollBox: tpl['rollBox'] as String,
        nameBox: tpl['nameBox'] as String,
        updatedAt: Value(_date(tpl['updatedAt'])),
        setBy: Value(tpl['by'] as String? ?? ''),
        dirty: const Value(false),
      ));

  Future<List<SheetTemplate>> dirtyTemplates() =>
      (select(sheetTemplates)..where((t) => t.dirty)).get();

  /// After the server took an upload: its time, so the next sync sees no change.
  Future<void> templateUploaded(SheetTemplate t, DateTime serverTime, String by) =>
      (update(sheetTemplates)
            ..where((x) => x.classId.equals(t.classId) & x.updatedAt.equals(t.updatedAt)))
          .write(SheetTemplatesCompanion(updatedAt: Value(serverTime), dirty: const Value(false), setBy: Value(by)));
}
