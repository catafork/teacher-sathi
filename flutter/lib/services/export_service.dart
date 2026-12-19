import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../core/format.dart';
import '../data/database.dart';

/// The table a teacher hands in: Roll No, Name, Marks, and the school's full
/// roll when it is more than the number (PUR080BEL016).
/// Marks are blank when a sheet was never scanned and "AB" when absent.
List<List<Object?>> marksTable(List<ReviewRow> rows) {
  final students = [for (final r in rows) if (r.student != null) r];
  final full = students.any((r) => r.student!.rollLabel.isNotEmpty && r.student!.rollLabel != '${r.student!.roll}');
  return [
    ['Roll No', 'Name', 'Marks', if (full) 'Full roll'],
    for (final r in students)
      [
        r.student!.roll,
        r.student!.name,
        r.entry?.status == MarkStatus.absent ? 'AB' : r.entry?.obtained,
        if (full) r.student!.rollLabel,
      ],
  ];
}

/// Second sheet, so the principal's dashboard knows which exam a file is for.
Map<String, Object> infoTable(ClassRoom c, Exam e) => {
      'Class': c.name,
      'Section': c.section,
      'Subject': e.subject,
      'Exam': e.title,
      'Full marks': e.fullMarks,
    };

CellValue? _cell(Object? v) => switch (v) {
      null => null,
      int i => IntCellValue(i),
      double d => d == d.roundToDouble() ? IntCellValue(d.toInt()) : DoubleCellValue(d),
      _ => TextCellValue('$v'),
    };

Uint8List buildExcel(ClassRoom c, Exam e, List<ReviewRow> rows) {
  final book = Excel.createExcel();
  book.rename(book.getDefaultSheet()!, 'Marks');
  final marks = book['Marks'];
  for (final row in marksTable(rows)) {
    marks.appendRow(row.map(_cell).toList());
  }
  final bold = CellStyle(bold: true);
  for (var i = 0; i < marksTable(rows).first.length; i++) {
    marks.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).cellStyle = bold;
  }
  marks
    ..setColumnWidth(0, 10)
    ..setColumnWidth(1, 30)
    ..setColumnWidth(2, 10)
    ..setColumnWidth(3, 16);
  final info = book['Info'];
  infoTable(c, e).forEach((k, v) => info.appendRow([_cell(k), _cell(v)]));
  return Uint8List.fromList(book.encode()!);
}

Uint8List buildCsv(List<ReviewRow> rows) {
  String field(Object? v) {
    var s = v is double ? formatMarks(v) : '${v ?? ''}';
    // A name starting with = + - @ would run as a formula when opened in Excel.
    if (v is String && RegExp(r'^[=+\-@]').hasMatch(s)) s = "'$s";
    return s.contains(RegExp(r'[",\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final text = marksTable(rows).map((r) => r.map(field).join(',')).join('\r\n');
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$text\r\n')]);
}

String exportFileName(ClassRoom c, Exam e) =>
    '${c.name} ${c.section} ${e.subject} ${e.title}'
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
