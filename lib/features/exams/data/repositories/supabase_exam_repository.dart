import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/exam.dart';
import '../../domain/repositories/exam_repository.dart';

class SupabaseExamRepository implements ExamRepository {
  SupabaseExamRepository(this._client);
  final SupabaseClient _client;

  Future<String> _getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  /// The curriculum a section belongs to: its own column when the deployment
  /// sets one, otherwise read from its name (ECE and 1–5 junior, 6–8 middle,
  /// 9–12 board) so the exam calendar works on the school's real sections.
  static String _curriculumOf(String? stored, String name) {
    // Only canonical values are trustworthy. The live import labelled every
    // section `Matric`, including 6–8 and 11–12, so treating every non-empty
    // value as a curriculum prevented Start Term from creating the real Board
    // exams for 9-A/9-B/10-A/10-B.
    final normalized = stored?.trim().toLowerCase();
    if (normalized == CurriculumType.junior ||
        normalized == CurriculumType.middle ||
        normalized == CurriculumType.board ||
        normalized == CurriculumType.cambridge) {
      return normalized!;
    }
    final key = name.toLowerCase();
    if (key.contains('ece')) return CurriculumType.junior;
    final grade = int.tryParse(
      RegExp(r'\d{1,2}').firstMatch(key)?.group(0) ?? '',
    );
    if (grade == null || grade <= 5) return CurriculumType.junior;
    if (grade <= 8) return CurriculumType.middle;
    return CurriculumType.board;
  }

  Exam _mapExam(Map<String, dynamic> r) {
    final subjectsList = r['subjects'] as List? ?? const [];
    return Exam(
      id: r['id'] as String,
      schoolId: r['school_id'] as String,
      curriculumType: r['curriculum_type'] as String,
      classId: r['class_id'] as String,
      className: r['class_name'] as String,
      termName: r['term_name'] as String,
      name: r['name'] as String,
      subjects: [
        for (final s in subjectsList)
          ExamSubject(
            subjectId: s['subjectId'] as String,
            subjectName: s['subjectName'] as String,
            maxMarks: (s['maxMarks'] as num).toDouble(),
          )
      ],
      locked: r['locked'] as bool? ?? false,
      // The live `exams` table has no exam-date column, so the row's creation
      // time is when the exam entered the calendar — enough to place it in a
      // month for the monthly performance report, and no migration needed.
      heldOn: r['created_at'] == null
          ? null
          : DateTime.tryParse(r['created_at'] as String),
      boardGroupId: r['board_group_id'] as String?,
      examType: r['exam_type'] as String?,
    );
  }

  @override
  Future<Either<Failure, List<Exam>>> fetchExams(String curriculumType) => guard(() async {
    final rows = await _client
        .from('exams')
        .select()
        // Older live rows use title case (for example `Cambridge`) while the
        // app stores canonical lowercase curriculum ids. A case-sensitive
        // equality filter hid real exams and made Promotion/Report Card look
        // empty even though startTerm correctly detected those same rows.
        .ilike('curriculum_type', curriculumType)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return rows.map(_mapExam).toList();
  });

