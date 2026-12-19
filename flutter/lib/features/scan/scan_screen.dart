import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/feedback_service.dart';
import '../../services/matcher.dart';
import '../../services/stillness.dart';
import '../classes/exam_screen.dart';
import '../guide/guide_screen.dart';
import 'confirm_panel.dart';
import 'scan_controller.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen(this.examId, {super.key});
  final int examId;
  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> with WidgetsBindingObserver {
  final _detector = StillnessDetector();
  CameraController? _camera;
  bool _opening = false;
  String? _cameraProblem;
  DateTime _lastFrame = DateTime(0);
  bool _paused = false;
  bool _reading = false;
  bool _torch = false;
  bool _retried = false;
  ScanOutcome? _last;

  /// The sheet just read, waiting for the teacher's Correct or Fix.
  ScanOutcome? _asking;
  bool _saving = false;

  /// Completes when the teacher has answered for a photo picked from the gallery.
  Completer<void>? _answered;
  String _hint = 'Place the first sheet under the phone';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
    if (ref.read(prefsProvider).getBool('seenScanTips') != true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tips());
    }
  }

  /// How to place the phone and the sheets. Shown the first time, and from the
  /// help button.
  Future<void> _tips() async {
    final wasPaused = _paused;
    setState(() => _paused = true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            const Text('How to scan',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const StandPicture(),
            for (final (i, t) in const [
              'Put the phone on a stand or a glass, camera facing down, about 30 cm above the table.',
              'Slide in one sheet, cover up. Keep your hand out of the way.',
              'Listen: it says the roll number, name and marks, and shows them big.',
              'Tap Correct, or Fix to type the right roll number or marks. Then slide in the next sheet.',
            ].indexed)
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                CircleAvatar(radius: 13, child: Text('${i + 1}')),
                Expanded(child: Text(t, style: const TextStyle(fontSize: 16, height: 1.4))),
              ]),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: () => Navigator.pop(c), child: const Text('Start scanning')),
            ),
          ]),
        ),
      ),
    );
    await ref.read(prefsProvider).setBool('seenScanTips', true);
    if (!mounted) return;
    setState(() => _paused = wasPaused);
    if (!wasPaused) _detector.retry();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final c = _camera;
      setState(() => _camera = null);
      c?.dispose();
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _open();
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    CameraController? c;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera');
      c = CameraController(
        cameras.firstWhere((x) => x.lensDirection == CameraLensDirection.back,
            orElse: () => cameras.first),
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await c.initialize();
      await c.setFlashMode(FlashMode.off);
      await c.startImageStream(_onFrame);
      if (!mounted) {
        await c.dispose();
        return;
      }
      _detector.retry();
      setState(() {
        _camera = c;
        _torch = false;
        _cameraProblem = null;
      });
    } on CameraException catch (e) {
      c?.dispose();
      if (mounted) {
        setState(() => _cameraProblem = e.code.startsWith('CameraAccessDenied')
            ? 'Allow the camera for Teacher Sathi in your phone settings, then come back.'
            : 'The camera could not start. You can still pick photos.');
      }
    } finally {
      _opening = false;
    }
  }

  void _onFrame(CameraImage image) {
    // About five looks per second is enough and keeps the phone cool.
    final now = DateTime.now();
    if (_paused || _reading || now.difference(_lastFrame).inMilliseconds < 180) return;
    _lastFrame = now;
    final y = image.planes.first;
    final event = _detector.add(
        StillnessDetector.thumbnail(y.bytes, image.width, image.height, y.bytesPerRow));
    if (event == StillnessEvent.capture) _capture();
  }

  /// The photo may have caught the sheet still sliding: look once more, but not
  /// over and over at an empty table.
  void _retryOnce() {
    if (!_retried) _detector.retry();
    _retried = !_retried;
  }

  Future<void> _capture() async {
    final c = _camera;
    if (c == null || _reading) return;
    setState(() {
      _reading = true;
      _hint = 'Reading...';
    });
    try {
      final shot = await c.takePicture();
      final outcome =
          await ref.read(scannerProvider(widget.examId)).scan(await shot.readAsBytes());
      if (!mounted) return;
      if (outcome.kind != ScanKind.noSheet) _retried = false;
      final ask = ref.read(settingsProvider).confirmEach;
      setState(() {
        switch (outcome.kind) {
          case ScanKind.noSheet:
            _retryOnce();
            _hint = 'No answer sheet seen. Place it flat, cover up, in good light.';
          case ScanKind.offline:
            _hint = outcome.readerUnavailable
                ? 'The school reader is unavailable. Set up the answer sheet for this class and scan again.'
                : 'Offline. Connect or set up the answer sheet for this class and scan again.';
          case ScanKind.sameSheet:
            _hint = 'Same sheet. Slide in the next one.';
          default:
            _last = outcome;
            if (ask) {
              _asking = outcome;
              _paused = true;
              _hint = 'Correct?';
            } else {
              _hint = 'Next sheet';
            }
        }
      });
    } catch (e) {
      _retryOnce();
      if (mounted) setState(() => _hint = 'That sheet was not read. Lift it and place it again.');
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _fromGallery() async {
    final wasPaused = _paused;
    setState(() => _paused = true);
    try {
      final files = await ImagePicker().pickMultiImage();
      if (files.isEmpty || !mounted) return;
      setState(() => _reading = true);
      final scanner = ref.read(scannerProvider(widget.examId));
      final ask = ref.read(settingsProvider).confirmEach;
      final count = <ScanKind, int>{};
      for (final (i, f) in files.indexed) {
        if (!mounted) return;
        setState(() => _hint = 'Reading photo ${i + 1} of ${files.length}');
        try {
          final o = await scanner.scan(await f.readAsBytes(), announce: ask);
          count[o.kind] = (count[o.kind] ?? 0) + 1;
          if (mounted && o.kind != ScanKind.noSheet) setState(() => _last = o);
          if (ask && mounted && const {ScanKind.ok, ScanKind.flagged, ScanKind.duplicate}.contains(o.kind)) {
            // One photo at a time, like sheets under the camera: Correct or Fix.
            final answered = _answered = Completer<void>();
            setState(() {
              _asking = o;
              _reading = false;
              _hint = 'Photo ${i + 1} of ${files.length}: correct?';
            });
            await answered.future;
            if (mounted) setState(() => _reading = true);
          }
        } catch (_) {
          count[ScanKind.noSheet] = (count[ScanKind.noSheet] ?? 0) + 1;
        }
      }
      if (!mounted) return;
      setState(() => _hint = ask
          ? [
              'Done: ${files.length} ${files.length == 1 ? 'photo' : 'photos'}',
              if (count[ScanKind.noSheet] case final n?) '$n not recognised',
            if (count[ScanKind.offline] case final n?) '$n not read (set up the answer sheet)',
            ].join(', ')
          : [
            '${count[ScanKind.ok] ?? 0} saved',
            if (count[ScanKind.flagged] case final n?) '$n to check',
            if (count[ScanKind.duplicate] case final n?) '$n already scanned',
            if (count[ScanKind.offline] case final n?) '$n not read (set up the answer sheet)',
            if (count[ScanKind.noSheet] case final n?) '$n not recognised',
          ].join(', '));
    } finally {
      if (mounted) {
        setState(() {
          _reading = false;
          _paused = wasPaused;
        });
      }
    }
  }

  /// Back to the camera for the next sheet. The camera waits for the picture
  /// to change, so the sheet still lying there is not read again.
  void _next(String hint) {
    final gallery = _answered;
    _answered = null;
    setState(() {
      _asking = null;
      _saving = false;
      // Photos from the gallery: the camera stays as it was until they are done.
      if (gallery == null) _paused = false;
      _hint = hint;
    });
    gallery?.complete();
  }

  Future<void> _settle(ScanOutcome o, {StudentRef? student, double? marks}) async {
    final scanner = ref.read(scannerProvider(widget.examId));
    setState(() => _saving = true);
    try {
      try {
        await scanner.confirm(o, student: student, marks: marks);
      } on DuplicateStudent catch (d) {
        if (!mounted) return;
        final had = d.marks == null ? 'is marked absent' : 'already has ${formatMarks(d.marks!)}';
        final replace = await confirm(context,
            title: 'Roll ${d.student.roll} $had',
            body: 'Replace it with ${formatMarks(marks ?? o.marks!)} from this sheet?',
            action: 'Replace');
        if (!replace) {
          if (mounted) setState(() => _saving = false);
          return;
        }
        await scanner.confirm(o, student: student, marks: marks, replace: true);
      }
      if (!mounted) return;
      ref.read(feedbackProvider).announce(Beep.ok, 'Saved');
      setState(() => _last = ScanOutcome(ScanKind.ok,
          student: student ?? o.student, marks: marks ?? o.marks, fullMarks: o.fullMarks));
      _next('✓ Saved. Slide in the next sheet.');
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMessage(context, 'Not saved: $e');
      }
    }
  }

  Future<void> _fix(ScanOutcome o) async {
    final exam = ref.read(examProvider(widget.examId)).value?.exam;
    if (exam == null) return;
    final students = [
      for (final s in await ref.read(dbProvider).getStudents(exam.classId))
        StudentRef(s.id, s.roll, s.name)
    ];
    if (!mounted) return;
    final fixed = await showModalBottomSheet<(StudentRef, double)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FixSheet(
          students: students, fullMarks: exam.fullMarks, student: o.student, marks: o.marks),
    );
    if (fixed != null) await _settle(o, student: fixed.$1, marks: fixed.$2);
  }

  Future<void> _toggleTorch() async {
    try {
      await _camera?.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      setState(() => _torch = !_torch);
    } on CameraException {
      if (mounted) showMessage(context, 'This phone has no light');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(examProvider(widget.examId)).value;
    final settings = ref.watch(settingsProvider);
    final muted = !settings.voice && !settings.beep;
    final c = _camera;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(
            color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
        title: Text(p == null ? '' : '${p.done} / ${p.students} scanned'),
        actions: [
          IconButton(tooltip: 'How to scan', onPressed: _tips, icon: const Icon(Icons.help_outline)),
          IconButton(
              tooltip: 'Light',
              disabledColor: Colors.white38,
              onPressed: c == null ? null : _toggleTorch,
              icon: Icon(_torch ? Icons.flashlight_on : Icons.flashlight_off)),
          IconButton(
              tooltip: muted ? 'Turn sound on' : 'Mute',
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .set(settings.copyWith(voice: muted, beep: muted)),
              icon: Icon(muted ? Icons.volume_off : Icons.volume_up)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: _cameraProblem != null
                ? Center(
                    child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(_cameraProblem!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 16))))
                : c == null
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : Center(child: CameraPreview(c)),
          ),
          if (_asking case final o?)
            ConfirmPanel(o,
                busy: _saving,
                onCorrect: () => _settle(o),
                onKeepEarlier: () => _settle(o, marks: o.earlier),
                onFix: () => _fix(o),
                onSkip: () => _next(
                    o.kind == ScanKind.duplicate ? 'Next sheet' : 'Left for Review. Next sheet'))
          else
            _ResultPanel(
                last: _last,
                hint: _paused && !_reading ? 'Paused' : _hint,
                reading: _reading,
                fullMarks: p?.exam.fullMarks),
          if (_asking == null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(spacing: 12, children: [
              Expanded(
                child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white54,
                        side: const BorderSide(color: Colors.white54)),
                    onPressed: _reading ? null : _fromGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Photos')),
              ),
              Expanded(
                child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        disabledForegroundColor: Colors.white54,
                        disabledBackgroundColor: Colors.white12),
                    onPressed: c == null
                        ? null
                        : () => setState(() {
                              _paused = !_paused;
                              if (!_paused) _detector.retry();
                            }),
                    icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                    label: Text(_paused ? 'Resume' : 'Pause')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The last sheet, readable from arm's length.
class _ResultPanel extends StatelessWidget {
  const _ResultPanel(
      {required this.last, required this.hint, required this.reading, this.fullMarks});
  final ScanOutcome? last;
  final String hint;
  final bool reading;
  final double? fullMarks;

  @override
  Widget build(BuildContext context) {
    final o = last;
    final colour = switch (o?.kind) {
      ScanKind.ok => Tone.ok,
      ScanKind.flagged => Tone.flag,
      ScanKind.duplicate => Tone.amber,
      _ => const Color(0xFF30343F),
    };
    final note = switch (o?.kind) {
      ScanKind.flagged => o!.flags.map(flagText).join('. '),
      ScanKind.duplicate => 'Already scanned',
      _ => null,
    };
    return Container(
      width: double.infinity,
      color: colour,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (o != null)
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.student?.name ?? 'Unknown student',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                Text([if (o.student != null) 'Roll ${o.student!.roll}', ?note].join('. '),
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
              ]),
            ),
            Text(o.marks == null ? '?' : formatMarks(o.marks!),
                style: const TextStyle(
                    color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800)),
          ]),
        Row(spacing: 10, children: [
          if (reading)
            const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
          Expanded(
              child: Text(hint,
                  style: hint.startsWith('✓')
                      ? const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)
                      : const TextStyle(color: Colors.white, fontSize: 15))),
        ]),
      ]),
    );
  }
}
