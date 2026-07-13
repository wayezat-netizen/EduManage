// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'school_class.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

SchoolClass _$SchoolClassFromJson(Map<String, dynamic> json) {
  return _SchoolClass.fromJson(json);
}

/// @nodoc
mixin _$SchoolClass {
  String get id => throw _privateConstructorUsedError;
  String get sectionId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  int get studentCount => throw _privateConstructorUsedError;
  String? get sectionName => throw _privateConstructorUsedError;
  String? get classType => throw _privateConstructorUsedError;
  String? get teacherId => throw _privateConstructorUsedError;
  String? get teacherName => throw _privateConstructorUsedError;
  int? get totalWeekDays => throw _privateConstructorUsedError;
  int? get capacity => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this SchoolClass to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SchoolClass
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SchoolClassCopyWith<SchoolClass> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SchoolClassCopyWith<$Res> {
  factory $SchoolClassCopyWith(
    SchoolClass value,
    $Res Function(SchoolClass) then,
  ) = _$SchoolClassCopyWithImpl<$Res, SchoolClass>;
  @useResult
  $Res call({
    String id,
    String sectionId,
    String name,
    int studentCount,
    String? sectionName,
    String? classType,
    String? teacherId,
    String? teacherName,
    int? totalWeekDays,
    int? capacity,
    String? description,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class _$SchoolClassCopyWithImpl<$Res, $Val extends SchoolClass>
    implements $SchoolClassCopyWith<$Res> {
  _$SchoolClassCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SchoolClass
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? sectionId = null,
    Object? name = null,
    Object? studentCount = null,
    Object? sectionName = freezed,
    Object? classType = freezed,
    Object? teacherId = freezed,
    Object? teacherName = freezed,
    Object? totalWeekDays = freezed,
    Object? capacity = freezed,
    Object? description = freezed,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            sectionId: null == sectionId
                ? _value.sectionId
                : sectionId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            studentCount: null == studentCount
                ? _value.studentCount
                : studentCount // ignore: cast_nullable_to_non_nullable
                      as int,
            sectionName: freezed == sectionName
                ? _value.sectionName
                : sectionName // ignore: cast_nullable_to_non_nullable
                      as String?,
            classType: freezed == classType
                ? _value.classType
                : classType // ignore: cast_nullable_to_non_nullable
                      as String?,
            teacherId: freezed == teacherId
                ? _value.teacherId
                : teacherId // ignore: cast_nullable_to_non_nullable
                      as String?,
            teacherName: freezed == teacherName
                ? _value.teacherName
                : teacherName // ignore: cast_nullable_to_non_nullable
                      as String?,
            totalWeekDays: freezed == totalWeekDays
                ? _value.totalWeekDays
                : totalWeekDays // ignore: cast_nullable_to_non_nullable
                      as int?,
            capacity: freezed == capacity
                ? _value.capacity
                : capacity // ignore: cast_nullable_to_non_nullable
                      as int?,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            updatedAt: null == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SchoolClassImplCopyWith<$Res>
    implements $SchoolClassCopyWith<$Res> {
  factory _$$SchoolClassImplCopyWith(
    _$SchoolClassImpl value,
    $Res Function(_$SchoolClassImpl) then,
  ) = __$$SchoolClassImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String sectionId,
    String name,
    int studentCount,
    String? sectionName,
    String? classType,
    String? teacherId,
    String? teacherName,
    int? totalWeekDays,
    int? capacity,
    String? description,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class __$$SchoolClassImplCopyWithImpl<$Res>
    extends _$SchoolClassCopyWithImpl<$Res, _$SchoolClassImpl>
    implements _$$SchoolClassImplCopyWith<$Res> {
  __$$SchoolClassImplCopyWithImpl(
    _$SchoolClassImpl _value,
    $Res Function(_$SchoolClassImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SchoolClass
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? sectionId = null,
    Object? name = null,
    Object? studentCount = null,
    Object? sectionName = freezed,
    Object? classType = freezed,
    Object? teacherId = freezed,
    Object? teacherName = freezed,
    Object? totalWeekDays = freezed,
    Object? capacity = freezed,
    Object? description = freezed,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _$SchoolClassImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        sectionId: null == sectionId
            ? _value.sectionId
            : sectionId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        studentCount: null == studentCount
            ? _value.studentCount
            : studentCount // ignore: cast_nullable_to_non_nullable
                  as int,
        sectionName: freezed == sectionName
            ? _value.sectionName
            : sectionName // ignore: cast_nullable_to_non_nullable
                  as String?,
        classType: freezed == classType
            ? _value.classType
            : classType // ignore: cast_nullable_to_non_nullable
                  as String?,
        teacherId: freezed == teacherId
            ? _value.teacherId
            : teacherId // ignore: cast_nullable_to_non_nullable
                  as String?,
        teacherName: freezed == teacherName
            ? _value.teacherName
            : teacherName // ignore: cast_nullable_to_non_nullable
                  as String?,
        totalWeekDays: freezed == totalWeekDays
            ? _value.totalWeekDays
            : totalWeekDays // ignore: cast_nullable_to_non_nullable
                  as int?,
        capacity: freezed == capacity
            ? _value.capacity
            : capacity // ignore: cast_nullable_to_non_nullable
                  as int?,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        updatedAt: null == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SchoolClassImpl implements _SchoolClass {
  const _$SchoolClassImpl({
    required this.id,
    required this.sectionId,
    required this.name,
    this.studentCount = 0,
    this.sectionName,
    this.classType,
    this.teacherId,
    this.teacherName,
    this.totalWeekDays,
    this.capacity,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  factory _$SchoolClassImpl.fromJson(Map<String, dynamic> json) =>
      _$$SchoolClassImplFromJson(json);

  @override
  final String id;
  @override
  final String sectionId;
  @override
  final String name;
  @override
  @JsonKey()
  final int studentCount;
  @override
  final String? sectionName;
  @override
  final String? classType;
  @override
  final String? teacherId;
  @override
  final String? teacherName;
  @override
  final int? totalWeekDays;
  @override
  final int? capacity;
  @override
  final String? description;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'SchoolClass(id: $id, sectionId: $sectionId, name: $name, studentCount: $studentCount, sectionName: $sectionName, classType: $classType, teacherId: $teacherId, teacherName: $teacherName, totalWeekDays: $totalWeekDays, capacity: $capacity, description: $description, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SchoolClassImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sectionId, sectionId) ||
                other.sectionId == sectionId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.studentCount, studentCount) ||
                other.studentCount == studentCount) &&
            (identical(other.sectionName, sectionName) ||
                other.sectionName == sectionName) &&
            (identical(other.classType, classType) ||
                other.classType == classType) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherName, teacherName) ||
                other.teacherName == teacherName) &&
            (identical(other.totalWeekDays, totalWeekDays) ||
                other.totalWeekDays == totalWeekDays) &&
            (identical(other.capacity, capacity) ||
                other.capacity == capacity) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    sectionId,
    name,
    studentCount,
    sectionName,
    classType,
    teacherId,
    teacherName,
    totalWeekDays,
    capacity,
    description,
    createdAt,
    updatedAt,
  );

  /// Create a copy of SchoolClass
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SchoolClassImplCopyWith<_$SchoolClassImpl> get copyWith =>
      __$$SchoolClassImplCopyWithImpl<_$SchoolClassImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SchoolClassImplToJson(this);
  }
}

abstract class _SchoolClass implements SchoolClass {
  const factory _SchoolClass({
    required final String id,
    required final String sectionId,
    required final String name,
    final int studentCount,
    final String? sectionName,
    final String? classType,
    final String? teacherId,
    final String? teacherName,
    final int? totalWeekDays,
    final int? capacity,
    final String? description,
    required final DateTime createdAt,
    required final DateTime updatedAt,
  }) = _$SchoolClassImpl;

  factory _SchoolClass.fromJson(Map<String, dynamic> json) =
      _$SchoolClassImpl.fromJson;

  @override
  String get id;
  @override
  String get sectionId;
  @override
  String get name;
  @override
  int get studentCount;
  @override
  String? get sectionName;
  @override
  String? get classType;
  @override
  String? get teacherId;
  @override
  String? get teacherName;
  @override
  int? get totalWeekDays;
  @override
  int? get capacity;
  @override
  String? get description;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;

  /// Create a copy of SchoolClass
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SchoolClassImplCopyWith<_$SchoolClassImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
