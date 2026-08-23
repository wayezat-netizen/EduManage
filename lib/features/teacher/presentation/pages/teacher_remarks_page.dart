/// Monthly Teacher Remarks — one remark and one progress rating per student,
/// for the selected class and report period.
///
/// The entry form used to be hidden behind [AsyncView], which renders its
/// "Nothing here yet" empty state as soon as the list it is given is empty.
/// The list it was given was the *saved* remarks, so a class that had never
/// been written up showed an empty state and no way to write one — the exact
/// bug this screen was reported for. Saved remarks now only pre-fill the
/// fields; the roster decides which rows exist.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show CmrStudent, cmrClassRosterProvider;
import '../../domain/entities/teacher_remark.dart';
import '../controllers/teacher_remark_providers.dart';

class TeacherRemarksPage extends ConsumerStatefulWidget {
  const TeacherRemarksPage({super.key});

  @override
  ConsumerState<TeacherRemarksPage> createState() => _TeacherRemarksPageState();
}

class _TeacherRemarksPageState extends ConsumerState<TeacherRemarksPage> {
  String? _selectedClassId;
  String _selectedClassName = '';
  String _selectedPeriod = 'Term 1';
  bool _saving = false;

  /// Keyed by the roster's real student id — never a positional `std-0N`,
  /// which pinned every class's remarks onto the same four made-up ids.
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _progressMap = {};

  /// The class + period the controllers currently hold, so a change of either
  /// rebuilds them from that sheet instead of carrying text across.
  String? _loadedFor;

  final _periods = const [
    'Term 1',
    'Term 2',
    'August 2026',
    'September 2026',
    'October 2026',
  ];

