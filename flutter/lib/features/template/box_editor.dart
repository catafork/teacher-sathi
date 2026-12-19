import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// How the photo sits on the screen: its top-left corner [at] and how many
/// times bigger than "whole photo fits" it is drawn ([zoom]).
class PhotoView {
  const PhotoView(this.at, this.zoom);
  final Offset at;
  final double zoom;

  static const maxZoom = 6.0;

  /// The photo drawn [photo] big at zoom 1, in a [screen]-sized area. Keeps it
  /// centred when it is smaller than the area, and its edges outside otherwise.
  PhotoView clamp(Size photo, Size screen) {
    final z = zoom.clamp(1.0, maxZoom);
    double axis(double at, double size, double room) =>
        size * z <= room ? (room - size * z) / 2 : at.clamp(room - size * z, 0.0);
    return PhotoView(
      Offset(axis(at.dx, photo.width, screen.width), axis(at.dy, photo.height, screen.height)),
      z,
    );
  }

  /// Zoomed so [frame] (0-1 fractions of the photo) fills the area.
  static PhotoView framing(Rect frame, Size photo, Size screen) {
    final z = min(
      screen.width / (frame.width * photo.width),
      screen.height / (frame.height * photo.height),
    );
    final zc = z.clamp(1.0, maxZoom);
    final centre = Offset(frame.center.dx * photo.width, frame.center.dy * photo.height) * zc;
    return PhotoView(screen.center(Offset.zero) - centre, zc).clamp(photo, screen);
  }

  /// Zoomed by [factor] keeping [focus] (a screen point) still.
  PhotoView scaled(double factor, Offset focus, Size photo, Size screen) {
    final z = (zoom * factor).clamp(1.0, maxZoom);
    final under = (focus - at) / zoom;
    return PhotoView(focus - under * z, z).clamp(photo, screen);
  }
}

/// One answer-sheet photo with three boxes on it. Only [active] can be moved
/// (none when it is null):
/// one finger on it moves or resizes it, one finger elsewhere moves the photo,
/// two fingers zoom.
class BoxEditor extends StatefulWidget {
  const BoxEditor({
    super.key,
    required this.photo,
    required this.aspect,
    required this.boxes,
    required this.active,
    this.onChanged,
    this.onDropped,
    this.frame,
    this.controls = true,
  });
  final Uint8List photo;
  final double aspect;
  final List<BoxLook> boxes;
  final int? active;

  /// The box moved: its new place as 0-1 fractions.
  final ValueChanged<Rect>? onChanged;

  /// The finger let go of the box.
  final VoidCallback? onDropped;

  /// What to zoom to at first and whenever it changes; null shows the whole photo.
  final Rect? frame;

  /// Show the zoom buttons.
  final bool controls;

  @override
  State<BoxEditor> createState() => _BoxEditorState();
}

/// How one box is drawn.
class BoxLook {
  const BoxLook(this.label, this.color, this.rect);
  final String label;
  final Color color;
  final Rect rect;
}

class _BoxEditorState extends State<BoxEditor> {
  PhotoView? _view;
  Size _photo = Size.zero, _screen = Size.zero;
  final _fingers = <int, Offset>{};
  BoxGrab? _grab;

  /// The box being dragged, as it is now: finger moves can come faster than
  /// the parent rebuilds.
  Rect? _dragged;
  double? _pinchFrom;
  PhotoView? _pinchView;

  @override
  void didUpdateWidget(BoxEditor old) {
    super.didUpdateWidget(old);
    if (old.frame != widget.frame || old.photo != widget.photo) _view = null;
  }

  PhotoView _start() => widget.frame == null
      ? const PhotoView(Offset.zero, 1).clamp(_photo, _screen)
      : PhotoView.framing(widget.frame!, _photo, _screen);

  Offset _mid() => _fingers.values.reduce((a, b) => a + b) / _fingers.length.toDouble();
  double _spread() {
    final [a, b, ...] = _fingers.values.toList();
    return (a - b).distance;
  }

  void _down(PointerDownEvent e) {
    _fingers[e.pointer] = e.localPosition;
    final v = _view!;
    final active = widget.active;
    if (_fingers.length == 1) {
      final drawn = _photo * v.zoom;
      final g = active == null
          ? null
          : grabBox([widget.boxes[active].rect], e.localPosition - v.at, drawn);
      _grab = g == null ? null : BoxGrab(active!, g.left, g.top);
      _dragged = g == null ? null : widget.boxes[active!].rect;
    } else {
      if (_grab != null) widget.onDropped?.call();
      _grab = null;
      _pinchFrom = _spread();
      _pinchView = v;
    }
  }

  void _move(PointerMoveEvent e) {
    final before = _fingers.length >= 2 ? _mid() : null;
    _fingers[e.pointer] = e.localPosition;
    final v = _view!;
    if (_fingers.length >= 2) {
      final pv = _pinchView!;
      final mid = _mid();
      // zoom about the fingers, then follow them
      final zoomed = pv.scaled(_spread() / _pinchFrom!, mid, _photo, _screen);
      setState(() {
        _view = PhotoView(zoomed.at + (mid - before!), zoomed.zoom).clamp(_photo, _screen);
        _pinchView = PhotoView(pv.at + (mid - before), pv.zoom);
      });
      return;
    }
    final g = _grab;
    if (g == null) {
      setState(() => _view = PhotoView(v.at + e.delta, v.zoom).clamp(_photo, _screen));
    } else {
      final drawn = _photo * v.zoom;
      final d = Offset(e.delta.dx / drawn.width, e.delta.dy / drawn.height);
      final r = _dragged = g.drag(_dragged!, d);
      widget.onChanged?.call(r);
    }
  }

