import 'dart:math';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' as drift show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../services/matcher.dart';
import '../../services/ocr_service.dart';
import '../../services/sheet_reader.dart';
import 'box_checks.dart';
import 'box_editor.dart';

final modelProvider = FutureProvider<Uint8List>(
  (_) async => (await rootBundle.load('assets/models/digits_int8.tflite')).buffer.asUint8List(),
);

/// The answer sheet setup, one step at a time: a photo, then each box, then a
/// look at all three before saving.
class TemplateScreen extends ConsumerStatefulWidget {
  const TemplateScreen(this.classId, {super.key});
  final int classId;
  @override
  ConsumerState<TemplateScreen> createState() => _TemplateScreenState();
}

enum _Stage { photo, marks, roll, name, summary }

const _kinds = {_Stage.marks: BoxKind.marks, _Stage.roll: BoxKind.roll, _Stage.name: BoxKind.name};

/// How each box looks and what the teacher is asked to do with it.
const _look = {
  BoxKind.marks: (
    label: 'Marks',
    color: Tone.flag,
    title: 'Put the red box on the marks',
    help:
        'Cover the circle where the checker writes the marks, like 15 over 20. '
        'Only the circle: not the logo or printed words.',
  ),
  BoxKind.roll: (
    label: 'Roll number',
    color: Tone.ok,
    title: 'Put the green box on the roll number',
    help:
        'Cover only where the roll number is written. If it has letters, like '
        'PUR080BEL016, cover just the last digits.',
  ),
  BoxKind.name: (
    label: 'Name',
    color: Tone.primary,
    title: 'Put the blue box on the name',
    help: 'Cover the written name on its line, not the printed word "Name".',
  ),
};

class _TemplateScreenState extends ConsumerState<TemplateScreen> {
  Uint8List? _photo;
  double _aspect = 1;
  _Stage _stage = _Stage.photo;
  bool _busy = true;
  final _boxes = Map<BoxKind, Rect>.of(startBoxes);
  final _checks = <BoxKind, BoxCheck>{};
  final _crops = <BoxKind, Uint8List>{};
  List<StudentRef> _students = const [];

  /// Bumped for each reading, so an old one finishing late is ignored.
  int _reading = 0;
  bool _readingNow = false;

