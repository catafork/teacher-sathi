import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Tone.muted),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Tone.muted, height: 1.4)),
          ]),
        ),
      );
}

/// A large tappable row: icon, title, one line of detail.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.onTap,
    this.color = Tone.primary,
  });
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Card(
      child: ListTile(
        onTap: onTap,
        enabled: enabled,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon, size: 30, color: enabled ? color : Tone.muted),
        title: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        subtitle: Text(detail),
        trailing: enabled ? const Icon(Icons.chevron_right) : null,
      ),
    );
  }
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(BuildContext context,
        {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Shared bottom-sheet form layout.
class FormSheet extends StatelessWidget {
  const FormSheet(
      {super.key,
      required this.formKey,
      required this.title,
      required this.action,
      required this.onSave,
      required this.children});
  final GlobalKey<FormState> formKey;
  final String title;
  final String action;
  final VoidCallback onSave;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              key: formKey,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Text(title,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    ...children,
                    FilledButton(onPressed: onSave, child: Text(action)),
                  ]),
            ),
          ),
        ),
      );
}

/// A numbered step: done (green tick), next (highlighted) or later (grey).
class StepCard extends StatelessWidget {
  const StepCard({
    super.key,
    required this.number,
    required this.title,
    required this.detail,
    required this.done,
    required this.next,
    this.action,
    this.onTap,
  });
  final int number;
  final String title, detail;
  final bool done, next;

  /// The button text when this is the next step, e.g. "Set up now".
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = done ? Tone.ok : next ? Tone.primary : Tone.muted;
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: next ? Tone.primary : Tone.line, width: next ? 2 : 1)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: done ? Tone.ok : Colors.white,
              foregroundColor: done ? Colors.white : color,
              child: done
                  ? const Icon(Icons.check, size: 18)
                  : Text('$number', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text(detail, style: const TextStyle(color: Tone.muted, height: 1.35)),
                if (next && action != null && onTap != null) ...[
                  const SizedBox(height: 6),
                  FilledButton(onPressed: onTap, child: Text(action!)),
                ],
              ]),
            ),
            if (onTap != null && !(next && action != null)) const Icon(Icons.chevron_right, color: Tone.muted),
          ]),
        ),
      ),
    );
  }
}
