/// 67.0 -> "67", 67.5 -> "67.5"
String formatMarks(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Plain-language reasons shown in Review.
String flagText(String flag) => switch (flag) {
      'low_confidence' => 'Marks hard to read',
      'unreadable' => 'Marks not readable',
      'obtained>full' => 'More than full marks',
      'full_marks_mismatch' => 'Full marks on paper look different',
      'leftover_ink' => 'A digit may be faint or broken',
      'layout' => 'Could not separate marks from full marks',
      'unknown_student' => 'Not in this class\'s student list',
      'unsure_student' => 'Not sure which student',
      'roll_name_conflict' => 'Roll number and name do not match',
      'duplicate' => 'Scanned twice with different marks',
      _ => flag,
    };
