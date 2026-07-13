// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'academic_calendar.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$AcademicYear {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  DateTime get startDate => throw _privateConstructorUsedError;
  DateTime get endDate => throw _privateConstructorUsedError;
  bool get current => throw _privateConstructorUsedError;

  /// Create a copy of AcademicYear
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AcademicYearCopyWith<AcademicYear> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AcademicYearCopyWith<$Res> {
  factory $AcademicYearCopyWith(
    AcademicYear value,
    $Res Function(AcademicYear) then,
  ) = _$AcademicYearCopyWithImpl<$Res, AcademicYear>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String label,
    DateTime startDate,
    DateTime endDate,
    bool current,
  });
}

/// @nodoc
class _$AcademicYearCopyWithImpl<$Res, $Val extends AcademicYear>
    implements $AcademicYearCopyWith<$Res> {
  _$AcademicYearCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AcademicYear
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? label = null,
    Object? startDate = null,
    Object? endDate = null,
    Object? current = null,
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
            label: null == label
                ? _value.label
                : label // ignore: cast_nullable_to_non_nullable
                      as String,
            startDate: null == startDate
                ? _value.startDate
                : startDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endDate: null == endDate
                ? _value.endDate
                : endDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            current: null == current
                ? _value.current
                : current // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$AcademicYearImplCopyWith<$Res>
    implements $AcademicYearCopyWith<$Res> {
  factory _$$AcademicYearImplCopyWith(
    _$AcademicYearImpl value,
    $Res Function(_$AcademicYearImpl) then,
  ) = __$$AcademicYearImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String label,
    DateTime startDate,
    DateTime endDate,
    bool current,
  });
}

/// @nodoc
class __$$AcademicYearImplCopyWithImpl<$Res>
    extends _$AcademicYearCopyWithImpl<$Res, _$AcademicYearImpl>
    implements _$$AcademicYearImplCopyWith<$Res> {
  __$$AcademicYearImplCopyWithImpl(
    _$AcademicYearImpl _value,
    $Res Function(_$AcademicYearImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AcademicYear
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? label = null,
    Object? startDate = null,
    Object? endDate = null,
    Object? current = null,
  }) {
    return _then(
      _$AcademicYearImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        startDate: null == startDate
            ? _value.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endDate: null == endDate
            ? _value.endDate
            : endDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        current: null == current
            ? _value.current
            : current // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _$AcademicYearImpl implements _AcademicYear {
  const _$AcademicYearImpl({
    required this.id,
    required this.schoolId,
    required this.label,
    required this.startDate,
    required this.endDate,
    this.current = false,
  });

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String label;
  @override
  final DateTime startDate;
  @override
  final DateTime endDate;
  @override
  @JsonKey()
  final bool current;

  @override
  String toString() {
    return 'AcademicYear(id: $id, schoolId: $schoolId, label: $label, startDate: $startDate, endDate: $endDate, current: $current)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AcademicYearImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.endDate, endDate) || other.endDate == endDate) &&
            (identical(other.current, current) || other.current == current));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    label,
    startDate,
    endDate,
    current,
  );

  /// Create a copy of AcademicYear
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AcademicYearImplCopyWith<_$AcademicYearImpl> get copyWith =>
      __$$AcademicYearImplCopyWithImpl<_$AcademicYearImpl>(this, _$identity);
}

abstract class _AcademicYear implements AcademicYear {
  const factory _AcademicYear({
    required final String id,
    required final String schoolId,
    required final String label,
    required final DateTime startDate,
    required final DateTime endDate,
    final bool current,
  }) = _$AcademicYearImpl;

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get label;
  @override
  DateTime get startDate;
  @override
  DateTime get endDate;
  @override
  bool get current;

  /// Create a copy of AcademicYear
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AcademicYearImplCopyWith<_$AcademicYearImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$Term {
  String get id => throw _privateConstructorUsedError;
  String get academicYearId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  DateTime get startDate => throw _privateConstructorUsedError;
  DateTime get endDate => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;

  /// Create a copy of Term
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TermCopyWith<Term> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TermCopyWith<$Res> {
  factory $TermCopyWith(Term value, $Res Function(Term) then) =
      _$TermCopyWithImpl<$Res, Term>;
  @useResult
  $Res call({
    String id,
    String academicYearId,
    String name,
    DateTime startDate,
    DateTime endDate,
    String? description,
  });
}

/// @nodoc
class _$TermCopyWithImpl<$Res, $Val extends Term>
    implements $TermCopyWith<$Res> {
  _$TermCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Term
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? academicYearId = null,
    Object? name = null,
    Object? startDate = null,
    Object? endDate = null,
    Object? description = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            academicYearId: null == academicYearId
                ? _value.academicYearId
                : academicYearId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            startDate: null == startDate
                ? _value.startDate
                : startDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endDate: null == endDate
                ? _value.endDate
                : endDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TermImplCopyWith<$Res> implements $TermCopyWith<$Res> {
  factory _$$TermImplCopyWith(
    _$TermImpl value,
    $Res Function(_$TermImpl) then,
  ) = __$$TermImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String academicYearId,
    String name,
    DateTime startDate,
    DateTime endDate,
    String? description,
  });
}

/// @nodoc
class __$$TermImplCopyWithImpl<$Res>
    extends _$TermCopyWithImpl<$Res, _$TermImpl>
    implements _$$TermImplCopyWith<$Res> {
  __$$TermImplCopyWithImpl(_$TermImpl _value, $Res Function(_$TermImpl) _then)
    : super(_value, _then);

  /// Create a copy of Term
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? academicYearId = null,
    Object? name = null,
    Object? startDate = null,
    Object? endDate = null,
    Object? description = freezed,
  }) {
    return _then(
      _$TermImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        academicYearId: null == academicYearId
            ? _value.academicYearId
            : academicYearId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        startDate: null == startDate
            ? _value.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endDate: null == endDate
            ? _value.endDate
            : endDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$TermImpl implements _Term {
  const _$TermImpl({
    required this.id,
    required this.academicYearId,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.description,
  });

  @override
  final String id;
  @override
  final String academicYearId;
  @override
  final String name;
  @override
  final DateTime startDate;
  @override
  final DateTime endDate;
  @override
  final String? description;

  @override
  String toString() {
    return 'Term(id: $id, academicYearId: $academicYearId, name: $name, startDate: $startDate, endDate: $endDate, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TermImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.academicYearId, academicYearId) ||
                other.academicYearId == academicYearId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.endDate, endDate) || other.endDate == endDate) &&
            (identical(other.description, description) ||
                other.description == description));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    academicYearId,
    name,
    startDate,
    endDate,
    description,
  );

  /// Create a copy of Term
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TermImplCopyWith<_$TermImpl> get copyWith =>
      __$$TermImplCopyWithImpl<_$TermImpl>(this, _$identity);
}

abstract class _Term implements Term {
  const factory _Term({
    required final String id,
    required final String academicYearId,
    required final String name,
    required final DateTime startDate,
    required final DateTime endDate,
    final String? description,
  }) = _$TermImpl;

  @override
  String get id;
  @override
  String get academicYearId;
  @override
  String get name;
  @override
  DateTime get startDate;
  @override
  DateTime get endDate;
  @override
  String? get description;

  /// Create a copy of Term
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TermImplCopyWith<_$TermImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
