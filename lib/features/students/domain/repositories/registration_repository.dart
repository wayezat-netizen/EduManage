/// Repository interface for the admission pipeline (audit §B.2). Stage 1 is
/// [submitRegistration]; the queue actions ([approve]/[reject]/[reconsider]/
/// [reopen]) move a registration through its lifecycle. Approving is what
/// actually creates the [Student], so it takes the student repository.
library;

import '../entities/registration.dart';
import 'student_repository.dart';

class RegistrationInput {
  const RegistrationInput({
    required this.bFormCnic,
    required this.firstName,
    required this.lastName,
    this.nationality,
    this.gender,
    this.dateOfBirth,
    this.email,
    this.fatherName,
    this.fatherCnic,
    this.sectionId,
    this.classId,
    this.address,
    this.entryTestDate,
  });

  final String bFormCnic;
  final String firstName;
  final String lastName;
  final String? nationality;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? email;
  final String? fatherName;
  final String? fatherCnic;
  final String? sectionId;
  final String? classId;
  final String? address;
  final DateTime? entryTestDate;
}

abstract class RegistrationRepository {
  Future<List<Registration>> fetchRegistrations();

  Future<void> submitRegistration(RegistrationInput input);

  /// Approve a registration → creates the corresponding [Student] (status
  /// active) via [students] and marks the registration approved.
  Future<void> approve(String id, StudentRepository students);

  Future<void> reject(String id, {String? reason});

  Future<void> reconsider(String id);

  /// Re-Open a rejected registration → back to the pending queue (audit §B.2).
  Future<void> reopen(String id);
}
