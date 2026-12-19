import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/export_service.dart';
import '../classes/class_screen.dart';
import '../classes/exam_screen.dart';
import '../classes/home_screen.dart';
import '../review/review_screen.dart';

const _xlsx = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

class ExportScreen extends ConsumerWidget {
  const ExportScreen(this.examId, {super.key});
  final int examId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = ref.watch(examProvider(examId)).value?.exam;
    final rows = ref.watch(reviewProvider(examId)).value;
    final room = exam == null ? null : ref.watch(classProvider(exam.classId)).value;
    if (exam == null || rows == null || room == null) {
      return Scaffold(appBar: AppBar(title: const Text('Export')));
    }
    final flagged = rows.where((r) => r.flagged).length;
    final missing = rows.where((r) => r.missing).length;
    final name = exportFileName(room, exam);

    Future<void> share(String ext, String mime, List<int> bytes) async {
      try {
        final f = File(p.join((await getTemporaryDirectory()).path, '$name.$ext'));
        await f.writeAsBytes(bytes, flush: true);
        await SharePlus.instance
            .share(ShareParams(files: [XFile(f.path, mimeType: mime)]));
      } catch (e) {
        if (context.mounted) showMessage(context, 'Could not share the file: $e');
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Export')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${classTitle(room)}, ${exam.subject}, ${exam.title}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Columns: Roll No, Name, Marks. Absent students show AB.',
            style: TextStyle(color: Tone.muted)),
        const SizedBox(height: 16),
        if (flagged > 0 || missing > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFFFFF3F2),
                borderRadius: BorderRadius.circular(12)),
            child: Text(
                [
                  if (flagged > 0) '$flagged still to check in Review.',
                  if (missing > 0) '$missing without marks; they will be blank.',
                ].join(' '),
                style: const TextStyle(color: Tone.flag, fontWeight: FontWeight.w600)),
          ),
        ActionCard(
            icon: Icons.ios_share,
            title: 'Share Excel',
            detail: 'Viber, WhatsApp, Drive or email',
            onTap: () => share('xlsx', _xlsx, buildExcel(room, exam, rows))),
        const SizedBox(height: 12),
        ActionCard(
            icon: Icons.download_outlined,
            title: 'Save Excel on this phone',
            detail: '$name.xlsx',
            onTap: () async {
              try {
                final saved = await FilePicker.saveFile(
                    fileName: '$name.xlsx',
                    bytes: buildExcel(room, exam, rows),
                    mimeType: _xlsx);
                if (saved != null && context.mounted) {
                  showMessage(context, 'Excel file saved');
                }
              } catch (e) {
                if (context.mounted) showMessage(context, 'Could not save the file: $e');
              }
            }),
        const SizedBox(height: 12),
        ActionCard(
            icon: Icons.notes,
            title: 'Share CSV',
            detail: 'For other software',
            onTap: () => share('csv', 'text/csv', buildCsv(rows))),
      ]),
    );
  }
}
