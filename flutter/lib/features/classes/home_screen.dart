import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../services/sync_service.dart';

final classesProvider =
    StreamProvider.autoDispose<List<ClassRoom>>((ref) => ref.watch(dbProvider).watchClasses());

String classTitle(ClassRoom c) => c.section.isEmpty ? c.name : '${c.name} ${c.section}';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(classesProvider);
    final name = ref.watch(sessionProvider).name.split(' ').first;
    final sync = ref.read(syncProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Sathi'), actions: [
        IconButton(
            tooltip: 'How the app works',
            onPressed: () => context.push('/guide'),
            icon: const Icon(Icons.help_outline)),
        IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined)),
      ]),
      body: RefreshIndicator(
        onRefresh: sync.sync,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
          Text(name.isEmpty ? 'Your classes' : 'Namaste, $name',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const SyncBanner(),
          const SizedBox(height: 16),
          ...switch (classes) {
            AsyncError(:final error) => [Text('Could not open classes: $error')],
            AsyncData(:final value) when value.isEmpty => [
                const SizedBox(height: 24),
                const EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No classes yet',
                    body: 'Your school\'s admin gives you your classes on the Teacher Sathi dashboard. '
                        'Once they have, pull down here to check again.'),
              ],
            AsyncData(:final value) => [
                const Text('Tap a class to set it up or scan.', style: TextStyle(color: Tone.muted)),
                const SizedBox(height: 8),
                for (final c in value) Padding(padding: const EdgeInsets.only(bottom: 12), child: _ClassCard(c)),
              ],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ]),
      ),
    );
  }
}

/// The next thing to do in a class, in one line.
class _ClassCard extends ConsumerWidget {
  const _ClassCard(this.room);
  final ClassRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider);
    return StreamBuilder(
      stream: db.watchStudents(room.id),
      builder: (_, students) => StreamBuilder(
          stream: db.watchExams(room.id),
          builder: (_, exams) {
            final n = students.data?.length ?? 0;
            final e = exams.data ?? const <ExamProgress>[];
            final toCheck = e.fold(0, (a, p) => a + p.flagged);
            final (detail, color) = n == 0
                ? ('No students yet: ask the admin to add them', Tone.amber)
                : e.isEmpty
                        ? ('Next: create an exam', Tone.flag)
                        : toCheck > 0
                            ? ('$toCheck ${toCheck == 1 ? 'sheet' : 'sheets'} to check', Tone.flag)
                            : ('${e.length} ${e.length == 1 ? 'exam' : 'exams'}, $n students', Tone.ok);
            return Card(
              child: ListTile(
                onTap: () => context.push('/class/${room.id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const Icon(Icons.groups_outlined, size: 30, color: Tone.primary),
                title: Text(classTitle(room), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(subjectsOf(room).join(', ')),
                  const SizedBox(height: 2),
                  Text(detail, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                ]),
                trailing: const Icon(Icons.chevron_right),
              ),
            );
          },
        ),
    );
  }
}

/// Whether the marks have reached the school, in words. Tap to sync now.
class SyncBanner extends ConsumerWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(syncProvider);
    final pending = ref.watch(pendingProvider).value ?? 0;
    final unmatched = ref.watch(unmatchedProvider).value ?? 0;
    String when(DateTime? t) {
      if (t == null) return 'not yet';
      final d = DateTime.now().difference(t);
      if (d.inMinutes < 1) return 'just now';
      if (d.inHours < 1) return '${d.inMinutes} min ago';
      if (d.inDays < 1) return '${d.inHours} h ago';
      return '${t.day}/${t.month} ${t.hour}:${t.minute.toString().padLeft(2, '0')}';
    }

    final waiting = '$pending ${pending == 1 ? 'change' : 'changes'}';
    final (icon, color, text) = switch (s.phase) {
      SyncPhase.syncing => (Icons.sync, Tone.primary, 'Sending to the school…'),
      SyncPhase.offline => (
          Icons.cloud_off_outlined,
          Tone.amber,
          pending > 0
              ? 'No internet. $waiting saved on this phone, sent when you are online.'
              : 'No internet. Your work is saved on this phone.'
        ),
      SyncPhase.failed => (Icons.error_outline, Tone.flag, s.message ?? 'Could not reach the school.'),
      SyncPhase.idle when pending > 0 => (Icons.cloud_upload_outlined, Tone.amber, '$waiting waiting to send.'),
      SyncPhase.idle when unmatched > 0 => (Icons.fact_check_outlined, Tone.amber,
          '$unmatched unmatched sheets on this phone. Choose students in Review before syncing.'),
      SyncPhase.idle when s.refused.isNotEmpty => (Icons.error_outline, Tone.flag, 'The school declined some changes.'),
      SyncPhase.idle => (Icons.cloud_done_outlined, Tone.ok, 'Everything sent to the school (${when(s.lastSynced)}).'),
    };
    return Material(
      color: color.withValues(alpha: .08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: color.withValues(alpha: .4))),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: s.phase == SyncPhase.syncing ? null : ref.read(syncProvider.notifier).sync,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
              if (s.phase != SyncPhase.syncing) Text('Sync now', style: TextStyle(color: color, fontSize: 13)),
            ]),
            for (final r in s.refused.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 34),
                child: Text('Not accepted: $r', style: const TextStyle(color: Tone.flag, fontSize: 13)),
              ),
          ]),
        ),
      ),
    );
  }
}