  @override
  Future<Either<Failure, List<Exam>>> startTerm({
    required String curriculumType,
    required String termName,
  }) async {
    final result = await guard(() async {
      final schoolId = await _getSchoolId();
      // `sections` is the roster unit live. It is read UNFILTERED and each
      // section's curriculum is derived below: `curriculum_type` is not
      // populated on the deployed rows, so filtering on it matched nothing and
      // Start Term silently created no exams — which is why Marks Entry and
      // Results showed an empty Exam picker with no way to fill it.
      final sections = await _client
          .from('sections')
          // Read unfiltered: `curriculum_type` is empty on some deployed rows
          // and title-cased on others, so neither an eq nor an ilike filter
          // finds them all. _curriculumOf below copes with both.
          .select('id, name, curriculum_type')
          .isFilter('deleted_at', null);

      if (sections.isEmpty) {
        return const _TermCreationResult.noSections();
      }

      // The school's own subject catalogue, grouped by section. Term exams used
      // to be papered with a hardcoded subject list keyed on the class NAME, so
      // a live exam was created carrying subjects the school does not teach —
      // and every marks grid then asked for marks in them.
      final subjectRows = await _client
          .from('subjects')
          .select('id, name, class_id')
          .isFilter('deleted_at', null);
      final subjectsByClass = <String, List<Map<String, dynamic>>>{};
      for (final row in subjectRows) {
        final classId = row['class_id'] as String?;
        if (classId == null) continue;
        (subjectsByClass[classId] ??= []).add({
          'subjectId': '${row['id']}',
          'subjectName': (row['name'] as String?) ?? '',
          // `subjects` carries no per-subject total; 100 is the scale every
          // grade band in this app is expressed against.
          'maxMarks': 100.0,
        });
      }

      final created = <Exam>[];
      final withoutSubjects = <String>[];
      for (final sec in sections) {
        final classId = sec['id'] as String;
        final className = sec['name'] as String? ?? '—';
        if (_curriculumOf(sec['curriculum_type'] as String?, className) !=
            curriculumType) {
          continue;
        }

        final existing = await _client
            .from('exams')
            .select('id')
            .eq('class_id', classId)
            .eq('term_name', termName)
            .isFilter('deleted_at', null)
            .limit(1);

        if (existing.isNotEmpty) continue;

        // A class with no subjects on file gets no exam — an exam with an
        // invented subject list is worse than none, because marks then get
        // entered against subjects the class does not take.
        final subjectsJson = subjectsByClass[classId] ?? const [];
        if (subjectsJson.isEmpty) {
          withoutSubjects.add(className);
          continue;
        }

        final row = await _client.from('exams').insert({
          'school_id': schoolId,
          'curriculum_type': curriculumType,
          'class_id': classId,
          'class_name': className,
          'term_name': termName,
          'name': '$termName Examination',
          'subjects': subjectsJson,
          'locked': false,
        }).select().single();

        created.add(_mapExam(row));
      }
      return _TermCreationResult.created(created, withoutSubjects);
    });

    return result.fold(
      (failure) => Left(failure),
      (outcome) {
        if (outcome.noSections) {
          return Left(
            ValidationFailure(
              'No active ${curriculumType[0].toUpperCase()}${curriculumType.substring(1)} '
              'sections were found. Create a class and section first, or apply '
              'migration 0014 to backfill existing sections.',
            ),
          );
        }
        if (outcome.exams.isEmpty) {
          if (outcome.withoutSubjects.isNotEmpty) {
            return Left(
              ValidationFailure(
                'No exam was created: '
                '${outcome.withoutSubjects.join(', ')} '
                '${outcome.withoutSubjects.length == 1 ? 'has' : 'have'} no '
                'subjects on file. Add their subjects under Academics → '
                'Subjects, then start the term again.',
              ),
            );
          }
          return Left(
            ValidationFailure('Every class already has a $termName exam.'),
          );
        }
        return Right(outcome.exams);
      },
    );
  }

  @override
  Future<Either<Failure, Exam>> createExam({
    required String curriculumType,
    required String classId,
    required String className,
    required String termName,
    required String name,
    required List<ExamSubject> subjects,
    String? boardGroupId,
    String? examType,
  }) => guard(() async {
    final schoolId = await _getSchoolId();
    final row = await _client.from('exams').insert({
      'school_id': schoolId,
      'curriculum_type': curriculumType,
      'class_id': classId,
      'class_name': className,
      'term_name': termName,
      'name': name,
      'subjects': subjects.map((s) => {
        'subjectId': s.subjectId,
        'subjectName': s.subjectName,
        'maxMarks': s.maxMarks,
      }).toList(),
      'locked': false,
      'board_group_id': boardGroupId,
      'exam_type': examType,
    }).select().single();

    return _mapExam(row);
  });

  @override
  Future<Either<Failure, Exam?>> examForStudent(String studentId) => guard(() async {
    final studentRow = await _client
        .from('students')
        .select('section_id')
        .eq('id', studentId)
        .isFilter('deleted_at', null)
        .maybeSingle();

    if (studentRow == null || studentRow['section_id'] == null) {
      return null;
    }
    final classId = studentRow['section_id'] as String;

    final examRows = await _client
        .from('exams')
        .select()
        .eq('class_id', classId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false)
        .limit(1);

    if (examRows.isEmpty) return null;
    return _mapExam(examRows.first);
  });
}

/// Internal result only: an empty creation can mean either "already created"
/// or "there are no classes to create an exam for". The UI needs to tell
/// these two situations apart so an administrator can fix the real cause.
class _TermCreationResult {
  const _TermCreationResult.created(this.exams, this.withoutSubjects)
      : noSections = false;
  const _TermCreationResult.noSections()
      : exams = const [],
        withoutSubjects = const [],
        noSections = true;

  final List<Exam> exams;

  /// Classes skipped because the school has no subjects on file for them. Named
  /// back to the operator so the fix is actionable, rather than the exam being
  /// created with a made-up subject list.
  final List<String> withoutSubjects;
  final bool noSections;
}
