import 'dart:math';
import 'dart:typed_data';

import 'package:dartcv4/dartcv.dart' as cv;

import '../core/format.dart';
import 'decode.dart';
import 'digit_service.dart';

/// Port of ml/digit_model/read_marks.py and glyph.py. Keep the two in step:
/// integration_test/reader_parity_test.dart compares them on the same images.

/// One connected piece of ink. [mask] is the full crop, 0/1 per pixel.
class Comp {
  Comp(this.mask, this.stride, this.x, this.y, this.w, this.h, this.area, this.cx, this.cy);
  final Uint8List mask;
  final int stride;
  final int x, y, w, h, area;
  final double cx, cy;
  double length = 0, elong = 0, angle = 0;
  String label = '?';

  int get x1 => x + w;
  int get y1 => y + h;
}

/// Tokens of one number: a decimal point, or digit probabilities.
List<Token> readNumber(cv.Mat bgr, DigitModel model, {bool circle = true}) {
  final ink = extractInk(bgr, circle: circle);
  final comps = _onRow(_dropFrames(_components(ink), ink.cols, ink.rows));
  return _tokensOf(_mainCluster(comps), model, dots: false);
}

/// The digits of one number stand together. Printed dots or faint writing
/// further along the line are not part of it.
List<Comp> _mainCluster(List<Comp> comps) {
  if (comps.isEmpty) return comps;
  final gap = 1.5 * comps.map((c) => c.h).reduce(max);
  final clusters = <List<Comp>>[];
  var right = 0;
  for (final c in [...comps]..sort((a, b) => a.x.compareTo(b.x))) {
    if (clusters.isEmpty || c.x - right > gap) {
      clusters.add([c]);
      right = c.x1;
    } else {
      clusters.last.add(c);
      right = max(right, c.x1);
    }
  }
  int ink(List<Comp> g) => g.fold(0, (a, c) => a + c.area);
  return clusters.reduce((a, b) => ink(b) > ink(a) ? b : a);
}

/// Marks such as 15/20, with or without a circle, '/' or a horizontal bar.
MarksReading readMarks(cv.Mat bgr, DigitModel model, {double? fullMarks, double minConf = 0.8}) {
  final ink = extractInk(bgr);
  final comps = _dropFrames(_components(ink), ink.cols, ink.rows);
  for (final c in comps) {
    final p = model.predict(_glyphOf(c));
    c.label = DigitModel.labels[_argmax(p)];
  }
  final seps = _findSeparators(comps);
  var sep = seps.firstOrNull;
  var fullOk = false;
  if (fullMarks != null) {
    // the one with the full marks below it
    final digits = formatMarks(fullMarks).replaceAll('.', '');
    for (final s in seps) {
      if (_couldBe(_splitBy(s, comps).$2, model, digits)) {
        sep = s;
        fullOk = true;
        break;
      }
    }
  }
  final List<Token> top, bottom;
  if (sep != null) {
    final (a, b) = _splitBy(sep, comps);
    top = _tokensOf(a, model);
    bottom = _tokensOf(b, model);
  } else {
    top = _tokensOf(comps, model);
    bottom = const [];
  }
  final r = decode(top, bottom, fullMarks: fullMarks, fullOk: fullOk);
  final flags = {...r.flags};
  if (r.confidence < minConf && !flags.contains('unreadable')) flags.add('low_confidence');
  // two rows but no '/' found, or a '/' with nothing under it
  if (sep != null
      ? bottom.isEmpty
      : _onRow(comps).length < comps.where((c) => c.h > 0.1 * ink.rows).length) {
    flags.add('layout');
  }
  if (_leftoverInk(sep != null ? _splitBy(sep, comps).$1 : comps, top)) {
    flags.add('leftover_ink');
  }
  return MarksReading(r.obtained, r.full, r.confidence, flags);
}

// ------------------------------------------------------------------ ink
cv.Mat _ones(int rows, int cols) =>
    cv.Mat.fromScalar(rows, cols, cv.MatType.CV_8UC1, cv.Scalar.all(1));

