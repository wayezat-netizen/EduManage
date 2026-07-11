// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transport_route.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$TransportRoute {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get vehicle => throw _privateConstructorUsedError;
  String get driverName => throw _privateConstructorUsedError;
  int get capacity => throw _privateConstructorUsedError;
  double get monthlyFee => throw _privateConstructorUsedError;

  /// Create a copy of TransportRoute
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TransportRouteCopyWith<TransportRoute> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TransportRouteCopyWith<$Res> {
  factory $TransportRouteCopyWith(
    TransportRoute value,
    $Res Function(TransportRoute) then,
  ) = _$TransportRouteCopyWithImpl<$Res, TransportRoute>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String name,
    String vehicle,
    String driverName,
    int capacity,
    double monthlyFee,
  });
}

/// @nodoc
class _$TransportRouteCopyWithImpl<$Res, $Val extends TransportRoute>
    implements $TransportRouteCopyWith<$Res> {
  _$TransportRouteCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TransportRoute
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? name = null,
    Object? vehicle = null,
    Object? driverName = null,
    Object? capacity = null,
    Object? monthlyFee = null,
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
            vehicle: null == vehicle
                ? _value.vehicle
                : vehicle // ignore: cast_nullable_to_non_nullable
                      as String,
            driverName: null == driverName
                ? _value.driverName
                : driverName // ignore: cast_nullable_to_non_nullable
                      as String,
            capacity: null == capacity
                ? _value.capacity
                : capacity // ignore: cast_nullable_to_non_nullable
                      as int,
            monthlyFee: null == monthlyFee
                ? _value.monthlyFee
                : monthlyFee // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TransportRouteImplCopyWith<$Res>
    implements $TransportRouteCopyWith<$Res> {
  factory _$$TransportRouteImplCopyWith(
    _$TransportRouteImpl value,
    $Res Function(_$TransportRouteImpl) then,
  ) = __$$TransportRouteImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String name,
    String vehicle,
    String driverName,
    int capacity,
    double monthlyFee,
  });
}

