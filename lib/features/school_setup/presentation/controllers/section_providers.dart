import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';

/// Offline-first School Setup storage. It survives app restarts until the
/// Supabase School Setup tables are connected in a later phase.
class LocalSectionRepository implements SectionRepository {
  static const _key = 'school_setup.sections.v1';

  Future<List<Section>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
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

final sectionRepositoryProvider = Provider<SectionRepository>((ref) => LocalSectionRepository());
final sectionsProvider = FutureProvider<List<Section>>(
  (ref) => ref.watch(sectionRepositoryProvider).getSections(),
);
