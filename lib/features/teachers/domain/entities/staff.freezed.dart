// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Staff {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get fullName => throw _privateConstructorUsedError;
  String get post => throw _privateConstructorUsedError;
  String get privilege => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String? get profileId => throw _privateConstructorUsedError;
  String? get email => throw _privateConstructorUsedError;
  String? get phone => throw _privateConstructorUsedError;
  String? get gender => throw _privateConstructorUsedError;
  String? get qualification => throw _privateConstructorUsedError;
  int? get experienceYears => throw _privateConstructorUsedError;
  DateTime? get joiningDate =>
      throw _privateConstructorUsedError; // ---- Add New Teacher fields (audit §2) -----------------------------------
  // All optional so existing construction sites (DTO mapper, mocks) keep
  // compiling; these are the structural fields the reference "Add New Teacher"
  // form captures. NOTE: the reference site's plaintext login username/password
  // fields are deliberately NOT modelled here — login provisioning is an Edge
  // Function and credentials are hashed (plan §1, §2).
  String? get idCardNumber => throw _privateConstructorUsedError;
  String? get firstName => throw _privateConstructorUsedError;
  String? get lastName => throw _privateConstructorUsedError;

  /// "Staff registration is not allowed without NOC!" — required checkbox.
  bool get nocConfirmed => throw _privateConstructorUsedError;

  /// ~30-option Teacher Subject list; includes the CLASS TEACHER / ASSISTANT
  /// TEACHER pseudo-subjects (see [TeacherSubjectOptions]).
  String? get teacherSubject => throw _privateConstructorUsedError;
  String? get nationality => throw _privateConstructorUsedError;
  String? get maritalStatus => throw _privateConstructorUsedError;
  DateTime? get dateOfBirth => throw _privateConstructorUsedError;
  String? get comments => throw _privateConstructorUsedError;
  String? get pictureUrl => throw _privateConstructorUsedError;

  /// The school the staff member belongs to (display name for the detail
  /// view's "School" row). The tenant key is [schoolId]; this is the label.
  String? get schoolName => throw _privateConstructorUsedError;

  /// The class this staff member is class teacher of, if any (detail view's
  /// "Class Teacher" row). Distinct from the CLASS TEACHER pseudo-subject.
  String? get classTeacherOf =>
      throw _privateConstructorUsedError; // ---- Site login (reference "Teacher Site Authentication Detail", audit §2)
  // Phase-1 MOCK ONLY: the reference site shows a plaintext username/password
  // on the detail screen, and the Edit form sets them. These live on the
  // in-memory entity purely for parity while on mock data. When the Supabase
  // backend lands, [username] moves to `profiles` and the password is hashed
  // via the invite/provision Edge Function — [password] is NEVER persisted
  // in plaintext and is dropped from the DTO (plan §1/§2).
  String? get username => throw _privateConstructorUsedError;
  String? get password =>
      throw _privateConstructorUsedError; // Compensation block.
  double? get previousPackage => throw _privateConstructorUsedError;
  double? get basicSalary => throw _privateConstructorUsedError;
  String? get remarks =>
      throw _privateConstructorUsedError; // Present & Permanent Address blocks.
  StaffAddress? get presentAddress => throw _privateConstructorUsedError;
  StaffAddress? get permanentAddress =>
      throw _privateConstructorUsedError; // Repeatable blocks: Qualification 1–3, Experience 1–3, Reference 1–3.
  List<Qualification> get qualifications => throw _privateConstructorUsedError;
  List<Experience> get experiences => throw _privateConstructorUsedError;
  List<StaffReference> get references => throw _privateConstructorUsedError;

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StaffCopyWith<Staff> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StaffCopyWith<$Res> {
  factory $StaffCopyWith(Staff value, $Res Function(Staff) then) =
      _$StaffCopyWithImpl<$Res, Staff>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String fullName,
    String post,
    String privilege,
    String status,
    String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    int? experienceYears,
    DateTime? joiningDate,
    String? idCardNumber,
    String? firstName,
    String? lastName,
    bool nocConfirmed,
    String? teacherSubject,
    String? nationality,
    String? maritalStatus,
    DateTime? dateOfBirth,
    String? comments,
    String? pictureUrl,
    String? schoolName,
    String? classTeacherOf,
    String? username,
    String? password,
    double? previousPackage,
    double? basicSalary,
    String? remarks,
    StaffAddress? presentAddress,
    StaffAddress? permanentAddress,
    List<Qualification> qualifications,
    List<Experience> experiences,
    List<StaffReference> references,
  });

  $StaffAddressCopyWith<$Res>? get presentAddress;
  $StaffAddressCopyWith<$Res>? get permanentAddress;
}

