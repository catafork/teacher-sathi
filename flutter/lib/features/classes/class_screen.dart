import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import 'home_screen.dart';

final classProvider = StreamProvider.autoDispose
    .family<ClassRoom?, int>((ref, id) => ref.watch(dbProvider).watchClass(id));
final studentsProvider = StreamProvider.autoDispose
    .family<List<Student>, int>((ref, id) => ref.watch(dbProvider).watchStudents(id));
final templateProvider = StreamProvider.autoDispose
    .family<SheetTemplate?, int>((ref, id) => ref.watch(dbProvider).watchTemplate(id));
final examsProvider = StreamProvider.autoDispose
    .family<List<ExamProgress>, int>((ref, id) => ref.watch(dbProvider).watchExams(id));

/// A class as three steps: students (from the school), answer sheet setup, exams.
class ClassScreen extends ConsumerWidget {
  const ClassScreen(this.classId, {super.key});
  final int classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(classProvider(classId)).value;
    if (room == null) {
      return Scaffold(
          appBar: AppBar(),
          body: const EmptyState(
              icon: Icons.group_off_outlined,
              title: 'This class is no longer yours',
              body: 'The school\'s admin may have moved it to another teacher.'));
    }
    final students = ref.watch(studentsProvider(classId)).value ?? const [];
    final template = ref.watch(templateProvider(classId)).value;
    final exams = ref.watch(examsProvider(classId)).value ?? const [];
    final haveStudents = students.isNotEmpty;
    final haveTemplate = template != null;
    void newExam() => showModalBottomSheet<void>(
        context: context, isScrollControlled: true, builder: (_) => _NewExamSheet(room));

    return Scaffold(
      appBar: AppBar(title: Text(classTitle(room))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        Text(subjectsOf(room).join(', '), style: const TextStyle(color: Tone.muted, fontSize: 16)),
        const SizedBox(height: 16),
        StepCard(
          number: 1,
          title: 'Students',
          detail: haveStudents
              ? '${students.length} students, from the school. Tap to see the list.'
              : 'The school has not added this class\'s students yet. Ask the admin; '
                  'they appear here by themselves.',
          done: haveStudents,
          next: !haveStudents,
          onTap: () => context.push('/class/$classId/register'),
        ),
        const SizedBox(height: 12),
        StepCard(
          number: 2,
          title: 'Scanning without internet (optional)',
          detail: haveTemplate
              ? 'Set up${template.setBy.isNotEmpty ? ' by ${template.setBy}' : ''}: the phone can read '
                  'sheets by itself when there is no internet. Tap to redo it if the cover changes.'
              : 'Not needed with internet: the school server reads each whole sheet. To scan '
                  'without internet too, photograph one cover and show where the marks, roll number '
                  'and name are.',
          done: haveTemplate,
          next: false,
          action: 'Set up the answer sheet',
          onTap: () => context.push('/class/$classId/template'),
        ),
        const SizedBox(height: 12),
        StepCard(
          number: 3,
          title: 'Exams',
          detail: exams.isEmpty
              ? 'Create one exam for each test, such as "First Terminal", then scan its sheets.'
              : '${exams.length} ${exams.length == 1 ? 'exam' : 'exams'} below.',
          done: exams.isNotEmpty,
          next: haveStudents && exams.isEmpty,
          action: 'Create an exam',
          onTap: exams.isEmpty ? newExam : null,
        ),
        if (exams.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 24, 0, 8),
            child: Row(children: [
              const Expanded(child: Text('Exams', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              TextButton.icon(onPressed: newExam, icon: const Icon(Icons.add), label: const Text('New exam')),
            ]),
          ),
          for (final p in exams)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ActionCard(
                icon: Icons.assignment_outlined,
                color: p.flagged > 0 ? Tone.flag : Tone.primary,
                title: '${p.exam.subject}, ${p.exam.title}',
                detail: '${p.done} of ${p.students} entered, out of '
                    '${formatMarks(p.exam.fullMarks)}'
                    '${p.flagged > 0 ? '. ${p.flagged} to check' : ''}',
                onTap: () => context.push('/exam/${p.exam.id}'),
              ),
            ),
        ],
      ]),
    );
  }
}

class _NewExamSheet extends ConsumerStatefulWidget {
  const _NewExamSheet(this.room);
  final ClassRoom room;
  @override
  ConsumerState<_NewExamSheet> createState() => _NewExamSheetState();
}

class _NewExamSheetState extends ConsumerState<_NewExamSheet> {
  final _form = GlobalKey<FormState>();
  late String? _subject = subjectsOf(widget.room).length == 1 ? subjectsOf(widget.room).first : null;
  final _title = TextEditingController();
  final _full = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _full.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final id = await ref.read(dbProvider).addExam(
        widget.room.id, _subject!, _title.text.trim(), double.parse(_full.text.trim()));
    if (!mounted) return;
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.push('/exam/$id');
  }

  @override
  Widget build(BuildContext context) {
    final subjects = subjectsOf(widget.room);
    return FormSheet(
        formKey: _form,
        title: 'New exam',
        action: 'Create exam',
        onSave: _save,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _subject,
            decoration: const InputDecoration(labelText: 'Subject'),
            items: [for (final s in subjects) DropdownMenuItem(value: s, child: Text(s))],
            onChanged: (v) => setState(() => _subject = v),
            validator: (v) => v == null ? 'Choose the subject' : null,
          ),
          TextFormField(
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Exam', hintText: 'First Terminal'),
              validator: (v) => v!.trim().isEmpty ? 'Type the exam\'s name'
                  : v.trim().length > 100 ? 'Use at most 100 characters' : null),
          TextFormField(
              controller: _full,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Full marks', hintText: '20', helperText: 'The number written under the line, like the 20 in 15/20'),
              validator: (v) {
                final n = double.tryParse(v!.trim());
                return n == null || n <= 0 || !validMarks(n, 1000)
                    ? 'Use whole or half marks from 0.5 to 1000'
                    : null;
              }),
        ]);
  }
}
