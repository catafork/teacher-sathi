import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../classes/class_screen.dart';

/// The class's students as the school entered them. Read-only: the admin
/// changes the list on the dashboard and it arrives at the next sync.
class RegisterScreen extends ConsumerWidget {
  const RegisterScreen(this.classId, {super.key});
  final int classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsProvider(classId)).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text('Students (${students.length})')),
      body: students.isEmpty
          ? const EmptyState(
              icon: Icons.groups_outlined,
              title: 'No students yet',
              body: 'The school\'s admin adds the students on the dashboard. They appear here by themselves.')
          : ListView(children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                    'This list comes from the school. The app finds each sheet\'s student by the '
                    'number at the end of the roll. To change a name or roll, ask the admin.',
                    style: TextStyle(color: Tone.muted)),
              ),
              for (final s in students)
                ListTile(
                  leading: CircleAvatar(
                      backgroundColor: Tone.paper,
                      foregroundColor: Tone.primary,
                      child: Text('${s.roll}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  title: Text(s.name),
                  subtitle: s.rollLabel.isNotEmpty && s.rollLabel != '${s.roll}' ? Text(s.rollLabel) : null,
                ),
            ]),
    );
  }
}
