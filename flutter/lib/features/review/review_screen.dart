import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../classes/exam_screen.dart';

final reviewProvider = StreamProvider.autoDispose
    .family<List<ReviewRow>, int>((ref, id) => ref.watch(dbProvider).watchReview(id));

enum _Filter { flagged, missing, all }

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen(this.examId, {super.key});
  final int examId;
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  _Filter? _filter;

  @override
  Widget build(BuildContext context) {
    final exam = ref.watch(examProvider(widget.examId)).value?.exam;
    final rows = ref.watch(reviewProvider(widget.examId)).value;
    if (rows == null || exam == null) {
      return Scaffold(appBar: AppBar(title: const Text('Review')));
    }
    final flagged = rows.where((r) => r.flagged).toList();
    final missing = rows.where((r) => r.missing).toList();
    final filter = _filter ?? (flagged.isNotEmpty ? _Filter.flagged : _Filter.all);
    final shown = switch (filter) {
      _Filter.flagged => flagged,
      _Filter.missing => missing,
      _Filter.all => rows,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Review')),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(spacing: 8, children: [
            for (final (f, label) in [
              (_Filter.flagged, 'To check (${flagged.length})'),
              (_Filter.missing, 'Missing (${missing.length})'),
              (_Filter.all, 'All (${rows.length})'),
            ])
              ChoiceChip(
                  label: Text(label),
                  selected: filter == f,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = f)),
          ]),
        ),
        if (filter == _Filter.missing && missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                  onPressed: () => _markAbsent(missing),
                  child: Text('Mark all ${missing.length} absent')),
            ),
          ),
        Expanded(
          child: shown.isEmpty
              ? EmptyState(
                  icon: Icons.check_circle_outline,
                  title: filter == _Filter.flagged ? 'Nothing to check' : 'Nobody is missing',
                  body: filter == _Filter.flagged
                      ? 'Sheets the app is unsure about appear here.'
                      : 'Every student has marks or is marked absent.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _RowCard(shown[i], () => _edit(exam, shown[i], missing))),
        ),
      ]),
    );
  }

  Future<void> _markAbsent(List<ReviewRow> missing) async {
    if (!await confirm(context,
        title: 'Mark ${missing.length} absent?',
        body: 'They will be exported as AB. You can change any of them later.',
        action: 'Mark absent')) {
      return;
    }
    for (final r in missing) {
      await ref.read(dbProvider).setMark(examId: widget.examId, studentId: r.student!.id);
    }
  }

  void _edit(Exam exam, ReviewRow row, List<ReviewRow> missing) =>
      showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => EditMarkSheet(
              exam: exam, row: row, candidates: [for (final m in missing) m.student!]));
}

class _RowCard extends StatelessWidget {
  const _RowCard(this.row, this.onTap);
  final ReviewRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    final flags = e == null ? const <String>{} : splitFlags(e.flags);
    final amber = flags.length == 1 && flags.contains('duplicate');
    final colour = !row.flagged
        ? Tone.line
        : amber
            ? Tone.amber
            : Tone.flag;
    final marks = switch (e) {
      null => '-',
      MarkEntry(status: MarkStatus.absent) => 'AB',
      MarkEntry(obtained: null) => '?',
      MarkEntry(:final obtained?) => formatMarks(obtained),
    };
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colour, width: row.flagged ? 1.5 : 1)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            SizedBox(
                width: 36,
                child: Text(row.student?.roll.toString() ?? '?',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: Tone.muted))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row.student?.name ?? 'Unknown student',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                if (row.flagged)
                  Text(flags.map(flagText).join('. '),
                      style: TextStyle(color: colour, fontSize: 13)),
              ]),
            ),
            const SizedBox(width: 12),
            Text(marks,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: e == null
                        ? Tone.muted
                        : row.flagged
                            ? colour
                            : null)),
          ]),
        ),
      ),
    );
  }
}

class EditMarkSheet extends ConsumerStatefulWidget {
  const EditMarkSheet(
      {super.key, required this.exam, required this.row, required this.candidates});
  final Exam exam;
  final ReviewRow row;

  /// Students without marks: who an unmatched or mismatched sheet could be.
  final List<Student> candidates;
  @override
  ConsumerState<EditMarkSheet> createState() => _EditMarkSheetState();
}

class _EditMarkSheetState extends ConsumerState<EditMarkSheet> {
  late final _marks = TextEditingController(
      text: widget.row.entry?.obtained == null
          ? ''
          : formatMarks(widget.row.entry!.obtained!));
  late int? _studentId = widget.row.student?.id;
  String? _error;

  @override
  void dispose() {
    _marks.dispose();
    super.dispose();
  }

  Future<void> _save({required bool absent}) async {
    final full = widget.exam.fullMarks;
    final v = double.tryParse(_marks.text.trim());
    if (_studentId == null) return setState(() => _error = 'Choose the student');
    if (!absent && (v == null || !validMarks(v, full))) {
      return setState(() => _error = 'Enter whole or half marks from 0 to ${formatMarks(full)}');
    }
    try {
      await ref.read(dbProvider).setMark(
          examId: widget.exam.id,
          entryId: widget.row.entry?.id,
          studentId: _studentId!,
          obtained: absent ? null : v);
      if (mounted) Navigator.pop(context);
    } on StateError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.row.entry;
    final student = widget.row.student;
    final pickStudent = student == null || widget.row.flagged;
    final options = [?student, ...widget.candidates.where((s) => s.id != student?.id)];
    return Padding(
      padding:
          EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text(
                    student == null
                        ? 'Whose sheet is this?'
                        : '${student.roll}. ${student.name}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                if (e?.marksCrop != null)
                  Row(spacing: 12, children: [
                    Expanded(child: _Crop(e!.marksCrop!, 130)),
                    if (e.nameCrop != null || e.rollCrop != null)
                      Expanded(
                          flex: 2,
                          child: Column(spacing: 8, children: [
                            if (e.nameCrop != null) _Crop(e.nameCrop!, 61),
                            if (e.rollCrop != null) _Crop(e.rollCrop!, 61),
                          ])),
                  ]),
                if (e != null && e.readNote.isNotEmpty)
                  Text('Read on the sheet: ${e.readNote}',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                if (e != null && e.toRead)
                  Text('Waiting for the school reader. You can confirm the marks here.',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                if (pickStudent)
                  DropdownButtonFormField<int>(
                    initialValue: _studentId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Student'),
                    items: [
                      for (final s in options)
                        DropdownMenuItem(value: s.id, child: Text('${s.roll}. ${s.name}')),
                    ],
                    onChanged: (v) => setState(() => _studentId = v),
                  ),
                TextField(
                  controller: _marks,
                  autofocus: e?.marksCrop == null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onSubmitted: (_) => _save(absent: false),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                      labelText: 'Marks',
                      errorText: _error,
                      suffixText: '/ ${formatMarks(widget.exam.fullMarks)}'),
                ),
                Row(spacing: 12, children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () => _save(absent: true),
                          child: const Text('Absent'))),
                  Expanded(
                      flex: 2,
                      child: FilledButton(
                          onPressed: () => _save(absent: false),
                          child: const Text('Save marks'))),
                ]),
                if (e != null)
                  TextButton(
                      onPressed: () async {
                        await ref.read(dbProvider).deleteMark(e.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Remove these marks and scan again')),
              ]),
        ),
      ),
    );
  }
}

class _Crop extends StatelessWidget {
  const _Crop(this.bytes, this.height);
  final Uint8List bytes;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
            height: height,
            width: double.infinity,
            color: Tone.paper,
            child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true)),
      );
}
