// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ClassRoomsTable extends ClassRooms
    with TableInfo<$ClassRoomsTable, ClassRoom> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClassRoomsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _subjectsMeta = const VerificationMeta(
    'subjects',
  );
  @override
  late final GeneratedColumn<String> subjects = GeneratedColumn<String>(
    'subjects',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, section, subjects];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'class_rooms';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClassRoom> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    }
    if (data.containsKey('subjects')) {
      context.handle(
        _subjectsMeta,
        subjects.isAcceptableOrUnknown(data['subjects']!, _subjectsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClassRoom map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClassRoom(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      subjects: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subjects'],
      )!,
    );
  }

  @override
  $ClassRoomsTable createAlias(String alias) {
    return $ClassRoomsTable(attachedDatabase, alias);
  }
}

class ClassRoom extends DataClass implements Insertable<ClassRoom> {
  /// The server's id.
  final int id;
  final String name;
  final String section;

  /// The subjects this teacher teaches to this class, one per line.
  final String subjects;
  const ClassRoom({
    required this.id,
    required this.name,
    required this.section,
    required this.subjects,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['section'] = Variable<String>(section);
    map['subjects'] = Variable<String>(subjects);
    return map;
  }

  ClassRoomsCompanion toCompanion(bool nullToAbsent) {
    return ClassRoomsCompanion(
      id: Value(id),
      name: Value(name),
      section: Value(section),
      subjects: Value(subjects),
    );
  }

  factory ClassRoom.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClassRoom(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      section: serializer.fromJson<String>(json['section']),
      subjects: serializer.fromJson<String>(json['subjects']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'section': serializer.toJson<String>(section),
      'subjects': serializer.toJson<String>(subjects),
    };
  }

  ClassRoom copyWith({
    int? id,
    String? name,
    String? section,
    String? subjects,
  }) => ClassRoom(
    id: id ?? this.id,
    name: name ?? this.name,
    section: section ?? this.section,
    subjects: subjects ?? this.subjects,
  );
  ClassRoom copyWithCompanion(ClassRoomsCompanion data) {
    return ClassRoom(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      section: data.section.present ? data.section.value : this.section,
      subjects: data.subjects.present ? data.subjects.value : this.subjects,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClassRoom(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('section: $section, ')
          ..write('subjects: $subjects')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, section, subjects);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClassRoom &&
          other.id == this.id &&
          other.name == this.name &&
          other.section == this.section &&
          other.subjects == this.subjects);
}

class ClassRoomsCompanion extends UpdateCompanion<ClassRoom> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> section;
  final Value<String> subjects;
  const ClassRoomsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.section = const Value.absent(),
    this.subjects = const Value.absent(),
  });
  ClassRoomsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.section = const Value.absent(),
    this.subjects = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ClassRoom> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? section,
    Expression<String>? subjects,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (section != null) 'section': section,
      if (subjects != null) 'subjects': subjects,
    });
  }

  ClassRoomsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? section,
    Value<String>? subjects,
  }) {
    return ClassRoomsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      section: section ?? this.section,
      subjects: subjects ?? this.subjects,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (subjects.present) {
      map['subjects'] = Variable<String>(subjects.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClassRoomsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('section: $section, ')
          ..write('subjects: $subjects')
          ..write(')'))
        .toString();
  }
}

class $StudentsTable extends Students with TableInfo<$StudentsTable, Student> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _classIdMeta = const VerificationMeta(
    'classId',
  );
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
    'class_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES class_rooms (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _rollMeta = const VerificationMeta('roll');
  @override
  late final GeneratedColumn<int> roll = GeneratedColumn<int>(
    'roll',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rollLabelMeta = const VerificationMeta(
    'rollLabel',
  );
  @override
  late final GeneratedColumn<String> rollLabel = GeneratedColumn<String>(
    'roll_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, classId, roll, rollLabel, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'students';
  @override
  VerificationContext validateIntegrity(
    Insertable<Student> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('class_id')) {
      context.handle(
        _classIdMeta,
        classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta),
      );
    } else if (isInserting) {
      context.missing(_classIdMeta);
    }
    if (data.containsKey('roll')) {
      context.handle(
        _rollMeta,
        roll.isAcceptableOrUnknown(data['roll']!, _rollMeta),
      );
    } else if (isInserting) {
      context.missing(_rollMeta);
    }
    if (data.containsKey('roll_label')) {
      context.handle(
        _rollLabelMeta,
        rollLabel.isAcceptableOrUnknown(data['roll_label']!, _rollLabelMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Student map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Student(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      classId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}class_id'],
      )!,
      roll: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}roll'],
      )!,
      rollLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}roll_label'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $StudentsTable createAlias(String alias) {
    return $StudentsTable(attachedDatabase, alias);
  }
}

class Student extends DataClass implements Insertable<Student> {
  /// The server's id.
  final int id;
  final int classId;

  /// The number the app reads off the sheet: the digits at the end of the roll.
  final int roll;

