// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$BoardGroup {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get groupType => throw _privateConstructorUsedError;
  String get classType => throw _privateConstructorUsedError;
  bool get locked => throw _privateConstructorUsedError;

  /// Create a copy of BoardGroup
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BoardGroupCopyWith<BoardGroup> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BoardGroupCopyWith<$Res> {
  factory $BoardGroupCopyWith(
    BoardGroup value,
    $Res Function(BoardGroup) then,
  ) = _$BoardGroupCopyWithImpl<$Res, BoardGroup>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String name,
    String groupType,
    String classType,
    bool locked,
  });
}

/// @nodoc
class _$BoardGroupCopyWithImpl<$Res, $Val extends BoardGroup>
    implements $BoardGroupCopyWith<$Res> {
  _$BoardGroupCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BoardGroup
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? name = null,
    Object? groupType = null,
    Object? classType = null,
    Object? locked = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            schoolId: null == schoolId
                ? _value.schoolId
                : schoolId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            groupType: null == groupType
                ? _value.groupType
                : groupType // ignore: cast_nullable_to_non_nullable
                      as String,
            classType: null == classType
                ? _value.classType
                : classType // ignore: cast_nullable_to_non_nullable
                      as String,
            locked: null == locked
                ? _value.locked
                : locked // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BoardGroupImplCopyWith<$Res>
    implements $BoardGroupCopyWith<$Res> {
  factory _$$BoardGroupImplCopyWith(
    _$BoardGroupImpl value,
    $Res Function(_$BoardGroupImpl) then,
  ) = __$$BoardGroupImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String name,
    String groupType,
    String classType,
    bool locked,
  });
}

/// @nodoc
class __$$BoardGroupImplCopyWithImpl<$Res>
    extends _$BoardGroupCopyWithImpl<$Res, _$BoardGroupImpl>
    implements _$$BoardGroupImplCopyWith<$Res> {
  __$$BoardGroupImplCopyWithImpl(
    _$BoardGroupImpl _value,
    $Res Function(_$BoardGroupImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BoardGroup
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? name = null,
    Object? groupType = null,
    Object? classType = null,
    Object? locked = null,
  }) {
    return _then(
      _$BoardGroupImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        groupType: null == groupType
            ? _value.groupType
            : groupType // ignore: cast_nullable_to_non_nullable
                  as String,
        classType: null == classType
            ? _value.classType
            : classType // ignore: cast_nullable_to_non_nullable
                  as String,
        locked: null == locked
            ? _value.locked
            : locked // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _$BoardGroupImpl implements _BoardGroup {
  const _$BoardGroupImpl({
    required this.id,
    required this.schoolId,
    required this.name,
    required this.groupType,
    required this.classType,
    this.locked = false,
  });

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String name;
  @override
  final String groupType;
  @override
  final String classType;
  @override
  @JsonKey()
  final bool locked;

  @override
  String toString() {
    return 'BoardGroup(id: $id, schoolId: $schoolId, name: $name, groupType: $groupType, classType: $classType, locked: $locked)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BoardGroupImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.groupType, groupType) ||
                other.groupType == groupType) &&
            (identical(other.classType, classType) ||
                other.classType == classType) &&
            (identical(other.locked, locked) || other.locked == locked));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    name,
    groupType,
    classType,
    locked,
  );

  /// Create a copy of BoardGroup
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BoardGroupImplCopyWith<_$BoardGroupImpl> get copyWith =>
      __$$BoardGroupImplCopyWithImpl<_$BoardGroupImpl>(this, _$identity);
}

abstract class _BoardGroup implements BoardGroup {
  const factory _BoardGroup({
    required final String id,
    required final String schoolId,
    required final String name,
    required final String groupType,
    required final String classType,
    final bool locked,
  }) = _$BoardGroupImpl;

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get name;
  @override
  String get groupType;
  @override
  String get classType;
  @override
  bool get locked;

