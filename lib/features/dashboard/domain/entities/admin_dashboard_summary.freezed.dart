// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_dashboard_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$AdminDashboardSummary {
  int get totalStudents => throw _privateConstructorUsedError;
  int get totalStaff => throw _privateConstructorUsedError;
  double get attendanceTodayPct => throw _privateConstructorUsedError;
  double get feesCollected => throw _privateConstructorUsedError;
  List<MonthlyFeePoint> get feeCollectionSeries =>
      throw _privateConstructorUsedError;
  FeeStatusBreakdown get feeStatusBreakdown =>
      throw _privateConstructorUsedError;
  List<ActivityLogEntry> get recentActivity =>
      throw _privateConstructorUsedError;
  List<ScheduleItem> get todaysSchedule =>
      throw _privateConstructorUsedError; // Optional period-over-period deltas driving each KPI tile's badge.
  double? get studentsDeltaPct => throw _privateConstructorUsedError;
  int? get staffDelta => throw _privateConstructorUsedError;
  double? get feesDeltaPct => throw _privateConstructorUsedError;
  double? get attendanceDeltaPct => throw _privateConstructorUsedError;

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AdminDashboardSummaryCopyWith<AdminDashboardSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AdminDashboardSummaryCopyWith<$Res> {
  factory $AdminDashboardSummaryCopyWith(
    AdminDashboardSummary value,
    $Res Function(AdminDashboardSummary) then,
  ) = _$AdminDashboardSummaryCopyWithImpl<$Res, AdminDashboardSummary>;
  @useResult
  $Res call({
    int totalStudents,
    int totalStaff,
    double attendanceTodayPct,
    double feesCollected,
    List<MonthlyFeePoint> feeCollectionSeries,
    FeeStatusBreakdown feeStatusBreakdown,
    List<ActivityLogEntry> recentActivity,
    List<ScheduleItem> todaysSchedule,
    double? studentsDeltaPct,
    int? staffDelta,
    double? feesDeltaPct,
    double? attendanceDeltaPct,
  });

  $FeeStatusBreakdownCopyWith<$Res> get feeStatusBreakdown;
}

/// @nodoc
class _$AdminDashboardSummaryCopyWithImpl<
  $Res,
  $Val extends AdminDashboardSummary
