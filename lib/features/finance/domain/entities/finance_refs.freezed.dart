// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_refs.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$ClassRef {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;

  /// Create a copy of ClassRef
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClassRefCopyWith<ClassRef> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClassRefCopyWith<$Res> {
  factory $ClassRefCopyWith(ClassRef value, $Res Function(ClassRef) then) =
      _$ClassRefCopyWithImpl<$Res, ClassRef>;
  @useResult
  $Res call({String id, String name});
}

/// @nodoc
class _$ClassRefCopyWithImpl<$Res, $Val extends ClassRef>
    implements $ClassRefCopyWith<$Res> {
  _$ClassRefCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClassRef
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? id = null, Object? name = null}) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClassRefImplCopyWith<$Res>
    implements $ClassRefCopyWith<$Res> {
  factory _$$ClassRefImplCopyWith(
    _$ClassRefImpl value,
    $Res Function(_$ClassRefImpl) then,
  ) = __$$ClassRefImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String id, String name});
}

/// @nodoc
class __$$ClassRefImplCopyWithImpl<$Res>
    extends _$ClassRefCopyWithImpl<$Res, _$ClassRefImpl>
    implements _$$ClassRefImplCopyWith<$Res> {
  __$$ClassRefImplCopyWithImpl(
    _$ClassRefImpl _value,
    $Res Function(_$ClassRefImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClassRef
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? id = null, Object? name = null}) {
    return _then(
      _$ClassRefImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$ClassRefImpl implements _ClassRef {
  const _$ClassRefImpl({required this.id, required this.name});

  @override
  final String id;
  @override
  final String name;

  @override
  String toString() {
    return 'ClassRef(id: $id, name: $name)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClassRefImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name);

  /// Create a copy of ClassRef
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClassRefImplCopyWith<_$ClassRefImpl> get copyWith =>
      __$$ClassRefImplCopyWithImpl<_$ClassRefImpl>(this, _$identity);
}

abstract class _ClassRef implements ClassRef {
  const factory _ClassRef({
    required final String id,
    required final String name,
  }) = _$ClassRefImpl;

  @override
  String get id;
  @override
  String get name;

  /// Create a copy of ClassRef
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClassRefImplCopyWith<_$ClassRefImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$StudentRef {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;

  /// Create a copy of StudentRef
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StudentRefCopyWith<StudentRef> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StudentRefCopyWith<$Res> {
  factory $StudentRefCopyWith(
    StudentRef value,
    $Res Function(StudentRef) then,
  ) = _$StudentRefCopyWithImpl<$Res, StudentRef>;
  @useResult
  $Res call({String id, String name, String className});
}

/// @nodoc
class _$StudentRefCopyWithImpl<$Res, $Val extends StudentRef>
    implements $StudentRefCopyWith<$Res> {
  _$StudentRefCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StudentRef
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? className = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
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
abstract class _$$StudentRefImplCopyWith<$Res>
    implements $StudentRefCopyWith<$Res> {
  factory _$$StudentRefImplCopyWith(
    _$StudentRefImpl value,
    $Res Function(_$StudentRefImpl) then,
  ) = __$$StudentRefImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String id, String name, String className});
}

/// @nodoc
class __$$StudentRefImplCopyWithImpl<$Res>
    extends _$StudentRefCopyWithImpl<$Res, _$StudentRefImpl>
    implements _$$StudentRefImplCopyWith<$Res> {
  __$$StudentRefImplCopyWithImpl(
    _$StudentRefImpl _value,
    $Res Function(_$StudentRefImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StudentRef
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? className = null,
  }) {
    return _then(
      _$StudentRefImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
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

class _$StudentRefImpl implements _StudentRef {
  const _$StudentRefImpl({
    required this.id,
    required this.name,
    required this.className,
  });

  @override
  final String id;
  @override
  final String name;
  @override
  final String className;

  @override
  String toString() {
    return 'StudentRef(id: $id, name: $name, className: $className)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StudentRefImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.className, className) ||
                other.className == className));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, className);

  /// Create a copy of StudentRef
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StudentRefImplCopyWith<_$StudentRefImpl> get copyWith =>
      __$$StudentRefImplCopyWithImpl<_$StudentRefImpl>(this, _$identity);
}

abstract class _StudentRef implements StudentRef {
  const factory _StudentRef({
    required final String id,
    required final String name,
    required final String className,
  }) = _$StudentRefImpl;

  @override
  String get id;
  @override
  String get name;
  @override
  String get className;

  /// Create a copy of StudentRef
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StudentRefImplCopyWith<_$StudentRefImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
