// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_dashboard_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$TeacherDashboardSummary {
  int get studentsCount => throw _privateConstructorUsedError;
  double get todayAttendancePct => throw _privateConstructorUsedError;
  int get pendingMarks => throw _privateConstructorUsedError;
  int get pendingHomework => throw _privateConstructorUsedError;
  List<ClassInfo> get classes => throw _privateConstructorUsedError;

  /// Create a copy of TeacherDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherDashboardSummaryCopyWith<TeacherDashboardSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherDashboardSummaryCopyWith<$Res> {
  factory $TeacherDashboardSummaryCopyWith(
    TeacherDashboardSummary value,
    $Res Function(TeacherDashboardSummary) then,
  ) = _$TeacherDashboardSummaryCopyWithImpl<$Res, TeacherDashboardSummary>;
  @useResult
  $Res call({
    int studentsCount,
    double todayAttendancePct,
    int pendingMarks,
    int pendingHomework,
    List<ClassInfo> classes,
  });
}

/// @nodoc
class _$TeacherDashboardSummaryCopyWithImpl<
  $Res,
  $Val extends TeacherDashboardSummary
>
    implements $TeacherDashboardSummaryCopyWith<$Res> {
  _$TeacherDashboardSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentsCount = null,
    Object? todayAttendancePct = null,
    Object? pendingMarks = null,
    Object? pendingHomework = null,
    Object? classes = null,
  }) {
    return _then(
      _value.copyWith(
            studentsCount: null == studentsCount
                ? _value.studentsCount
                : studentsCount // ignore: cast_nullable_to_non_nullable
                      as int,
            todayAttendancePct: null == todayAttendancePct
                ? _value.todayAttendancePct
                : todayAttendancePct // ignore: cast_nullable_to_non_nullable
                      as double,
            pendingMarks: null == pendingMarks
                ? _value.pendingMarks
                : pendingMarks // ignore: cast_nullable_to_non_nullable
                      as int,
            pendingHomework: null == pendingHomework
                ? _value.pendingHomework
                : pendingHomework // ignore: cast_nullable_to_non_nullable
                      as int,
            classes: null == classes
                ? _value.classes
                : classes // ignore: cast_nullable_to_non_nullable
                      as List<ClassInfo>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TeacherDashboardSummaryImplCopyWith<$Res>
    implements $TeacherDashboardSummaryCopyWith<$Res> {
  factory _$$TeacherDashboardSummaryImplCopyWith(
    _$TeacherDashboardSummaryImpl value,
    $Res Function(_$TeacherDashboardSummaryImpl) then,
  ) = __$$TeacherDashboardSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int studentsCount,
    double todayAttendancePct,
    int pendingMarks,
    int pendingHomework,
    List<ClassInfo> classes,
  });
}

/// @nodoc
class __$$TeacherDashboardSummaryImplCopyWithImpl<$Res>
    extends
        _$TeacherDashboardSummaryCopyWithImpl<
          $Res,
          _$TeacherDashboardSummaryImpl
        >
    implements _$$TeacherDashboardSummaryImplCopyWith<$Res> {
  __$$TeacherDashboardSummaryImplCopyWithImpl(
    _$TeacherDashboardSummaryImpl _value,
    $Res Function(_$TeacherDashboardSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TeacherDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentsCount = null,
    Object? todayAttendancePct = null,
    Object? pendingMarks = null,
    Object? pendingHomework = null,
    Object? classes = null,
  }) {
    return _then(
      _$TeacherDashboardSummaryImpl(
        studentsCount: null == studentsCount
            ? _value.studentsCount
            : studentsCount // ignore: cast_nullable_to_non_nullable
                  as int,
        todayAttendancePct: null == todayAttendancePct
            ? _value.todayAttendancePct
            : todayAttendancePct // ignore: cast_nullable_to_non_nullable
                  as double,
        pendingMarks: null == pendingMarks
            ? _value.pendingMarks
            : pendingMarks // ignore: cast_nullable_to_non_nullable
                  as int,
        pendingHomework: null == pendingHomework
            ? _value.pendingHomework
            : pendingHomework // ignore: cast_nullable_to_non_nullable
                  as int,
        classes: null == classes
            ? _value._classes
            : classes // ignore: cast_nullable_to_non_nullable
                  as List<ClassInfo>,
      ),
    );
  }
}

/// @nodoc

class _$TeacherDashboardSummaryImpl extends _TeacherDashboardSummary {
  const _$TeacherDashboardSummaryImpl({
    required this.studentsCount,
    required this.todayAttendancePct,
    required this.pendingMarks,
    required this.pendingHomework,
    required final List<ClassInfo> classes,
  }) : _classes = classes,
       super._();

  @override
  final int studentsCount;
  @override
  final double todayAttendancePct;
  @override
  final int pendingMarks;
  @override
  final int pendingHomework;
  final List<ClassInfo> _classes;
  @override
  List<ClassInfo> get classes {
    if (_classes is EqualUnmodifiableListView) return _classes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_classes);
  }

  @override
  String toString() {
    return 'TeacherDashboardSummary(studentsCount: $studentsCount, todayAttendancePct: $todayAttendancePct, pendingMarks: $pendingMarks, pendingHomework: $pendingHomework, classes: $classes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherDashboardSummaryImpl &&
            (identical(other.studentsCount, studentsCount) ||
                other.studentsCount == studentsCount) &&
            (identical(other.todayAttendancePct, todayAttendancePct) ||
                other.todayAttendancePct == todayAttendancePct) &&
            (identical(other.pendingMarks, pendingMarks) ||
                other.pendingMarks == pendingMarks) &&
            (identical(other.pendingHomework, pendingHomework) ||
                other.pendingHomework == pendingHomework) &&
            const DeepCollectionEquality().equals(other._classes, _classes));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    studentsCount,
    todayAttendancePct,
    pendingMarks,
    pendingHomework,
    const DeepCollectionEquality().hash(_classes),
  );

  /// Create a copy of TeacherDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherDashboardSummaryImplCopyWith<_$TeacherDashboardSummaryImpl>
  get copyWith =>
      __$$TeacherDashboardSummaryImplCopyWithImpl<
        _$TeacherDashboardSummaryImpl
      >(this, _$identity);
}

abstract class _TeacherDashboardSummary extends TeacherDashboardSummary {
  const factory _TeacherDashboardSummary({
    required final int studentsCount,
    required final double todayAttendancePct,
    required final int pendingMarks,
    required final int pendingHomework,
    required final List<ClassInfo> classes,
  }) = _$TeacherDashboardSummaryImpl;
  const _TeacherDashboardSummary._() : super._();

  @override
  int get studentsCount;
  @override
  double get todayAttendancePct;
  @override
  int get pendingMarks;
  @override
  int get pendingHomework;
  @override
  List<ClassInfo> get classes;

  /// Create a copy of TeacherDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherDashboardSummaryImplCopyWith<_$TeacherDashboardSummaryImpl>
  get copyWith => throw _privateConstructorUsedError;
}
