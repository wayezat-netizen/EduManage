/// Phase-1 in-memory [TransferRepository]. Seeds one inbound (pending) and one
/// outbound transfer so both list views are demoable.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/student_transfer.dart';
import '../../../domain/repositories/student_repository.dart';
import '../../../domain/repositories/transfer_repository.dart';
import '../../persistence/student_json.dart';

List<StudentTransfer> _seed() => [
  StudentTransfer(
    id: 'trf-in-01',
    studentName: 'Zoya Kamal',
    direction: TransferDirection.inbound,
    branchName: 'City Campus',
    transferDate: DateTime(2026, 5, 10),
    className: 'Grade 7 - B',
    finalized: false,
  ),
  StudentTransfer(
    id: 'trf-out-01',
    studentId: 'std-05',
    studentName: 'Hamza Sheikh',
    direction: TransferDirection.outbound,
    branchName: 'North Campus',
    transferDate: DateTime(2026, 4, 2),
    className: 'Grade 8 - A',
  ),
];

class MockTransferRepository implements TransferRepository {
  MockTransferRepository()
    : _store = JsonBoxStore<StudentTransfer>(
        HiveBoxes.transfers,
        encode: transferToJson,
        decode: transferFromJson,
        idOf: (t) => t.id,
      ) {
    if (_store.isEmpty) {
      _transfers = _seed();
      _store.putAll(_transfers);
    } else {
      _transfers = _store.readAll();
    }
  }

  final JsonBoxStore<StudentTransfer> _store;
  late final List<StudentTransfer> _transfers;
  var _seq = 100;

  @override
  Future<List<StudentTransfer>> fetchTransfers() async =>
      List.unmodifiable(_transfers);

  @override
  Future<void> transferOut({
    required String studentId,
    required String studentName,
    String? className,
    required String branchName,
    required DateTime transferDate,
    String? notes,
  }) async {
    final t = StudentTransfer(
      id: 'trf-out-${++_seq}',
      studentId: studentId,
      studentName: studentName,
      direction: TransferDirection.outbound,
      branchName: branchName,
      transferDate: transferDate,
      className: className,
      notes: notes,
    );
    _transfers.add(t);
    await _store.put(t);
  }

  @override
  Future<void> addIncoming({
    required String studentName,
    required String branchName,
    required DateTime transferDate,
    String? className,
    String? notes,
  }) async {
    final t = StudentTransfer(
      id: 'trf-in-${++_seq}',
      studentName: studentName,
      direction: TransferDirection.inbound,
      branchName: branchName,
      transferDate: transferDate,
      className: className,
      notes: notes,
      finalized: false,
    );
    _transfers.add(t);
    await _store.put(t);
  }

  @override
  Future<void> finalizeIncoming(
    String transferId,
    StudentRepository students,
  ) async {
    final i = _transfers.indexWhere((t) => t.id == transferId);
    if (i == -1) return;
    final t = _transfers[i];
    final parts = t.studentName.split(' ');
    await students.addStudent(
      StudentInput(
        fullName: t.studentName,
        firstName: parts.first,
        lastName: parts.length > 1 ? parts.sublist(1).join(' ') : null,
        admissionDate: DateTime.now(),
      ),
    );
    _transfers[i] = t.copyWith(finalized: true);
    await _store.put(_transfers[i]);
  }
}
