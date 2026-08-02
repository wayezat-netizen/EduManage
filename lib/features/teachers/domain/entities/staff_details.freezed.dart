// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff_details.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Qualification {
  String? get institute => throw _privateConstructorUsedError;
  String? get examPassed => throw _privateConstructorUsedError;
  String? get yearSession => throw _privateConstructorUsedError;

  /// Public URL of the uploaded degree/certificate scan (PDF or image),
  /// stored in the `documents` Supabase Storage bucket.
  String? get documentUrl => throw _privateConstructorUsedError;

  /// Create a copy of Qualification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $QualificationCopyWith<Qualification> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $QualificationCopyWith<$Res> {
  factory $QualificationCopyWith(
    Qualification value,
    $Res Function(Qualification) then,
  ) = _$QualificationCopyWithImpl<$Res, Qualification>;
  @useResult
  $Res call({
    String? institute,
    String? examPassed,
    String? yearSession,
    String? documentUrl,
  });
}

/// @nodoc
class _$QualificationCopyWithImpl<$Res, $Val extends Qualification>
    implements $QualificationCopyWith<$Res> {
  _$QualificationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Qualification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? institute = freezed,
    Object? examPassed = freezed,
    Object? yearSession = freezed,
    Object? documentUrl = freezed,
  }) {
    return _then(
      _value.copyWith(
            institute: freezed == institute
                ? _value.institute
                : institute // ignore: cast_nullable_to_non_nullable
                      as String?,
            examPassed: freezed == examPassed
                ? _value.examPassed
                : examPassed // ignore: cast_nullable_to_non_nullable
                      as String?,
            yearSession: freezed == yearSession
                ? _value.yearSession
                : yearSession // ignore: cast_nullable_to_non_nullable
                      as String?,
            documentUrl: freezed == documentUrl
                ? _value.documentUrl
                : documentUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$QualificationImplCopyWith<$Res>
    implements $QualificationCopyWith<$Res> {
  factory _$$QualificationImplCopyWith(
    _$QualificationImpl value,
    $Res Function(_$QualificationImpl) then,
  ) = __$$QualificationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? institute,
    String? examPassed,
    String? yearSession,
    String? documentUrl,
  });
}

/// @nodoc
class __$$QualificationImplCopyWithImpl<$Res>
    extends _$QualificationCopyWithImpl<$Res, _$QualificationImpl>
    implements _$$QualificationImplCopyWith<$Res> {
  __$$QualificationImplCopyWithImpl(
    _$QualificationImpl _value,
    $Res Function(_$QualificationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Qualification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? institute = freezed,
    Object? examPassed = freezed,
    Object? yearSession = freezed,
    Object? documentUrl = freezed,
  }) {
    return _then(
      _$QualificationImpl(
        institute: freezed == institute
            ? _value.institute
            : institute // ignore: cast_nullable_to_non_nullable
                  as String?,
        examPassed: freezed == examPassed
            ? _value.examPassed
            : examPassed // ignore: cast_nullable_to_non_nullable
                  as String?,
        yearSession: freezed == yearSession
            ? _value.yearSession
            : yearSession // ignore: cast_nullable_to_non_nullable
                  as String?,
        documentUrl: freezed == documentUrl
            ? _value.documentUrl
            : documentUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$QualificationImpl implements _Qualification {
  const _$QualificationImpl({
    this.institute,
    this.examPassed,
    this.yearSession,
    this.documentUrl,
  });

  @override
  final String? institute;
  @override
  final String? examPassed;
  @override
  final String? yearSession;

  /// Public URL of the uploaded degree/certificate scan (PDF or image),
  /// stored in the `documents` Supabase Storage bucket.
  @override
  final String? documentUrl;

  @override
  String toString() {
    return 'Qualification(institute: $institute, examPassed: $examPassed, yearSession: $yearSession, documentUrl: $documentUrl)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$QualificationImpl &&
            (identical(other.institute, institute) ||
                other.institute == institute) &&
            (identical(other.examPassed, examPassed) ||
                other.examPassed == examPassed) &&
            (identical(other.yearSession, yearSession) ||
                other.yearSession == yearSession) &&
            (identical(other.documentUrl, documentUrl) ||
                other.documentUrl == documentUrl));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, institute, examPassed, yearSession, documentUrl);

  /// Create a copy of Qualification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$QualificationImplCopyWith<_$QualificationImpl> get copyWith =>
      __$$QualificationImplCopyWithImpl<_$QualificationImpl>(this, _$identity);
}

abstract class _Qualification implements Qualification {
  const factory _Qualification({
    final String? institute,
    final String? examPassed,
    final String? yearSession,
    final String? documentUrl,
  }) = _$QualificationImpl;

  @override
  String? get institute;
  @override
  String? get examPassed;
  @override
  String? get yearSession;

  /// Public URL of the uploaded degree/certificate scan (PDF or image),
  /// stored in the `documents` Supabase Storage bucket.
  @override
  String? get documentUrl;

  /// Create a copy of Qualification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$QualificationImplCopyWith<_$QualificationImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$Experience {
  String? get organization => throw _privateConstructorUsedError;
  String? get position => throw _privateConstructorUsedError;
  String? get period => throw _privateConstructorUsedError;

  /// Create a copy of Experience
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExperienceCopyWith<Experience> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExperienceCopyWith<$Res> {
  factory $ExperienceCopyWith(
    Experience value,
    $Res Function(Experience) then,
  ) = _$ExperienceCopyWithImpl<$Res, Experience>;
  @useResult
  $Res call({String? organization, String? position, String? period});
}

/// @nodoc
class _$ExperienceCopyWithImpl<$Res, $Val extends Experience>
    implements $ExperienceCopyWith<$Res> {
  _$ExperienceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Experience
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? organization = freezed,
    Object? position = freezed,
    Object? period = freezed,
  }) {
    return _then(
      _value.copyWith(
            organization: freezed == organization
                ? _value.organization
                : organization // ignore: cast_nullable_to_non_nullable
                      as String?,
            position: freezed == position
                ? _value.position
                : position // ignore: cast_nullable_to_non_nullable
                      as String?,
            period: freezed == period
                ? _value.period
                : period // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExperienceImplCopyWith<$Res>
    implements $ExperienceCopyWith<$Res> {
  factory _$$ExperienceImplCopyWith(
    _$ExperienceImpl value,
    $Res Function(_$ExperienceImpl) then,
  ) = __$$ExperienceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String? organization, String? position, String? period});
}

/// @nodoc
class __$$ExperienceImplCopyWithImpl<$Res>
    extends _$ExperienceCopyWithImpl<$Res, _$ExperienceImpl>
    implements _$$ExperienceImplCopyWith<$Res> {
  __$$ExperienceImplCopyWithImpl(
    _$ExperienceImpl _value,
    $Res Function(_$ExperienceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Experience
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? organization = freezed,
    Object? position = freezed,
    Object? period = freezed,
  }) {
    return _then(
      _$ExperienceImpl(
        organization: freezed == organization
            ? _value.organization
            : organization // ignore: cast_nullable_to_non_nullable
                  as String?,
        position: freezed == position
            ? _value.position
            : position // ignore: cast_nullable_to_non_nullable
                  as String?,
        period: freezed == period
            ? _value.period
            : period // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$ExperienceImpl implements _Experience {
  const _$ExperienceImpl({this.organization, this.position, this.period});

  @override
  final String? organization;
  @override
  final String? position;
  @override
  final String? period;

  @override
  String toString() {
    return 'Experience(organization: $organization, position: $position, period: $period)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExperienceImpl &&
            (identical(other.organization, organization) ||
                other.organization == organization) &&
            (identical(other.position, position) ||
                other.position == position) &&
            (identical(other.period, period) || other.period == period));
  }

  @override
  int get hashCode => Object.hash(runtimeType, organization, position, period);

  /// Create a copy of Experience
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExperienceImplCopyWith<_$ExperienceImpl> get copyWith =>
      __$$ExperienceImplCopyWithImpl<_$ExperienceImpl>(this, _$identity);
}

abstract class _Experience implements Experience {
  const factory _Experience({
    final String? organization,
    final String? position,
    final String? period,
  }) = _$ExperienceImpl;

  @override
  String? get organization;
  @override
  String? get position;
  @override
  String? get period;

  /// Create a copy of Experience
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExperienceImplCopyWith<_$ExperienceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$StaffReference {
  String? get name => throw _privateConstructorUsedError;
  String? get designation => throw _privateConstructorUsedError;
  String? get institute => throw _privateConstructorUsedError;
  String? get email => throw _privateConstructorUsedError;

  /// Create a copy of StaffReference
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StaffReferenceCopyWith<StaffReference> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StaffReferenceCopyWith<$Res> {
  factory $StaffReferenceCopyWith(
    StaffReference value,
    $Res Function(StaffReference) then,
  ) = _$StaffReferenceCopyWithImpl<$Res, StaffReference>;
  @useResult
  $Res call({
    String? name,
    String? designation,
    String? institute,
    String? email,
  });
}

/// @nodoc
class _$StaffReferenceCopyWithImpl<$Res, $Val extends StaffReference>
    implements $StaffReferenceCopyWith<$Res> {
  _$StaffReferenceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StaffReference
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = freezed,
    Object? designation = freezed,
    Object? institute = freezed,
    Object? email = freezed,
  }) {
    return _then(
      _value.copyWith(
            name: freezed == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String?,
            designation: freezed == designation
                ? _value.designation
                : designation // ignore: cast_nullable_to_non_nullable
                      as String?,
            institute: freezed == institute
                ? _value.institute
                : institute // ignore: cast_nullable_to_non_nullable
                      as String?,
            email: freezed == email
                ? _value.email
                : email // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StaffReferenceImplCopyWith<$Res>
    implements $StaffReferenceCopyWith<$Res> {
  factory _$$StaffReferenceImplCopyWith(
    _$StaffReferenceImpl value,
    $Res Function(_$StaffReferenceImpl) then,
  ) = __$$StaffReferenceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? name,
    String? designation,
    String? institute,
    String? email,
  });
}

/// @nodoc
class __$$StaffReferenceImplCopyWithImpl<$Res>
    extends _$StaffReferenceCopyWithImpl<$Res, _$StaffReferenceImpl>
    implements _$$StaffReferenceImplCopyWith<$Res> {
  __$$StaffReferenceImplCopyWithImpl(
    _$StaffReferenceImpl _value,
    $Res Function(_$StaffReferenceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StaffReference
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = freezed,
    Object? designation = freezed,
    Object? institute = freezed,
    Object? email = freezed,
  }) {
    return _then(
      _$StaffReferenceImpl(
        name: freezed == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String?,
        designation: freezed == designation
            ? _value.designation
            : designation // ignore: cast_nullable_to_non_nullable
                  as String?,
        institute: freezed == institute
            ? _value.institute
            : institute // ignore: cast_nullable_to_non_nullable
                  as String?,
        email: freezed == email
            ? _value.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$StaffReferenceImpl implements _StaffReference {
  const _$StaffReferenceImpl({
    this.name,
    this.designation,
    this.institute,
    this.email,
  });

  @override
  final String? name;
  @override
  final String? designation;
  @override
  final String? institute;
  @override
  final String? email;

  @override
  String toString() {
    return 'StaffReference(name: $name, designation: $designation, institute: $institute, email: $email)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StaffReferenceImpl &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.designation, designation) ||
                other.designation == designation) &&
            (identical(other.institute, institute) ||
                other.institute == institute) &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, name, designation, institute, email);

  /// Create a copy of StaffReference
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StaffReferenceImplCopyWith<_$StaffReferenceImpl> get copyWith =>
      __$$StaffReferenceImplCopyWithImpl<_$StaffReferenceImpl>(
        this,
        _$identity,
      );
}

abstract class _StaffReference implements StaffReference {
  const factory _StaffReference({
    final String? name,
    final String? designation,
    final String? institute,
    final String? email,
  }) = _$StaffReferenceImpl;

  @override
  String? get name;
  @override
  String? get designation;
  @override
  String? get institute;
  @override
  String? get email;

  /// Create a copy of StaffReference
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StaffReferenceImplCopyWith<_$StaffReferenceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$StaffAddress {
  String? get address => throw _privateConstructorUsedError;
  String? get town => throw _privateConstructorUsedError;
  String? get city => throw _privateConstructorUsedError;
  String? get state => throw _privateConstructorUsedError;
  String? get postalCode => throw _privateConstructorUsedError;
  String? get phone => throw _privateConstructorUsedError;
  String? get mobile => throw _privateConstructorUsedError;
  String? get country => throw _privateConstructorUsedError;

  /// Create a copy of StaffAddress
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StaffAddressCopyWith<StaffAddress> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StaffAddressCopyWith<$Res> {
  factory $StaffAddressCopyWith(
    StaffAddress value,
    $Res Function(StaffAddress) then,
  ) = _$StaffAddressCopyWithImpl<$Res, StaffAddress>;
  @useResult
  $Res call({
    String? address,
    String? town,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    String? mobile,
    String? country,
  });
}

/// @nodoc
class _$StaffAddressCopyWithImpl<$Res, $Val extends StaffAddress>
    implements $StaffAddressCopyWith<$Res> {
  _$StaffAddressCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StaffAddress
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? address = freezed,
    Object? town = freezed,
    Object? city = freezed,
    Object? state = freezed,
    Object? postalCode = freezed,
    Object? phone = freezed,
    Object? mobile = freezed,
    Object? country = freezed,
  }) {
    return _then(
      _value.copyWith(
            address: freezed == address
                ? _value.address
                : address // ignore: cast_nullable_to_non_nullable
                      as String?,
            town: freezed == town
                ? _value.town
                : town // ignore: cast_nullable_to_non_nullable
                      as String?,
            city: freezed == city
                ? _value.city
                : city // ignore: cast_nullable_to_non_nullable
                      as String?,
            state: freezed == state
                ? _value.state
                : state // ignore: cast_nullable_to_non_nullable
                      as String?,
            postalCode: freezed == postalCode
                ? _value.postalCode
                : postalCode // ignore: cast_nullable_to_non_nullable
                      as String?,
            phone: freezed == phone
                ? _value.phone
                : phone // ignore: cast_nullable_to_non_nullable
                      as String?,
            mobile: freezed == mobile
                ? _value.mobile
                : mobile // ignore: cast_nullable_to_non_nullable
                      as String?,
            country: freezed == country
                ? _value.country
                : country // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StaffAddressImplCopyWith<$Res>
    implements $StaffAddressCopyWith<$Res> {
  factory _$$StaffAddressImplCopyWith(
    _$StaffAddressImpl value,
    $Res Function(_$StaffAddressImpl) then,
  ) = __$$StaffAddressImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? address,
    String? town,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    String? mobile,
    String? country,
  });
}

/// @nodoc
class __$$StaffAddressImplCopyWithImpl<$Res>
    extends _$StaffAddressCopyWithImpl<$Res, _$StaffAddressImpl>
    implements _$$StaffAddressImplCopyWith<$Res> {
  __$$StaffAddressImplCopyWithImpl(
    _$StaffAddressImpl _value,
    $Res Function(_$StaffAddressImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StaffAddress
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? address = freezed,
    Object? town = freezed,
    Object? city = freezed,
    Object? state = freezed,
    Object? postalCode = freezed,
    Object? phone = freezed,
    Object? mobile = freezed,
    Object? country = freezed,
  }) {
    return _then(
      _$StaffAddressImpl(
        address: freezed == address
            ? _value.address
            : address // ignore: cast_nullable_to_non_nullable
                  as String?,
        town: freezed == town
            ? _value.town
            : town // ignore: cast_nullable_to_non_nullable
                  as String?,
        city: freezed == city
            ? _value.city
            : city // ignore: cast_nullable_to_non_nullable
                  as String?,
        state: freezed == state
            ? _value.state
            : state // ignore: cast_nullable_to_non_nullable
                  as String?,
        postalCode: freezed == postalCode
            ? _value.postalCode
            : postalCode // ignore: cast_nullable_to_non_nullable
                  as String?,
        phone: freezed == phone
            ? _value.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String?,
        mobile: freezed == mobile
            ? _value.mobile
            : mobile // ignore: cast_nullable_to_non_nullable
                  as String?,
        country: freezed == country
            ? _value.country
            : country // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$StaffAddressImpl implements _StaffAddress {
  const _$StaffAddressImpl({
    this.address,
    this.town,
    this.city,
    this.state,
    this.postalCode,
    this.phone,
    this.mobile,
    this.country,
  });

  @override
  final String? address;
  @override
  final String? town;
  @override
  final String? city;
  @override
  final String? state;
  @override
  final String? postalCode;
  @override
  final String? phone;
  @override
  final String? mobile;
  @override
  final String? country;

  @override
  String toString() {
    return 'StaffAddress(address: $address, town: $town, city: $city, state: $state, postalCode: $postalCode, phone: $phone, mobile: $mobile, country: $country)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StaffAddressImpl &&
            (identical(other.address, address) || other.address == address) &&
            (identical(other.town, town) || other.town == town) &&
            (identical(other.city, city) || other.city == city) &&
            (identical(other.state, state) || other.state == state) &&
            (identical(other.postalCode, postalCode) ||
                other.postalCode == postalCode) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.mobile, mobile) || other.mobile == mobile) &&
            (identical(other.country, country) || other.country == country));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    address,
    town,
    city,
    state,
    postalCode,
    phone,
    mobile,
    country,
  );

  /// Create a copy of StaffAddress
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StaffAddressImplCopyWith<_$StaffAddressImpl> get copyWith =>
      __$$StaffAddressImplCopyWithImpl<_$StaffAddressImpl>(this, _$identity);
}

abstract class _StaffAddress implements StaffAddress {
  const factory _StaffAddress({
    final String? address,
    final String? town,
    final String? city,
    final String? state,
    final String? postalCode,
    final String? phone,
    final String? mobile,
    final String? country,
  }) = _$StaffAddressImpl;

  @override
  String? get address;
  @override
  String? get town;
  @override
  String? get city;
  @override
  String? get state;
  @override
  String? get postalCode;
  @override
  String? get phone;
  @override
  String? get mobile;
  @override
  String? get country;

  /// Create a copy of StaffAddress
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StaffAddressImplCopyWith<_$StaffAddressImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
