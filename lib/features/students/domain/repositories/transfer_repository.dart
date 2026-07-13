/// Repository interface for student branch transfers (audit §B.2).
library;

import '../entities/student_transfer.dart';
import 'student_repository.dart';

abstract class TransferRepository {
  Future<List<StudentTransfer>> fetchTransfers();

  /// Transfer a current student OUT to another branch (read-only record).
  Future<void> transferOut({
    required String studentId,
    required String studentName,
    String? className,
    required String branchName,
    required DateTime transferDate,
    String? notes,
  });

  /// Record an incoming transfer (pending until finalised).
  Future<void> addIncoming({
    required String studentName,
    required String branchName,
    required DateTime transferDate,
    String? className,
    String? notes,
  });

  /// Finalise an incoming transfer — the "Add" action creates the [Student].
  Future<void> finalizeIncoming(String transferId, StudentRepository students);
}