cv.Mat _matOf(Uint8List px, int rows, int cols) {
  final m = cv.Mat.zeros(rows, cols, cv.MatType.CV_8UC1);
  m.data.setAll(0, px);
  return m;
}

Uint8List _bytes(cv.Mat m) => Uint8List.fromList(m.data);

/// Binary mask (255 = ink) with paper texture, ruled lines and circle removed.
cv.Mat extractInk(cv.Mat bgr, {bool circle = true}) {
  final h = bgr.rows, w = bgr.cols;
  final gray =
      _matOf(_coverTable(_bytes(cv.cvtColor(bgr, cv.COLOR_BGR2GRAY)), h, w), h, w);
  final k = max(15, (min(h, w) ~/ 12) | 1);
  final paper = cv.medianBlur(cv.dilate(gray, _ones(7, 7)), k);
  final sub = cv.subtract(paper, gray);
  final diff = cv.Mat.empty();
  cv.normalize(sub, diff, alpha: 0, beta: 255, normType: cv.NORM_MINMAX);
  final (otsu, strongMat) =
      cv.threshold(diff, 0, 255, cv.THRESH_BINARY + cv.THRESH_OTSU);
  final d = _bytes(diff), strong = _bytes(strongMat);

  // Two-level threshold: faint ink counts if connected to strong ink.
  final weak = Uint8List(d.length);
  for (var i = 0; i < d.length; i++) {
    weak[i] = d[i] > 0.6 * otsu ? 1 : 0;
  }
  final l = _Labels.of(_matOf(weak, h, w));
  final keep = List.filled(l.n, false);
  for (var i = 0; i < d.length; i++) {
    if (strong[i] > 0) keep[l.labels[i]] = true;
  }
  keep[0] = false;
  // Set fraction bars aside during both line removal and gap closing.
  // Otherwise they can disappear or get joined to the number below.
  final bars = circle ? fractionBars(l.stats, keep, w, h) : const <int>{};
  final barPixels = <int>[];
  final px = Uint8List(d.length);
  for (var i = 0; i < d.length; i++) {
    final label = l.labels[i];
    if (!keep[label]) continue;
    if (bars.contains(label)) {
      barPixels.add(i);
    } else {
      px[i] = 255;
    }
  }
  final ink = _matOf(px, h, w);

  // Ruled lines: near-horizontal Hough lines plus long unbroken runs.
  var lines = cv.morphologyEx(ink, cv.MORPH_OPEN,
      cv.getStructuringElement(cv.MORPH_RECT, (max(20, w ~/ 5), 1)));
  final found = cv.HoughLinesP(ink, 1, pi / 360, max(20, w ~/ 5),
      minLineLength: (w ~/ 3).toDouble(), maxLineGap: max(10, w ~/ 12).toDouble());
  final t = max(3, min(h, w) ~/ 70);
  for (var i = 0; i < found.rows; i++) {
    final v = found.at<cv.Vec4i>(i, 0);
    final (x0, y0, x1, y1) = (v.val1, v.val2, v.val3, v.val4);
    final dx = x1 - x0, dy = y1 - y0;
    if (dx != 0 && (atan2(dy, dx) * 180 / pi).abs() < 8) {
      final yl = _round(y0 - x0 * dy / dx), yr = _round(y0 + (w - 1 - x0) * dy / dx);
      cv.line(lines, cv.Point(0, yl), cv.Point(w - 1, yr), cv.Scalar.all(255), thickness: t);
    }
  }
  lines = cv.dilate(lines, _ones(3, 1));
  _eraseThinRuns(px, _bytes(lines), h, w);
  final closed =
      cv.morphologyEx(_matOf(px, h, w), cv.MORPH_CLOSE, _ones(5, 3));
  if (barPixels.isNotEmpty) {
    final pixels = closed.data;
    for (final i in barPixels) {
      pixels[i] = 255;
    }
  }
  return circle ? _removeCircle(closed) : closed;
}

