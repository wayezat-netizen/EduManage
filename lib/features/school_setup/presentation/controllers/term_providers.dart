/// Terms wiring.
///
/// Terms are school-wide reference data — the admin defines them, and Marks
/// Entry, the performance sheets and every report period read them back. They
/// belong in the `terms` table whenever the school database has it; the Hive
/// store below is the offline fallback.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/persistence/hive_boxes.dart';
import '../../../../core/persistence/json_box_store.dart';
import '../../data/repositories/supabase_term_repository.dart';
import '../../domain/entities/term.dart';
import '../../domain/repositories/term_repository.dart';

/// Offline [TermRepository], persisted in a Hive box.
///
/// It used to be a plain in-memory list pre-seeded with two invented terms
/// ("First Term (Mid Term 2026-27)" …), so every school saw terms nobody had
/// defined and lost the real ones on restart. It now starts empty and keeps
/// what the admin enters.
class MockTermRepository implements TermRepository {
  final _store = JsonBoxStore<Term>(
    HiveBoxes.terms,
    encode: _encode,
    decode: _decode,
    idOf: (t) => t.id,
  );

  static Map<String, dynamic> _encode(Term t) => {
    'id': t.id,
    'school_id': t.schoolId,
    'academic_year_id': t.academicYearId,
    'academic_year_name': t.academicYearName,
    'name': t.name,
    'start_date': t.startDate?.toIso8601String(),
    'end_date': t.endDate?.toIso8601String(),
    'created_at': t.createdAt.toIso8601String(),
  };

  static Term _decode(Map<String, dynamic> json) => Term(
    id: json['id'] as String,
    schoolId: json['school_id'] as String? ?? '',
    academicYearId: json['academic_year_id'] as String? ?? '',
    academicYearName: json['academic_year_name'] as String?,
    name: json['name'] as String? ?? '',
    startDate: json['start_date'] == null
        ? null
        : DateTime.tryParse(json['start_date'] as String),
    endDate: json['end_date'] == null
        ? null
        : DateTime.tryParse(json['end_date'] as String),
    createdAt:
        DateTime.tryParse('${json['created_at']}') ?? DateTime.now(),
  );

  @override
  Future<List<Term>> getTerms() async => _store.readAll();

  @override
  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _store.put(
      Term(
        id: 'term-${DateTime.now().microsecondsSinceEpoch}',
        schoolId: 'local-school-1',
        academicYearId: academicYearId,
        name: name,
        startDate: startDate,
        endDate: endDate,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateTerm({
    required String id,
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final existing = _store.readAll().where((t) => t.id == id).firstOrNull;
    if (existing == null) return;
    await _store.put(
      existing.copyWith(
        name: name,
        academicYearId: academicYearId,
        startDate: startDate,
        endDate: endDate,
      ),
    );
  }

  @override
  Future<void> deleteTerm(String id) async => _store.delete(id);
}

/// Picks the live `terms` table when it answers, and the Hive store otherwise —
/// the same remote-first rule the roster and CMR use.
class RemoteFirstTermRepository implements TermRepository {
  RemoteFirstTermRepository(this._remote, this._offline, {this.sessionKey});

  final SupabaseTermRepository _remote;
  final TermRepository _offline;
  final String? Function()? sessionKey;

  Future<TermRepository>? _resolved;
  String? _resolvedFor;

  Future<TermRepository> _source() {
    final key = sessionKey?.call();
    if (_resolved == null || key != _resolvedFor) {
      _resolvedFor = key;
      _resolved = _resolve();
    }
    return _resolved!;
  }

  Future<TermRepository> _resolve() async {
    if ((sessionKey?.call() ?? '').isEmpty) return _offline;
    try {
      await _remote.ensureAvailable();
      return _remote;
    } catch (_) {
      return _offline;
    }
  }

  @override
  Future<List<Term>> getTerms() async => (await _source()).getTerms();

  @override
  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async => (await _source()).addTerm(
    name: name,
    academicYearId: academicYearId,
    startDate: startDate,
    endDate: endDate,
  );

  @override
  Future<void> updateTerm({
    required String id,
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async => (await _source()).updateTerm(
    id: id,
    name: name,
    academicYearId: academicYearId,
    startDate: startDate,
    endDate: endDate,
  );

  @override
  Future<void> deleteTerm(String id) async => (await _source()).deleteTerm(id);
}

final termRepositoryProvider = Provider<TermRepository>((ref) {
  final offline = MockTermRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  return RemoteFirstTermRepository(
    SupabaseTermRepository(client),
    offline,
    sessionKey: () => client.auth.currentUser?.id,
  );
});

final termsProvider = FutureProvider.autoDispose<List<Term>>((ref) async {
  return ref.watch(termRepositoryProvider).getTerms();
});
