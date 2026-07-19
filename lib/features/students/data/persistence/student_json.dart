/// Hand-written JSON mappers for the Students-module entities, used by the
/// Hive-backed repositories. Kept in the data layer so the domain entities stay
/// pure Dart (no codegen, no `part` files) — mirrors finance's DTO-mapper style.
library;

import '../../domain/entities/registration.dart';
import '../../domain/entities/student.dart';
import '../../domain/entities/student_transfer.dart';

String? _iso(DateTime? d) => d?.toIso8601String();
DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

// ── Student ──────────────────────────────────────────────────────────────────

Map<String, dynamic> studentToJson(Student s) => {
  'id': s.id,
  'fullName': s.fullName,
  'firstName': s.firstName,
  'lastName': s.lastName,
  'bFormCnic': s.bFormCnic,
  'nationality': s.nationality,
  'email': s.email,
  'gender': s.gender,
  'dateOfBirth': _iso(s.dateOfBirth),
  'rollNumber': s.rollNumber,
  'registrationNumber': s.registrationNumber,
  'classId': s.classId,
  'className': s.className,
  'sectionId': s.sectionId,
  'sectionName': s.sectionName,
  'admissionDate': _iso(s.admissionDate),
  'entryTestDate': _iso(s.entryTestDate),
  'entryTestResult': s.entryTestResult,
  'marksPercent': s.marksPercent,
  'hasScholarship': s.hasScholarship,
  'isHostelStudent': s.isHostelStudent,
  'fatherName': s.fatherName,
  'fatherCnic': s.fatherCnic,
  'fatherJob': s.fatherJob,
  'motherName': s.motherName,
  'motherJob': s.motherJob,
  'guardianPhone': s.guardianPhone,
  'address': s.address == null ? null : _addressToJson(s.address!),
  'username': s.username,
  'credentialSet': s.credentialSet,
  'status': s.status,
  'expulsionReason': s.expulsionReason,
  'freezeReason': s.freezeReason,
  'freezeDate': _iso(s.freezeDate),
  'graduationYear': s.graduationYear,
  'legacyHistoryNote': s.legacyHistoryNote,
};

Student studentFromJson(Map<String, dynamic> j) => Student(
  id: j['id'] as String,
  fullName: j['fullName'] as String,
  firstName: j['firstName'] as String?,
  lastName: j['lastName'] as String?,
  bFormCnic: j['bFormCnic'] as String?,
  nationality: j['nationality'] as String?,
  email: j['email'] as String?,
  gender: j['gender'] as String?,
  dateOfBirth: _date(j['dateOfBirth']),
  rollNumber: j['rollNumber'] as String?,
  registrationNumber: j['registrationNumber'] as String?,
  classId: j['classId'] as String?,
  className: j['className'] as String?,
  sectionId: j['sectionId'] as String?,
  sectionName: j['sectionName'] as String?,
  admissionDate: _date(j['admissionDate']),
  entryTestDate: _date(j['entryTestDate']),
  entryTestResult: j['entryTestResult'] as String?,
  marksPercent: (j['marksPercent'] as num?)?.toDouble(),
  hasScholarship: j['hasScholarship'] as bool? ?? false,
  isHostelStudent: j['isHostelStudent'] as bool? ?? false,
  fatherName: j['fatherName'] as String?,
  fatherCnic: j['fatherCnic'] as String?,
  fatherJob: j['fatherJob'] as String?,
  motherName: j['motherName'] as String?,
  motherJob: j['motherJob'] as String?,
  guardianPhone: j['guardianPhone'] as String?,
  address: j['address'] == null
      ? null
      : _addressFromJson(j['address'] as Map<String, dynamic>),
  username: j['username'] as String?,
  credentialSet: j['credentialSet'] as bool? ?? false,
  status: j['status'] as String,
  expulsionReason: j['expulsionReason'] as String?,
  freezeReason: j['freezeReason'] as String?,
  freezeDate: _date(j['freezeDate']),
  graduationYear: j['graduationYear'] as int?,
  legacyHistoryNote: j['legacyHistoryNote'] as String?,
);

Map<String, dynamic> _addressToJson(StudentAddress a) => {
  'line': a.line,
  'town': a.town,
  'city': a.city,
  'state': a.state,
  'postalCode': a.postalCode,
  'phone': a.phone,
  'mobile': a.mobile,
  'country': a.country,
};

StudentAddress _addressFromJson(Map<String, dynamic> j) => StudentAddress(
  line: j['line'] as String?,
  town: j['town'] as String?,
  city: j['city'] as String?,
  state: j['state'] as String?,
  postalCode: j['postalCode'] as String?,
  phone: j['phone'] as String?,
  mobile: j['mobile'] as String?,
  country: j['country'] as String?,
);

// ── Registration ─────────────────────────────────────────────────────────────

Map<String, dynamic> registrationToJson(Registration r) => {
  'id': r.id,
  'schoolId': r.schoolId,
  'bFormCnic': r.bFormCnic,
  'firstName': r.firstName,
  'lastName': r.lastName,
  'nationality': r.nationality,
  'gender': r.gender,
  'dateOfBirth': _iso(r.dateOfBirth),
  'email': r.email,
  'fatherName': r.fatherName,
  'fatherCnic': r.fatherCnic,
  'sectionId': r.sectionId,
  'sectionName': r.sectionName,
  'classId': r.classId,
  'className': r.className,
  'address': r.address,
  'entryTestDate': _iso(r.entryTestDate),
  'status': r.status,
  'rejectionReason': r.rejectionReason,
  'createdDate': _iso(r.createdDate),
};

Registration registrationFromJson(Map<String, dynamic> j) => Registration(
  id: j['id'] as String,
  schoolId: j['schoolId'] as String,
  bFormCnic: j['bFormCnic'] as String,
  firstName: j['firstName'] as String,
  lastName: j['lastName'] as String,
  nationality: j['nationality'] as String?,
  gender: j['gender'] as String?,
  dateOfBirth: _date(j['dateOfBirth']),
  email: j['email'] as String?,
  fatherName: j['fatherName'] as String?,
  fatherCnic: j['fatherCnic'] as String?,
  sectionId: j['sectionId'] as String?,
  sectionName: j['sectionName'] as String?,
  classId: j['classId'] as String?,
  className: j['className'] as String?,
  address: j['address'] as String?,
  entryTestDate: _date(j['entryTestDate']),
  status: j['status'] as String,
  rejectionReason: j['rejectionReason'] as String?,
  createdDate: _date(j['createdDate'])!,
);

// ── StudentTransfer ──────────────────────────────────────────────────────────

Map<String, dynamic> transferToJson(StudentTransfer t) => {
  'id': t.id,
  'studentId': t.studentId,
  'studentName': t.studentName,
  'direction': t.direction,
  'branchName': t.branchName,
  'transferDate': _iso(t.transferDate),
  'className': t.className,
  'notes': t.notes,
  'finalized': t.finalized,
};

StudentTransfer transferFromJson(Map<String, dynamic> j) => StudentTransfer(
  id: j['id'] as String,
  studentId: j['studentId'] as String?,
  studentName: j['studentName'] as String,
  direction: j['direction'] as String,
  branchName: j['branchName'] as String,
  transferDate: _date(j['transferDate'])!,
  className: j['className'] as String?,
  notes: j['notes'] as String?,
  finalized: j['finalized'] as bool? ?? true,
);