/// Indices in OpenCV's connected-component stats (x, y, width, height, area).
/// A printed rule usually crosses the crop. A marks bar ends inside it and
/// separates two nearby rows of digit-sized ink in the same columns.
Set<int> fractionBars(
    List<List<int>> stats, List<bool> keep, int width, int height) {
  final bars = <int>{};
  for (var i = 1; i < stats.length; i++) {
    if (!keep[i]) continue;
    final [x, y, w, h, _] = stats[i];
    if (x == 0 || x + w >= width || w < width ~/ 5 || w <= 2.5 * h) continue;
    var above = false, below = false;
    for (var j = 1; j < stats.length; j++) {
      if (j == i || !keep[j]) continue;
      final [dx, dy, dw, dh, _] = stats[j];
      final center = dx + dw / 2;
      if (center < x || center > x + w ||
          dh < height * 0.08 || dh > w || dw > 1.6 * dh) {
        continue;
      }
      final topGap = y - (dy + dh), bottomGap = dy - (y + h);
      if (topGap >= 0 && topGap < dh) above = true;
      if (bottomGap >= 0 && bottomGap < dh) below = true;
      if (above && below) {
        bars.add(i);
        break;
      }
    }
  }
  return bars;
}

/// Paints over the table where it shows past the edge of the paper. Being the
/// darkest thing in the crop, it would make the ink look too faint to count.
Uint8List _coverTable(Uint8List px, int h, int w) {
  final counts = List.filled(256, 0);
  for (final v in px) {
    counts[v]++;
  }
  // numpy's median: the mean of the two middle values
  int nth(int n) {
    var v = 0, seen = counts[0];
    while (seen <= n) {
      seen += counts[++v];
    }
    return v;
  }

  final paper = (nth((px.length - 1) ~/ 2) + nth(px.length ~/ 2)) / 2;
  bool other(int v) => (v - paper).abs() > 0.2 * paper;

  // (along the side, steps inwards) -> pixel; same order of sides as Python
  final sides = <(int, int, int Function(int, int))>[
    (h, w, (i, d) => i * w + d), // left
    (w, h, (i, d) => d * w + w - 1 - i), // top
    (h, w, (i, d) => (h - 1 - i) * w + w - 1 - d), // right
    (w, h, (i, d) => (h - 1 - d) * w + i), // bottom
  ];
  for (final (along, depth, at) in sides) {
    final rows = [for (var i = 0; i < along; i++) if (other(px[at(i, 0)])) i];
    if (rows.length <= 0.5 * along) continue;
    final limit = (0.15 * depth).toInt();
    final runs = [
      for (final i in rows)
        () {
          var d = 0;
          while (d < limit && other(px[at(i, d)])) {
            d++;
          }
          return d;
        }()
    ];
    // ruled lines running into the table are long: do not let them set its width
    final width = ([...runs]..sort())[(0.9 * (runs.length - 1)).toInt()];
    for (var k = 0; k < rows.length; k++) {
      final n = min(runs[k], width) + 3; // 3: its blurred edge
      final fill = px[at(rows[k], n)];
      for (var d = 0; d < n; d++) {
        px[at(rows[k], d)] = fill;
      }
    }
  }
  return px;
}

/// Python's round(): halves go to the even number.
int _round(double v) {
  final f = v.floorToDouble();
  if (v - f == 0.5) return f % 2 == 0 ? f.toInt() : f.toInt() + 1;
  return v.round();
}

/// Inside the ruled-line band, erase only vertical ink runs no thicker than the
/// line itself, so pen strokes crossing or following a line survive.
void _eraseThinRuns(Uint8List ink, Uint8List lines, int h, int w) {
  final inBand = <(int, int, int)>[]; // x, start, end of runs wholly in the band
  for (var x = 0; x < w; x++) {
    var y = 0;
    while (y < h) {
      if (ink[y * w + x] == 0) {
        y++;
        continue;
      }
      final s = y;
      var all = true;
      while (y < h && ink[y * w + x] > 0) {
        if (lines[y * w + x] == 0) all = false;
        y++;
      }
      if (all) inBand.add((x, s, y));
    }
  }
  if (inBand.isEmpty) return;
  final maxRun = median([for (final r in inBand) (r.$3 - r.$2).toDouble()]).toInt() + 1;
  for (final (x, s, e) in inBand) {
    if (e - s <= maxRun) {
      for (var y = s; y < e; y++) {
        ink[y * w + x] = 0;
      }
    }
  }
}

