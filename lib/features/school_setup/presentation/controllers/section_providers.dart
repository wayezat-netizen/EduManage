import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';
import '../../domain/repositories/supabase/supabase_section_repository.dart';

/// Offline-first School Setup storage. Kept as the fallback for whenever a
/// live Supabase client isn't reachable (see [sectionRepositoryProvider]).
class LocalSectionRepository implements SectionRepository {
  static const _key = 'school_setup.sections.v3_real_client_data_final';

  Future<List<Section>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final list = [
        Section(
          id: 'sec-girls-ece',
          name: 'Girls Campus- ECE',
          description: 'EarlyChildhood Education for GirlsCampus',
          groupType: 'junior',
          createdAt: DateTime.now(),
          classes: 3,
          students: 41,
        ),
        Section(
          id: 'sec-girls-primary',
          name: 'Girls Campus- Primary',
          description: 'Primary classes 1 to 5 for Girls Campus',
          groupType: 'junior',
          createdAt: DateTime.now(),
          classes: 5,
          students: 86,
        ),
        Section(
          id: 'sec-girls-middle',
          name: 'Girls Campus- Middle',
          description: 'Middle classes 6 to 8 for Girls Campus',
          groupType: 'middle',
          createdAt: DateTime.now(),
          classes: 3,
          students: 58,
        ),
        Section(
          id: 'sec-girls-ssc',
          name: 'Girls Campus- SSC',
          description: 'Secondary School classes 9 and 10 for Girls Campus',
          groupType: 'board',
          createdAt: DateTime.now(),
          classes: 4,
          students: 92,
        ),
        Section(
          id: 'sec-girls-hssc',
          name: 'Girls Campus- HSSC',
          description: 'Higher Secondary classes 11 and 12 for Girls Campus',
          groupType: 'cambridge',
          createdAt: DateTime.now(),
          classes: 2,
          students: 31,
        ),
        Section(
          id: 'sec-boys-middle-ssc',
          name: 'Boys Campus',
          description: 'Middle and Secondary classes 6 to 9for Boys Campus',
          groupType: 'middle',
          createdAt: DateTime.now(),
          classes: 4,
          students: 91,
        ),
      ];
      await _write(list);
      return list;
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return Section(
        id: map['id'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        vicePrincipalId: map['vicePrincipalId'] as String?,
        vicePrincipalName: map['vicePrincipalName'] as String?,
        groupType: map['groupType'] as String?,
        status: map['status'] as String? ?? 'active',
        students: (map['students'] as num?)?.toInt() ?? 0,
        classes: (map['classes'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
    }).toList();
  }

  Future<void> _write(List<Section> sections) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode([
        for (final s in sections)
          {
            'id': s.id, 'name': s.name, 'description': s.description,
            'vicePrincipalId': s.vicePrincipalId,
            'vicePrincipalName': s.vicePrincipalName, 'groupType': s.groupType,
            'status': s.status, 'students': s.students, 'classes': s.classes,
            'createdAt': s.createdAt.toIso8601String(),
          },
      ]),
    );
  }

  @override
  Future<List<Section>> getSections() => _read();

  @override
  Future<void> addSection({required String name, required String description,
      String? vicePrincipalId, String? vicePrincipalName, String? groupType,
      required DateTime createdAt}) async {
    final sections = await _read();
    sections.add(Section(
      id: DateTime.now().microsecondsSinceEpoch.toString(), name: name,
      description: description.isEmpty ? null : description,
      vicePrincipalId: vicePrincipalId, vicePrincipalName: vicePrincipalName,
      groupType: groupType, createdAt: createdAt,
    ));
    await _write(sections);
  }

  @override
  Future<void> updateSection({required String id, required String name,
      required String description, required String status, String? vicePrincipalId,
      String? vicePrincipalName, String? groupType, DateTime? createdAt}) async {
    final sections = await _read();
    final index = sections.indexWhere((s) => s.id == id);
    if (index < 0) return;
    final current = sections[index];
    sections[index] = current.copyWith(
      name: name, description: description.isEmpty ? null : description,
      status: status, vicePrincipalId: vicePrincipalId,
      vicePrincipalName: vicePrincipalName, groupType: groupType,
      createdAt: createdAt ?? current.createdAt,
    );
    await _write(sections);
  }
}

/// Same live/offline gate as [classRepositoryProvider] — Sections and Classes
/// must always agree on whether they're reading real school data or the
/// offline demo set, otherwise a real class's sectionId won't resolve to a
/// name on screen.
final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  if (AppConfig.isConfigured && supabaseIsReady) {
    return SupabaseSectionRepository(ref.watch(supabaseClientProvider));
  }
  return LocalSectionRepository();
});

final sectionsProvider = FutureProvider<List<Section>>(
  (ref) => ref.watch(sectionRepositoryProvider).getSections(),
);