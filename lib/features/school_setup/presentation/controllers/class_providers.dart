import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../domain/entities/school_class.dart';
import '../../domain/repositories/class_repository.dart';

class LocalClassRepository implements ClassRepository {
  static const _key = 'school_setup.classes.v1';
  Future<List<SchoolClass>> _read() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>).map((item) {
      final m = Map<String, dynamic>.from(item as Map);
      return SchoolClass(
        id: m['id'] as String, sectionId: m['sectionId'] as String,
        name: m['name'] as String, studentCount: (m['studentCount'] as num?)?.toInt() ?? 0,
        sectionName: m['sectionName'] as String?, classType: m['classType'] as String?,
        teacherId: m['teacherId'] as String?, teacherName: m['teacherName'] as String?,
        totalWeekDays: (m['totalWeekDays'] as num?)?.toInt(),
        capacity: (m['capacity'] as num?)?.toInt(), description: m['description'] as String?,
        department: m['department'] as String?, status: m['status'] as String? ?? 'active',
        createdAt: DateTime.parse(m['createdAt'] as String), updatedAt: DateTime.parse(m['updatedAt'] as String),
      );
    }).toList();
  }
  Future<void> _write(List<SchoolClass> values) async {
    await (await SharedPreferences.getInstance()).setString(_key, jsonEncode([
      for (final c in values) {
        'id': c.id, 'sectionId': c.sectionId, 'name': c.name, 'studentCount': c.studentCount,
        'sectionName': c.sectionName, 'classType': c.classType, 'teacherId': c.teacherId,
        'teacherName': c.teacherName, 'totalWeekDays': c.totalWeekDays, 'capacity': c.capacity,
        'description': c.description, 'department': c.department, 'status': c.status,
        'createdAt': c.createdAt.toIso8601String(), 'updatedAt': c.updatedAt.toIso8601String(),
      },
    ]));
  }
  @override Future<List<SchoolClass>> getClasses() => _read();
  @override
  Future<void> addClass({required String name, required String sectionId, String? classType,
      String? teacherId, int? totalWeekDays, int? capacity, String? description, String? department}) async {
    final rows = await _read(); final now = DateTime.now();
    rows.add(SchoolClass(id: now.microsecondsSinceEpoch.toString(), name: name, sectionId: sectionId,
      classType: classType, teacherId: teacherId, totalWeekDays: totalWeekDays, capacity: capacity,
      description: description, department: department, createdAt: now, updatedAt: now));
    await _write(rows);
  }
  @override
  Future<void> updateClass({required String id, required String name, required String sectionId,
      String? classType, String? teacherId, int? totalWeekDays, int? capacity, String? description,
      String? department, String? status}) async {
    final rows = await _read(); final i = rows.indexWhere((c) => c.id == id); if (i < 0) return;
    rows[i] = rows[i].copyWith(name: name, sectionId: sectionId, classType: classType,
      teacherId: teacherId, totalWeekDays: totalWeekDays, capacity: capacity, description: description,
      department: department, status: status ?? rows[i].status, updatedAt: DateTime.now());
    await _write(rows);
  }
  @override Future<void> deleteClass(String id) async { final rows = await _read(); rows.removeWhere((c) => c.id == id); await _write(rows); }
}

final classRepositoryProvider = Provider<ClassRepository>((ref) => LocalClassRepository());
final classesProvider = FutureProvider<List<SchoolClass>>((ref) => ref.watch(classRepositoryProvider).getClasses());

/// The same staff source that powers the Teachers page; new teachers therefore
/// appear automatically in class forms.
final classTeachersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final result = await ref.watch(staffRepositoryProvider).fetchStaff();
  return result.fold((_) => const [], (staff) => [
    for (final s in staff.where((s) => s.isActive)) {'id': s.id, 'full_name': s.fullName},
  ]);
});