class _Labels {
  _Labels(this.n, this.labels, this.stats, this.centres);
  final int n;
  final Int32List labels;

  /// x, y, w, h, area per label.
  final List<List<int>> stats;
  final List<(double, double)> centres;

  static _Labels of(cv.Mat m) {
    final lab = cv.Mat.empty(), st = cv.Mat.empty(), ce = cv.Mat.empty();
    final n = cv.connectedComponentsWithStats(m, lab, st, ce, 8, cv.MatType.CV_32S, -1);
    final bytes = _bytes(lab);
    return _Labels(
      n,
      bytes.buffer.asInt32List(0, m.rows * m.cols),
      [for (var i = 0; i < n; i++) [for (var j = 0; j < 5; j++) st.at<int>(i, j)]],
      [for (var i = 0; i < n; i++) (ce.at<double>(i, 0), ce.at<double>(i, 1))],
    );
  }
}

/// Mean, unit major axis and (minor, major) variance of a pixel set.
({double mx, double my, double dx, double dy, double lo, double hi}) _principal(
    List<int> xs, List<int> ys) {
  final n = xs.length;
  var mx = 0.0, my = 0.0;
  for (var i = 0; i < n; i++) {
    mx += xs[i];
    my += ys[i];
  }
  mx /= n;
  my /= n;
  var sxx = 0.0, syy = 0.0, sxy = 0.0;
  for (var i = 0; i < n; i++) {
    final a = xs[i] - mx, b = ys[i] - my;
    sxx += a * a;
    syy += b * b;
    sxy += a * b;
  }
  sxx /= n;
  syy /= n;
  sxy /= n;
  final half = sqrt(pow((sxx - syy) / 2, 2) + sxy * sxy), mid = (sxx + syy) / 2;
  final ang = 0.5 * atan2(2 * sxy, sxx - syy);
  return (
    mx: mx, my: my, dx: cos(ang), dy: sin(ang),
    lo: mid - half + 1e-3, hi: mid + half + 1e-3,
  );
}

(List<int>, List<int>) _pixels(bool Function(int i) test, int n, int w) {
  final xs = <int>[], ys = <int>[];
  for (var i = 0; i < n; i++) {
    if (test(i)) {
      xs.add(i % w);
      ys.add(i ~/ w);
    }
  }
  return (xs, ys);
}