  final _progressOptions = const [
    'Excellent',
    'Good',
    'Average',
    'Needs Improvement',
  ];

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    super.dispose();
  }

  /// Retires the current fields when the sheet changes.
  ///
  /// The old controllers are dropped from the map now but disposed after the
  /// frame: this runs during `build`, and the `TextFormField`s still holding
  /// them only let go on the rebuild that follows. Disposing them here would
  /// be a use-after-dispose the moment one of those fields notified.
  void _retireControllers() {
    final retired = _controllers.values.toList();
    _controllers.clear();
    _progressMap.clear();
    if (retired.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in retired) {
        controller.dispose();
      }
    });
  }

  /// Builds one field per student on the roster, pre-filled with whatever was
  /// saved for this class + period. A student with no saved remark starts
  /// blank — the teacher writes it, nothing is written for them.
  void _syncControllers(
    List<TeacherRemark> existingRemarks,
    List<CmrStudent> roster,
  ) {
    final signature = '$_selectedClassId|$_selectedPeriod';
    if (_loadedFor != signature) {
      _retireControllers();
      _loadedFor = signature;
    }
    final saved = {for (final r in existingRemarks) r.studentId: r};
    for (final student in roster) {
      _controllers.putIfAbsent(
        student.id,
        () => TextEditingController(text: saved[student.id]?.remarks ?? ''),
      );
      _progressMap.putIfAbsent(
        student.id,
        () => saved[student.id]?.academicProgress ?? 'Good',
      );
    }
  }

  Future<void> _saveAll(List<CmrStudent> roster) async {
    if (_saving) return;
    final classId = _selectedClassId;
    if (classId == null) return;

    // At least one student must have been written up — an empty form saves
    // nothing rather than storing a row of blanks per student.
    final allEmpty = _controllers.values.every((c) => c.text.trim().isEmpty);
    if (allEmpty) {
      AppSnackbar.warning(
        context,
        'Please write a remark for at least one student before saving.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final teacherName =
          ref.read(authControllerProvider).valueOrNull?.fullName.trim() ?? '';
      final remarksList = <TeacherRemark>[];
      for (final student in roster) {
        final text = _controllers[student.id]?.text.trim() ?? '';
        // Skip students the teacher has not written about this time.
        if (text.isEmpty) continue;
        remarksList.add(
          TeacherRemark(
            id: 'rem-${student.id}-$_selectedPeriod',
            studentId: student.id,
            studentName: student.name,
            classId: classId,
            className: _selectedClassName,
            periodName: _selectedPeriod,
            remarks: text,
            academicProgress: _progressMap[student.id] ?? 'Good',
            teacherName: teacherName.isEmpty ? null : teacherName,
            updatedAt: DateTime.now(),
          ),
        );
      }

      await ref.read(teacherRemarkRepositoryProvider).saveRemarks(remarksList);
      ref.invalidate(teacherRemarksForClassProvider);
      ref.invalidate(studentRemarkProvider);

      if (!mounted) return;
      AppSnackbar.success(
        context,
        'Teacher remarks saved for $_selectedClassName ($_selectedPeriod)',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Failed to save remarks: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(remarkClassOptionsProvider);
    final classes = classesAsync.valueOrNull ?? const <Map<String, dynamic>>[];

    // Settle on a class as soon as the (role-scoped) list arrives, so the form
    // is usable without a first tap. A stale id that is no longer on offer is
    // dropped — DropdownButtonFormField asserts on a value it has no item for.
    final classIds = {for (final c in classes) '${c['id']}'};
    if (_selectedClassId != null && !classIds.contains(_selectedClassId)) {
      _selectedClassId = null;
      _selectedClassName = '';
    }
    if (_selectedClassId == null && classes.isNotEmpty) {
      _selectedClassId = '${classes.first['id']}';
      _selectedClassName = '${classes.first['name']}';
    }

    final classId = _selectedClassId;
    final rosterAsync = classId == null
        ? const AsyncValue<List<CmrStudent>>.data([])
        : ref.watch(cmrClassRosterProvider(classId));
    final roster = rosterAsync.valueOrNull ?? const <CmrStudent>[];

    return PageScaffold(
      title: 'Monthly Teacher Remarks',
      subtitle: 'Enter monthly progress notes and remarks for students.',
      icon: Icons.rate_review_rounded,
      actions: [
        AppButton(
          onPressed: _saving || roster.isEmpty ? null : () => _saveAll(roster),
          icon: Icons.save_rounded,
          label: _saving ? 'Saving...' : 'Save Remarks',
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('class:$_selectedClassId:${classes.length}'),
                    initialValue: _selectedClassId,
                    decoration: InputDecoration(
                      labelText: 'Select Class',
                      isDense: true,
                      hintText: classesAsync.isLoading
                          ? 'Loading classes…'
                          : 'No classes available',
                    ),
                    items: [
                      for (final c in classes)
                        DropdownMenuItem(
                          value: '${c['id']}',
                          child: Text('${c['name']}'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _selectedClassId = v;
                        _selectedClassName = '${classes.firstWhere(
                          (c) => '${c['id']}' == v,
                          orElse: () => const {'name': ''},
                        )['name']}';
                      });
                    },
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedPeriod,
                    decoration: const InputDecoration(
                      labelText: 'Report Period / Term',
                      isDense: true,
                    ),
                    items: [
                      for (final p in _periods)
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedPeriod = v);
                    },
                  ),
                ),
                Chip(
                  avatar: const Icon(Icons.people_rounded, size: 16),
                  label: Text('${roster.length} Students'),
                  backgroundColor: t.bg,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _body(t, classesAsync, classes, rosterAsync, roster),
        ],
      ),
    );
  }

  Widget _body(
    AppTokens t,
    AsyncValue<List<Map<String, dynamic>>> classesAsync,
    List<Map<String, dynamic>> classes,
    AsyncValue<List<CmrStudent>> rosterAsync,
    List<CmrStudent> roster,
  ) {
    if (classesAsync.isLoading || rosterAsync.isLoading) {
      return const TableSkeleton();
    }
    if (classes.isEmpty) {
      return const EmptyState(
        icon: Icons.class_outlined,
        title: 'No classes assigned',
        message: 'You can only write remarks for classes you teach. Ask the '
            'school office to record your teaching assignments.',
      );
    }
    if (roster.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline_rounded,
        title: 'No students in this class',
        message: '$_selectedClassName has no students on its roster yet.',
      );
    }

    // The saved sheet only pre-fills the fields — it never decides whether the
    // form is shown. `valueOrNull` keeps the editor up while it loads, and an
    // unreadable sheet leaves blank fields rather than hiding the form.
    final existing = ref
            .watch(
              teacherRemarksForClassProvider((
                classId: _selectedClassId!,
                periodName: _selectedPeriod,
              )),
            )
            .valueOrNull ??
        const <TeacherRemark>[];
    _syncControllers(existing, roster);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.notes_rounded, color: t.royal, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Student Remarks — $_selectedClassName ($_selectedPeriod)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: roster.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) =>
                _studentRow(t, roster[index], index),
          ),
        ],
      ),
    );
  }

  Widget _studentRow(AppTokens t, CmrStudent student, int index) {
    final controller = _controllers[student.id]!;
    final currentProgress = _progressMap[student.id] ?? 'Good';

    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          student.name,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: t.text,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Roll #: ${student.rollNo.isEmpty ? index + 1 : student.rollNo}',
          style: TextStyle(fontSize: 12, color: t.gray),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 170,
          child: DropdownButtonFormField<String>(
            initialValue: currentProgress,
            // "Needs Improvement" is wider than the field; let it ellipsize
            // rather than paint an overflow stripe over the row.
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Progress Rating',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
            items: [
              for (final opt in _progressOptions)
                DropdownMenuItem(
                  value: opt,
                  child: Text(
                    opt,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() => _progressMap[student.id] = val);
              }
            },
          ),
        ),
      ],
    );

    final field = TextFormField(
      controller: controller,
      maxLines: 3,
      minLines: 2,
      decoration: InputDecoration(
        labelText: 'Teacher Remark / Feedback',
        hintText: 'Enter monthly progress notes for ${student.name}...',
        alignLabelWithHint: true,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusSm),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final avatar = CircleAvatar(
            radius: 18,
            backgroundColor: t.royal.withValues(alpha: 0.12),
            child: Text(
              student.name.isNotEmpty ? student.name[0] : 'S',
              style: TextStyle(fontWeight: FontWeight.bold, color: t.royal),
            ),
          );
          // Side by side needs room for a 170px dropdown plus a usable text
          // area; below that the remark field drops under the student.
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(width: 14),
                    Expanded(child: identity),
                  ],
                ),
                const SizedBox(height: 12),
                field,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              avatar,
              const SizedBox(width: 14),
              Expanded(flex: 2, child: identity),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: field),
            ],
          );
        },
      ),
    );
  }
}