  void _up(PointerEvent e) {
    _fingers.remove(e.pointer);
    if (_grab != null && _fingers.isEmpty) widget.onDropped?.call();
    if (_fingers.isEmpty) _grab = null;
    if (_fingers.length < 2) _pinchView = null;
  }

  void _zoomBy(double f) =>
      setState(() => _view = _view!.scaled(f, _screen.center(Offset.zero), _photo, _screen));

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      final screen = c.biggest;
      final photo = screen.width / screen.height > widget.aspect
          ? Size(screen.height * widget.aspect, screen.height)
          : Size(screen.width, screen.width / widget.aspect);
      if (screen != _screen || photo != _photo) {
        final first = _view == null;
        _screen = screen;
        _photo = photo;
        _view = first ? null : _view!.clamp(photo, screen);
      }
      final v = _view ??= _start();
      final drawn = photo * v.zoom;
      Rect onScreen(Rect r) => Rect.fromLTRB(
        v.at.dx + r.left * drawn.width,
        v.at.dy + r.top * drawn.height,
        v.at.dx + r.right * drawn.width,
        v.at.dy + r.bottom * drawn.height,
      );
      return ClipRect(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: Stack(
            children: [
              Positioned.fill(child: Container(color: const Color(0xFF1B2038))),
              Positioned(
                left: v.at.dx,
                top: v.at.dy,
                width: drawn.width,
                height: drawn.height,
                child: Image.memory(
                  widget.photo,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              for (final (i, b) in widget.boxes.indexed)
                if (i != widget.active)
                  _Outline(b, onScreen(b.rect), active: false, faint: widget.active != null),
              if (widget.active case final a?)
                _Outline(widget.boxes[a], onScreen(widget.boxes[a].rect), active: true),
              if (widget.controls)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Column(
                    spacing: 8,
                    children: [
                      _RoundButton(Icons.add, 'Zoom in', () => _zoomBy(1.6)),
                      _RoundButton(Icons.remove, 'Zoom out', () => _zoomBy(1 / 1.6)),
                      _RoundButton(
                        Icons.fit_screen_outlined,
                        'Whole page',
                        () => setState(
                          () => _view = const PhotoView(Offset.zero, 1).clamp(_photo, _screen),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(this.icon, this.tip, this.onTap);
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 2,
    child: IconButton(tooltip: tip, onPressed: onTap, icon: Icon(icon)),
  );
}

class _Outline extends StatelessWidget {
  const _Outline(this.look, this.rect, {required this.active, this.faint = false});
  final BoxLook look;
  final Rect rect;
  final bool active, faint;

  @override
  Widget build(BuildContext context) {
    const dot = 16.0, around = 20.0;
    final color = faint ? look.color.withValues(alpha: 0.55) : look.color;
    return Positioned.fromRect(
      rect: rect.inflate(around),
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(around),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: faint ? 0.05 : 0.10),
                  border: Border.all(color: color, width: faint ? 1.5 : 3),
                ),
              ),
            ),
            // above the box, so it never hides the handwriting; below it at the top edge
            Positioned(
              left: around,
              top: rect.top >= around ? 0 : null,
              bottom: rect.top >= around ? null : 0,
              child: Container(
                color: color,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  look.label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (active)
              for (final left in [true, false])
                for (final top in [true, false])
                  Positioned(
                    left: left ? around - dot / 2 : null,
                    right: left ? null : around - dot / 2,
                    top: top ? around - dot / 2 : null,
                    bottom: top ? null : around - dot / 2,
                    child: Container(
                      width: dot,
                      height: dot,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 3),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

/// What a finger is holding: a corner of box number [box], or the whole box when
/// [left] is null.
class BoxGrab {
  const BoxGrab(this.box, [this.left, this.top]);
  final int box;
  final bool? left, top;

  /// Moves or resizes [r] (0-1 fractions) by [d] and keeps it inside the photo.
  Rect drag(Rect r, Offset d) {
    if (left == null) {
      return r.shift(Offset(d.dx.clamp(-r.left, 1 - r.right), d.dy.clamp(-r.top, 1 - r.bottom)));
    }
    const least = 0.04;
    return Rect.fromLTRB(
      left! ? (r.left + d.dx).clamp(0.0, r.right - least) : r.left,
      top! ? (r.top + d.dy).clamp(0.0, r.bottom - least) : r.top,
      left! ? r.right : (r.right + d.dx).clamp(r.left + least, 1.0),
      top! ? r.bottom : (r.bottom + d.dy).clamp(r.top + least, 1.0),
    );
  }
}

/// The nearest corner within reach of the finger, else the box under it.
BoxGrab? grabBox(List<Rect> boxes, Offset finger, Size size) {
  BoxGrab? best;
  var nearest = 24.0;
  for (final (i, b) in boxes.indexed) {
    for (final left in [true, false]) {
      for (final top in [true, false]) {
        final corner = Offset(
          (left ? b.left : b.right) * size.width,
          (top ? b.top : b.bottom) * size.height,
        );
        final d = (corner - finger).distance;
        if (d < nearest) {
          nearest = d;
          best = BoxGrab(i, left, top);
        }
      }
    }
  }
  if (best != null) return best;
  final at = Offset(finger.dx / size.width, finger.dy / size.height);
  final under = boxes.indexWhere((b) => b.contains(at));
  return under < 0 ? null : BoxGrab(under);
}
