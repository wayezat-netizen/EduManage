/// The syllabus half of [JuniorEnrichmentRepository] against Supabase: the PDF
/// itself goes to the `documents` storage bucket, and `syllabus_documents`
/// holds the reference so it can be found and opened again.
///
/// Everything else on the interface (merit points, extra classes) has no live
/// table, so it is delegated to the offline implementation rather than failing.
library;

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/enrichment.dart';
import '../../domain/repositories/exam_extras_repositories.dart';
import 'mock/in_memory_exam_extras.dart';

class SupabaseSyllabusRepository implements JuniorEnrichmentRepository {
  SupabaseSyllabusRepository(this._client, this._offline);

  final SupabaseClient _client;
  final InMemoryJuniorEnrichmentRepository _offline;

  static const _table = 'syllabus_documents';

  /// Whether the live `syllabus_documents` table is actually reachable,
  /// resolved once per instance.
  ///
  /// The table ships in `0014_syllabus_documents.sql` but is **not deployed**
  /// on the live project, so every read threw `PGRST205` and the Syllabus
  /// screen rendered "Could not load" behind an Add button that could only
  /// fail as well. A missing table is a deployment state, not a user-facing
  /// error: the module falls back to the same offline store it already uses
  /// for merit points and extra classes, exactly like the `RemoteFirst*`
  /// repositories elsewhere. Deploy the migration and the live path takes over
  /// again with no code change.
  bool? _tableIsLive;

  Future<bool> _live() async {
    final known = _tableIsLive;
    if (known != null) return known;
    try {
      await _client.from(_table).select('id').limit(1);
      return _tableIsLive = true;
    } on PostgrestException catch (e) {
      // PGRST205: unknown table in the schema cache. 42P01: undefined_table.
      if (e.code == 'PGRST205' || e.code == '42P01') {
        return _tableIsLive = false;
      }
      rethrow;
    }
  }

  Future<String> _schoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Please sign in again.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('Your profile has no school.');
    return rows.first['school_id'] as String;
  }

  SyllabusDocument _toEntity(Map<String, dynamic> r) => SyllabusDocument(
    id: r['id'] as String,
    classId: r['class_id'] as String? ?? '',
    className: r['class_name'] as String? ?? '—',
    title: r['title'] as String? ?? r['file_name'] as String? ?? 'Syllabus',
    subjectName: r['subject_name'] as String?,
    fileName: r['file_name'] as String?,
    filePath: r['file_path'] as String?,
    uploadDate:
        DateTime.tryParse(r['uploaded_at'] as String? ?? '') ?? DateTime.now(),
  );

  @override
  Future<List<SyllabusDocument>> fetchSyllabus() async {
    if (!await _live()) return _offline.fetchSyllabus();
    final rows = await _client
        .from(_table)
        .select()
        .isFilter('deleted_at', null)
        .order('uploaded_at', ascending: false);
    return rows.map(_toEntity).toList();
  }

  @override
  Future<void> addSyllabus({
    required String classId,
    required String className,
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    if (fileBytes.isEmpty) {
      throw StateError('The selected file is empty.');
    }
    if (!await _live()) {
      return _offline.addSyllabus(
        classId: classId,
        className: className,
        fileName: fileName,
        fileBytes: fileBytes,
      );
    }
    final schoolId = await _schoolId();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path =
        '$schoolId/syllabus/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _client.storage
        .from(StorageBuckets.documents)
        .uploadBinary(
          path,
          fileBytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'application/pdf',
          ),
        );
    await _client.from(_table).insert({
      'school_id': schoolId,
      // A seeded (offline) class id is not a sections uuid, so it is not
      // written as one — the class NAME is what the sheet is filed under.
      'class_id': ?_uuidOrNull(classId),
      'class_name': className,
      'title': fileName,
      'file_name': fileName,
      'file_path': path,
    });
  }

  @override
  Future<Uint8List> readSyllabus(SyllabusDocument doc) async {
    if (!await _live()) return _offline.readSyllabus(doc);
    final path = doc.filePath;
    if (path == null || path.isEmpty) {
      throw StateError('This entry has no uploaded file.');
    }
    return _client.storage.from(StorageBuckets.documents).download(path);
  }

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  static String? _uuidOrNull(String value) =>
      _uuid.hasMatch(value.toLowerCase()) ? value : null;

  // ── No live tables for these yet — the offline log stands in. ──────────────
  @override
  Future<List<MeritPoint>> fetchPoints() => _offline.fetchPoints();

  @override
  Future<void> addPoint({
    required String studentId,
    required String studentName,
    required String category,
    required int points,
    DateTime? date,
  }) => _offline.addPoint(
    studentId: studentId,
    studentName: studentName,
    category: category,
    points: points,
    date: date,
  );

  @override
  Future<List<ExtraClassSession>> fetchExtraClasses() =>
      _offline.fetchExtraClasses();

  @override
  Future<void> addExtraClass({
    required String teacherName,
    required String subject,
    required String classId,
    required String className,
    required DateTime date,
    required String topic,
    String? studentName,
    double? extraHours,
  }) => _offline.addExtraClass(
    teacherName: teacherName,
    subject: subject,
    classId: classId,
    className: className,
    date: date,
    topic: topic,
    studentName: studentName,
    extraHours: extraHours,
  );
}
