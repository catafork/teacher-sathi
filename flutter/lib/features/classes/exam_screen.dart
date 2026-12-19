import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';

final examProvider = StreamProvider.autoDispose
    .family<ExamProgress?, int>((ref, id) => ref.watch(dbProvider).watchExam(id));

class ExamScreen extends ConsumerWidget {
  const ExamScreen(this.examId, {super.key});
  final int examId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(examProvider(examId)).value;
    if (p == null) return Scaffold(appBar: AppBar());
    final blocker = p.students == 0 ? 'The class has no students yet: ask the admin' : null;
    final left = p.students - p.done;
    return Scaffold(
      appBar: AppBar(title: Text('${p.exam.subject}, ${p.exam.title}'), actions: [
        IconButton(
          tooltip: 'Delete exam',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirm(context,
                title: 'Delete this exam?',
                body: 'Its marks are deleted on this phone and for the school.',
                action: 'Delete exam')) {
              if (context.mounted) context.pop();
              await ref.read(dbProvider).deleteExam(examId);
            }
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${p.done} of ${p.students}',
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700)),
        Text('students entered, out of ${formatMarks(p.exam.fullMarks)} marks',
            style: const TextStyle(color: Tone.muted)),
        const SizedBox(height: 12),
        LinearProgressIndicator(
            value: p.students == 0 ? 0 : p.done / p.students,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: Tone.ok,
            backgroundColor: Tone.line),
        const SizedBox(height: 24),
        ActionCard(
          icon: Icons.document_scanner_outlined,
          title: 'Scan',
          detail: blocker ?? 'Slide sheets under the phone, or pick photos',
          onTap: () => blocker == null
              ? context.push('/exam/$examId/scan')
              : context.push('/class/${p.exam.classId}'),
        ),
        const SizedBox(height: 12),
        ActionCard(
          icon: Icons.fact_check_outlined,
          color: p.flagged > 0 ? Tone.flag : Tone.primary,
          title: 'Review',
          detail: p.flagged > 0
              ? '${p.flagged} to check'
              : left > 0
                  ? '$left without marks'
                  : 'All students entered',
          onTap: p.students == 0 ? null : () => context.push('/exam/$examId/review'),
        ),
        const SizedBox(height: 12),
        ActionCard(
          icon: Icons.ios_share,
          title: 'Export',
          detail: 'Excel or CSV, share on Viber or WhatsApp',
          onTap: p.students == 0 ? null : () => context.push('/exam/$examId/export'),
        ),
      ]),
    );
  }
}
