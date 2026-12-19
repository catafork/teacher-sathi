import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../services/matcher.dart';
import 'scan_controller.dart';

/// After each sheet: what was read, big enough to check from arm's length,
/// and one tap to accept it or fix it.
class ConfirmPanel extends StatelessWidget {
  const ConfirmPanel(
    this.o, {
    super.key,
    required this.busy,
    required this.onCorrect,
    required this.onFix,
    required this.onSkip,
    required this.onKeepEarlier,
  });
  final ScanOutcome o;
  final bool busy;
  final VoidCallback onCorrect, onFix, onSkip, onKeepEarlier;

  @override
  Widget build(BuildContext context) {
    final duplicate = o.kind == ScanKind.duplicate;
    final changed = duplicate && o.earlier != null && o.earlier != o.marks;
    final colour = switch (o.kind) {
      ScanKind.ok => Tone.ok,
      ScanKind.duplicate => Tone.amber,
      _ => Tone.flag,
    };
    final notes = [
      if (duplicate)
        changed
            ? 'Already scanned with ${formatMarks(o.earlier!)}. This sheet says ${o.marks == null ? '?' : formatMarks(o.marks!)}.'
            : 'Already scanned.',
      if (o.notInClass)
        'Nobody in this class\'s list has this name or roll number. Is it another class\'s sheet? '
            'If the student is missing, ask the admin to add them; or tap Fix.'
      else if (!duplicate)
        ...o.flags.map(flagText),
      if (o.byPhone) 'Read by the phone. Check carefully.',
    ];
    final big = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(64),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    );
    final plain = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(64),
      foregroundColor: Colors.white,
      side: const BorderSide(color: Colors.white70, width: 1.5),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    );

    return Container(
      width: double.infinity,
      color: colour,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.student != null
                          ? 'Roll ${o.student!.roll}'
                          : o.notInClass
                          ? 'Not in this class. The sheet says:'
                          : 'Student not recognised',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      o.student?.name ??
                          (o.notInClass ? o.written : 'Tap Fix and type the roll number'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: o.marks == null ? '?' : formatMarks(o.marks!),
                    ),
                    if (o.fullMarks != null)
                      TextSpan(
                        text: ' /${formatMarks(o.fullMarks!)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
          if (notes.isNotEmpty)
            Text(
              notes.join('. '),
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          if (duplicate && changed)
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: FilledButton(
                    style: big.copyWith(
                      backgroundColor: const WidgetStatePropertyAll(
                        Colors.white,
                      ),
                      foregroundColor: WidgetStatePropertyAll(colour),
                    ),
                    onPressed: busy || !o.complete ? null : onCorrect,
                    child: Text(
                      'Use ${o.marks == null ? '?' : formatMarks(o.marks!)}',
                    ),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    style: plain,
                    onPressed: busy ? null : onKeepEarlier,
                    child: Text('Keep ${formatMarks(o.earlier!)}'),
                  ),
                ),
              ],
            )
          else if (o.complete)
            FilledButton.icon(
              style: big.copyWith(
                backgroundColor: const WidgetStatePropertyAll(Colors.white),
                foregroundColor: WidgetStatePropertyAll(colour),
              ),
              onPressed: busy ? null : onCorrect,
              icon: const Icon(Icons.check, size: 28),
              label: const Text('Correct'),
            ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: plain,
                  onPressed: busy ? null : onFix,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Fix'),
                ),
              ),
              Expanded(
                child: OutlinedButton(
                  style: plain,
                  onPressed: busy ? null : onSkip,
                  child: const Text('Later'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The right student and marks, typed in one place.
class FixSheet extends StatefulWidget {
  const FixSheet({
    super.key,
    required this.students,
    required this.fullMarks,
    this.student,
    this.marks,
  });
  final List<StudentRef> students;
  final double fullMarks;
  final StudentRef? student;
  final double? marks;

  @override
  State<FixSheet> createState() => _FixSheetState();
}

class _FixSheetState extends State<FixSheet> {
  late final _roll = TextEditingController(
    text: widget.student?.roll.toString() ?? '',
  );
  late final _marks = TextEditingController(
    text: widget.marks == null ? '' : formatMarks(widget.marks!),
  );

  StudentRef? get _student {
    final n = int.tryParse(_roll.text.trim());
    return widget.students.where((s) => s.roll == n).firstOrNull;
  }

  double? get _value {
    final v = double.tryParse(_marks.text.trim());
    return v == null || !validMarks(v, widget.fullMarks) ? null : v;
  }

  @override
  void dispose() {
    _roll.dispose();
    _marks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _student, v = _value;
    final rollTyped = _roll.text.trim().isNotEmpty;
    final marksTyped = _marks.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          const Text(
            'Fix this sheet',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          TextField(
            controller: _roll,
            autofocus: widget.student == null,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 22),
            decoration: InputDecoration(
              labelText: 'Roll number',
              helperText:
                  s?.name ??
                  (rollTyped
                      ? 'No student with this roll number'
                      : 'The number at the end, such as 15'),
              helperStyle: TextStyle(
                fontSize: 16,
                fontWeight: s == null ? FontWeight.normal : FontWeight.w700,
                color: s == null && rollTyped ? Tone.flag : null,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: _marks,
            autofocus: widget.student != null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 22),
            decoration: InputDecoration(
              labelText: 'Marks',
              suffixText: 'out of ${formatMarks(widget.fullMarks)}',
              errorText: marksTyped && v == null
                  ? 'Use whole or half marks from 0 to ${formatMarks(widget.fullMarks)}'
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: s == null || v == null
                ? null
                : () => Navigator.pop(context, (s, v)),
            child: const Text('Save', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
