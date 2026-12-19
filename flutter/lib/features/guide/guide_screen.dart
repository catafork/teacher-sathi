import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/theme.dart';

/// How the app works, in four pictures. Shown once after the first login, and
/// from Settings any time.
class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({super.key});
  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _Page {
  const _Page(this.icon, this.title, this.body, [this.extra]);
  final IconData icon;
  final String title, body;
  final Widget? extra;
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  final _pages = PageController();
  int _at = 0;

  static final _steps = [
    const _Page(Icons.groups_outlined, 'Your classes come from the school',
        'The admin adds your classes, students and subjects. They appear here after you log in. '
            'You never type a student list.'),
    const _Page(Icons.crop_free, 'No internet? Show the app one answer sheet',
        'With internet, the school server reads each whole sheet: nothing to set up. To scan '
            'without internet too, photograph one cover once per class and drag three boxes onto it: '
            'the marks circle, the roll number and the name.',
        _BoxesPicture()),
    const _Page(Icons.document_scanner_outlined, 'Scan the checked sheets',
        'Create an exam, tap Scan and put the phone face down on a stand. Slide one sheet under it at a time. '
            'The phone says the roll number, name and marks, and shows them big. Tap Correct, '
            'or Fix to type the right roll number or marks.',
        StandPicture()),
    const _Page(Icons.cloud_done_outlined, 'And you are done',
        'Sheets you left for later wait in Review. '
            'The marks go to the school by themselves, even if you scanned with no internet.'),
  ];

  Future<void> _finish() async {
    await ref.read(sessionProvider).guideSeen();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _at == _steps.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('How Teacher Sathi works'), actions: [
        if (!last) TextButton(onPressed: _finish, child: const Text('Skip')),
      ]),
      body: Column(children: [
        Expanded(
          child: PageView(
            controller: _pages,
            onPageChanged: (i) => setState(() => _at = i),
            children: [
              for (final (i, p) in _steps.indexed)
                ListView(padding: const EdgeInsets.all(24), children: [
                  Text('Step ${i + 1} of ${_steps.length}',
                      style: const TextStyle(color: Tone.muted, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Icon(p.icon, size: 64, color: Tone.primary),
                  const SizedBox(height: 16),
                  Text(p.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text(p.body, style: const TextStyle(fontSize: 17, height: 1.45)),
                  if (p.extra != null) ...[const SizedBox(height: 24), p.extra!],
                ]),
            ],
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < _steps.length; i++)
            Container(
              width: i == _at ? 22 : 8,
              height: 8,
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: i == _at ? Tone.primary : Tone.line, borderRadius: BorderRadius.circular(4)),
            ),
        ]),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: last
                    ? _finish
                    : () => _pages.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                child: Text(last ? 'Start' : 'Next'),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// A sketch of a cover with the three boxes, in the same colours as the setup screen.
class _BoxesPicture extends StatelessWidget {
  const _BoxesPicture();
  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1.6,
        child: Container(
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Tone.line), borderRadius: BorderRadius.circular(8)),
          child: LayoutBuilder(builder: (_, c) {
            Widget box(String label, Color color, double l, double t, double w, double h, String text) => Positioned(
                  left: l * c.maxWidth,
                  top: t * c.maxHeight,
                  width: w * c.maxWidth,
                  height: h * c.maxHeight,
                  child: Container(
                    decoration: BoxDecoration(border: Border.all(color: color, width: 2), color: color.withValues(alpha: .08)),
                    alignment: Alignment.center,
                    child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                  ),
                );
            return Stack(children: [
              box('Marks', Tone.flag, .04, .08, .22, .42, '15\n—\n20'),
              Positioned(left: .34 * c.maxWidth, top: .1 * c.maxHeight, child: const Text('SCHOOL NAME', style: TextStyle(color: Tone.muted, fontWeight: FontWeight.w700))),
              box('Name', Tone.primary, .34, .38, .6, .14, 'Sita Sharma'),
              box('Roll', Tone.ok, .34, .6, .3, .14, '016'),
            ]);
          }),
        ),
      );
}

/// A sketch of the phone face down on a stand over a sheet.
class StandPicture extends StatelessWidget {
  const StandPicture({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Tone.line), borderRadius: BorderRadius.circular(8)),
        child: Column(children: [
          Container(width: 120, height: 14, decoration: BoxDecoration(color: const Color(0xFF1B2038), borderRadius: BorderRadius.circular(4))),
          const Text('phone, camera facing down', style: TextStyle(color: Tone.muted, fontSize: 13)),
          const Icon(Icons.arrow_downward, color: Tone.muted),
          Container(
            width: 160,
            height: 70,
            decoration: BoxDecoration(border: Border.all(color: Tone.line, width: 2), color: Tone.paper),
            alignment: Alignment.center,
            child: const Text('answer sheet', style: TextStyle(color: Tone.muted)),
          ),
          const SizedBox(height: 8),
          const Text('About 30 cm above the sheet. Good light, no shadow of the phone.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 14)),
        ]),
      );
}
