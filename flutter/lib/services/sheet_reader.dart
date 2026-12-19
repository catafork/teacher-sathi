import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:dartcv4/dartcv.dart' as cv;

import 'decode.dart';
import 'digit_service.dart';
import 'marks_reader.dart';

/// A box on the template photo, as 0-1 fractions, so any resolution works.
class FracBox {
  const FracBox(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;

  factory FracBox.parse(String s) {
    final [a, b, c, d] = s.split(',').map(double.parse).toList();
    return FracBox(a, b, c, d);
  }

  @override
  String toString() =>
      [left, top, right, bottom].map((v) => v.toStringAsFixed(5)).join(',');
}

/// Everything the background isolate needs to read one sheet.
class SheetJob {
  const SheetJob({
    required this.photo,
    required this.reference,
    required this.nameBox,
    required this.rollBox,
    required this.marksBox,
    required this.model,
    this.fullMarks,
    this.minConfidence = 0.8,
    this.aligned = false,
  });
  final Uint8List photo, reference, model;
  final FracBox nameBox, rollBox, marksBox;
  final double? fullMarks;
  final double minConfidence;

  /// The photo is the reference itself (setting up): skip lining it up.
  final bool aligned;
}

class SheetReading {
  const SheetReading(this.marks, this.rolls, this.marksCrop, this.rollCrop, this.nameCrop, this.page);
  final MarksReading marks;
  final Map<int, double> rolls;
  final Uint8List marksCrop, rollCrop, nameCrop;

  /// The cover, lined up with the setup photo, at most 1400 px: what the
  /// school server's reader gets along with the boxes.
  final Uint8List page;
}

/// Reads one photo off the UI thread. Null when the photo does not show the
/// answer-sheet cover from the template.
Future<SheetReading?> readSheet(SheetJob job) => Isolate.run(() => readSheetSync(job));

SheetReading? readSheetSync(SheetJob job) {
  final photo = cv.imdecode(job.photo, cv.IMREAD_COLOR);
  if (photo.isEmpty) return null;
  final cv.Mat? page;
  if (job.aligned) {
    page = photo;
  } else {
    final reference = cv.imdecode(job.reference, cv.IMREAD_COLOR);
    if (reference.isEmpty) return null;
    page = alignPage(photo, reference);
  }
  if (page == null) return null;
  final model = DigitModel(job.model);
  try {
    final marks = _crop(page, job.marksBox);
    final roll = _crop(page, job.rollBox);
    return SheetReading(
      readMarks(marks, model, fullMarks: job.fullMarks, minConf: job.minConfidence),
      rollProbabilities(readNumber(roll, model, circle: false)),
      _jpg(marks),
      _jpg(roll),
      _jpg(_forOcr(_crop(page, job.nameBox))),
      _jpg(_fit(page, 1400)),
    );
  } finally {
    model.close();
  }
}

/// Shrinks the teacher's template photo to a sensible size (off the UI thread).
Future<Uint8List> prepareReference(Uint8List photo) => Isolate.run(() {
      final m = cv.imdecode(photo, cv.IMREAD_COLOR);
      if (m.isEmpty) throw const FormatException('Not a photo');
      final s = min(1.0, 2000 / max(m.rows, m.cols));
      return _jpg(s == 1
          ? m
          : cv.resize(m, ((m.cols * s).round(), (m.rows * s).round()),
              interpolation: cv.INTER_AREA));
    });

cv.Mat _fit(cv.Mat m, int side) {
  final s = min(1.0, side / max(m.rows, m.cols));
  return s == 1
      ? m
      : cv.resize(m, ((m.cols * s).round(), (m.rows * s).round()), interpolation: cv.INTER_AREA);
}

/// A box crop made big enough to read well: small handwriting gains from it.
Future<Uint8List> enlargeForReading(Uint8List jpg) => Isolate.run(() {
      final m = cv.imdecode(jpg, cv.IMREAD_COLOR);
      if (m.isEmpty) return jpg;
      final s = min(max(1.0, 200 / m.rows), 1400 / m.cols);
      if (s <= 1) return jpg;
      return _jpg(cv.resize(m, ((m.cols * s).round(), (m.rows * s).round()),
          interpolation: cv.INTER_CUBIC));
    });

/// Text readers miss small writing that fills the picture: enlarge it and leave
/// room around it.
cv.Mat _forOcr(cv.Mat m) {
  final s = max(1.0, 120 / m.rows);
  final big = cv.resize(m, ((m.cols * s).round(), (m.rows * s).round()),
      interpolation: cv.INTER_CUBIC);
  const pad = 40;
  return cv.copyMakeBorder(big, pad, pad, pad, pad, cv.BORDER_REPLICATE);
}

Uint8List _jpg(cv.Mat m) => cv.imencode('.jpg', m).$2;

cv.Mat _crop(cv.Mat m, FracBox b) {
  final x0 = (b.left * m.cols).toInt(), y0 = (b.top * m.rows).toInt();
  final x1 = (b.right * m.cols).toInt(), y1 = (b.bottom * m.rows).toInt();
  // clone: later steps read the pixels as one continuous block
  return m.region(cv.Rect(x0, y0, max(8, x1 - x0), max(8, y1 - y0))).clone();
}

/// Maps a photo onto the template photo using printed features. Port of
/// ml/digit_model/align.py: works rotated, upside down or with corners cut off.
cv.Mat? alignPage(cv.Mat photo, cv.Mat reference) {
  const minInliers = 25;
  final (rp, rd) = _features(reference);
  final (pp, pd) = _features(photo);
  if (rp.length < 30 || pp.length < 30) return null;
  final matcher = cv.BFMatcher.create(type: cv.NORM_HAMMING);
  final src = <cv.Point2f>[], dst = <cv.Point2f>[];
  // Must be a variable: iterating the call's result directly lets Dart free the
  // native memory halfway through the loop (wrong alignment, then a crash).
  final matches = matcher.knnMatch(pd, rd, 2);
  for (final pair in matches) {
    if (pair.length == 2 && pair[0].distance < 0.8 * pair[1].distance) {
      final (px, py) = pp[pair[0].queryIdx];
      final (rx, ry) = rp[pair[0].trainIdx];
      src.add(cv.Point2f(px, py));
      dst.add(cv.Point2f(rx, ry));
    }
  }
  if (src.length < minInliers) return null;
  final mask = cv.Mat.empty();
  final h = cv.findHomography(cv.Mat.fromVec(src.asVec()), cv.Mat.fromVec(dst.asVec()),
      method: cv.RANSAC,
      ransacReprojThreshold: 0.006 * max(reference.rows, reference.cols),
      mask: mask);
  if (h.isEmpty || cv.countNonZero(mask) < minInliers) return null;
  return cv.warpPerspective(photo, h, (reference.cols, reference.rows),
      borderMode: cv.BORDER_REPLICATE);
}

(List<(double, double)>, cv.Mat) _features(cv.Mat bgr) {
  final s = min(1.0, 1000 / max(bgr.rows, bgr.cols));
  final small = cv.resize(bgr, ((bgr.cols * s).round(), (bgr.rows * s).round()),
      interpolation: cv.INTER_AREA);
  final (kp, desc) = cv.ORB
      .create(nFeatures: 2000)
      .detectAndCompute(cv.cvtColor(small, cv.COLOR_BGR2GRAY), cv.Mat.empty());
  return ([for (final k in kp) (k.x / s, k.y / s)], desc);
}