/// Erase a hand-drawn circle around the marks by fitting an ellipse to large,
/// thin, curved pieces (a straight '/' or bar never counts).
cv.Mat _removeCircle(cv.Mat ink) {
  final h = ink.rows, w = ink.cols, total = h * w;
  final l = _Labels.of(ink);
  if (l.n < 3) return ink;
  var members = <int>{};
  for (var i = 1; i < l.n; i++) {
    final [_, _, sw, sh, a] = l.stats[i];
    if ((sh > 0.35 * h || sw > 0.35 * w) && a / (sw * sh) < 0.12) {
      final (xs, ys) = _pixels((p) => l.labels[p] == i, total, w);
      final pr = _principal(xs, ys);
      if (sqrt(pr.hi / pr.lo) < 8) members.add(i);
    }
  }
  if (members.isEmpty) return ink;
  final bandT = max(11, min(h, w) ~/ 18);
  late double cx, cy, a, b, rot;
  for (var pass = 0; pass < 3; pass++) {
    final (xs, ys) = _pixels((p) => members.contains(l.labels[p]), total, w);
    final box = cv.fitEllipse(cv.VecPoint.generate(xs.length, (i) => cv.Point(xs[i], ys[i])));
    (cx, cy, a, b, rot) =
        (box.center.x, box.center.y, box.size.width, box.size.height, box.angle);
    if (!(min(a, b) >= 0.4 * min(h, w)) || max(a, b) > 2 * max(h, w)) return ink;
    final bandMat = cv.Mat.zeros(h, w, cv.MatType.CV_8UC1);
    cv.ellipse(bandMat, cv.Point(cx.round(), cy.round()),
        cv.Point((a / 2).round(), (b / 2).round()), rot, 0, 360, cv.Scalar.all(255),
        thickness: bandT);
    final band = _bytes(bandMat);
    final hits = List.filled(l.n, 0);
    for (var p = 0; p < total; p++) {
      if (band[p] > 0) hits[l.labels[p]]++;
    }
    final next = {for (var i = 1; i < l.n; i++) if (hits[i] > 0.5 * l.stats[i][4]) i};
    if (next.isEmpty) return ink;
    final same = next.length == members.length && next.containsAll(members);
    if (same) break;
    members = next;
  }
  final c = cos(rot * pi / 180), s = sin(rot * pi / 180);
  double radius(double x, double y) {
    final dx = x - cx, dy = y - cy;
    return sqrt(pow((dx * c + dy * s) / (a / 2), 2) + pow((-dx * s + dy * c) / (b / 2), 2));
  }

  var inside = 0;
  for (var i = 1; i < l.n; i++) {
    final [sx, sy, sw, sh, _] = l.stats[i];
    if (!members.contains(i) && radius(sx + sw / 2, sy + sh / 2) < 1) inside++;
  }
  if (inside < 2) return ink;
  final out = _bytes(ink);
  for (var p = 0; p < total; p++) {
    if (members.contains(l.labels[p])) out[p] = 0;
  }
  final l2 = _Labels.of(_matOf(out, h, w));
  final drop = List.filled(l2.n, false);
  for (var i = 1; i < l2.n; i++) {
    final r = radius(l2.centres[i].$1, l2.centres[i].$2);
    final [_, _, sw, sh, area] = l2.stats[i];
    drop[i] = r > 1.1 || (r > 0.78 && area / (sw * sh) < 0.25);
  }
  for (var p = 0; p < total; p++) {
    if (drop[l2.labels[p]]) out[p] = 0;
  }
  return _matOf(out, h, w);
}

// ----------------------------------------------------------- components
List<Comp> _components(cv.Mat ink) {
  final h = ink.rows, w = ink.cols;
  final l = _Labels.of(ink);
  final out = <Comp>[];
  for (var i = 1; i < l.n; i++) {
    final [sx, sy, sw, sh, a] = l.stats[i];
    if (a < max(12, h * w * 0.0002)) continue;
    final mask = Uint8List(h * w);
    for (var p = 0; p < mask.length; p++) {
      if (l.labels[p] == i) mask[p] = 1;
    }
    final (xs, ys) = _pixels((p) => mask[p] == 1, mask.length, w);
    final pr = _principal(xs, ys);
    var lo = double.infinity, hi = -double.infinity;
    for (var k = 0; k < xs.length; k++) {
      final v = (xs[k] - pr.mx) * pr.dx + (ys[k] - pr.my) * pr.dy;
      lo = min(lo, v);
      hi = max(hi, v);
    }
    out.add(Comp(mask, w, sx, sy, sw, sh, a, pr.mx, pr.my)
      ..length = hi - lo
      ..elong = sqrt(pr.hi / pr.lo)
      ..angle = (atan2(-pr.dy, pr.dx) * 180 / pi) % 180);
  }
  return out;
}

List<Comp> _dropFrames(List<Comp> comps, int w, int h) => [
      for (final c in comps)
        if (!(c.w > 0.45 * w &&
            c.h > 0.45 * h &&
            (c.area / (c.w * c.h) < 0.2 ||
                comps
                        .where((o) =>
                            !identical(o, c) &&
                            c.x < o.cx && o.cx < c.x1 &&
                            c.y < o.cy && o.cy < c.y1)
                        .length >=
                    2)))
          c
    ];