/// @nodoc
class _$StaffCopyWithImpl<$Res, $Val extends Staff>
    implements $StaffCopyWith<$Res> {
  _$StaffCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? post = null,
    Object? privilege = null,
    Object? status = null,
    Object? profileId = freezed,
    Object? email = freezed,
    Object? phone = freezed,
    Object? gender = freezed,
    Object? qualification = freezed,
    Object? experienceYears = freezed,
    Object? joiningDate = freezed,
    Object? idCardNumber = freezed,
    Object? firstName = freezed,
    Object? lastName = freezed,
    Object? nocConfirmed = null,
    Object? teacherSubject = freezed,
    Object? nationality = freezed,
    Object? maritalStatus = freezed,
    Object? dateOfBirth = freezed,
    Object? comments = freezed,
    Object? pictureUrl = freezed,
    Object? schoolName = freezed,
    Object? classTeacherOf = freezed,
    Object? username = freezed,
    Object? password = freezed,
    Object? previousPackage = freezed,
    Object? basicSalary = freezed,
    Object? remarks = freezed,
    Object? presentAddress = freezed,
    Object? permanentAddress = freezed,
    Object? qualifications = null,
    Object? experiences = null,
    Object? references = null,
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
            fullName: null == fullName
                ? _value.fullName
                : fullName // ignore: cast_nullable_to_non_nullable
                      as String,
            post: null == post
                ? _value.post
                : post // ignore: cast_nullable_to_non_nullable
                      as String,
            privilege: null == privilege
                ? _value.privilege
                : privilege // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            profileId: freezed == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String?,
            email: freezed == email
                ? _value.email
                : email // ignore: cast_nullable_to_non_nullable
                      as String?,
            phone: freezed == phone
                ? _value.phone
                : phone // ignore: cast_nullable_to_non_nullable
                      as String?,
            gender: freezed == gender
                ? _value.gender
                : gender // ignore: cast_nullable_to_non_nullable
                      as String?,
            qualification: freezed == qualification
                ? _value.qualification
                : qualification // ignore: cast_nullable_to_non_nullable
                      as String?,
            experienceYears: freezed == experienceYears
                ? _value.experienceYears
                : experienceYears // ignore: cast_nullable_to_non_nullable
                      as int?,
            joiningDate: freezed == joiningDate
                ? _value.joiningDate
                : joiningDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            idCardNumber: freezed == idCardNumber
                ? _value.idCardNumber
                : idCardNumber // ignore: cast_nullable_to_non_nullable
                      as String?,
            firstName: freezed == firstName
                ? _value.firstName
                : firstName // ignore: cast_nullable_to_non_nullable
                      as String?,
            lastName: freezed == lastName
                ? _value.lastName
                : lastName // ignore: cast_nullable_to_non_nullable
                      as String?,
            nocConfirmed: null == nocConfirmed
                ? _value.nocConfirmed
                : nocConfirmed // ignore: cast_nullable_to_non_nullable
                      as bool,
            teacherSubject: freezed == teacherSubject
                ? _value.teacherSubject
                : teacherSubject // ignore: cast_nullable_to_non_nullable
                      as String?,
            nationality: freezed == nationality
                ? _value.nationality
                : nationality // ignore: cast_nullable_to_non_nullable
                      as String?,
            maritalStatus: freezed == maritalStatus
                ? _value.maritalStatus
                : maritalStatus // ignore: cast_nullable_to_non_nullable
                      as String?,
            dateOfBirth: freezed == dateOfBirth
                ? _value.dateOfBirth
                : dateOfBirth // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            comments: freezed == comments
                ? _value.comments
                : comments // ignore: cast_nullable_to_non_nullable
                      as String?,
            pictureUrl: freezed == pictureUrl
                ? _value.pictureUrl
                : pictureUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            schoolName: freezed == schoolName
                ? _value.schoolName
                : schoolName // ignore: cast_nullable_to_non_nullable
                      as String?,
            classTeacherOf: freezed == classTeacherOf
                ? _value.classTeacherOf
                : classTeacherOf // ignore: cast_nullable_to_non_nullable
                      as String?,
            username: freezed == username
                ? _value.username
                : username // ignore: cast_nullable_to_non_nullable
                      as String?,
            password: freezed == password
                ? _value.password
                : password // ignore: cast_nullable_to_non_nullable
                      as String?,
            previousPackage: freezed == previousPackage
                ? _value.previousPackage
                : previousPackage // ignore: cast_nullable_to_non_nullable
                      as double?,
            basicSalary: freezed == basicSalary
                ? _value.basicSalary
                : basicSalary // ignore: cast_nullable_to_non_nullable
                      as double?,
            remarks: freezed == remarks
                ? _value.remarks
                : remarks // ignore: cast_nullable_to_non_nullable
                      as String?,
            presentAddress: freezed == presentAddress
                ? _value.presentAddress
                : presentAddress // ignore: cast_nullable_to_non_nullable
                      as StaffAddress?,
            permanentAddress: freezed == permanentAddress
                ? _value.permanentAddress
                : permanentAddress // ignore: cast_nullable_to_non_nullable
                      as StaffAddress?,
            qualifications: null == qualifications
                ? _value.qualifications
                : qualifications // ignore: cast_nullable_to_non_nullable
                      as List<Qualification>,
            experiences: null == experiences
                ? _value.experiences
                : experiences // ignore: cast_nullable_to_non_nullable
                      as List<Experience>,
            references: null == references
                ? _value.references
                : references // ignore: cast_nullable_to_non_nullable
                      as List<StaffReference>,
          )
          as $Val,
    );
  }

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $StaffAddressCopyWith<$Res>? get presentAddress {
    if (_value.presentAddress == null) {
      return null;
    }

    return $StaffAddressCopyWith<$Res>(_value.presentAddress!, (value) {
      return _then(_value.copyWith(presentAddress: value) as $Val);
    });
  }

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $StaffAddressCopyWith<$Res>? get permanentAddress {
    if (_value.permanentAddress == null) {
      return null;
    }

    return $StaffAddressCopyWith<$Res>(_value.permanentAddress!, (value) {
      return _then(_value.copyWith(permanentAddress: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$StaffImplCopyWith<$Res> implements $StaffCopyWith<$Res> {
  factory _$$StaffImplCopyWith(
    _$StaffImpl value,
    $Res Function(_$StaffImpl) then,
  ) = __$$StaffImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String fullName,
    String post,
    String privilege,
    String status,
    String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    int? experienceYears,
    DateTime? joiningDate,
    String? idCardNumber,
    String? firstName,
    String? lastName,
    bool nocConfirmed,
    String? teacherSubject,
    String? nationality,
    String? maritalStatus,
    DateTime? dateOfBirth,
    String? comments,
    String? pictureUrl,
    String? schoolName,
    String? classTeacherOf,
    String? username,
    String? password,
    double? previousPackage,
    double? basicSalary,
    String? remarks,
    StaffAddress? presentAddress,
    StaffAddress? permanentAddress,
    List<Qualification> qualifications,
    List<Experience> experiences,
    List<StaffReference> references,
  });

  @override
  $StaffAddressCopyWith<$Res>? get presentAddress;
  @override
  $StaffAddressCopyWith<$Res>? get permanentAddress;
}

/// @nodoc
class __$$StaffImplCopyWithImpl<$Res>
    extends _$StaffCopyWithImpl<$Res, _$StaffImpl>
    implements _$$StaffImplCopyWith<$Res> {
  __$$StaffImplCopyWithImpl(
    _$StaffImpl _value,
    $Res Function(_$StaffImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? post = null,
    Object? privilege = null,
    Object? status = null,
    Object? profileId = freezed,
    Object? email = freezed,
    Object? phone = freezed,
    Object? gender = freezed,
    Object? qualification = freezed,
    Object? experienceYears = freezed,
    Object? joiningDate = freezed,
    Object? idCardNumber = freezed,
    Object? firstName = freezed,
    Object? lastName = freezed,
    Object? nocConfirmed = null,
    Object? teacherSubject = freezed,
    Object? nationality = freezed,
    Object? maritalStatus = freezed,
    Object? dateOfBirth = freezed,
    Object? comments = freezed,
    Object? pictureUrl = freezed,
    Object? schoolName = freezed,
    Object? classTeacherOf = freezed,
    Object? username = freezed,
    Object? password = freezed,
    Object? previousPackage = freezed,
    Object? basicSalary = freezed,
    Object? remarks = freezed,
    Object? presentAddress = freezed,
    Object? permanentAddress = freezed,
    Object? qualifications = null,
    Object? experiences = null,
    Object? references = null,
  }) {
    return _then(
      _$StaffImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        fullName: null == fullName
            ? _value.fullName
            : fullName // ignore: cast_nullable_to_non_nullable
                  as String,
        post: null == post
            ? _value.post
            : post // ignore: cast_nullable_to_non_nullable
                  as String,
        privilege: null == privilege
            ? _value.privilege
            : privilege // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        profileId: freezed == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String?,
        email: freezed == email
            ? _value.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String?,
        phone: freezed == phone
            ? _value.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String?,
        gender: freezed == gender
            ? _value.gender
            : gender // ignore: cast_nullable_to_non_nullable
                  as String?,
        qualification: freezed == qualification
            ? _value.qualification
            : qualification // ignore: cast_nullable_to_non_nullable
                  as String?,
        experienceYears: freezed == experienceYears
            ? _value.experienceYears
            : experienceYears // ignore: cast_nullable_to_non_nullable
                  as int?,
        joiningDate: freezed == joiningDate
            ? _value.joiningDate
            : joiningDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        idCardNumber: freezed == idCardNumber
            ? _value.idCardNumber
            : idCardNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        firstName: freezed == firstName
            ? _value.firstName
            : firstName // ignore: cast_nullable_to_non_nullable
                  as String?,
        lastName: freezed == lastName
            ? _value.lastName
            : lastName // ignore: cast_nullable_to_non_nullable
                  as String?,
        nocConfirmed: null == nocConfirmed
            ? _value.nocConfirmed
            : nocConfirmed // ignore: cast_nullable_to_non_nullable
                  as bool,
        teacherSubject: freezed == teacherSubject
            ? _value.teacherSubject
            : teacherSubject // ignore: cast_nullable_to_non_nullable
                  as String?,
        nationality: freezed == nationality
            ? _value.nationality
            : nationality // ignore: cast_nullable_to_non_nullable
                  as String?,
        maritalStatus: freezed == maritalStatus
            ? _value.maritalStatus
            : maritalStatus // ignore: cast_nullable_to_non_nullable
                  as String?,
        dateOfBirth: freezed == dateOfBirth
            ? _value.dateOfBirth
            : dateOfBirth // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        comments: freezed == comments
            ? _value.comments
            : comments // ignore: cast_nullable_to_non_nullable
                  as String?,
        pictureUrl: freezed == pictureUrl
            ? _value.pictureUrl
            : pictureUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        schoolName: freezed == schoolName
            ? _value.schoolName
            : schoolName // ignore: cast_nullable_to_non_nullable
                  as String?,
        classTeacherOf: freezed == classTeacherOf
            ? _value.classTeacherOf
            : classTeacherOf // ignore: cast_nullable_to_non_nullable
                  as String?,
        username: freezed == username
            ? _value.username
            : username // ignore: cast_nullable_to_non_nullable
                  as String?,
        password: freezed == password
            ? _value.password
            : password // ignore: cast_nullable_to_non_nullable
                  as String?,
        previousPackage: freezed == previousPackage
            ? _value.previousPackage
            : previousPackage // ignore: cast_nullable_to_non_nullable
                  as double?,
        basicSalary: freezed == basicSalary
            ? _value.basicSalary
            : basicSalary // ignore: cast_nullable_to_non_nullable
                  as double?,
        remarks: freezed == remarks
            ? _value.remarks
            : remarks // ignore: cast_nullable_to_non_nullable
                  as String?,
        presentAddress: freezed == presentAddress
            ? _value.presentAddress
            : presentAddress // ignore: cast_nullable_to_non_nullable
                  as StaffAddress?,
        permanentAddress: freezed == permanentAddress
            ? _value.permanentAddress
            : permanentAddress // ignore: cast_nullable_to_non_nullable
                  as StaffAddress?,
        qualifications: null == qualifications
            ? _value._qualifications
            : qualifications // ignore: cast_nullable_to_non_nullable
                  as List<Qualification>,
        experiences: null == experiences
            ? _value._experiences
            : experiences // ignore: cast_nullable_to_non_nullable
                  as List<Experience>,
        references: null == references
            ? _value._references
            : references // ignore: cast_nullable_to_non_nullable
                  as List<StaffReference>,
      ),
    );
  }
}

/// @nodoc

class _$StaffImpl extends _Staff {
  const _$StaffImpl({
    required this.id,
    required this.schoolId,
    required this.fullName,
    required this.post,
    this.privilege = StaffPrivilege.none,
    this.status = StaffStatus.active,
    this.profileId,
    this.email,
    this.phone,
    this.gender,
    this.qualification,
    this.experienceYears,
    this.joiningDate,
    this.idCardNumber,
    this.firstName,
    this.lastName,
    this.nocConfirmed = false,
    this.teacherSubject,
    this.nationality,
    this.maritalStatus,
    this.dateOfBirth,
    this.comments,
    this.pictureUrl,
    this.schoolName,
    this.classTeacherOf,
    this.username,
    this.password,
    this.previousPackage,
    this.basicSalary,
    this.remarks,
    this.presentAddress,
    this.permanentAddress,
    final List<Qualification> qualifications = const <Qualification>[],
    final List<Experience> experiences = const <Experience>[],
    final List<StaffReference> references = const <StaffReference>[],
  }) : _qualifications = qualifications,
       _experiences = experiences,
       _references = references,
       super._();

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String fullName;
  @override
  final String post;
  @override
  @JsonKey()
  final String privilege;
  @override
  @JsonKey()
  final String status;
  @override
  final String? profileId;
  @override
  final String? email;
  @override
  final String? phone;
  @override
  final String? gender;
  @override
  final String? qualification;
  @override
  final int? experienceYears;
  @override
  final DateTime? joiningDate;
  // ---- Add New Teacher fields (audit §2) -----------------------------------
  // All optional so existing construction sites (DTO mapper, mocks) keep
  // compiling; these are the structural fields the reference "Add New Teacher"
  // form captures. NOTE: the reference site's plaintext login username/password
  // fields are deliberately NOT modelled here — login provisioning is an Edge
  // Function and credentials are hashed (plan §1, §2).
  @override
  final String? idCardNumber;
  @override
  final String? firstName;
  @override
  final String? lastName;

  /// "Staff registration is not allowed without NOC!" — required checkbox.
  @override
  @JsonKey()
  final bool nocConfirmed;

  /// ~30-option Teacher Subject list; includes the CLASS TEACHER / ASSISTANT
  /// TEACHER pseudo-subjects (see [TeacherSubjectOptions]).
  @override
  final String? teacherSubject;
  @override
  final String? nationality;
  @override
  final String? maritalStatus;
  @override
  final DateTime? dateOfBirth;
  @override
  final String? comments;
  @override
  final String? pictureUrl;

  /// The school the staff member belongs to (display name for the detail
  /// view's "School" row). The tenant key is [schoolId]; this is the label.
  @override
  final String? schoolName;

  /// The class this staff member is class teacher of, if any (detail view's
  /// "Class Teacher" row). Distinct from the CLASS TEACHER pseudo-subject.
  @override
  final String? classTeacherOf;
  // ---- Site login (reference "Teacher Site Authentication Detail", audit §2)
  // Phase-1 MOCK ONLY: the reference site shows a plaintext username/password
  // on the detail screen, and the Edit form sets them. These live on the
  // in-memory entity purely for parity while on mock data. When the Supabase
  // backend lands, [username] moves to `profiles` and the password is hashed
  // via the invite/provision Edge Function — [password] is NEVER persisted
  // in plaintext and is dropped from the DTO (plan §1/§2).
  @override
  final String? username;
  @override
  final String? password;
  // Compensation block.
  @override
  final double? previousPackage;
  @override
  final double? basicSalary;
  @override
  final String? remarks;
  // Present & Permanent Address blocks.
  @override
  final StaffAddress? presentAddress;
  @override
  final StaffAddress? permanentAddress;
  // Repeatable blocks: Qualification 1–3, Experience 1–3, Reference 1–3.
  final List<Qualification> _qualifications;
  // Repeatable blocks: Qualification 1–3, Experience 1–3, Reference 1–3.
  @override
  @JsonKey()
  List<Qualification> get qualifications {
    if (_qualifications is EqualUnmodifiableListView) return _qualifications;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_qualifications);
  }

  final List<Experience> _experiences;
  @override
  @JsonKey()
  List<Experience> get experiences {
    if (_experiences is EqualUnmodifiableListView) return _experiences;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_experiences);
  }

  final List<StaffReference> _references;
  @override
  @JsonKey()
  List<StaffReference> get references {
    if (_references is EqualUnmodifiableListView) return _references;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_references);
  }

  @override
  String toString() {
    return 'Staff(id: $id, schoolId: $schoolId, fullName: $fullName, post: $post, privilege: $privilege, status: $status, profileId: $profileId, email: $email, phone: $phone, gender: $gender, qualification: $qualification, experienceYears: $experienceYears, joiningDate: $joiningDate, idCardNumber: $idCardNumber, firstName: $firstName, lastName: $lastName, nocConfirmed: $nocConfirmed, teacherSubject: $teacherSubject, nationality: $nationality, maritalStatus: $maritalStatus, dateOfBirth: $dateOfBirth, comments: $comments, pictureUrl: $pictureUrl, schoolName: $schoolName, classTeacherOf: $classTeacherOf, username: $username, password: $password, previousPackage: $previousPackage, basicSalary: $basicSalary, remarks: $remarks, presentAddress: $presentAddress, permanentAddress: $permanentAddress, qualifications: $qualifications, experiences: $experiences, references: $references)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StaffImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.fullName, fullName) ||
                other.fullName == fullName) &&
            (identical(other.post, post) || other.post == post) &&
            (identical(other.privilege, privilege) ||
                other.privilege == privilege) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.gender, gender) || other.gender == gender) &&
            (identical(other.qualification, qualification) ||
                other.qualification == qualification) &&
            (identical(other.experienceYears, experienceYears) ||
                other.experienceYears == experienceYears) &&
            (identical(other.joiningDate, joiningDate) ||
                other.joiningDate == joiningDate) &&
            (identical(other.idCardNumber, idCardNumber) ||
                other.idCardNumber == idCardNumber) &&
            (identical(other.firstName, firstName) ||
                other.firstName == firstName) &&
            (identical(other.lastName, lastName) ||
                other.lastName == lastName) &&
            (identical(other.nocConfirmed, nocConfirmed) ||
                other.nocConfirmed == nocConfirmed) &&
            (identical(other.teacherSubject, teacherSubject) ||
                other.teacherSubject == teacherSubject) &&
            (identical(other.nationality, nationality) ||
                other.nationality == nationality) &&
            (identical(other.maritalStatus, maritalStatus) ||
                other.maritalStatus == maritalStatus) &&
            (identical(other.dateOfBirth, dateOfBirth) ||
                other.dateOfBirth == dateOfBirth) &&
            (identical(other.comments, comments) ||
                other.comments == comments) &&
            (identical(other.pictureUrl, pictureUrl) ||
                other.pictureUrl == pictureUrl) &&
            (identical(other.schoolName, schoolName) ||
                other.schoolName == schoolName) &&
            (identical(other.classTeacherOf, classTeacherOf) ||
                other.classTeacherOf == classTeacherOf) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.password, password) ||
                other.password == password) &&
            (identical(other.previousPackage, previousPackage) ||
                other.previousPackage == previousPackage) &&
            (identical(other.basicSalary, basicSalary) ||
                other.basicSalary == basicSalary) &&
            (identical(other.remarks, remarks) || other.remarks == remarks) &&
            (identical(other.presentAddress, presentAddress) ||
                other.presentAddress == presentAddress) &&
            (identical(other.permanentAddress, permanentAddress) ||
                other.permanentAddress == permanentAddress) &&
            const DeepCollectionEquality().equals(
              other._qualifications,
              _qualifications,
            ) &&
            const DeepCollectionEquality().equals(
              other._experiences,
              _experiences,
            ) &&
            const DeepCollectionEquality().equals(
              other._references,
              _references,
            ));
  }

  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    schoolId,
    fullName,
    post,
    privilege,
    status,
    profileId,
    email,
    phone,
    gender,
    qualification,
    experienceYears,
    joiningDate,
    idCardNumber,
    firstName,
    lastName,
    nocConfirmed,
    teacherSubject,
    nationality,
    maritalStatus,
    dateOfBirth,
    comments,
    pictureUrl,
    schoolName,
    classTeacherOf,
    username,
    password,
    previousPackage,
    basicSalary,
    remarks,
    presentAddress,
    permanentAddress,
    const DeepCollectionEquality().hash(_qualifications),
    const DeepCollectionEquality().hash(_experiences),
    const DeepCollectionEquality().hash(_references),
  ]);

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StaffImplCopyWith<_$StaffImpl> get copyWith =>
      __$$StaffImplCopyWithImpl<_$StaffImpl>(this, _$identity);
}

