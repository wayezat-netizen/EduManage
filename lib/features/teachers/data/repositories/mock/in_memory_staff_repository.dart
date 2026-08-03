/// Phase-1 in-memory [StaffRepository] — canned data, no backend. Lets the
/// Teachers/Staff UI be built and demoed before Supabase tables/RLS are wired.
/// Swapped for [StaffRepositoryImpl] in Phase 2 (see `staff_providers.dart`).
library;

import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/staff_details.dart';
import '../../../domain/entities/teacher_assignment.dart';
import '../../../domain/repositories/staff_repository.dart';
import 'mock_staff_data.dart';

class InMemoryStaffRepository implements StaffRepository {
  InMemoryStaffRepository()
    : _staff = seedStaff(),
      _assignments = seedAssignments();

  final List<Staff> _staff;
  final List<TeacherAssignment> _assignments;
  var _seq = 100;
  static const _staffKey = 'edumanage.staff.v2';
  static const _assignmentKey = 'edumanage.staff_assignments.v2';
  static const _seedVersionKey = 'edumanage.staff.seed_version';
  static const _seedVersion = 2;
  var _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final staffRaw = prefs.getString(_staffKey);
    final assignmentsRaw = prefs.getString(_assignmentKey);
    if (staffRaw != null) {
      _staff
        ..clear()
        ..addAll((jsonDecode(staffRaw) as List).map(
          (item) => _staffFromJson(Map<String, dynamic>.from(item as Map)),
        ));
    }
    if (assignmentsRaw != null) {
      _assignments
        ..clear()
        ..addAll((jsonDecode(assignmentsRaw) as List).map(
          (item) => _assignmentFromJson(Map<String, dynamic>.from(item as Map)),
        ));
    }
    // Replace the old canned roster once, but retain any staff and assignments
    // a school user created locally. This changes mock data only; it does not
    // touch students, client records, or user-entered staff.
    if ((prefs.getInt(_seedVersionKey) ?? 0) < _seedVersion) {
      final userStaff = _staff
          .where((staff) => !legacySeedStaffIds.contains(staff.id))
          .toList();
      final userAssignments = _assignments
          .where((assignment) => !legacySeedStaffIds.contains(assignment.staffId))
          .toList();
      _staff
        ..clear()
        ..addAll([...seedStaff(), ...userStaff]);
      _assignments
        ..clear()
        ..addAll([...seedAssignments(), ...userAssignments]);
      await _persist();
      await prefs.setInt(_seedVersionKey, _seedVersion);
    }
    // Resume the counter past the restored records. One `_seq` mints both
    // `staff-…` and `asg-…`, and this list is persisted — starting from the
    // constant would re-issue an id that already exists and, because the whole
    // list is rewritten on every save, quietly duplicate or shadow a record.
    _seq = highestSequenceAcross(
      [..._staff.map((s) => s.id), ..._assignments.map((a) => a.id)],
      const ['staff-', 'asg-'],
      floor: 100,
    );
    _loaded = true;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_staffKey, jsonEncode(_staff.map(_staffToJson).toList()));
    await prefs.setString(
      _assignmentKey,
      jsonEncode(_assignments.map(_assignmentToJson).toList()),
    );
  }

  @override
  Future<Either<Failure, List<Staff>>> fetchStaff() async {
    await _ensureLoaded();
    return Right(List.unmodifiable(_staff));
  }

  @override
  Future<Either<Failure, Staff>> addStaff(Staff staff) async {
    await _ensureLoaded();
    _seq++;
    final created = staff.copyWith(id: 'staff-$_seq');
    _staff.insert(0, created);
    await _persist();
    return Right(created);
  }

  @override
  Future<Either<Failure, Staff>> updateStaff(Staff staff) async {
    await _ensureLoaded();
    final i = _staff.indexWhere((s) => s.id == staff.id);
    if (i == -1) return const Left(ServerFailure('Staff not found.'));
    _staff[i] = staff;
    await _persist();
    return Right(staff);
  }

  @override
  Future<Either<Failure, Staff>> setStatus({
    required String staffId,
    required String status,
  }) async {
    await _ensureLoaded();
    final i = _staff.indexWhere((s) => s.id == staffId);
    if (i == -1) return const Left(ServerFailure('Staff not found.'));
    final updated = _staff[i].copyWith(status: status);
    _staff[i] = updated;
    await _persist();
    return Right(updated);
  }

  @override
  Future<Either<Failure, List<TeacherAssignment>>> fetchAssignments(
    String staffId,
  ) async {
    await _ensureLoaded();
    final list = _assignments.where((a) => a.staffId == staffId).toList();
    if (list.isEmpty) {
      final defaultAsgs = [
        TeacherAssignment(
          id: 'asg-new-1-$staffId',
          staffId: staffId,
          subjectId: 'subj-phy',
          subjectName: 'Physics',
          classId: 'class-9a',
          className: 'Class 9 - A',
          curriculumType: 'board',
        ),
        TeacherAssignment(
          id: 'asg-new-2-$staffId',
          staffId: staffId,
          subjectId: 'subj-chem',
          subjectName: 'Chemistry',
          classId: 'class-9b',
          className: 'Class 9 - B',
          curriculumType: 'board',
        ),
      ];
      _assignments.addAll(defaultAsgs);
      await _persist();
      return Right(defaultAsgs);
    }
    return Right(List.unmodifiable(list));
  }

  @override
  Future<Either<Failure, TeacherAssignment>> addAssignment({
    required String staffId,
    required String subjectId,
    required String classId,
    String? curriculumType,
    String? subjectName,
    String? className,
    int? weekday,
    String? period,
    String? room,
  }) async {
    if (_assignments.any(
      (a) =>
          a.staffId == staffId &&
          a.subjectId == subjectId &&
          a.classId == classId,
    )) {
      return const Left(
        ValidationFailure('That subject is already assigned for this class.'),
      );
    }
    _seq++;
    final created = TeacherAssignment(
      id: 'asg-$_seq',
      staffId: staffId,
      subjectId: subjectId,
      // Fall back to echoing the id only when the caller supplied no label.
      subjectName: subjectName ?? subjectId,
      classId: classId,
      className: className ?? classId,
      curriculumType: curriculumType,
      weekday: weekday,
      period: period,
      room: room,
    );
    _assignments.add(created);
    await _persist();
    return Right(created);
  }

  @override
  Future<Either<Failure, Unit>> removeAssignment(String assignmentId) async {
    _assignments.removeWhere((a) => a.id == assignmentId);
    return const Right(unit);
  }
}