/// Everything that could be the '/' or bar between obtained and full marks, best
/// first. A slanted '1' can look like one too.
List<Comp> _findSeparators(List<Comp> comps) {
  if (comps.length < 3) return const [];
  final found = <(double, Comp)>[];
  for (final c in comps) {
    final med = median([for (final o in comps) if (!identical(o, c)) o.h.toDouble()]);
    final bar = c.w > 2.5 * c.h && c.w > med;
    final slash =
        c.elong > 5 && c.angle > 5 && c.angle < 80 && c.length > 1.25 * med;
    final isSlash = c.label == '/';
    if (!(bar || slash || (isSlash && c.length > med))) continue;
    found.add((c.length / med + (isSlash ? 1 : 0), c));
  }
  found.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final (_, c) in found) c];
}

(List<Comp>, List<Comp>) _splitBy(Comp sep, List<Comp> comps) {
  final (xs, ys) = _pixels((p) => sep.mask[p] == 1, sep.mask.length, sep.stride);
  final pr = _principal(xs, ys);
  var nx = -pr.dy, ny = pr.dx;
  if (nx + ny > 0) (nx, ny) = (-nx, -ny); // point towards the top-left
  final top = <Comp>[], bottom = <Comp>[];
  for (final c in comps) {
    if (identical(c, sep)) continue;
    ((c.cx - pr.mx) * nx + (c.cy - pr.my) * ny > 0 ? top : bottom).add(c);
  }
  return (top, bottom);
}

List<Comp> _onRow(List<Comp> g) {
  if (g.isEmpty) return g;
  final hmax = g.map((c) => c.h).reduce(max);
  final big = g.where((c) => c.h >= 0.5 * hmax).toList();
  final rowY = median([for (final c in big) c.cy]);
  final rowH = median([for (final c in big) c.h.toDouble()]);
  return g.where((c) => (c.cy - rowY).abs() < 0.9 * rowH).toList();
}

Comp _join(Comp a, Comp b) {
  final m = Uint8List(a.mask.length);
  for (var i = 0; i < m.length; i++) {
    m[i] = a.mask[i] | b.mask[i];
  }
  final x = min(a.x, b.x), y = min(a.y, b.y), area = a.area + b.area;
  return Comp(m, a.stride, x, y, max(a.x1, b.x1) - x, max(a.y1, b.y1) - y, area,
      (a.cx * a.area + b.cx * b.area) / area, (a.cy * a.area + b.cy * b.area) / area);
}

Comp? _subComp(Comp c, int from, int to) {
  final m = Uint8List(c.mask.length);
  var x0 = 1 << 30, y0 = 1 << 30, x1 = -1, y1 = -1, n = 0, sx = 0, sy = 0;
  for (var y = c.y; y < c.y1; y++) {
    for (var x = from; x < to; x++) {
      final i = y * c.stride + x;
      if (c.mask[i] == 0) continue;
      m[i] = 1;
      n++;
      sx += x;
      sy += y;
      x0 = min(x0, x);
      x1 = max(x1, x);
      y0 = min(y0, y);
      y1 = max(y1, y);
    }
  }
  if (n == 0) return null;
  return Comp(m, c.stride, x0, y0, x1 - x0 + 1, y1 - y0 + 1, n, sx / n, sy / n);
}

/// Columns where a blob of touching digits could be cut: the thinnest places.
List<int> _cutPoints(Comp c) {
  final raw = List.filled(c.w, 0.0);
  for (var y = c.y; y < c.y1; y++) {
    for (var x = 0; x < c.w; x++) {
      raw[x] += c.mask[y * c.stride + c.x + x];
    }
  }
  final cols = [
    for (var i = 0; i < c.w; i++)
      [for (var j = i - 2; j <= i + 2; j++) if (j >= 0 && j < c.w) raw[j]]
          .fold(0.0, (a, b) => a + b)
  ];
  final gap = max(3, (0.2 * c.h).toInt());
  final order = List.generate(c.w, (i) => i)
    ..sort((a, b) => cols[a] != cols[b] ? cols[a].compareTo(cols[b]) : a - b);
  final found = <int>[];
  for (final i in order) {
    if (i >= gap && i <= c.w - gap && found.every((j) => (i - j).abs() >= gap)) {
      found.add(i);
      if (found.length == 4) break;
    }
  }
  return [for (final i in found) c.x + i]..sort();
}