  /// What the photo is zoomed to on the current step.
  Rect? _frame;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    _students = [
      for (final s in await db.getStudents(widget.classId)) StudentRef(s.id, s.roll, s.name),
    ];
    final t = await db.getTemplate(widget.classId);
    if (t != null) {
      Rect rect(String s) {
        final b = FracBox.parse(s);
        return Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
      }

      _boxes
        ..[BoxKind.marks] = rect(t.marksBox)
        ..[BoxKind.roll] = rect(t.rollBox)
        ..[BoxKind.name] = rect(t.nameBox);
      await _show(t.reference);
      _go(_Stage.summary);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _show(Uint8List jpg) async {
    final codec = await ui.instantiateImageCodec(jpg);
    final image = (await codec.getNextFrame()).image;
    final aspect = image.width / image.height;
    image.dispose();
    codec.dispose();
    if (mounted) {
      setState(() {
        _photo = jpg;
        _aspect = aspect;
      });
    }
  }

  Future<void> _take(ImageSource source) async {
    final f = await ImagePicker().pickImage(source: source);
    if (f == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _show(await prepareReference(await f.readAsBytes()));
      _boxes.addAll(startBoxes);
      _checks.clear();
      _crops.clear();
      _go(_Stage.marks);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not open that photo. Try another one.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _go(_Stage s) {
    final kind = _kinds[s];
    setState(() {
      _stage = s;
      _frame = kind == null ? null : _around(_boxes[kind]!);
    });
    if (s != _Stage.photo) _read();
  }

  /// The box with room around it, so the teacher sees where it should go.
  Rect _around(Rect box) => Rect.fromCenter(
    center: box.center,
    width: max(box.width * 2.4, 0.5),
    height: max(box.height * 2.4, 0.3),
  );

  FracBox _frac(BoxKind k) {
    final r = _boxes[k]!;
    return FracBox(r.left, r.top, r.right, r.bottom);
  }

  /// Reads all three boxes on the setup photo and says what was found.
  Future<void> _read() async {
    final photo = _photo;
    if (photo == null) return;
    final n = ++_reading;
    setState(() => _readingNow = true);
    try {
      final r = await readSheet(
        SheetJob(
          photo: photo,
          reference: photo,
          aligned: true,
          nameBox: _frac(BoxKind.name),
          rollBox: _frac(BoxKind.roll),
          marksBox: _frac(BoxKind.marks),
          model: await ref.read(modelProvider.future),
        ),
      );
      if (r == null) return;
      final name =
          _stage == _Stage.name || _stage == _Stage.summary || !_checks.containsKey(BoxKind.name)
          ? await ref.read(ocrProvider).readName(r.nameCrop)
          : null;
      if (!mounted || n != _reading) return;
      setState(() {
        _checks[BoxKind.marks] = checkMarks(r.marks, _boxes[BoxKind.marks]!);
        _checks[BoxKind.roll] = checkRoll(r.rolls, _boxes[BoxKind.roll]!, _students);
        if (name != null) _checks[BoxKind.name] = checkName(name, _boxes[BoxKind.name]!, _students);
        _crops
          ..[BoxKind.marks] = r.marksCrop
          ..[BoxKind.roll] = r.rollCrop
          ..[BoxKind.name] = r.nameCrop;
      });
    } catch (_) {
      // a reading that fails just leaves the last one shown
    } finally {
      if (mounted && n == _reading) setState(() => _readingNow = false);
    }
  }

  Future<void> _save() async {
    final bad = [
      for (final k in BoxKind.values)
        if (_checks[k]?.verdict == Verdict.bad) _look[k]!.label.toLowerCase(),
    ];
    if (bad.isNotEmpty) {
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Save anyway?'),
          content: Text(
            'The app could not read the ${bad.join(' or the ')} on this photo. '
            'That is fine for a blank sheet. On a checked sheet, move the box first, '
            'or scanning will not find it.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Go back')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save anyway')),
          ],
        ),
      );
      if (go != true) return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(dbProvider)
          .saveTemplate(
            SheetTemplatesCompanion.insert(
              classId: drift.Value(widget.classId),
              reference: _photo!,
              nameBox: _frac(BoxKind.name).toString(),
              rollBox: _frac(BoxKind.roll).toString(),
              marksBox: _frac(BoxKind.marks).toString(),
            ),
          );
      if (!mounted) return;
      showMessage(context, 'Answer sheet saved. You can scan this class now.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<BoxLook> get _looks => [
    for (final k in BoxKind.values)
      BoxLook(_look[k]!.label.split(' ').first, _look[k]!.color, _boxes[k]!),
  ];

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _stage == _Stage.photo || _stage == _Stage.summary || _photo == null,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Answer sheet setup'),
        actions: [
          if (_photo != null && !_busy && _stage != _Stage.photo)
            TextButton(onPressed: () => _go(_Stage.photo), child: const Text('New photo')),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : switch (_stage) {
              _Stage.photo => _photoStep(),
              _Stage.summary => _summary(),
              _ => _boxStep(_kinds[_stage]!),
            },
    ),
  );

  void _back() => _go(switch (_stage) {
    _Stage.roll => _Stage.marks,
    _Stage.name => _Stage.roll,
    _ => _Stage.photo,
  });

  Widget _steps() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Row(
      spacing: 6,
      children: [
        for (final (i, s) in [_Stage.photo, _Stage.marks, _Stage.roll, _Stage.name].indexed)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: s.index <= _stage.index ? Tone.primary : Tone.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Text(
                  ['Photo', 'Marks', 'Roll', 'Name'][i],
                  style: TextStyle(
                    fontSize: 12,
                    color: s == _stage ? Tone.primary : Tone.muted,
                    fontWeight: s == _stage ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _photoStep() => Column(
    children: [
      _steps(),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: const [
            Text(
              'Take a photo of one answer sheet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 12),
            _Tip(
              Icons.fact_check_outlined,
              'A checked sheet is best, with marks, roll number and name written. '
              'The app tests each box on it.',
            ),
            _Tip(
              Icons.crop_portrait,
              'Lay it flat. Hold the phone straight above, so the whole cover fits.',
            ),
            _Tip(Icons.wb_sunny_outlined, 'Good light, no shadow, in focus.'),
            _Tip(
              Icons.content_copy_outlined,
              'Every sheet in this class must use the same printed cover.',
            ),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _take(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _take(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Take photo'),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _boxStep(BoxKind kind) {
    final look = _look[kind]!;
    final check = _checks[kind];
    final next = switch (_stage) {
      _Stage.marks => _Stage.roll,
      _Stage.roll => _Stage.name,
      _ => _Stage.summary,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _steps(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(look.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              Text(look.help, style: const TextStyle(color: Tone.muted, height: 1.35)),
            ],
          ),
        ),
        Expanded(
          // Side margins: a drag starting at the screen edge is Android's Back swipe.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: BoxEditor(
              photo: _photo!,
              aspect: _aspect,
              boxes: _looks,
              active: kind.index,
              frame: _frame,
              onChanged: (r) => setState(() => _boxes[kind] = r),
              onDropped: _read,
            ),
          ),
        ),
        _CheckPanel(check: check, crop: _crops[kind], reading: _readingNow, color: look.color),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: _back, child: const Text('Back')),
                ),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => _go(next),
                    child: Text(check?.verdict == Verdict.bad ? 'Next anyway' : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Check the three boxes',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'This is what the app reads on your photo. Tap Change to move a box.',
              style: TextStyle(color: Tone.muted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 260,
              child: IgnorePointer(
                child: BoxEditor(
                  photo: _photo!,
                  aspect: _aspect,
                  boxes: _looks,
                  active: null,
                  controls: false,
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final k in BoxKind.values)
              _SummaryRow(
                label: _look[k]!.label,
                color: _look[k]!.color,
                check: _checks[k],
                crop: _crops[k],
                reading: _readingNow,
                onChange: () => _go(_kinds.entries.firstWhere((e) => e.value == k).key),
              ),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _readingNow ? null : _save,
              child: const Text('Save answer sheet'),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Tip extends StatelessWidget {
  const _Tip(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Icon(icon, color: Tone.primary),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 16, height: 1.4))),
      ],
    ),
  );
}

({Color color, IconData icon}) _verdictLook(Verdict? v) => switch (v) {
  Verdict.good => (color: Tone.ok, icon: Icons.check_circle),
  Verdict.unsure => (color: Tone.amber, icon: Icons.error_outline),
  Verdict.bad => (color: Tone.flag, icon: Icons.cancel_outlined),
  null => (color: Tone.muted, icon: Icons.hourglass_empty),
};

/// Under the photo: what the app read in the box, and what to change.
class _CheckPanel extends StatelessWidget {
  const _CheckPanel({
    required this.check,
    required this.crop,
    required this.reading,
    required this.color,
  });
  final BoxCheck? check;
  final Uint8List? crop;
  final bool reading;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = check;
    final v = _verdictLook(c?.verdict);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: v.color.withValues(alpha: 0.07),
        border: Border.all(color: v.color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (crop != null)
            Container(
              width: 84,
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 2),
                color: Colors.white,
              ),
              child: Image.memory(crop!, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    if (reading)
                      const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(v.icon, size: 18, color: v.color),
                    Expanded(
                      child: Text(
                        reading && c == null
                            ? 'Reading the box...'
                            : c?.said ?? 'Move the box, then let go.',
                        style: TextStyle(fontWeight: FontWeight.w700, color: v.color),
                      ),
                    ),
                  ],
                ),
                if (c != null && c.advice.isNotEmpty)
                  Text(c.advice, style: const TextStyle(height: 1.3)),
                if (c == null || c.advice.isEmpty)
                  const Text(
                    'The app reads the box each time you let go of it.',
                    style: TextStyle(color: Tone.muted, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.color,
    required this.check,
    required this.crop,
    required this.reading,
    required this.onChange,
  });
  final String label;
  final Color color;
  final BoxCheck? check;
  final Uint8List? crop;
  final bool reading;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final v = _verdictLook(check?.verdict);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 96,
              height: 64,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 2),
                color: Colors.white,
              ),
              child: crop == null
                  ? null
                  : Image.memory(crop!, fit: BoxFit.contain, gaplessPlayback: true),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      Icon(v.icon, size: 18, color: v.color),
                      Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  Text(
                    reading && check == null ? 'Reading...' : check?.said ?? '',
                    style: const TextStyle(height: 1.3),
                  ),
                ],
              ),
            ),
            TextButton(onPressed: onChange, child: const Text('Change')),
          ],
        ),
      ),
    );
  }
}