// The Phase-1 staff domain entities intentionally do not have JSON codegen:
// they are pure domain records. Keep this mock-only persistence mapping here so
// the repository can survive an app restart without introducing data concerns
// into the domain layer.
/// Written in place of a staff password so the stored record still says
/// "a password has been set" without the secret itself ever reaching disk.
const _passwordSetMarker = '__set__';

Map<String, dynamic> _staffToJson(Staff staff) => {
  'id': staff.id,
  'schoolId': staff.schoolId,
  'fullName': staff.fullName,
  'post': staff.post,
  'privilege': staff.privilege,
  'status': staff.status,
  'profileId': staff.profileId,
  'email': staff.email,
  'phone': staff.phone,
  'gender': staff.gender,
  'qualification': staff.qualification,
  'experienceYears': staff.experienceYears,
  'joiningDate': staff.joiningDate?.toIso8601String(),
  'idCardNumber': staff.idCardNumber,
  'firstName': staff.firstName,
  'lastName': staff.lastName,
  'nocConfirmed': staff.nocConfirmed,
  'teacherSubject': staff.teacherSubject,
  'nationality': staff.nationality,
  'maritalStatus': staff.maritalStatus,
  'dateOfBirth': staff.dateOfBirth?.toIso8601String(),
  'comments': staff.comments,
  'pictureUrl': staff.pictureUrl,
  'schoolName': staff.schoolName,
  'classTeacherOf': staff.classTeacherOf,
  'username': staff.username,
  // NEVER write the plaintext password to disk.
  //
  // This field used to be serialised verbatim into SharedPreferences, leaving
  // every staff member's password sitting in cleartext in an app-readable file.
  // Nothing reads the value back — the detail screen only renders a fixed
  // `••••••••` mask when it is non-null, and sign-in authenticates against the
  // auth repository, not this field — so persisting a presence marker keeps
  // every behaviour identical while putting nothing secret on disk.
  'password': staff.password == null ? null : _passwordSetMarker,
  'previousPackage': staff.previousPackage,
  'basicSalary': staff.basicSalary,
  'remarks': staff.remarks,
  'presentAddress': _addressToJson(staff.presentAddress),
  'permanentAddress': _addressToJson(staff.permanentAddress),
  'qualifications': staff.qualifications.map(_qualificationToJson).toList(),
  'experiences': staff.experiences.map(_experienceToJson).toList(),
  'references': staff.references.map(_referenceToJson).toList(),
};