List<Comp> _piecesOf(Iterable<Comp> group) {
  final out = <Comp>[];
  for (final c in group) {
    final edges = [c.x, if (c.w > 0.6 * c.h) ..._cutPoints(c), c.x1];
    for (var i = 0; i + 1 < edges.length; i++) {
      final s = _subComp(c, edges[i], edges[i + 1]);
      if (s != null) out.add(s);
    }
  }
  return out..sort((a, b) => a.cx.compareTo(b.cx));
}

/// Too small for a digit: a dot, or a bit of ruled line standing on its own (a
/// flat piece above or below a tall one may be the top bar of a 5).
bool _isSmall(Comp c, List<Comp> group, int hmax) =>
    c.h < 0.3 * hmax &&
    (c.w < 0.35 * hmax ||
        !group.any((o) => o.h >= 0.5 * hmax && o.x < c.x1 && c.x < o.x1));

/// Specks beside the number that were not read: often a faint, broken digit.
bool _leftoverInk(List<Comp> all, List<Token> tokens) {
  final group = _onRow(all);
  if (group.isEmpty) return false;
  final hmax = group.map((c) => c.h).reduce(max);
  final specks = group.where((c) =>
      _isSmall(c, group, hmax) && c.w < 0.35 * hmax && c.area > 0.002 * hmax * hmax);
  return specks.length > tokens.whereType<PointToken>().length; // the decimal point
}

/// Tries every way to join neighbouring pieces into digits and keeps the split
/// the model likes best.
List<Token> _tokensOf(List<Comp> all, DigitModel model, {bool dots = true}) {
  final group = _onRow(all);
  if (group.isEmpty) return [];
  final hmax = group.map((c) => c.h).reduce(max);
  final base = group.where((c) => c.h >= 0.5 * hmax).map((c) => c.y1).reduce(max);
  final small = group.where((c) => _isSmall(c, group, hmax)).toList();
  final pieces = _piecesOf(group.where((c) => !_isSmall(c, group, hmax)));
  final n = pieces.length;
  final score = List.filled(n + 1, double.negativeInfinity)..[0] = 0;
  final path = List<List<(Comp, Float32List)>>.filled(n + 1, const []);
  for (var i = 0; i < n; i++) {
    if (score[i] == double.negativeInfinity) continue;
    Comp? c;
    for (var j = i; j < min(n, i + 5); j++) {
      final q = pieces[j];
      if (c == null) {
        c = q;
      } else {
        if (q.x - c.x1 > 0.03 * hmax && min(c.h, q.h) > 0.75 * hmax) break;
        c = _join(c, q);
      }
      if (c.w > 1.6 * hmax) break;
      final p = model.predict(_glyphOf(c));
      final best = p.take(10).reduce(max) * pow(min(1.0, c.h / (0.6 * hmax)), 2);
      final v = score[i] + log(max(best, 1e-6)) - 0.05;
      if (v > score[j + 1]) {
        score[j + 1] = v;
        path[j + 1] = [...path[i], (c, p)];
      }
    }
  }
  final used = [for (final (c, _) in path[n]) c];
  final tokens = <Token>[
    for (final (_, p) in path[n])
      () {
        final d = [for (var i = 0; i < 10; i++) p[i].toDouble()];
        d[_argmax(d)] += p[DigitModel.slash]; // a lone '1' looks like '/'
        return DigitToken(d);
      }()
  ];
  if (dots && used.isNotEmpty) {
    final points = small
        .where((c) =>
            c.w < 0.35 * hmax &&
            c.y1 > base - 0.25 * hmax &&
            c.area > 0.002 * hmax * hmax &&
            used.first.cx < c.cx &&
            c.cx < used.last.cx)
        .toList();
    if (points.length == 1) {
      tokens.insert(
          used.where((c) => c.cx < points.single.cx).length, const PointToken());
    }
  }
  return tokens;
}