  /// The roll as the school writes it, e.g. PUR080BEL016.
  final String rollLabel;
  final String name;
  const Student({
    required this.id,
    required this.classId,
    required this.roll,
    required this.rollLabel,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['class_id'] = Variable<int>(classId);
    map['roll'] = Variable<int>(roll);
    map['roll_label'] = Variable<String>(rollLabel);
    map['name'] = Variable<String>(name);
    return map;
  }

  StudentsCompanion toCompanion(bool nullToAbsent) {
    return StudentsCompanion(
      id: Value(id),
      classId: Value(classId),
      roll: Value(roll),
      rollLabel: Value(rollLabel),
      name: Value(name),
    );
  }

  factory Student.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Student(
      id: serializer.fromJson<int>(json['id']),
      classId: serializer.fromJson<int>(json['classId']),
      roll: serializer.fromJson<int>(json['roll']),
      rollLabel: serializer.fromJson<String>(json['rollLabel']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'classId': serializer.toJson<int>(classId),
      'roll': serializer.toJson<int>(roll),
      'rollLabel': serializer.toJson<String>(rollLabel),
      'name': serializer.toJson<String>(name),
    };
  }

  Student copyWith({
    int? id,
    int? classId,
    int? roll,
    String? rollLabel,
    String? name,
  }) => Student(
    id: id ?? this.id,
    classId: classId ?? this.classId,
    roll: roll ?? this.roll,
    rollLabel: rollLabel ?? this.rollLabel,
    name: name ?? this.name,
  );
  Student copyWithCompanion(StudentsCompanion data) {
    return Student(
      id: data.id.present ? data.id.value : this.id,
      classId: data.classId.present ? data.classId.value : this.classId,
      roll: data.roll.present ? data.roll.value : this.roll,
      rollLabel: data.rollLabel.present ? data.rollLabel.value : this.rollLabel,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Student(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('roll: $roll, ')
          ..write('rollLabel: $rollLabel, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, classId, roll, rollLabel, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Student &&
          other.id == this.id &&
          other.classId == this.classId &&
          other.roll == this.roll &&
          other.rollLabel == this.rollLabel &&
          other.name == this.name);
}

class StudentsCompanion extends UpdateCompanion<Student> {
  final Value<int> id;
  final Value<int> classId;
  final Value<int> roll;
  final Value<String> rollLabel;
  final Value<String> name;
  const StudentsCompanion({
    this.id = const Value.absent(),
    this.classId = const Value.absent(),
    this.roll = const Value.absent(),
    this.rollLabel = const Value.absent(),
    this.name = const Value.absent(),
  });
  StudentsCompanion.insert({
    this.id = const Value.absent(),
    required int classId,
    required int roll,
    this.rollLabel = const Value.absent(),
    required String name,
  }) : classId = Value(classId),
       roll = Value(roll),
       name = Value(name);
  static Insertable<Student> custom({
    Expression<int>? id,
    Expression<int>? classId,
    Expression<int>? roll,
    Expression<String>? rollLabel,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (classId != null) 'class_id': classId,
      if (roll != null) 'roll': roll,
      if (rollLabel != null) 'roll_label': rollLabel,
      if (name != null) 'name': name,
    });
  }

  StudentsCompanion copyWith({
    Value<int>? id,
    Value<int>? classId,
    Value<int>? roll,
    Value<String>? rollLabel,
    Value<String>? name,
  }) {
    return StudentsCompanion(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      roll: roll ?? this.roll,
      rollLabel: rollLabel ?? this.rollLabel,
      name: name ?? this.name,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (roll.present) {
      map['roll'] = Variable<int>(roll.value);
    }
    if (rollLabel.present) {
      map['roll_label'] = Variable<String>(rollLabel.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudentsCompanion(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('roll: $roll, ')
          ..write('rollLabel: $rollLabel, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $SheetTemplatesTable extends SheetTemplates
    with TableInfo<$SheetTemplatesTable, SheetTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SheetTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _classIdMeta = const VerificationMeta(
    'classId',
  );
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
    'class_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES class_rooms (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<Uint8List> reference = GeneratedColumn<Uint8List>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameBoxMeta = const VerificationMeta(
    'nameBox',
  );
  @override
  late final GeneratedColumn<String> nameBox = GeneratedColumn<String>(
    'name_box',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rollBoxMeta = const VerificationMeta(
    'rollBox',
  );
  @override
  late final GeneratedColumn<String> rollBox = GeneratedColumn<String>(
    'roll_box',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _marksBoxMeta = const VerificationMeta(
    'marksBox',
  );
  @override
  late final GeneratedColumn<String> marksBox = GeneratedColumn<String>(
    'marks_box',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _setByMeta = const VerificationMeta('setBy');
  @override
  late final GeneratedColumn<String> setBy = GeneratedColumn<String>(
    'set_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    classId,
    reference,
    nameBox,
    rollBox,
    marksBox,
    updatedAt,
    setBy,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sheet_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<SheetTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('class_id')) {
      context.handle(
        _classIdMeta,
        classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    } else if (isInserting) {
      context.missing(_referenceMeta);
    }
    if (data.containsKey('name_box')) {
      context.handle(
        _nameBoxMeta,
        nameBox.isAcceptableOrUnknown(data['name_box']!, _nameBoxMeta),
      );
    } else if (isInserting) {
      context.missing(_nameBoxMeta);
    }
    if (data.containsKey('roll_box')) {
      context.handle(
        _rollBoxMeta,
        rollBox.isAcceptableOrUnknown(data['roll_box']!, _rollBoxMeta),
      );
    } else if (isInserting) {
      context.missing(_rollBoxMeta);
    }
    if (data.containsKey('marks_box')) {
      context.handle(
        _marksBoxMeta,
        marksBox.isAcceptableOrUnknown(data['marks_box']!, _marksBoxMeta),
      );
    } else if (isInserting) {
      context.missing(_marksBoxMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('set_by')) {
      context.handle(
        _setByMeta,
        setBy.isAcceptableOrUnknown(data['set_by']!, _setByMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {classId};
  @override
  SheetTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SheetTemplate(
      classId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}class_id'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}reference'],
      )!,
      nameBox: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_box'],
      )!,
      rollBox: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}roll_box'],
      )!,
      marksBox: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marks_box'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      setBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}set_by'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $SheetTemplatesTable createAlias(String alias) {
    return $SheetTemplatesTable(attachedDatabase, alias);
  }
}

class SheetTemplate extends DataClass implements Insertable<SheetTemplate> {
  final int classId;
  final Uint8List reference;
  final String nameBox;
  final String rollBox;
  final String marksBox;
  final DateTime updatedAt;

  /// Who set it up, as the server says.
  final String setBy;
  final bool dirty;
  const SheetTemplate({
    required this.classId,
    required this.reference,
    required this.nameBox,
    required this.rollBox,
    required this.marksBox,
    required this.updatedAt,
    required this.setBy,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['class_id'] = Variable<int>(classId);
    map['reference'] = Variable<Uint8List>(reference);
    map['name_box'] = Variable<String>(nameBox);
    map['roll_box'] = Variable<String>(rollBox);
    map['marks_box'] = Variable<String>(marksBox);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['set_by'] = Variable<String>(setBy);
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  SheetTemplatesCompanion toCompanion(bool nullToAbsent) {
    return SheetTemplatesCompanion(
      classId: Value(classId),
      reference: Value(reference),
      nameBox: Value(nameBox),
      rollBox: Value(rollBox),
      marksBox: Value(marksBox),
      updatedAt: Value(updatedAt),
      setBy: Value(setBy),
      dirty: Value(dirty),
    );
  }

  factory SheetTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SheetTemplate(
      classId: serializer.fromJson<int>(json['classId']),
      reference: serializer.fromJson<Uint8List>(json['reference']),
      nameBox: serializer.fromJson<String>(json['nameBox']),
      rollBox: serializer.fromJson<String>(json['rollBox']),
      marksBox: serializer.fromJson<String>(json['marksBox']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      setBy: serializer.fromJson<String>(json['setBy']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'classId': serializer.toJson<int>(classId),
      'reference': serializer.toJson<Uint8List>(reference),
      'nameBox': serializer.toJson<String>(nameBox),
      'rollBox': serializer.toJson<String>(rollBox),
      'marksBox': serializer.toJson<String>(marksBox),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'setBy': serializer.toJson<String>(setBy),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  SheetTemplate copyWith({
    int? classId,
    Uint8List? reference,
    String? nameBox,
    String? rollBox,
    String? marksBox,
    DateTime? updatedAt,
    String? setBy,
    bool? dirty,
  }) => SheetTemplate(
    classId: classId ?? this.classId,
    reference: reference ?? this.reference,
    nameBox: nameBox ?? this.nameBox,
    rollBox: rollBox ?? this.rollBox,
    marksBox: marksBox ?? this.marksBox,
    updatedAt: updatedAt ?? this.updatedAt,
    setBy: setBy ?? this.setBy,
    dirty: dirty ?? this.dirty,
  );
  SheetTemplate copyWithCompanion(SheetTemplatesCompanion data) {
    return SheetTemplate(
      classId: data.classId.present ? data.classId.value : this.classId,
      reference: data.reference.present ? data.reference.value : this.reference,
      nameBox: data.nameBox.present ? data.nameBox.value : this.nameBox,
      rollBox: data.rollBox.present ? data.rollBox.value : this.rollBox,
      marksBox: data.marksBox.present ? data.marksBox.value : this.marksBox,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      setBy: data.setBy.present ? data.setBy.value : this.setBy,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SheetTemplate(')
          ..write('classId: $classId, ')
          ..write('reference: $reference, ')
          ..write('nameBox: $nameBox, ')
          ..write('rollBox: $rollBox, ')
          ..write('marksBox: $marksBox, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('setBy: $setBy, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    classId,
    $driftBlobEquality.hash(reference),
    nameBox,
    rollBox,
    marksBox,
    updatedAt,
    setBy,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SheetTemplate &&
          other.classId == this.classId &&
          $driftBlobEquality.equals(other.reference, this.reference) &&
          other.nameBox == this.nameBox &&
          other.rollBox == this.rollBox &&
          other.marksBox == this.marksBox &&
          other.updatedAt == this.updatedAt &&
          other.setBy == this.setBy &&
          other.dirty == this.dirty);
}

class SheetTemplatesCompanion extends UpdateCompanion<SheetTemplate> {
  final Value<int> classId;
  final Value<Uint8List> reference;
  final Value<String> nameBox;
  final Value<String> rollBox;
  final Value<String> marksBox;
  final Value<DateTime> updatedAt;
  final Value<String> setBy;
  final Value<bool> dirty;
  const SheetTemplatesCompanion({
    this.classId = const Value.absent(),
    this.reference = const Value.absent(),
    this.nameBox = const Value.absent(),
    this.rollBox = const Value.absent(),
    this.marksBox = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.setBy = const Value.absent(),
    this.dirty = const Value.absent(),
  });
  SheetTemplatesCompanion.insert({
    this.classId = const Value.absent(),
    required Uint8List reference,
    required String nameBox,
    required String rollBox,
    required String marksBox,
    this.updatedAt = const Value.absent(),
    this.setBy = const Value.absent(),
    this.dirty = const Value.absent(),
  }) : reference = Value(reference),
       nameBox = Value(nameBox),
       rollBox = Value(rollBox),
       marksBox = Value(marksBox);
  static Insertable<SheetTemplate> custom({
    Expression<int>? classId,
    Expression<Uint8List>? reference,
    Expression<String>? nameBox,
    Expression<String>? rollBox,
    Expression<String>? marksBox,
    Expression<DateTime>? updatedAt,
    Expression<String>? setBy,
    Expression<bool>? dirty,
  }) {
    return RawValuesInsertable({
      if (classId != null) 'class_id': classId,
      if (reference != null) 'reference': reference,
      if (nameBox != null) 'name_box': nameBox,
      if (rollBox != null) 'roll_box': rollBox,
      if (marksBox != null) 'marks_box': marksBox,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (setBy != null) 'set_by': setBy,
      if (dirty != null) 'dirty': dirty,
    });
  }

  SheetTemplatesCompanion copyWith({
    Value<int>? classId,
    Value<Uint8List>? reference,
    Value<String>? nameBox,
    Value<String>? rollBox,
    Value<String>? marksBox,
    Value<DateTime>? updatedAt,
    Value<String>? setBy,
    Value<bool>? dirty,
  }) {
    return SheetTemplatesCompanion(
      classId: classId ?? this.classId,
      reference: reference ?? this.reference,
      nameBox: nameBox ?? this.nameBox,
      rollBox: rollBox ?? this.rollBox,
      marksBox: marksBox ?? this.marksBox,
      updatedAt: updatedAt ?? this.updatedAt,
      setBy: setBy ?? this.setBy,
      dirty: dirty ?? this.dirty,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (reference.present) {
      map['reference'] = Variable<Uint8List>(reference.value);
    }
    if (nameBox.present) {
      map['name_box'] = Variable<String>(nameBox.value);
    }
    if (rollBox.present) {
      map['roll_box'] = Variable<String>(rollBox.value);
    }
    if (marksBox.present) {
      map['marks_box'] = Variable<String>(marksBox.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (setBy.present) {
      map['set_by'] = Variable<String>(setBy.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SheetTemplatesCompanion(')
          ..write('classId: $classId, ')
          ..write('reference: $reference, ')
          ..write('nameBox: $nameBox, ')
          ..write('rollBox: $rollBox, ')
          ..write('marksBox: $marksBox, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('setBy: $setBy, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }
}

class $ExamsTable extends Exams with TableInfo<$ExamsTable, Exam> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExamsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _classIdMeta = const VerificationMeta(
    'classId',
  );
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
    'class_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES class_rooms (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullMarksMeta = const VerificationMeta(
    'fullMarks',
  );
  @override
  late final GeneratedColumn<double> fullMarks = GeneratedColumn<double>(
    'full_marks',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    classId,
    subject,
    title,
    fullMarks,
    updatedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exams';
  @override
  VerificationContext validateIntegrity(
    Insertable<Exam> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    if (data.containsKey('class_id')) {
      context.handle(
        _classIdMeta,
        classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta),
      );
    } else if (isInserting) {
      context.missing(_classIdMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('full_marks')) {
      context.handle(
        _fullMarksMeta,
        fullMarks.isAcceptableOrUnknown(data['full_marks']!, _fullMarksMeta),
      );
    } else if (isInserting) {
      context.missing(_fullMarksMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Exam map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Exam(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      )!,
      classId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}class_id'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      fullMarks: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}full_marks'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $ExamsTable createAlias(String alias) {
    return $ExamsTable(attachedDatabase, alias);
  }
}

class Exam extends DataClass implements Insertable<Exam> {
  final int id;

  /// Made here, so an exam created offline keeps its id on the server.
  final String remoteId;
  final int classId;
  final String subject;
  final String title;
  final double fullMarks;
  final DateTime updatedAt;
  final bool dirty;
  const Exam({
    required this.id,
    required this.remoteId,
    required this.classId,
    required this.subject,
    required this.title,
    required this.fullMarks,
    required this.updatedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['remote_id'] = Variable<String>(remoteId);
    map['class_id'] = Variable<int>(classId);
    map['subject'] = Variable<String>(subject);
    map['title'] = Variable<String>(title);
    map['full_marks'] = Variable<double>(fullMarks);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  ExamsCompanion toCompanion(bool nullToAbsent) {
    return ExamsCompanion(
      id: Value(id),
      remoteId: Value(remoteId),
      classId: Value(classId),
      subject: Value(subject),
      title: Value(title),
      fullMarks: Value(fullMarks),
      updatedAt: Value(updatedAt),
      dirty: Value(dirty),
    );
  }

  factory Exam.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Exam(
      id: serializer.fromJson<int>(json['id']),
      remoteId: serializer.fromJson<String>(json['remoteId']),
      classId: serializer.fromJson<int>(json['classId']),
      subject: serializer.fromJson<String>(json['subject']),
      title: serializer.fromJson<String>(json['title']),
      fullMarks: serializer.fromJson<double>(json['fullMarks']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'remoteId': serializer.toJson<String>(remoteId),
      'classId': serializer.toJson<int>(classId),
      'subject': serializer.toJson<String>(subject),
      'title': serializer.toJson<String>(title),
      'fullMarks': serializer.toJson<double>(fullMarks),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  Exam copyWith({
    int? id,
    String? remoteId,
    int? classId,
    String? subject,
    String? title,
    double? fullMarks,
    DateTime? updatedAt,
    bool? dirty,
  }) => Exam(
    id: id ?? this.id,
    remoteId: remoteId ?? this.remoteId,
    classId: classId ?? this.classId,
    subject: subject ?? this.subject,
    title: title ?? this.title,
    fullMarks: fullMarks ?? this.fullMarks,
    updatedAt: updatedAt ?? this.updatedAt,
    dirty: dirty ?? this.dirty,
  );
  Exam copyWithCompanion(ExamsCompanion data) {
    return Exam(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      classId: data.classId.present ? data.classId.value : this.classId,
      subject: data.subject.present ? data.subject.value : this.subject,
      title: data.title.present ? data.title.value : this.title,
      fullMarks: data.fullMarks.present ? data.fullMarks.value : this.fullMarks,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Exam(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('classId: $classId, ')
          ..write('subject: $subject, ')
          ..write('title: $title, ')
          ..write('fullMarks: $fullMarks, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    remoteId,
    classId,
    subject,
    title,
    fullMarks,
    updatedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Exam &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.classId == this.classId &&
          other.subject == this.subject &&
          other.title == this.title &&
          other.fullMarks == this.fullMarks &&
          other.updatedAt == this.updatedAt &&
          other.dirty == this.dirty);
}

class ExamsCompanion extends UpdateCompanion<Exam> {
  final Value<int> id;
  final Value<String> remoteId;
  final Value<int> classId;
  final Value<String> subject;
  final Value<String> title;
  final Value<double> fullMarks;
  final Value<DateTime> updatedAt;
  final Value<bool> dirty;
  const ExamsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.classId = const Value.absent(),
    this.subject = const Value.absent(),
    this.title = const Value.absent(),
    this.fullMarks = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
  });
  ExamsCompanion.insert({
    this.id = const Value.absent(),
    required String remoteId,
    required int classId,
    required String subject,
    required String title,
    required double fullMarks,
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
  }) : remoteId = Value(remoteId),
       classId = Value(classId),
       subject = Value(subject),
       title = Value(title),
       fullMarks = Value(fullMarks);
  static Insertable<Exam> custom({
    Expression<int>? id,
    Expression<String>? remoteId,
    Expression<int>? classId,
    Expression<String>? subject,
    Expression<String>? title,
    Expression<double>? fullMarks,
    Expression<DateTime>? updatedAt,
    Expression<bool>? dirty,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (classId != null) 'class_id': classId,
      if (subject != null) 'subject': subject,
      if (title != null) 'title': title,
      if (fullMarks != null) 'full_marks': fullMarks,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (dirty != null) 'dirty': dirty,
    });
  }

  ExamsCompanion copyWith({
    Value<int>? id,
    Value<String>? remoteId,
    Value<int>? classId,
    Value<String>? subject,
    Value<String>? title,
    Value<double>? fullMarks,
    Value<DateTime>? updatedAt,
    Value<bool>? dirty,
  }) {
    return ExamsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      classId: classId ?? this.classId,
      subject: subject ?? this.subject,
      title: title ?? this.title,
      fullMarks: fullMarks ?? this.fullMarks,
      updatedAt: updatedAt ?? this.updatedAt,
      dirty: dirty ?? this.dirty,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (fullMarks.present) {
      map['full_marks'] = Variable<double>(fullMarks.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExamsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('classId: $classId, ')
          ..write('subject: $subject, ')
          ..write('title: $title, ')
          ..write('fullMarks: $fullMarks, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }
}

class $MarkEntriesTable extends MarkEntries
    with TableInfo<$MarkEntriesTable, MarkEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MarkEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _examIdMeta = const VerificationMeta('examId');
  @override
  late final GeneratedColumn<int> examId = GeneratedColumn<int>(
    'exam_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exams (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<int> studentId = GeneratedColumn<int>(
    'student_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES students (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _obtainedMeta = const VerificationMeta(
    'obtained',
  );
  @override
  late final GeneratedColumn<double> obtained = GeneratedColumn<double>(
    'obtained',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _flagsMeta = const VerificationMeta('flags');
  @override
  late final GeneratedColumn<String> flags = GeneratedColumn<String>(
    'flags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MarkStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MarkStatus>($MarkEntriesTable.$converterstatus);
  static const VerificationMeta _marksCropMeta = const VerificationMeta(
    'marksCrop',
  );
  @override
  late final GeneratedColumn<Uint8List> marksCrop = GeneratedColumn<Uint8List>(
    'marks_crop',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameCropMeta = const VerificationMeta(
    'nameCrop',
  );
  @override
  late final GeneratedColumn<Uint8List> nameCrop = GeneratedColumn<Uint8List>(
    'name_crop',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rollCropMeta = const VerificationMeta(
    'rollCrop',
  );
  @override
  late final GeneratedColumn<Uint8List> rollCrop = GeneratedColumn<Uint8List>(
    'roll_crop',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<Uint8List> page = GeneratedColumn<Uint8List>(
    'page',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toReadMeta = const VerificationMeta('toRead');
  @override
  late final GeneratedColumn<bool> toRead = GeneratedColumn<bool>(
    'to_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("to_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _readNoteMeta = const VerificationMeta(
    'readNote',
  );
  @override
  late final GeneratedColumn<String> readNote = GeneratedColumn<String>(
    'read_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    examId,
    studentId,
    obtained,
    confidence,
    flags,
    status,
    marksCrop,
    nameCrop,
    rollCrop,
    page,
    toRead,
    readNote,
    updatedAt,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mark_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<MarkEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('exam_id')) {
      context.handle(
        _examIdMeta,
        examId.isAcceptableOrUnknown(data['exam_id']!, _examIdMeta),
      );
    } else if (isInserting) {
      context.missing(_examIdMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    }
    if (data.containsKey('obtained')) {
      context.handle(
        _obtainedMeta,
        obtained.isAcceptableOrUnknown(data['obtained']!, _obtainedMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('flags')) {
      context.handle(
        _flagsMeta,
        flags.isAcceptableOrUnknown(data['flags']!, _flagsMeta),
      );
    }
    if (data.containsKey('marks_crop')) {
      context.handle(
        _marksCropMeta,
        marksCrop.isAcceptableOrUnknown(data['marks_crop']!, _marksCropMeta),
      );
    }
    if (data.containsKey('name_crop')) {
      context.handle(
        _nameCropMeta,
        nameCrop.isAcceptableOrUnknown(data['name_crop']!, _nameCropMeta),
      );
    }
    if (data.containsKey('roll_crop')) {
      context.handle(
        _rollCropMeta,
        rollCrop.isAcceptableOrUnknown(data['roll_crop']!, _rollCropMeta),
      );
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('to_read')) {
      context.handle(
        _toReadMeta,
        toRead.isAcceptableOrUnknown(data['to_read']!, _toReadMeta),
      );
    }
    if (data.containsKey('read_note')) {
      context.handle(
        _readNoteMeta,
        readNote.isAcceptableOrUnknown(data['read_note']!, _readNoteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {examId, studentId},
  ];
  @override
  MarkEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MarkEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      examId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}exam_id'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}student_id'],
      ),
      obtained: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}obtained'],
      ),
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      flags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flags'],
      )!,
      status: $MarkEntriesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      marksCrop: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}marks_crop'],
      ),
      nameCrop: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}name_crop'],
      ),
      rollCrop: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}roll_crop'],
      ),
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}page'],
      ),
      toRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}to_read'],
      )!,
      readNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}read_note'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $MarkEntriesTable createAlias(String alias) {
    return $MarkEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MarkStatus, String, String> $converterstatus =
      const EnumNameConverter<MarkStatus>(MarkStatus.values);
}

class MarkEntry extends DataClass implements Insertable<MarkEntry> {
  final int id;
  final int examId;

  /// Null while the app could not tell whose sheet this is. Such rows stay on
  /// the phone until the teacher picks the student in Review.
  final int? studentId;
  final double? obtained;
  final double confidence;

  /// Comma-separated reasons the row needs a look.
  final String flags;
  final MarkStatus status;

  /// What was on the paper, so the teacher can check without finding the sheet.
  final Uint8List? marksCrop;
  final Uint8List? nameCrop;
  final Uint8List? rollCrop;

  /// The whole cover, small, for reading on the school server later.
  final Uint8List? page;

  /// Not yet read by the school server (offline at scan time): read at sync.
  final bool toRead;

  /// What the server's reader saw, e.g. "Dipak Kumar Pasman · PUR080BEL015".
  final String readNote;
  final DateTime updatedAt;
  final bool dirty;
  const MarkEntry({
    required this.id,
    required this.examId,
    this.studentId,
    this.obtained,
    required this.confidence,
    required this.flags,
    required this.status,
    this.marksCrop,
    this.nameCrop,
    this.rollCrop,
    this.page,
    required this.toRead,
    required this.readNote,
    required this.updatedAt,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['exam_id'] = Variable<int>(examId);
    if (!nullToAbsent || studentId != null) {
      map['student_id'] = Variable<int>(studentId);
    }
    if (!nullToAbsent || obtained != null) {
      map['obtained'] = Variable<double>(obtained);
    }
    map['confidence'] = Variable<double>(confidence);
    map['flags'] = Variable<String>(flags);
    {
      map['status'] = Variable<String>(
        $MarkEntriesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || marksCrop != null) {
      map['marks_crop'] = Variable<Uint8List>(marksCrop);
    }
    if (!nullToAbsent || nameCrop != null) {
      map['name_crop'] = Variable<Uint8List>(nameCrop);
    }
    if (!nullToAbsent || rollCrop != null) {
      map['roll_crop'] = Variable<Uint8List>(rollCrop);
    }
    if (!nullToAbsent || page != null) {
      map['page'] = Variable<Uint8List>(page);
    }
    map['to_read'] = Variable<bool>(toRead);
    map['read_note'] = Variable<String>(readNote);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  MarkEntriesCompanion toCompanion(bool nullToAbsent) {
    return MarkEntriesCompanion(
      id: Value(id),
      examId: Value(examId),
      studentId: studentId == null && nullToAbsent
          ? const Value.absent()
          : Value(studentId),
      obtained: obtained == null && nullToAbsent
          ? const Value.absent()
          : Value(obtained),
      confidence: Value(confidence),
      flags: Value(flags),
      status: Value(status),
      marksCrop: marksCrop == null && nullToAbsent
          ? const Value.absent()
          : Value(marksCrop),
      nameCrop: nameCrop == null && nullToAbsent
          ? const Value.absent()
          : Value(nameCrop),
      rollCrop: rollCrop == null && nullToAbsent
          ? const Value.absent()
          : Value(rollCrop),
      page: page == null && nullToAbsent ? const Value.absent() : Value(page),
      toRead: Value(toRead),
      readNote: Value(readNote),
      updatedAt: Value(updatedAt),
      dirty: Value(dirty),
    );
  }

  factory MarkEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MarkEntry(
      id: serializer.fromJson<int>(json['id']),
      examId: serializer.fromJson<int>(json['examId']),
      studentId: serializer.fromJson<int?>(json['studentId']),
      obtained: serializer.fromJson<double?>(json['obtained']),
      confidence: serializer.fromJson<double>(json['confidence']),
      flags: serializer.fromJson<String>(json['flags']),
      status: $MarkEntriesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      marksCrop: serializer.fromJson<Uint8List?>(json['marksCrop']),
      nameCrop: serializer.fromJson<Uint8List?>(json['nameCrop']),
      rollCrop: serializer.fromJson<Uint8List?>(json['rollCrop']),
      page: serializer.fromJson<Uint8List?>(json['page']),
      toRead: serializer.fromJson<bool>(json['toRead']),
      readNote: serializer.fromJson<String>(json['readNote']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'examId': serializer.toJson<int>(examId),
      'studentId': serializer.toJson<int?>(studentId),
      'obtained': serializer.toJson<double?>(obtained),
      'confidence': serializer.toJson<double>(confidence),
      'flags': serializer.toJson<String>(flags),
      'status': serializer.toJson<String>(
        $MarkEntriesTable.$converterstatus.toJson(status),
      ),
      'marksCrop': serializer.toJson<Uint8List?>(marksCrop),
      'nameCrop': serializer.toJson<Uint8List?>(nameCrop),
      'rollCrop': serializer.toJson<Uint8List?>(rollCrop),
      'page': serializer.toJson<Uint8List?>(page),
      'toRead': serializer.toJson<bool>(toRead),
      'readNote': serializer.toJson<String>(readNote),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  MarkEntry copyWith({
    int? id,
    int? examId,
    Value<int?> studentId = const Value.absent(),
    Value<double?> obtained = const Value.absent(),
    double? confidence,
    String? flags,
    MarkStatus? status,
    Value<Uint8List?> marksCrop = const Value.absent(),
    Value<Uint8List?> nameCrop = const Value.absent(),
    Value<Uint8List?> rollCrop = const Value.absent(),
    Value<Uint8List?> page = const Value.absent(),
    bool? toRead,
    String? readNote,
    DateTime? updatedAt,
    bool? dirty,
  }) => MarkEntry(
    id: id ?? this.id,
    examId: examId ?? this.examId,
    studentId: studentId.present ? studentId.value : this.studentId,
    obtained: obtained.present ? obtained.value : this.obtained,
    confidence: confidence ?? this.confidence,
    flags: flags ?? this.flags,
    status: status ?? this.status,
    marksCrop: marksCrop.present ? marksCrop.value : this.marksCrop,
    nameCrop: nameCrop.present ? nameCrop.value : this.nameCrop,
    rollCrop: rollCrop.present ? rollCrop.value : this.rollCrop,
    page: page.present ? page.value : this.page,
    toRead: toRead ?? this.toRead,
    readNote: readNote ?? this.readNote,
    updatedAt: updatedAt ?? this.updatedAt,
    dirty: dirty ?? this.dirty,
  );
  MarkEntry copyWithCompanion(MarkEntriesCompanion data) {
    return MarkEntry(
      id: data.id.present ? data.id.value : this.id,
      examId: data.examId.present ? data.examId.value : this.examId,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      obtained: data.obtained.present ? data.obtained.value : this.obtained,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      flags: data.flags.present ? data.flags.value : this.flags,
      status: data.status.present ? data.status.value : this.status,
      marksCrop: data.marksCrop.present ? data.marksCrop.value : this.marksCrop,
      nameCrop: data.nameCrop.present ? data.nameCrop.value : this.nameCrop,
      rollCrop: data.rollCrop.present ? data.rollCrop.value : this.rollCrop,
      page: data.page.present ? data.page.value : this.page,
      toRead: data.toRead.present ? data.toRead.value : this.toRead,
      readNote: data.readNote.present ? data.readNote.value : this.readNote,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MarkEntry(')
          ..write('id: $id, ')
          ..write('examId: $examId, ')
          ..write('studentId: $studentId, ')
          ..write('obtained: $obtained, ')
          ..write('confidence: $confidence, ')
          ..write('flags: $flags, ')
          ..write('status: $status, ')
          ..write('marksCrop: $marksCrop, ')
          ..write('nameCrop: $nameCrop, ')
          ..write('rollCrop: $rollCrop, ')
          ..write('page: $page, ')
          ..write('toRead: $toRead, ')
          ..write('readNote: $readNote, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    examId,
    studentId,
    obtained,
    confidence,
    flags,
    status,
    $driftBlobEquality.hash(marksCrop),
    $driftBlobEquality.hash(nameCrop),
    $driftBlobEquality.hash(rollCrop),
    $driftBlobEquality.hash(page),
    toRead,
    readNote,
    updatedAt,
    dirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MarkEntry &&
          other.id == this.id &&
          other.examId == this.examId &&
          other.studentId == this.studentId &&
          other.obtained == this.obtained &&
          other.confidence == this.confidence &&
          other.flags == this.flags &&
          other.status == this.status &&
          $driftBlobEquality.equals(other.marksCrop, this.marksCrop) &&
          $driftBlobEquality.equals(other.nameCrop, this.nameCrop) &&
          $driftBlobEquality.equals(other.rollCrop, this.rollCrop) &&
          $driftBlobEquality.equals(other.page, this.page) &&
          other.toRead == this.toRead &&
          other.readNote == this.readNote &&
          other.updatedAt == this.updatedAt &&
          other.dirty == this.dirty);
}

class MarkEntriesCompanion extends UpdateCompanion<MarkEntry> {
  final Value<int> id;
  final Value<int> examId;
  final Value<int?> studentId;
  final Value<double?> obtained;
  final Value<double> confidence;
  final Value<String> flags;
  final Value<MarkStatus> status;
  final Value<Uint8List?> marksCrop;
  final Value<Uint8List?> nameCrop;
  final Value<Uint8List?> rollCrop;
  final Value<Uint8List?> page;
  final Value<bool> toRead;
  final Value<String> readNote;
  final Value<DateTime> updatedAt;
  final Value<bool> dirty;
  const MarkEntriesCompanion({
    this.id = const Value.absent(),
    this.examId = const Value.absent(),
    this.studentId = const Value.absent(),
    this.obtained = const Value.absent(),
    this.confidence = const Value.absent(),
    this.flags = const Value.absent(),
    this.status = const Value.absent(),
    this.marksCrop = const Value.absent(),
    this.nameCrop = const Value.absent(),
    this.rollCrop = const Value.absent(),
    this.page = const Value.absent(),
    this.toRead = const Value.absent(),
    this.readNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
  });
  MarkEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int examId,
    this.studentId = const Value.absent(),
    this.obtained = const Value.absent(),
    this.confidence = const Value.absent(),
    this.flags = const Value.absent(),
    required MarkStatus status,
    this.marksCrop = const Value.absent(),
    this.nameCrop = const Value.absent(),
    this.rollCrop = const Value.absent(),
    this.page = const Value.absent(),
    this.toRead = const Value.absent(),
    this.readNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.dirty = const Value.absent(),
  }) : examId = Value(examId),
       status = Value(status);
  static Insertable<MarkEntry> custom({
    Expression<int>? id,
    Expression<int>? examId,
    Expression<int>? studentId,
    Expression<double>? obtained,
    Expression<double>? confidence,
    Expression<String>? flags,
    Expression<String>? status,
    Expression<Uint8List>? marksCrop,
    Expression<Uint8List>? nameCrop,
    Expression<Uint8List>? rollCrop,
    Expression<Uint8List>? page,
    Expression<bool>? toRead,
    Expression<String>? readNote,
    Expression<DateTime>? updatedAt,
    Expression<bool>? dirty,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (examId != null) 'exam_id': examId,
      if (studentId != null) 'student_id': studentId,
      if (obtained != null) 'obtained': obtained,
      if (confidence != null) 'confidence': confidence,
      if (flags != null) 'flags': flags,
      if (status != null) 'status': status,
      if (marksCrop != null) 'marks_crop': marksCrop,
      if (nameCrop != null) 'name_crop': nameCrop,
      if (rollCrop != null) 'roll_crop': rollCrop,
      if (page != null) 'page': page,
      if (toRead != null) 'to_read': toRead,
      if (readNote != null) 'read_note': readNote,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (dirty != null) 'dirty': dirty,
    });
  }

  MarkEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? examId,
    Value<int?>? studentId,
    Value<double?>? obtained,
    Value<double>? confidence,
    Value<String>? flags,
    Value<MarkStatus>? status,
    Value<Uint8List?>? marksCrop,
    Value<Uint8List?>? nameCrop,
    Value<Uint8List?>? rollCrop,
    Value<Uint8List?>? page,
    Value<bool>? toRead,
    Value<String>? readNote,
    Value<DateTime>? updatedAt,
    Value<bool>? dirty,
  }) {
    return MarkEntriesCompanion(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      studentId: studentId ?? this.studentId,
      obtained: obtained ?? this.obtained,
      confidence: confidence ?? this.confidence,
      flags: flags ?? this.flags,
      status: status ?? this.status,
      marksCrop: marksCrop ?? this.marksCrop,
      nameCrop: nameCrop ?? this.nameCrop,
      rollCrop: rollCrop ?? this.rollCrop,
      page: page ?? this.page,
      toRead: toRead ?? this.toRead,
      readNote: readNote ?? this.readNote,
      updatedAt: updatedAt ?? this.updatedAt,
      dirty: dirty ?? this.dirty,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (examId.present) {
      map['exam_id'] = Variable<int>(examId.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<int>(studentId.value);
    }
    if (obtained.present) {
      map['obtained'] = Variable<double>(obtained.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (flags.present) {
      map['flags'] = Variable<String>(flags.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $MarkEntriesTable.$converterstatus.toSql(status.value),
      );
    }
    if (marksCrop.present) {
      map['marks_crop'] = Variable<Uint8List>(marksCrop.value);
    }
    if (nameCrop.present) {
      map['name_crop'] = Variable<Uint8List>(nameCrop.value);
    }
    if (rollCrop.present) {
      map['roll_crop'] = Variable<Uint8List>(rollCrop.value);
    }
    if (page.present) {
      map['page'] = Variable<Uint8List>(page.value);
    }
    if (toRead.present) {
      map['to_read'] = Variable<bool>(toRead.value);
    }
    if (readNote.present) {
      map['read_note'] = Variable<String>(readNote.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MarkEntriesCompanion(')
          ..write('id: $id, ')
          ..write('examId: $examId, ')
          ..write('studentId: $studentId, ')
          ..write('obtained: $obtained, ')
          ..write('confidence: $confidence, ')
          ..write('flags: $flags, ')
          ..write('status: $status, ')
          ..write('marksCrop: $marksCrop, ')
          ..write('nameCrop: $nameCrop, ')
          ..write('rollCrop: $rollCrop, ')
          ..write('page: $page, ')
          ..write('toRead: $toRead, ')
          ..write('readNote: $readNote, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }
}

class $PendingDeletesTable extends PendingDeletes
    with TableInfo<$PendingDeletesTable, PendingDelete> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingDeletesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _examRemoteIdMeta = const VerificationMeta(
    'examRemoteId',
  );
  @override
  late final GeneratedColumn<String> examRemoteId = GeneratedColumn<String>(
    'exam_remote_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<int> studentId = GeneratedColumn<int>(
    'student_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, examRemoteId, studentId, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_deletes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingDelete> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('exam_remote_id')) {
      context.handle(
        _examRemoteIdMeta,
        examRemoteId.isAcceptableOrUnknown(
          data['exam_remote_id']!,
          _examRemoteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_examRemoteIdMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingDelete map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingDelete(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      examRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exam_remote_id'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}student_id'],
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $PendingDeletesTable createAlias(String alias) {
    return $PendingDeletesTable(attachedDatabase, alias);
  }
}

class PendingDelete extends DataClass implements Insertable<PendingDelete> {
  final int id;

  /// "exam" or "mark"
  final String kind;
  final String examRemoteId;
  final int? studentId;
  final DateTime at;
  const PendingDelete({
    required this.id,
    required this.kind,
    required this.examRemoteId,
    this.studentId,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['exam_remote_id'] = Variable<String>(examRemoteId);
    if (!nullToAbsent || studentId != null) {
      map['student_id'] = Variable<int>(studentId);
    }
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  PendingDeletesCompanion toCompanion(bool nullToAbsent) {
    return PendingDeletesCompanion(
      id: Value(id),
      kind: Value(kind),
      examRemoteId: Value(examRemoteId),
      studentId: studentId == null && nullToAbsent
          ? const Value.absent()
          : Value(studentId),
      at: Value(at),
    );
  }

  factory PendingDelete.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingDelete(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      examRemoteId: serializer.fromJson<String>(json['examRemoteId']),
      studentId: serializer.fromJson<int?>(json['studentId']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'examRemoteId': serializer.toJson<String>(examRemoteId),
      'studentId': serializer.toJson<int?>(studentId),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  PendingDelete copyWith({
    int? id,
    String? kind,
    String? examRemoteId,
    Value<int?> studentId = const Value.absent(),
    DateTime? at,
  }) => PendingDelete(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    examRemoteId: examRemoteId ?? this.examRemoteId,
    studentId: studentId.present ? studentId.value : this.studentId,
    at: at ?? this.at,
  );
  PendingDelete copyWithCompanion(PendingDeletesCompanion data) {
    return PendingDelete(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      examRemoteId: data.examRemoteId.present
          ? data.examRemoteId.value
          : this.examRemoteId,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingDelete(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('examRemoteId: $examRemoteId, ')
          ..write('studentId: $studentId, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, examRemoteId, studentId, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingDelete &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.examRemoteId == this.examRemoteId &&
          other.studentId == this.studentId &&
          other.at == this.at);
}

class PendingDeletesCompanion extends UpdateCompanion<PendingDelete> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> examRemoteId;
  final Value<int?> studentId;
  final Value<DateTime> at;
  const PendingDeletesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.examRemoteId = const Value.absent(),
    this.studentId = const Value.absent(),
    this.at = const Value.absent(),
  });
  PendingDeletesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String examRemoteId,
    this.studentId = const Value.absent(),
    this.at = const Value.absent(),
  }) : kind = Value(kind),
       examRemoteId = Value(examRemoteId);
  static Insertable<PendingDelete> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? examRemoteId,
    Expression<int>? studentId,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (examRemoteId != null) 'exam_remote_id': examRemoteId,
      if (studentId != null) 'student_id': studentId,
      if (at != null) 'at': at,
    });
  }

  PendingDeletesCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? examRemoteId,
    Value<int?>? studentId,
    Value<DateTime>? at,
  }) {
    return PendingDeletesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      examRemoteId: examRemoteId ?? this.examRemoteId,
      studentId: studentId ?? this.studentId,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (examRemoteId.present) {
      map['exam_remote_id'] = Variable<String>(examRemoteId.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<int>(studentId.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingDeletesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('examRemoteId: $examRemoteId, ')
          ..write('studentId: $studentId, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ClassRoomsTable classRooms = $ClassRoomsTable(this);
  late final $StudentsTable students = $StudentsTable(this);
  late final $SheetTemplatesTable sheetTemplates = $SheetTemplatesTable(this);
  late final $ExamsTable exams = $ExamsTable(this);
  late final $MarkEntriesTable markEntries = $MarkEntriesTable(this);
  late final $PendingDeletesTable pendingDeletes = $PendingDeletesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    classRooms,
    students,
    sheetTemplates,
    exams,
    markEntries,
    pendingDeletes,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'class_rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('students', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'class_rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sheet_templates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'class_rooms',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('exams', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'exams',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('mark_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'students',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('mark_entries', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$ClassRoomsTableCreateCompanionBuilder = ClassRoomsCompanion Function({
  Value<int> id,
  required String name,
  Value<String> section,
  Value<String> subjects,
});
typedef $$ClassRoomsTableUpdateCompanionBuilder = ClassRoomsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> section,
  Value<String> subjects,
});

final class $$ClassRoomsTableReferences
    extends BaseReferences<_$AppDatabase, $ClassRoomsTable, ClassRoom> {
  $$ClassRoomsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$StudentsTable, List<Student>> _studentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.students,
    aliasName: 'class_rooms__id__students__class_id',
  );

  $$StudentsTableProcessedTableManager get studentsRefs {
    final manager = $$StudentsTableTableManager(
      $_db,
      $_db.students,
    ).filter((f) => f.classId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_studentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SheetTemplatesTable, List<SheetTemplate>>
  _sheetTemplatesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sheetTemplates,
    aliasName: 'class_rooms__id__sheet_templates__class_id',
  );

  $$SheetTemplatesTableProcessedTableManager get sheetTemplatesRefs {
    final manager = $$SheetTemplatesTableTableManager(
      $_db,
      $_db.sheetTemplates,
    ).filter((f) => f.classId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sheetTemplatesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ExamsTable, List<Exam>> _examsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.exams,
    aliasName: 'class_rooms__id__exams__class_id',
  );

  $$ExamsTableProcessedTableManager get examsRefs {
    final manager = $$ExamsTableTableManager(
      $_db,
      $_db.exams,
    ).filter((f) => f.classId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_examsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ClassRoomsTableFilterComposer
    extends Composer<_$AppDatabase, $ClassRoomsTable> {
  $$ClassRoomsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjects => $composableBuilder(
    column: $table.subjects,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> studentsRefs(
    Expression<bool> Function($$StudentsTableFilterComposer f) f,
  ) {
    final $$StudentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.students,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudentsTableFilterComposer(
            $db: $db,
            $table: $db.students,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sheetTemplatesRefs(
    Expression<bool> Function($$SheetTemplatesTableFilterComposer f) f,
  ) {
    final $$SheetTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sheetTemplates,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SheetTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.sheetTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> examsRefs(
    Expression<bool> Function($$ExamsTableFilterComposer f) f,
  ) {
    final $$ExamsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exams,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExamsTableFilterComposer(
            $db: $db,
            $table: $db.exams,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClassRoomsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClassRoomsTable> {
  $$ClassRoomsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjects => $composableBuilder(
    column: $table.subjects,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClassRoomsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClassRoomsTable> {
  $$ClassRoomsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get subjects =>
      $composableBuilder(column: $table.subjects, builder: (column) => column);

  Expression<T> studentsRefs<T extends Object>(
    Expression<T> Function($$StudentsTableAnnotationComposer a) f,
  ) {
    final $$StudentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.students,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudentsTableAnnotationComposer(
            $db: $db,
            $table: $db.students,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sheetTemplatesRefs<T extends Object>(
    Expression<T> Function($$SheetTemplatesTableAnnotationComposer a) f,
  ) {
    final $$SheetTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sheetTemplates,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SheetTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.sheetTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> examsRefs<T extends Object>(
    Expression<T> Function($$ExamsTableAnnotationComposer a) f,
  ) {
    final $$ExamsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exams,
      getReferencedColumn: (t) => t.classId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExamsTableAnnotationComposer(
            $db: $db,
            $table: $db.exams,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClassRoomsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClassRoomsTable,
          ClassRoom,
          $$ClassRoomsTableFilterComposer,
          $$ClassRoomsTableOrderingComposer,
          $$ClassRoomsTableAnnotationComposer,
          $$ClassRoomsTableCreateCompanionBuilder,
          $$ClassRoomsTableUpdateCompanionBuilder,
          (ClassRoom, $$ClassRoomsTableReferences),
          ClassRoom,
          PrefetchHooks Function({
            bool studentsRefs,
            bool sheetTemplatesRefs,
            bool examsRefs,
          })
        > {
  $$ClassRoomsTableTableManager(_$AppDatabase db, $ClassRoomsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClassRoomsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClassRoomsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClassRoomsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> section = const Value.absent(),
                Value<String> subjects = const Value.absent(),
              }) => ClassRoomsCompanion(
                id: id,
                name: name,
                section: section,
                subjects: subjects,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> section = const Value.absent(),
                Value<String> subjects = const Value.absent(),
              }) => ClassRoomsCompanion.insert(
                id: id,
                name: name,
                section: section,
                subjects: subjects,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClassRoomsTable, ClassRoom>(table),
                  $$ClassRoomsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                studentsRefs = false,
                sheetTemplatesRefs = false,
                examsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (studentsRefs) db.students,
                    if (sheetTemplatesRefs) db.sheetTemplates,
                    if (examsRefs) db.exams,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (studentsRefs)
                        await $_getPrefetchedDataByColumns<
                          ClassRoom,
                          $ClassRoomsTable,
                          Student,
                          $StudentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ClassRoomsTableReferences
                              ._studentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ClassRoomsTableReferences(
                                db,
                                table,
                                p0,
                              ).studentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'class_id',
                          typedResults: items,
                        ),
                      if (sheetTemplatesRefs)
                        await $_getPrefetchedDataByColumns<
                          ClassRoom,
                          $ClassRoomsTable,
                          SheetTemplate,
                          $SheetTemplatesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ClassRoomsTableReferences
                              ._sheetTemplatesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ClassRoomsTableReferences(
                                db,
                                table,
                                p0,
                              ).sheetTemplatesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'class_id',
                          typedResults: items,
                        ),
                      if (examsRefs)
                        await $_getPrefetchedDataByColumns<
                          ClassRoom,
                          $ClassRoomsTable,
                          Exam,
                          $ExamsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ClassRoomsTableReferences
                              ._examsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ClassRoomsTableReferences(
                                db,
                                table,
                                p0,
                              ).examsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'class_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ClassRoomsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClassRoomsTable,
      ClassRoom,
      $$ClassRoomsTableFilterComposer,
      $$ClassRoomsTableOrderingComposer,
      $$ClassRoomsTableAnnotationComposer,
      $$ClassRoomsTableCreateCompanionBuilder,
      $$ClassRoomsTableUpdateCompanionBuilder,
      (ClassRoom, $$ClassRoomsTableReferences),
      ClassRoom,
      PrefetchHooks Function({
        bool studentsRefs,
        bool sheetTemplatesRefs,
        bool examsRefs,
      })
    >;
typedef $$StudentsTableCreateCompanionBuilder = StudentsCompanion Function({
  Value<int> id,
  required int classId,
  required int roll,
  Value<String> rollLabel,
  required String name,
});
typedef $$StudentsTableUpdateCompanionBuilder = StudentsCompanion Function({
  Value<int> id,
  Value<int> classId,
  Value<int> roll,
  Value<String> rollLabel,
  Value<String> name,
});

final class $$StudentsTableReferences
    extends BaseReferences<_$AppDatabase, $StudentsTable, Student> {
  $$StudentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ClassRoomsTable _classIdTable(_$AppDatabase db) =>
      db.classRooms.createAlias('students__class_id__class_rooms__id');

  $$ClassRoomsTableProcessedTableManager get classId {
    final $_column = $_itemColumn<int>('class_id')!;

    final manager = $$ClassRoomsTableTableManager(
      $_db,
      $_db.classRooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_classIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MarkEntriesTable, List<MarkEntry>>
  _markEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.markEntries,
    aliasName: 'students__id__mark_entries__student_id',
  );

  $$MarkEntriesTableProcessedTableManager get markEntriesRefs {
    final manager = $$MarkEntriesTableTableManager(
      $_db,
      $_db.markEntries,
    ).filter((f) => f.studentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_markEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StudentsTableFilterComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get roll => $composableBuilder(
    column: $table.roll,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rollLabel => $composableBuilder(
    column: $table.rollLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  $$ClassRoomsTableFilterComposer get classId {
    final $$ClassRoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableFilterComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> markEntriesRefs(
    Expression<bool> Function($$MarkEntriesTableFilterComposer f) f,
  ) {
    final $$MarkEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markEntries,
      getReferencedColumn: (t) => t.studentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkEntriesTableFilterComposer(
            $db: $db,
            $table: $db.markEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StudentsTableOrderingComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get roll => $composableBuilder(
    column: $table.roll,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rollLabel => $composableBuilder(
    column: $table.rollLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClassRoomsTableOrderingComposer get classId {
    final $$ClassRoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableOrderingComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StudentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get roll =>
      $composableBuilder(column: $table.roll, builder: (column) => column);

  GeneratedColumn<String> get rollLabel =>
      $composableBuilder(column: $table.rollLabel, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  $$ClassRoomsTableAnnotationComposer get classId {
    final $$ClassRoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> markEntriesRefs<T extends Object>(
    Expression<T> Function($$MarkEntriesTableAnnotationComposer a) f,
  ) {
    final $$MarkEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markEntries,
      getReferencedColumn: (t) => t.studentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.markEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StudentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StudentsTable,
          Student,
          $$StudentsTableFilterComposer,
          $$StudentsTableOrderingComposer,
          $$StudentsTableAnnotationComposer,
          $$StudentsTableCreateCompanionBuilder,
          $$StudentsTableUpdateCompanionBuilder,
          (Student, $$StudentsTableReferences),
          Student,
          PrefetchHooks Function({bool classId, bool markEntriesRefs})
        > {
  $$StudentsTableTableManager(_$AppDatabase db, $StudentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> classId = const Value.absent(),
                Value<int> roll = const Value.absent(),
                Value<String> rollLabel = const Value.absent(),
                Value<String> name = const Value.absent(),
              }) => StudentsCompanion(
                id: id,
                classId: classId,
                roll: roll,
                rollLabel: rollLabel,
                name: name,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int classId,
                required int roll,
                Value<String> rollLabel = const Value.absent(),
                required String name,
              }) => StudentsCompanion.insert(
                id: id,
                classId: classId,
                roll: roll,
                rollLabel: rollLabel,
                name: name,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StudentsTable, Student>(table),
                  $$StudentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({classId = false, markEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (markEntriesRefs) db.markEntries],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (classId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.classId,
                        referencedTable: $$StudentsTableReferences
                            ._classIdTable(db),
                        referencedColumn: $$StudentsTableReferences
                            ._classIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (markEntriesRefs)
                    await $_getPrefetchedDataByColumns<
                      Student,
                      $StudentsTable,
                      MarkEntry,
                      $MarkEntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$StudentsTableReferences
                          ._markEntriesRefsTable(db),
                      managerFromTypedResult: (p0) => $$StudentsTableReferences(
                        db,
                        table,
                        p0,
                      ).markEntriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'student_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$StudentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StudentsTable,
      Student,
      $$StudentsTableFilterComposer,
      $$StudentsTableOrderingComposer,
      $$StudentsTableAnnotationComposer,
      $$StudentsTableCreateCompanionBuilder,
      $$StudentsTableUpdateCompanionBuilder,
      (Student, $$StudentsTableReferences),
      Student,
      PrefetchHooks Function({bool classId, bool markEntriesRefs})
    >;
typedef $$SheetTemplatesTableCreateCompanionBuilder =
    SheetTemplatesCompanion Function({
      Value<int> classId,
      required Uint8List reference,
      required String nameBox,
      required String rollBox,
      required String marksBox,
      Value<DateTime> updatedAt,
      Value<String> setBy,
      Value<bool> dirty,
    });
typedef $$SheetTemplatesTableUpdateCompanionBuilder =
    SheetTemplatesCompanion Function({
      Value<int> classId,
      Value<Uint8List> reference,
      Value<String> nameBox,
      Value<String> rollBox,
      Value<String> marksBox,
      Value<DateTime> updatedAt,
      Value<String> setBy,
      Value<bool> dirty,
    });

final class $$SheetTemplatesTableReferences
    extends BaseReferences<_$AppDatabase, $SheetTemplatesTable, SheetTemplate> {
  $$SheetTemplatesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ClassRoomsTable _classIdTable(_$AppDatabase db) =>
      db.classRooms.createAlias('sheet_templates__class_id__class_rooms__id');

  $$ClassRoomsTableProcessedTableManager get classId {
    final $_column = $_itemColumn<int>('class_id')!;

    final manager = $$ClassRoomsTableTableManager(
      $_db,
      $_db.classRooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_classIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SheetTemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $SheetTemplatesTable> {
  $$SheetTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<Uint8List> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameBox => $composableBuilder(
    column: $table.nameBox,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rollBox => $composableBuilder(
    column: $table.rollBox,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get marksBox => $composableBuilder(
    column: $table.marksBox,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get setBy => $composableBuilder(
    column: $table.setBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  $$ClassRoomsTableFilterComposer get classId {
    final $$ClassRoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableFilterComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SheetTemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SheetTemplatesTable> {
  $$SheetTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<Uint8List> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameBox => $composableBuilder(
    column: $table.nameBox,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rollBox => $composableBuilder(
    column: $table.rollBox,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get marksBox => $composableBuilder(
    column: $table.marksBox,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get setBy => $composableBuilder(
    column: $table.setBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClassRoomsTableOrderingComposer get classId {
    final $$ClassRoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableOrderingComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SheetTemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SheetTemplatesTable> {
  $$SheetTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<Uint8List> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get nameBox =>
      $composableBuilder(column: $table.nameBox, builder: (column) => column);

  GeneratedColumn<String> get rollBox =>
      $composableBuilder(column: $table.rollBox, builder: (column) => column);

  GeneratedColumn<String> get marksBox =>
      $composableBuilder(column: $table.marksBox, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get setBy =>
      $composableBuilder(column: $table.setBy, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  $$ClassRoomsTableAnnotationComposer get classId {
    final $$ClassRoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SheetTemplatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SheetTemplatesTable,
          SheetTemplate,
          $$SheetTemplatesTableFilterComposer,
          $$SheetTemplatesTableOrderingComposer,
          $$SheetTemplatesTableAnnotationComposer,
          $$SheetTemplatesTableCreateCompanionBuilder,
          $$SheetTemplatesTableUpdateCompanionBuilder,
          (SheetTemplate, $$SheetTemplatesTableReferences),
          SheetTemplate,
          PrefetchHooks Function({bool classId})
        > {
  $$SheetTemplatesTableTableManager(
    _$AppDatabase db,
    $SheetTemplatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SheetTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SheetTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SheetTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> classId = const Value.absent(),
                Value<Uint8List> reference = const Value.absent(),
                Value<String> nameBox = const Value.absent(),
                Value<String> rollBox = const Value.absent(),
                Value<String> marksBox = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> setBy = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => SheetTemplatesCompanion(
                classId: classId,
                reference: reference,
                nameBox: nameBox,
                rollBox: rollBox,
                marksBox: marksBox,
                updatedAt: updatedAt,
                setBy: setBy,
                dirty: dirty,
              ),
          createCompanionCallback:
              ({
                Value<int> classId = const Value.absent(),
                required Uint8List reference,
                required String nameBox,
                required String rollBox,
                required String marksBox,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> setBy = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => SheetTemplatesCompanion.insert(
                classId: classId,
                reference: reference,
                nameBox: nameBox,
                rollBox: rollBox,
                marksBox: marksBox,
                updatedAt: updatedAt,
                setBy: setBy,
                dirty: dirty,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SheetTemplatesTable, SheetTemplate>(table),
                  $$SheetTemplatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({classId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (classId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.classId,
                        referencedTable: $$SheetTemplatesTableReferences
                            ._classIdTable(db),
                        referencedColumn: $$SheetTemplatesTableReferences
                            ._classIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SheetTemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SheetTemplatesTable,
      SheetTemplate,
      $$SheetTemplatesTableFilterComposer,
      $$SheetTemplatesTableOrderingComposer,
      $$SheetTemplatesTableAnnotationComposer,
      $$SheetTemplatesTableCreateCompanionBuilder,
      $$SheetTemplatesTableUpdateCompanionBuilder,
      (SheetTemplate, $$SheetTemplatesTableReferences),
      SheetTemplate,
      PrefetchHooks Function({bool classId})
    >;
typedef $$ExamsTableCreateCompanionBuilder = ExamsCompanion Function({
  Value<int> id,
  required String remoteId,
  required int classId,
  required String subject,
  required String title,
  required double fullMarks,
  Value<DateTime> updatedAt,
  Value<bool> dirty,
});
typedef $$ExamsTableUpdateCompanionBuilder = ExamsCompanion Function({
  Value<int> id,
  Value<String> remoteId,
  Value<int> classId,
  Value<String> subject,
  Value<String> title,
  Value<double> fullMarks,
  Value<DateTime> updatedAt,
  Value<bool> dirty,
});

final class $$ExamsTableReferences
    extends BaseReferences<_$AppDatabase, $ExamsTable, Exam> {
  $$ExamsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ClassRoomsTable _classIdTable(_$AppDatabase db) =>
      db.classRooms.createAlias('exams__class_id__class_rooms__id');

  $$ClassRoomsTableProcessedTableManager get classId {
    final $_column = $_itemColumn<int>('class_id')!;

    final manager = $$ClassRoomsTableTableManager(
      $_db,
      $_db.classRooms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_classIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MarkEntriesTable, List<MarkEntry>>
  _markEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.markEntries,
    aliasName: 'exams__id__mark_entries__exam_id',
  );

  $$MarkEntriesTableProcessedTableManager get markEntriesRefs {
    final manager = $$MarkEntriesTableTableManager(
      $_db,
      $_db.markEntries,
    ).filter((f) => f.examId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_markEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExamsTableFilterComposer extends Composer<_$AppDatabase, $ExamsTable> {
  $$ExamsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fullMarks => $composableBuilder(
    column: $table.fullMarks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  $$ClassRoomsTableFilterComposer get classId {
    final $$ClassRoomsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableFilterComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> markEntriesRefs(
    Expression<bool> Function($$MarkEntriesTableFilterComposer f) f,
  ) {
    final $$MarkEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markEntries,
      getReferencedColumn: (t) => t.examId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkEntriesTableFilterComposer(
            $db: $db,
            $table: $db.markEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExamsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExamsTable> {
  $$ExamsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fullMarks => $composableBuilder(
    column: $table.fullMarks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClassRoomsTableOrderingComposer get classId {
    final $$ClassRoomsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableOrderingComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExamsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExamsTable> {
  $$ExamsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<double> get fullMarks =>
      $composableBuilder(column: $table.fullMarks, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  $$ClassRoomsTableAnnotationComposer get classId {
    final $$ClassRoomsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.classRooms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassRoomsTableAnnotationComposer(
            $db: $db,
            $table: $db.classRooms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> markEntriesRefs<T extends Object>(
    Expression<T> Function($$MarkEntriesTableAnnotationComposer a) f,
  ) {
    final $$MarkEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markEntries,
      getReferencedColumn: (t) => t.examId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.markEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExamsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExamsTable,
          Exam,
          $$ExamsTableFilterComposer,
          $$ExamsTableOrderingComposer,
          $$ExamsTableAnnotationComposer,
          $$ExamsTableCreateCompanionBuilder,
          $$ExamsTableUpdateCompanionBuilder,
          (Exam, $$ExamsTableReferences),
          Exam,
          PrefetchHooks Function({bool classId, bool markEntriesRefs})
        > {
  $$ExamsTableTableManager(_$AppDatabase db, $ExamsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExamsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExamsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExamsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> remoteId = const Value.absent(),
                Value<int> classId = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<double> fullMarks = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => ExamsCompanion(
                id: id,
                remoteId: remoteId,
                classId: classId,
                subject: subject,
                title: title,
                fullMarks: fullMarks,
                updatedAt: updatedAt,
                dirty: dirty,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String remoteId,
                required int classId,
                required String subject,
                required String title,
                required double fullMarks,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => ExamsCompanion.insert(
                id: id,
                remoteId: remoteId,
                classId: classId,
                subject: subject,
                title: title,
                fullMarks: fullMarks,
                updatedAt: updatedAt,
                dirty: dirty,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExamsTable, Exam>(table),
                  $$ExamsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({classId = false, markEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (markEntriesRefs) db.markEntries],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (classId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.classId,
                        referencedTable: $$ExamsTableReferences._classIdTable(
                          db,
                        ),
                        referencedColumn: $$ExamsTableReferences
                            ._classIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (markEntriesRefs)
                    await $_getPrefetchedDataByColumns<
                      Exam,
                      $ExamsTable,
                      MarkEntry,
                      $MarkEntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ExamsTableReferences
                          ._markEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ExamsTableReferences(db, table, p0).markEntriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'exam_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ExamsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExamsTable,
      Exam,
      $$ExamsTableFilterComposer,
      $$ExamsTableOrderingComposer,
      $$ExamsTableAnnotationComposer,
      $$ExamsTableCreateCompanionBuilder,
      $$ExamsTableUpdateCompanionBuilder,
      (Exam, $$ExamsTableReferences),
      Exam,
      PrefetchHooks Function({bool classId, bool markEntriesRefs})
    >;
typedef $$MarkEntriesTableCreateCompanionBuilder =
    MarkEntriesCompanion Function({
      Value<int> id,
      required int examId,
      Value<int?> studentId,
      Value<double?> obtained,
      Value<double> confidence,
      Value<String> flags,
      required MarkStatus status,
      Value<Uint8List?> marksCrop,
      Value<Uint8List?> nameCrop,
      Value<Uint8List?> rollCrop,
      Value<Uint8List?> page,
      Value<bool> toRead,
      Value<String> readNote,
      Value<DateTime> updatedAt,
      Value<bool> dirty,
    });
typedef $$MarkEntriesTableUpdateCompanionBuilder =
    MarkEntriesCompanion Function({
      Value<int> id,
      Value<int> examId,
      Value<int?> studentId,
      Value<double?> obtained,
      Value<double> confidence,
      Value<String> flags,
      Value<MarkStatus> status,
      Value<Uint8List?> marksCrop,
      Value<Uint8List?> nameCrop,
      Value<Uint8List?> rollCrop,
      Value<Uint8List?> page,
      Value<bool> toRead,
      Value<String> readNote,
      Value<DateTime> updatedAt,
      Value<bool> dirty,
    });

final class $$MarkEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $MarkEntriesTable, MarkEntry> {
  $$MarkEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExamsTable _examIdTable(_$AppDatabase db) =>
      db.exams.createAlias('mark_entries__exam_id__exams__id');

  $$ExamsTableProcessedTableManager get examId {
    final $_column = $_itemColumn<int>('exam_id')!;

    final manager = $$ExamsTableTableManager(
      $_db,
      $_db.exams,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_examIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StudentsTable _studentIdTable(_$AppDatabase db) =>
      db.students.createAlias('mark_entries__student_id__students__id');

  $$StudentsTableProcessedTableManager? get studentId {
    final $_column = $_itemColumn<int>('student_id');
    if ($_column == null) return null;
    final manager = $$StudentsTableTableManager(
      $_db,
      $_db.students,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_studentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MarkEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $MarkEntriesTable> {
  $$MarkEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get obtained => $composableBuilder(
    column: $table.obtained,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flags => $composableBuilder(
    column: $table.flags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MarkStatus, MarkStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<Uint8List> get marksCrop => $composableBuilder(
    column: $table.marksCrop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get nameCrop => $composableBuilder(
    column: $table.nameCrop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get rollCrop => $composableBuilder(
    column: $table.rollCrop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get toRead => $composableBuilder(
    column: $table.toRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readNote => $composableBuilder(
    column: $table.readNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  $$ExamsTableFilterComposer get examId {
    final $$ExamsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.examId,
      referencedTable: $db.exams,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExamsTableFilterComposer(
            $db: $db,
            $table: $db.exams,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudentsTableFilterComposer get studentId {
    final $$StudentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.studentId,
      referencedTable: $db.students,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudentsTableFilterComposer(
            $db: $db,
            $table: $db.students,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MarkEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $MarkEntriesTable> {
  $$MarkEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get obtained => $composableBuilder(
    column: $table.obtained,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flags => $composableBuilder(
    column: $table.flags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get marksCrop => $composableBuilder(
    column: $table.marksCrop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get nameCrop => $composableBuilder(
    column: $table.nameCrop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get rollCrop => $composableBuilder(
    column: $table.rollCrop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get toRead => $composableBuilder(
    column: $table.toRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readNote => $composableBuilder(
    column: $table.readNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExamsTableOrderingComposer get examId {
    final $$ExamsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.examId,
      referencedTable: $db.exams,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExamsTableOrderingComposer(
            $db: $db,
            $table: $db.exams,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudentsTableOrderingComposer get studentId {
    final $$StudentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.studentId,
      referencedTable: $db.students,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudentsTableOrderingComposer(
            $db: $db,
            $table: $db.students,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MarkEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MarkEntriesTable> {
  $$MarkEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get obtained =>
      $composableBuilder(column: $table.obtained, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flags =>
      $composableBuilder(column: $table.flags, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MarkStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<Uint8List> get marksCrop =>
      $composableBuilder(column: $table.marksCrop, builder: (column) => column);

  GeneratedColumn<Uint8List> get nameCrop =>
      $composableBuilder(column: $table.nameCrop, builder: (column) => column);

  GeneratedColumn<Uint8List> get rollCrop =>
      $composableBuilder(column: $table.rollCrop, builder: (column) => column);

  GeneratedColumn<Uint8List> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<bool> get toRead =>
      $composableBuilder(column: $table.toRead, builder: (column) => column);

  GeneratedColumn<String> get readNote =>
      $composableBuilder(column: $table.readNote, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  $$ExamsTableAnnotationComposer get examId {
    final $$ExamsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.examId,
      referencedTable: $db.exams,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExamsTableAnnotationComposer(
            $db: $db,
            $table: $db.exams,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudentsTableAnnotationComposer get studentId {
    final $$StudentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.studentId,
      referencedTable: $db.students,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudentsTableAnnotationComposer(
            $db: $db,
            $table: $db.students,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MarkEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MarkEntriesTable,
          MarkEntry,
          $$MarkEntriesTableFilterComposer,
          $$MarkEntriesTableOrderingComposer,
          $$MarkEntriesTableAnnotationComposer,
          $$MarkEntriesTableCreateCompanionBuilder,
          $$MarkEntriesTableUpdateCompanionBuilder,
          (MarkEntry, $$MarkEntriesTableReferences),
          MarkEntry,
          PrefetchHooks Function({bool examId, bool studentId})
        > {
  $$MarkEntriesTableTableManager(_$AppDatabase db, $MarkEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MarkEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MarkEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MarkEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> examId = const Value.absent(),
                Value<int?> studentId = const Value.absent(),
                Value<double?> obtained = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String> flags = const Value.absent(),
                Value<MarkStatus> status = const Value.absent(),
                Value<Uint8List?> marksCrop = const Value.absent(),
                Value<Uint8List?> nameCrop = const Value.absent(),
                Value<Uint8List?> rollCrop = const Value.absent(),
                Value<Uint8List?> page = const Value.absent(),
                Value<bool> toRead = const Value.absent(),
                Value<String> readNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => MarkEntriesCompanion(
                id: id,
                examId: examId,
                studentId: studentId,
                obtained: obtained,
                confidence: confidence,
                flags: flags,
                status: status,
                marksCrop: marksCrop,
                nameCrop: nameCrop,
                rollCrop: rollCrop,
                page: page,
                toRead: toRead,
                readNote: readNote,
                updatedAt: updatedAt,
                dirty: dirty,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int examId,
                Value<int?> studentId = const Value.absent(),
                Value<double?> obtained = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String> flags = const Value.absent(),
                required MarkStatus status,
                Value<Uint8List?> marksCrop = const Value.absent(),
                Value<Uint8List?> nameCrop = const Value.absent(),
                Value<Uint8List?> rollCrop = const Value.absent(),
                Value<Uint8List?> page = const Value.absent(),
                Value<bool> toRead = const Value.absent(),
                Value<String> readNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
              }) => MarkEntriesCompanion.insert(
                id: id,
                examId: examId,
                studentId: studentId,
                obtained: obtained,
                confidence: confidence,
                flags: flags,
                status: status,
                marksCrop: marksCrop,
                nameCrop: nameCrop,
                rollCrop: rollCrop,
                page: page,
                toRead: toRead,
                readNote: readNote,
                updatedAt: updatedAt,
                dirty: dirty,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MarkEntriesTable, MarkEntry>(table),
                  $$MarkEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({examId = false, studentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (examId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.examId,
                        referencedTable: $$MarkEntriesTableReferences
                            ._examIdTable(db),
                        referencedColumn: $$MarkEntriesTableReferences
                            ._examIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (studentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.studentId,
                        referencedTable: $$MarkEntriesTableReferences
                            ._studentIdTable(db),
                        referencedColumn: $$MarkEntriesTableReferences
                            ._studentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MarkEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MarkEntriesTable,
      MarkEntry,
      $$MarkEntriesTableFilterComposer,
      $$MarkEntriesTableOrderingComposer,
      $$MarkEntriesTableAnnotationComposer,
      $$MarkEntriesTableCreateCompanionBuilder,
      $$MarkEntriesTableUpdateCompanionBuilder,
      (MarkEntry, $$MarkEntriesTableReferences),
      MarkEntry,
      PrefetchHooks Function({bool examId, bool studentId})
    >;
typedef $$PendingDeletesTableCreateCompanionBuilder =
    PendingDeletesCompanion Function({
      Value<int> id,
      required String kind,
      required String examRemoteId,
      Value<int?> studentId,
      Value<DateTime> at,
    });
typedef $$PendingDeletesTableUpdateCompanionBuilder =
    PendingDeletesCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> examRemoteId,
      Value<int?> studentId,
      Value<DateTime> at,
    });

class $$PendingDeletesTableFilterComposer
    extends Composer<_$AppDatabase, $PendingDeletesTable> {
  $$PendingDeletesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get examRemoteId => $composableBuilder(
    column: $table.examRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingDeletesTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingDeletesTable> {
  $$PendingDeletesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get examRemoteId => $composableBuilder(
    column: $table.examRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingDeletesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingDeletesTable> {
  $$PendingDeletesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get examRemoteId => $composableBuilder(
    column: $table.examRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$PendingDeletesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingDeletesTable,
          PendingDelete,
          $$PendingDeletesTableFilterComposer,
          $$PendingDeletesTableOrderingComposer,
          $$PendingDeletesTableAnnotationComposer,
          $$PendingDeletesTableCreateCompanionBuilder,
          $$PendingDeletesTableUpdateCompanionBuilder,
          (
            PendingDelete,
            BaseReferences<_$AppDatabase, $PendingDeletesTable, PendingDelete>,
          ),
          PendingDelete,
          PrefetchHooks Function()
        > {
  $$PendingDeletesTableTableManager(
    _$AppDatabase db,
    $PendingDeletesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingDeletesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingDeletesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingDeletesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> examRemoteId = const Value.absent(),
                Value<int?> studentId = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => PendingDeletesCompanion(
                id: id,
                kind: kind,
                examRemoteId: examRemoteId,
                studentId: studentId,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String examRemoteId,
                Value<int?> studentId = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => PendingDeletesCompanion.insert(
                id: id,
                kind: kind,
                examRemoteId: examRemoteId,
                studentId: studentId,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingDeletesTable, PendingDelete>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingDeletesTable,
                    PendingDelete
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingDeletesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingDeletesTable,
      PendingDelete,
      $$PendingDeletesTableFilterComposer,
      $$PendingDeletesTableOrderingComposer,
      $$PendingDeletesTableAnnotationComposer,
      $$PendingDeletesTableCreateCompanionBuilder,
      $$PendingDeletesTableUpdateCompanionBuilder,
      (
        PendingDelete,
        BaseReferences<_$AppDatabase, $PendingDeletesTable, PendingDelete>,
      ),
      PendingDelete,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ClassRoomsTableTableManager get classRooms =>
      $$ClassRoomsTableTableManager(_db, _db.classRooms);
  $$StudentsTableTableManager get students =>
      $$StudentsTableTableManager(_db, _db.students);
  $$SheetTemplatesTableTableManager get sheetTemplates =>
      $$SheetTemplatesTableTableManager(_db, _db.sheetTemplates);
  $$ExamsTableTableManager get exams =>
      $$ExamsTableTableManager(_db, _db.exams);
  $$MarkEntriesTableTableManager get markEntries =>
      $$MarkEntriesTableTableManager(_db, _db.markEntries);
  $$PendingDeletesTableTableManager get pendingDeletes =>
      $$PendingDeletesTableTableManager(_db, _db.pendingDeletes);
}
