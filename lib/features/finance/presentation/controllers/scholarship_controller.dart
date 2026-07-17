/// Controller for the Scholarship award screen and the Scholarships Given
/// approval queue — both watch this one list.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/scholarship.dart';
import 'finance_providers.dart';

class ScholarshipController extends AsyncNotifier<List<Scholarship>> {
  @override
  Future<List<Scholarship>> build() async {
    final result = await ref
        .watch(scholarshipRepositoryProvider)
        .fetchScholarships();
    return result.getOrElse((failure) => throw failure);
  }

  Future<void> award(Scholarship scholarship) async {
    await ref.read(scholarshipRepositoryProvider).award(scholarship);
    await _reload();
  }

  Future<void> updateStatus(String id, String status) async {
    await ref.read(scholarshipRepositoryProvider).updateStatus(id, status);
    await _reload();
  }

  Future<void> _reload() async {
    state = const AsyncLoading();
    final result = await ref
        .read(scholarshipRepositoryProvider)
        .fetchScholarships();
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }
}

final scholarshipControllerProvider =
    AsyncNotifierProvider<ScholarshipController, List<Scholarship>>(
      ScholarshipController.new,
    );