/// Can this ink be split into exactly [digits]? Used for the full marks, which
/// the app already knows: checking is far more reliable than reading.
bool _couldBe(List<Comp> all, DigitModel model, String digits) {
  final group = _onRow(all);
  if (group.isEmpty) return false;
  final hmax = group.map((c) => c.h).reduce(max);
  final pieces = _piecesOf(group.where((c) => !_isSmall(c, group, hmax)));
  final n = pieces.length, m = digits.length;
  final best = List.generate(n + 1, (_) => List.filled(m + 1, double.negativeInfinity));
  best[0][0] = 0;
  for (var i = 0; i < n; i++) {
    Comp? c;
    for (var j = i; j < min(n, i + 5); j++) {
      c = c == null ? pieces[j] : _join(c, pieces[j]);
      if (c.w > 1.6 * hmax) break;
      final p = model.predict(_glyphOf(c));
      for (var k = 0; k < m; k++) {
        final d = int.parse(digits[k]);
        final q = p[d] + (d == 1 ? p[DigitModel.slash] : 0);
        best[j + 1][k + 1] = max(best[j + 1][k + 1], best[i][k] + log(max(q, 1e-6)));
      }
    }
  }
  return exp(best[n][m] / m) > 0.05; // typical digit at least 5% likely
}

// ---------------------------------------------------------------- glyph
int _argmax(List<num> v) {
  var k = 0;
  for (var i = 1; i < v.length; i++) {
    if (v[i] > v[k]) k = i;
  }
  return k;
}

double median(List<double> v) {
  final s = [...v]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

Float32List _glyphOf(Comp c) {
  final crop = Uint8List(c.w * c.h);
  for (var y = 0; y < c.h; y++) {
    for (var x = 0; x < c.w; x++) {
      crop[y * c.w + x] = c.mask[(c.y + y) * c.stride + c.x + x] * 255;
    }
  }
  return normalizeGlyph(crop, c.w, c.h);
}

/// Same steps as glyph.py: fit into 20x20, centre by mass in 28x28, thicken
/// thin strokes. [ink] must already be cropped tight to the glyph.
Float32List normalizeGlyph(Uint8List ink, int w, int h) {
  const size = 28, box = 20;
  final s = box / max(h, w);
  final nh = max(1, _round(h * s)), nw = max(1, _round(w * s));
  final g = cv.resize(_matOf(ink, h, w), (nw, nh),
      interpolation: s < 1 ? cv.INTER_AREA : cv.INTER_LINEAR);
  final gd = _bytes(g);
  final x0 = (size - nw) ~/ 2, y0 = (size - nh) ~/ 2;
  var m = 0, mx = 0, my = 0;
  for (var y = 0; y < nh; y++) {
    for (var x = 0; x < nw; x++) {
      final v = gd[y * nw + x];
      m += v;
      mx += v * (x + x0);
      my += v * (y + y0);
    }
  }
  final dx = m > 0 ? _round(size / 2 - mx / m) : 0;
  final dy = m > 0 ? _round(size / 2 - my / m) : 0;
  final px = Uint8List(size * size);
  for (var y = 0; y < nh; y++) {
    for (var x = 0; x < nw; x++) {
      final tx = x + x0 + dx, ty = y + y0 + dy;
      if (tx >= 0 && tx < size && ty >= 0 && ty < size) {
        px[ty * size + tx] = gd[y * nw + x];
      }
    }
  }
  var out = px;
  for (var pass = 0; pass < 2; pass++) {
    if (out.where((v) => v > 127).length / (size * size) >= 0.11) break;
    out = _bytes(cv.dilate(_matOf(out, size, size), _ones(2, 2)));
  }
  return Float32List.fromList([for (final v in out) v / 255]);
}