  /// Create a copy of BoardGroup
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BoardGroupImplCopyWith<_$BoardGroupImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$BoardRegistryEntry {
  String get id => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get boardGroupId => throw _privateConstructorUsedError;
  String get academicYearId => throw _privateConstructorUsedError;

  /// Create a copy of BoardRegistryEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BoardRegistryEntryCopyWith<BoardRegistryEntry> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BoardRegistryEntryCopyWith<$Res> {
  factory $BoardRegistryEntryCopyWith(
    BoardRegistryEntry value,
    $Res Function(BoardRegistryEntry) then,
  ) = _$BoardRegistryEntryCopyWithImpl<$Res, BoardRegistryEntry>;
  @useResult
  $Res call({
    String id,
    String studentId,
    String studentName,
    String boardGroupId,
    String academicYearId,
  });
}

/// @nodoc
class _$BoardRegistryEntryCopyWithImpl<$Res, $Val extends BoardRegistryEntry>
    implements $BoardRegistryEntryCopyWith<$Res> {
  _$BoardRegistryEntryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BoardRegistryEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? boardGroupId = null,
    Object? academicYearId = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            boardGroupId: null == boardGroupId
                ? _value.boardGroupId
                : boardGroupId // ignore: cast_nullable_to_non_nullable
                      as String,
            academicYearId: null == academicYearId
                ? _value.academicYearId
                : academicYearId // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BoardRegistryEntryImplCopyWith<$Res>
    implements $BoardRegistryEntryCopyWith<$Res> {
  factory _$$BoardRegistryEntryImplCopyWith(
    _$BoardRegistryEntryImpl value,
    $Res Function(_$BoardRegistryEntryImpl) then,
  ) = __$$BoardRegistryEntryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String studentId,
    String studentName,
    String boardGroupId,
    String academicYearId,
  });
}

/// @nodoc
class __$$BoardRegistryEntryImplCopyWithImpl<$Res>
    extends _$BoardRegistryEntryCopyWithImpl<$Res, _$BoardRegistryEntryImpl>
    implements _$$BoardRegistryEntryImplCopyWith<$Res> {
  __$$BoardRegistryEntryImplCopyWithImpl(
    _$BoardRegistryEntryImpl _value,
    $Res Function(_$BoardRegistryEntryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BoardRegistryEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? boardGroupId = null,
    Object? academicYearId = null,
  }) {
    return _then(
      _$BoardRegistryEntryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        boardGroupId: null == boardGroupId
            ? _value.boardGroupId
            : boardGroupId // ignore: cast_nullable_to_non_nullable
                  as String,
        academicYearId: null == academicYearId
            ? _value.academicYearId
            : academicYearId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$BoardRegistryEntryImpl implements _BoardRegistryEntry {
  const _$BoardRegistryEntryImpl({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.boardGroupId,
    required this.academicYearId,
  });

  @override
  final String id;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String boardGroupId;
  @override
  final String academicYearId;

  @override
  String toString() {
    return 'BoardRegistryEntry(id: $id, studentId: $studentId, studentName: $studentName, boardGroupId: $boardGroupId, academicYearId: $academicYearId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BoardRegistryEntryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.boardGroupId, boardGroupId) ||
                other.boardGroupId == boardGroupId) &&
            (identical(other.academicYearId, academicYearId) ||
                other.academicYearId == academicYearId));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    studentId,
    studentName,
    boardGroupId,
    academicYearId,
  );

  /// Create a copy of BoardRegistryEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BoardRegistryEntryImplCopyWith<_$BoardRegistryEntryImpl> get copyWith =>
      __$$BoardRegistryEntryImplCopyWithImpl<_$BoardRegistryEntryImpl>(
        this,
        _$identity,
      );
}

abstract class _BoardRegistryEntry implements BoardRegistryEntry {
  const factory _BoardRegistryEntry({
    required final String id,
    required final String studentId,
    required final String studentName,
    required final String boardGroupId,
    required final String academicYearId,
  }) = _$BoardRegistryEntryImpl;

  @override
  String get id;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get boardGroupId;
  @override
  String get academicYearId;

  /// Create a copy of BoardRegistryEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BoardRegistryEntryImplCopyWith<_$BoardRegistryEntryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