abstract class _Staff extends Staff {
  const factory _Staff({
    required final String id,
    required final String schoolId,
    required final String fullName,
    required final String post,
    final String privilege,
    final String status,
    final String? profileId,
    final String? email,
    final String? phone,
    final String? gender,
    final String? qualification,
    final int? experienceYears,
    final DateTime? joiningDate,
    final String? idCardNumber,
    final String? firstName,
    final String? lastName,
    final bool nocConfirmed,
    final String? teacherSubject,
    final String? nationality,
    final String? maritalStatus,
    final DateTime? dateOfBirth,
    final String? comments,
    final String? pictureUrl,
    final String? schoolName,
    final String? classTeacherOf,
    final String? username,
    final String? password,
    final double? previousPackage,
    final double? basicSalary,
    final String? remarks,
    final StaffAddress? presentAddress,
    final StaffAddress? permanentAddress,
    final List<Qualification> qualifications,
    final List<Experience> experiences,
    final List<StaffReference> references,
  }) = _$StaffImpl;
  const _Staff._() : super._();

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get fullName;
  @override
  String get post;
  @override
  String get privilege;
  @override
  String get status;
  @override
  String? get profileId;
  @override
  String? get email;
  @override
  String? get phone;
  @override
  String? get gender;
  @override
  String? get qualification;
  @override
  int? get experienceYears;
  @override
  DateTime? get joiningDate; // ---- Add New Teacher fields (audit §2) -----------------------------------
  // All optional so existing construction sites (DTO mapper, mocks) keep
  // compiling; these are the structural fields the reference "Add New Teacher"
  // form captures. NOTE: the reference site's plaintext login username/password
  // fields are deliberately NOT modelled here — login provisioning is an Edge
  // Function and credentials are hashed (plan §1, §2).
  @override
  String? get idCardNumber;
  @override
  String? get firstName;
  @override
  String? get lastName;