/// @nodoc
class __$$TransportRouteImplCopyWithImpl<$Res>
    extends _$TransportRouteCopyWithImpl<$Res, _$TransportRouteImpl>
    implements _$$TransportRouteImplCopyWith<$Res> {
  __$$TransportRouteImplCopyWithImpl(
    _$TransportRouteImpl _value,
    $Res Function(_$TransportRouteImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TransportRoute
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? name = null,
    Object? vehicle = null,
    Object? driverName = null,
    Object? capacity = null,
    Object? monthlyFee = null,
  }) {
    return _then(
      _$TransportRouteImpl(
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
        vehicle: null == vehicle
            ? _value.vehicle
            : vehicle // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _value.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        capacity: null == capacity
            ? _value.capacity
            : capacity // ignore: cast_nullable_to_non_nullable
                  as int,
        monthlyFee: null == monthlyFee
            ? _value.monthlyFee
            : monthlyFee // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _$TransportRouteImpl implements _TransportRoute {
  const _$TransportRouteImpl({
    required this.id,
    required this.schoolId,
    required this.name,
    required this.vehicle,
    required this.driverName,
    required this.capacity,
    required this.monthlyFee,
  });

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String name;
  @override
  final String vehicle;
  @override
  final String driverName;
  @override
  final int capacity;
  @override
  final double monthlyFee;

  @override
  String toString() {
    return 'TransportRoute(id: $id, schoolId: $schoolId, name: $name, vehicle: $vehicle, driverName: $driverName, capacity: $capacity, monthlyFee: $monthlyFee)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TransportRouteImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.vehicle, vehicle) || other.vehicle == vehicle) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.capacity, capacity) ||
                other.capacity == capacity) &&
            (identical(other.monthlyFee, monthlyFee) ||
                other.monthlyFee == monthlyFee));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    name,
    vehicle,
    driverName,
    capacity,
    monthlyFee,
  );

  /// Create a copy of TransportRoute
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TransportRouteImplCopyWith<_$TransportRouteImpl> get copyWith =>
      __$$TransportRouteImplCopyWithImpl<_$TransportRouteImpl>(
        this,
        _$identity,
      );
}

abstract class _TransportRoute implements TransportRoute {
  const factory _TransportRoute({
    required final String id,
    required final String schoolId,
    required final String name,
    required final String vehicle,
    required final String driverName,
    required final int capacity,
    required final double monthlyFee,
  }) = _$TransportRouteImpl;

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get name;
  @override
  String get vehicle;
  @override
  String get driverName;
  @override
  int get capacity;
  @override
  double get monthlyFee;

  /// Create a copy of TransportRoute
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TransportRouteImplCopyWith<_$TransportRouteImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$TransportAssignment {
  String get id => throw _privateConstructorUsedError;
  String get routeId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;

  /// Create a copy of TransportAssignment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TransportAssignmentCopyWith<TransportAssignment> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TransportAssignmentCopyWith<$Res> {
  factory $TransportAssignmentCopyWith(
    TransportAssignment value,
    $Res Function(TransportAssignment) then,
  ) = _$TransportAssignmentCopyWithImpl<$Res, TransportAssignment>;
  @useResult
  $Res call({
    String id,
    String routeId,
    String studentId,
    String studentName,
    String className,
  });
}

/// @nodoc
class _$TransportAssignmentCopyWithImpl<$Res, $Val extends TransportAssignment>
    implements $TransportAssignmentCopyWith<$Res> {
  _$TransportAssignmentCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TransportAssignment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? routeId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            routeId: null == routeId
                ? _value.routeId
                : routeId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TransportAssignmentImplCopyWith<$Res>
    implements $TransportAssignmentCopyWith<$Res> {
  factory _$$TransportAssignmentImplCopyWith(
    _$TransportAssignmentImpl value,
    $Res Function(_$TransportAssignmentImpl) then,
  ) = __$$TransportAssignmentImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String routeId,
    String studentId,
    String studentName,
    String className,
  });
}

/// @nodoc
class __$$TransportAssignmentImplCopyWithImpl<$Res>
    extends _$TransportAssignmentCopyWithImpl<$Res, _$TransportAssignmentImpl>
    implements _$$TransportAssignmentImplCopyWith<$Res> {
  __$$TransportAssignmentImplCopyWithImpl(
    _$TransportAssignmentImpl _value,
    $Res Function(_$TransportAssignmentImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TransportAssignment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? routeId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
  }) {
    return _then(
      _$TransportAssignmentImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        routeId: null == routeId
            ? _value.routeId
            : routeId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$TransportAssignmentImpl implements _TransportAssignment {
  const _$TransportAssignmentImpl({
    required this.id,
    required this.routeId,
    required this.studentId,
    required this.studentName,
    required this.className,
  });

  @override
  final String id;
  @override
  final String routeId;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String className;

  @override
  String toString() {
    return 'TransportAssignment(id: $id, routeId: $routeId, studentId: $studentId, studentName: $studentName, className: $className)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TransportAssignmentImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.routeId, routeId) || other.routeId == routeId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.className, className) ||
                other.className == className));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, id, routeId, studentId, studentName, className);

  /// Create a copy of TransportAssignment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TransportAssignmentImplCopyWith<_$TransportAssignmentImpl> get copyWith =>
      __$$TransportAssignmentImplCopyWithImpl<_$TransportAssignmentImpl>(
        this,
        _$identity,
      );
}

abstract class _TransportAssignment implements TransportAssignment {
  const factory _TransportAssignment({
    required final String id,
    required final String routeId,
    required final String studentId,
    required final String studentName,
    required final String className,
  }) = _$TransportAssignmentImpl;

  @override
  String get id;
  @override
  String get routeId;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get className;

  /// Create a copy of TransportAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TransportAssignmentImplCopyWith<_$TransportAssignmentImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