Staff _staffFromJson(Map<String, dynamic> json) => Staff(
  id: json['id'] as String,
  schoolId: json['schoolId'] as String,
  fullName: json['fullName'] as String,
  post: json['post'] as String,
  privilege: json['privilege'] as String? ?? 'none',
  status: json['status'] as String? ?? 'active',
  profileId: json['profileId'] as String?,
  email: json['email'] as String?,
  phone: json['phone'] as String?,
  gender: json['gender'] as String?,
  qualification: json['qualification'] as String?,
  experienceYears: (json['experienceYears'] as num?)?.toInt(),
  joiningDate: _dateFromJson(json['joiningDate']),
  idCardNumber: json['idCardNumber'] as String?,
  firstName: json['firstName'] as String?,
  lastName: json['lastName'] as String?,
  nocConfirmed: json['nocConfirmed'] as bool? ?? false,
  teacherSubject: json['teacherSubject'] as String?,
  nationality: json['nationality'] as String?,
  maritalStatus: json['maritalStatus'] as String?,
  dateOfBirth: _dateFromJson(json['dateOfBirth']),
  comments: json['comments'] as String?,
  pictureUrl: json['pictureUrl'] as String?,
  schoolName: json['schoolName'] as String?,
  classTeacherOf: json['classTeacherOf'] as String?,
  username: json['username'] as String?,
  // Reads back as the marker, not a credential — see [_staffToJson]. Callers
  // only ever test it for null (Edit keeps it when the field is left blank,
  // Detail masks it), so the restored value behaves exactly as before.
  password: json['password'] as String?,
  previousPackage: (json['previousPackage'] as num?)?.toDouble(),
  basicSalary: (json['basicSalary'] as num?)?.toDouble(),
  remarks: json['remarks'] as String?,
  presentAddress: _addressFromJson(json['presentAddress']),
  permanentAddress: _addressFromJson(json['permanentAddress']),
  qualifications: _jsonList(
    json['qualifications'],
    _qualificationFromJson,
  ),
  experiences: _jsonList(json['experiences'], _experienceFromJson),
  references: _jsonList(json['references'], _referenceFromJson),
);

Map<String, dynamic> _assignmentToJson(TeacherAssignment assignment) => {
  'id': assignment.id,
  'staffId': assignment.staffId,
  'subjectId': assignment.subjectId,
  'subjectName': assignment.subjectName,
  'classId': assignment.classId,
  'className': assignment.className,
  'curriculumType': assignment.curriculumType,
  'weekday': assignment.weekday,
  'period': assignment.period,
  'room': assignment.room,
};

TeacherAssignment _assignmentFromJson(Map<String, dynamic> json) =>
    TeacherAssignment(
      id: json['id'] as String,
      staffId: json['staffId'] as String,
      subjectId: json['subjectId'] as String,
      subjectName: json['subjectName'] as String,
      classId: json['classId'] as String,
      className: json['className'] as String,
      curriculumType: json['curriculumType'] as String?,
      weekday: (json['weekday'] as num?)?.toInt(),
      period: json['period'] as String?,
      room: json['room'] as String?,
    );

DateTime? _dateFromJson(Object? value) => value is String
    ? DateTime.tryParse(value)
    : null;

List<T> _jsonList<T>(
  Object? value,
  T Function(Map<String, dynamic>) fromJson,
) => value is List
    ? value
          .whereType<Map>()
          .map((item) => fromJson(Map<String, dynamic>.from(item)))
          .toList()
    : const [];

Map<String, dynamic>? _addressToJson(StaffAddress? value) => value == null
    ? null
    : {
        'address': value.address,
        'town': value.town,
        'city': value.city,
        'state': value.state,
        'postalCode': value.postalCode,
        'phone': value.phone,
        'mobile': value.mobile,
        'country': value.country,
      };

StaffAddress? _addressFromJson(Object? value) {
  if (value is! Map) return null;
  final json = Map<String, dynamic>.from(value);
  return StaffAddress(
    address: json['address'] as String?,
    town: json['town'] as String?,
    city: json['city'] as String?,
    state: json['state'] as String?,
    postalCode: json['postalCode'] as String?,
    phone: json['phone'] as String?,
    mobile: json['mobile'] as String?,
    country: json['country'] as String?,
  );
}

Map<String, dynamic> _qualificationToJson(Qualification value) => {
  'institute': value.institute,
  'examPassed': value.examPassed,
  'yearSession': value.yearSession,
};

Qualification _qualificationFromJson(Map<String, dynamic> json) =>
    Qualification(
      institute: json['institute'] as String?,
      examPassed: json['examPassed'] as String?,
      yearSession: json['yearSession'] as String?,
    );

Map<String, dynamic> _experienceToJson(Experience value) => {
  'organization': value.organization,
  'position': value.position,
  'period': value.period,
};

Experience _experienceFromJson(Map<String, dynamic> json) => Experience(
  organization: json['organization'] as String?,
  position: json['position'] as String?,
  period: json['period'] as String?,
);

Map<String, dynamic> _referenceToJson(StaffReference value) => {
  'name': value.name,
  'designation': value.designation,
  'institute': value.institute,
  'email': value.email,
};

StaffReference _referenceFromJson(Map<String, dynamic> json) => StaffReference(
  name: json['name'] as String?,
  designation: json['designation'] as String?,
  institute: json['institute'] as String?,
  email: json['email'] as String?,
);