  /// "Staff registration is not allowed without NOC!" — required checkbox.
  @override
  bool get nocConfirmed;

  /// ~30-option Teacher Subject list; includes the CLASS TEACHER / ASSISTANT
  /// TEACHER pseudo-subjects (see [TeacherSubjectOptions]).
  @override
  String? get teacherSubject;
  @override
  String? get nationality;
  @override
  String? get maritalStatus;
  @override
  DateTime? get dateOfBirth;
  @override
  String? get comments;
  @override
  String? get pictureUrl;

  /// The school the staff member belongs to (display name for the detail
  /// view's "School" row). The tenant key is [schoolId]; this is the label.
  @override
  String? get schoolName;

  /// The class this staff member is class teacher of, if any (detail view's
  /// "Class Teacher" row). Distinct from the CLASS TEACHER pseudo-subject.
  @override
  String? get classTeacherOf; // ---- Site login (reference "Teacher Site Authentication Detail", audit §2)
  // Phase-1 MOCK ONLY: the reference site shows a plaintext username/password
  // on the detail screen, and the Edit form sets them. These live on the
  // in-memory entity purely for parity while on mock data. When the Supabase
  // backend lands, [username] moves to `profiles` and the password is hashed
  // via the invite/provision Edge Function — [password] is NEVER persisted
  // in plaintext and is dropped from the DTO (plan §1/§2).
  @override
  String? get username;
  @override
  String? get password; // Compensation block.
  @override
  double? get previousPackage;
  @override
  double? get basicSalary;
  @override
  String? get remarks; // Present & Permanent Address blocks.
  @override
  StaffAddress? get presentAddress;
  @override
  StaffAddress? get permanentAddress; // Repeatable blocks: Qualification 1–3, Experience 1–3, Reference 1–3.
  @override
  List<Qualification> get qualifications;
  @override
  List<Experience> get experiences;
  @override
  List<StaffReference> get references;

  /// Create a copy of Staff
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StaffImplCopyWith<_$StaffImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