>
    implements $AdminDashboardSummaryCopyWith<$Res> {
  _$AdminDashboardSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalStudents = null,
    Object? totalStaff = null,
    Object? attendanceTodayPct = null,
    Object? feesCollected = null,
    Object? feeCollectionSeries = null,
    Object? feeStatusBreakdown = null,
    Object? recentActivity = null,
    Object? todaysSchedule = null,
    Object? studentsDeltaPct = freezed,
    Object? staffDelta = freezed,
    Object? feesDeltaPct = freezed,
    Object? attendanceDeltaPct = freezed,
  }) {
    return _then(
      _value.copyWith(
            totalStudents: null == totalStudents
                ? _value.totalStudents
                : totalStudents // ignore: cast_nullable_to_non_nullable
                      as int,
            totalStaff: null == totalStaff
                ? _value.totalStaff
                : totalStaff // ignore: cast_nullable_to_non_nullable
                      as int,
            attendanceTodayPct: null == attendanceTodayPct
                ? _value.attendanceTodayPct
                : attendanceTodayPct // ignore: cast_nullable_to_non_nullable
                      as double,
            feesCollected: null == feesCollected
                ? _value.feesCollected
                : feesCollected // ignore: cast_nullable_to_non_nullable
                      as double,
            feeCollectionSeries: null == feeCollectionSeries
                ? _value.feeCollectionSeries
                : feeCollectionSeries // ignore: cast_nullable_to_non_nullable
                      as List<MonthlyFeePoint>,
            feeStatusBreakdown: null == feeStatusBreakdown
                ? _value.feeStatusBreakdown
                : feeStatusBreakdown // ignore: cast_nullable_to_non_nullable
                      as FeeStatusBreakdown,
            recentActivity: null == recentActivity
                ? _value.recentActivity
                : recentActivity // ignore: cast_nullable_to_non_nullable
                      as List<ActivityLogEntry>,
            todaysSchedule: null == todaysSchedule
                ? _value.todaysSchedule
                : todaysSchedule // ignore: cast_nullable_to_non_nullable
                      as List<ScheduleItem>,
            studentsDeltaPct: freezed == studentsDeltaPct
                ? _value.studentsDeltaPct
                : studentsDeltaPct // ignore: cast_nullable_to_non_nullable
                      as double?,
            staffDelta: freezed == staffDelta
                ? _value.staffDelta
                : staffDelta // ignore: cast_nullable_to_non_nullable
                      as int?,
            feesDeltaPct: freezed == feesDeltaPct
                ? _value.feesDeltaPct
                : feesDeltaPct // ignore: cast_nullable_to_non_nullable
                      as double?,
            attendanceDeltaPct: freezed == attendanceDeltaPct
                ? _value.attendanceDeltaPct
                : attendanceDeltaPct // ignore: cast_nullable_to_non_nullable
                      as double?,
          )
          as $Val,
    );
  }

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $FeeStatusBreakdownCopyWith<$Res> get feeStatusBreakdown {
    return $FeeStatusBreakdownCopyWith<$Res>(_value.feeStatusBreakdown, (
      value,
    ) {
      return _then(_value.copyWith(feeStatusBreakdown: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$AdminDashboardSummaryImplCopyWith<$Res>
    implements $AdminDashboardSummaryCopyWith<$Res> {
  factory _$$AdminDashboardSummaryImplCopyWith(
    _$AdminDashboardSummaryImpl value,
    $Res Function(_$AdminDashboardSummaryImpl) then,
  ) = __$$AdminDashboardSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int totalStudents,
    int totalStaff,
    double attendanceTodayPct,
    double feesCollected,
    List<MonthlyFeePoint> feeCollectionSeries,
    FeeStatusBreakdown feeStatusBreakdown,
    List<ActivityLogEntry> recentActivity,
    List<ScheduleItem> todaysSchedule,
    double? studentsDeltaPct,
    int? staffDelta,
    double? feesDeltaPct,
    double? attendanceDeltaPct,
  });

  @override
  $FeeStatusBreakdownCopyWith<$Res> get feeStatusBreakdown;
}

/// @nodoc
class __$$AdminDashboardSummaryImplCopyWithImpl<$Res>
    extends
        _$AdminDashboardSummaryCopyWithImpl<$Res, _$AdminDashboardSummaryImpl>
    implements _$$AdminDashboardSummaryImplCopyWith<$Res> {
  __$$AdminDashboardSummaryImplCopyWithImpl(
    _$AdminDashboardSummaryImpl _value,
    $Res Function(_$AdminDashboardSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalStudents = null,
    Object? totalStaff = null,
    Object? attendanceTodayPct = null,
    Object? feesCollected = null,
    Object? feeCollectionSeries = null,
    Object? feeStatusBreakdown = null,
    Object? recentActivity = null,
    Object? todaysSchedule = null,
    Object? studentsDeltaPct = freezed,
    Object? staffDelta = freezed,
    Object? feesDeltaPct = freezed,
    Object? attendanceDeltaPct = freezed,
  }) {
    return _then(
      _$AdminDashboardSummaryImpl(
        totalStudents: null == totalStudents
            ? _value.totalStudents
            : totalStudents // ignore: cast_nullable_to_non_nullable
                  as int,
        totalStaff: null == totalStaff
            ? _value.totalStaff
            : totalStaff // ignore: cast_nullable_to_non_nullable
                  as int,
        attendanceTodayPct: null == attendanceTodayPct
            ? _value.attendanceTodayPct
            : attendanceTodayPct // ignore: cast_nullable_to_non_nullable
                  as double,
        feesCollected: null == feesCollected
            ? _value.feesCollected
            : feesCollected // ignore: cast_nullable_to_non_nullable
                  as double,
        feeCollectionSeries: null == feeCollectionSeries
            ? _value._feeCollectionSeries
            : feeCollectionSeries // ignore: cast_nullable_to_non_nullable
                  as List<MonthlyFeePoint>,
        feeStatusBreakdown: null == feeStatusBreakdown
            ? _value.feeStatusBreakdown
            : feeStatusBreakdown // ignore: cast_nullable_to_non_nullable
                  as FeeStatusBreakdown,
        recentActivity: null == recentActivity
            ? _value._recentActivity
            : recentActivity // ignore: cast_nullable_to_non_nullable
                  as List<ActivityLogEntry>,
        todaysSchedule: null == todaysSchedule
            ? _value._todaysSchedule
            : todaysSchedule // ignore: cast_nullable_to_non_nullable
                  as List<ScheduleItem>,
        studentsDeltaPct: freezed == studentsDeltaPct
            ? _value.studentsDeltaPct
            : studentsDeltaPct // ignore: cast_nullable_to_non_nullable
                  as double?,
        staffDelta: freezed == staffDelta
            ? _value.staffDelta
            : staffDelta // ignore: cast_nullable_to_non_nullable
                  as int?,
        feesDeltaPct: freezed == feesDeltaPct
            ? _value.feesDeltaPct
            : feesDeltaPct // ignore: cast_nullable_to_non_nullable
                  as double?,
        attendanceDeltaPct: freezed == attendanceDeltaPct
            ? _value.attendanceDeltaPct
            : attendanceDeltaPct // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

class _$AdminDashboardSummaryImpl implements _AdminDashboardSummary {
  const _$AdminDashboardSummaryImpl({
    required this.totalStudents,
    required this.totalStaff,
    required this.attendanceTodayPct,
    required this.feesCollected,
    required final List<MonthlyFeePoint> feeCollectionSeries,
    required this.feeStatusBreakdown,
    required final List<ActivityLogEntry> recentActivity,
    required final List<ScheduleItem> todaysSchedule,
    this.studentsDeltaPct,
    this.staffDelta,
    this.feesDeltaPct,
    this.attendanceDeltaPct,
  }) : _feeCollectionSeries = feeCollectionSeries,
       _recentActivity = recentActivity,
       _todaysSchedule = todaysSchedule;

  @override
  final int totalStudents;
  @override
  final int totalStaff;
  @override
  final double attendanceTodayPct;
  @override
  final double feesCollected;
  final List<MonthlyFeePoint> _feeCollectionSeries;
  @override
  List<MonthlyFeePoint> get feeCollectionSeries {
    if (_feeCollectionSeries is EqualUnmodifiableListView)
      return _feeCollectionSeries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_feeCollectionSeries);
  }

  @override
  final FeeStatusBreakdown feeStatusBreakdown;
  final List<ActivityLogEntry> _recentActivity;
  @override
  List<ActivityLogEntry> get recentActivity {
    if (_recentActivity is EqualUnmodifiableListView) return _recentActivity;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_recentActivity);
  }

  final List<ScheduleItem> _todaysSchedule;
  @override
  List<ScheduleItem> get todaysSchedule {
    if (_todaysSchedule is EqualUnmodifiableListView) return _todaysSchedule;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_todaysSchedule);
  }

  // Optional period-over-period deltas driving each KPI tile's badge.
  @override
  final double? studentsDeltaPct;
  @override
  final int? staffDelta;
  @override
  final double? feesDeltaPct;
  @override
  final double? attendanceDeltaPct;

  @override
  String toString() {
    return 'AdminDashboardSummary(totalStudents: $totalStudents, totalStaff: $totalStaff, attendanceTodayPct: $attendanceTodayPct, feesCollected: $feesCollected, feeCollectionSeries: $feeCollectionSeries, feeStatusBreakdown: $feeStatusBreakdown, recentActivity: $recentActivity, todaysSchedule: $todaysSchedule, studentsDeltaPct: $studentsDeltaPct, staffDelta: $staffDelta, feesDeltaPct: $feesDeltaPct, attendanceDeltaPct: $attendanceDeltaPct)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AdminDashboardSummaryImpl &&
            (identical(other.totalStudents, totalStudents) ||
                other.totalStudents == totalStudents) &&
            (identical(other.totalStaff, totalStaff) ||
                other.totalStaff == totalStaff) &&
            (identical(other.attendanceTodayPct, attendanceTodayPct) ||
                other.attendanceTodayPct == attendanceTodayPct) &&
            (identical(other.feesCollected, feesCollected) ||
                other.feesCollected == feesCollected) &&
            const DeepCollectionEquality().equals(
              other._feeCollectionSeries,
              _feeCollectionSeries,
            ) &&
            (identical(other.feeStatusBreakdown, feeStatusBreakdown) ||
                other.feeStatusBreakdown == feeStatusBreakdown) &&
            const DeepCollectionEquality().equals(
              other._recentActivity,
              _recentActivity,
            ) &&
            const DeepCollectionEquality().equals(
              other._todaysSchedule,
              _todaysSchedule,
            ) &&
            (identical(other.studentsDeltaPct, studentsDeltaPct) ||
                other.studentsDeltaPct == studentsDeltaPct) &&
            (identical(other.staffDelta, staffDelta) ||
                other.staffDelta == staffDelta) &&
            (identical(other.feesDeltaPct, feesDeltaPct) ||
                other.feesDeltaPct == feesDeltaPct) &&
            (identical(other.attendanceDeltaPct, attendanceDeltaPct) ||
                other.attendanceDeltaPct == attendanceDeltaPct));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalStudents,
    totalStaff,
    attendanceTodayPct,
    feesCollected,
    const DeepCollectionEquality().hash(_feeCollectionSeries),
    feeStatusBreakdown,
    const DeepCollectionEquality().hash(_recentActivity),
    const DeepCollectionEquality().hash(_todaysSchedule),
    studentsDeltaPct,
    staffDelta,
    feesDeltaPct,
    attendanceDeltaPct,
  );

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AdminDashboardSummaryImplCopyWith<_$AdminDashboardSummaryImpl>
  get copyWith =>
      __$$AdminDashboardSummaryImplCopyWithImpl<_$AdminDashboardSummaryImpl>(
        this,
        _$identity,
      );
}

abstract class _AdminDashboardSummary implements AdminDashboardSummary {
  const factory _AdminDashboardSummary({
    required final int totalStudents,
    required final int totalStaff,
    required final double attendanceTodayPct,
    required final double feesCollected,
    required final List<MonthlyFeePoint> feeCollectionSeries,
    required final FeeStatusBreakdown feeStatusBreakdown,
    required final List<ActivityLogEntry> recentActivity,
    required final List<ScheduleItem> todaysSchedule,
    final double? studentsDeltaPct,
    final int? staffDelta,
    final double? feesDeltaPct,
    final double? attendanceDeltaPct,
  }) = _$AdminDashboardSummaryImpl;

  @override
  int get totalStudents;
  @override
  int get totalStaff;
  @override
  double get attendanceTodayPct;
  @override
  double get feesCollected;
  @override
  List<MonthlyFeePoint> get feeCollectionSeries;
  @override
  FeeStatusBreakdown get feeStatusBreakdown;
  @override
  List<ActivityLogEntry> get recentActivity;
  @override
  List<ScheduleItem> get todaysSchedule; // Optional period-over-period deltas driving each KPI tile's badge.
  @override
  double? get studentsDeltaPct;
  @override
  int? get staffDelta;
  @override
  double? get feesDeltaPct;
  @override
  double? get attendanceDeltaPct;

  /// Create a copy of AdminDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AdminDashboardSummaryImplCopyWith<_$AdminDashboardSummaryImpl>
  get copyWith => throw _privateConstructorUsedError;
}
