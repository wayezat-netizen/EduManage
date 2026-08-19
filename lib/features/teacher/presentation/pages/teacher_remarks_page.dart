import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart' as roster;
import '../../domain/entities/teacher_remark.dart';
import '../controllers/teacher_remark_providers.dart';

class TeacherRemarksPage extends ConsumerStatefulWidget {
  const TeacherRemarksPage({super.key});

  @override
  ConsumerState<TeacherRemarksPage> createState() => _TeacherRemarksPageState();
}

class _TeacherRemarksPageState extends ConsumerState<TeacherRemarksPage> {
  String _selectedClassId = roster.seedClasses.first.id;
  String _selectedPeriod = 'Term 1';
  bool _saving = false;

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _progressMap = {};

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
    super.dispose();
  }

  // Field ab KHALI shuru hoti hai — teacher khud likhe ga, koi default text
  // nahi bharta. Agar pehle se saved remark maujood hai to sirf wohi dikhega.
  void _syncControllers(List<TeacherRemark> existingRemarks, List<String> studentNames) {
    final existingMap = {for (final r in existingRemarks) r.studentId: r};

    for (int i = 0; i < studentNames.length; i++) {
      final sId = 'std-0${i + 1}';
      final existing = existingMap[sId];

      if (!_controllers.containsKey(sId)) {
        _controllers[sId] = TextEditingController(
          text: existing?.remarks ?? '',
        );
      }
      if (!_progressMap.containsKey(sId)) {
        _progressMap[sId] = existing?.academicProgress ?? 'Good';
      }
    }
  }

  Future<void> _saveAll() async {
    // Validation: kam az kam ek student ke liye remark likha hona chahiye —
    // khali form save nahi hoga, teacher se pehle likhwaya jaega.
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
      final cls = roster.seedClasses.firstWhere((c) => c.id == _selectedClassId);
      final rosterMap = roster.seedRosters();
      final classRoster = rosterMap[_selectedClassId] ?? [];
      final studentNames = classRoster.map((r) => r.studentName).toList();
      if (studentNames.isEmpty) {
        studentNames.addAll(['Aamir Khan', 'Bisma Malik', 'Chaudhry Bilal', 'Daniya Riaz']);
      }

      final remarksList = <TeacherRemark>[];
      for (int i = 0; i < studentNames.length; i++) {
        final sId = 'std-0${i + 1}';
        final sName = studentNames[i];
        final text = _controllers[sId]?.text.trim() ?? '';
        final progress = _progressMap[sId] ?? 'Good';

        // Khali remark wale student ko is dafa save mein skip karo — sirf
        // jinke liye teacher ne kuch likha hai wohi save hon.
        if (text.isEmpty) continue;

        remarksList.add(
          TeacherRemark(
            id: 'rem-$sId-$_selectedPeriod',
            studentId: sId,
            studentName: sName,
            classId: _selectedClassId,
            className: cls.name,
            periodName: _selectedPeriod,
            remarks: text,
            academicProgress: progress,
            teacherName: 'Class Teacher',
            updatedAt: DateTime.now(),
          ),
        );
      }

      await ref.read(teacherRemarkRepositoryProvider).saveRemarks(remarksList);
      ref.invalidate(teacherRemarksForClassProvider);

      if (!mounted) return;
      AppSnackbar.success(context, 'Teacher remarks saved for ${cls.name} ($_selectedPeriod)');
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
    final cls = roster.seedClasses.firstWhere((c) => c.id == _selectedClassId);

    final remarksAsync = ref.watch(
      teacherRemarksForClassProvider((
        classId: _selectedClassId,
        periodName: _selectedPeriod,
      )),
    );

    final rosterMap = roster.seedRosters();
    final classRoster = rosterMap[_selectedClassId] ?? [];
    var studentNames = classRoster.map((r) => r.studentName).toList();
    if (studentNames.isEmpty) {
      studentNames = ['Aamir Khan', 'Bisma Malik', 'Chaudhry Bilal', 'Daniya Riaz'];
    }

    return PageScaffold(
      title: 'Monthly Teacher Remarks',
      subtitle: 'Enter monthly progress notes and remarks for students.',
      icon: Icons.rate_review_rounded,
      actions: [
        AppButton(
          onPressed: _saving ? null : _saveAll,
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
                    initialValue: _selectedClassId,
                    decoration: const InputDecoration(
                      labelText: 'Select Class',
                      isDense: true,
                    ),
                    items: [
                      for (final c in roster.seedClasses)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedClassId = v;
                          _controllers.clear();
                          _progressMap.clear();
                        });
                      }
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
                        DropdownMenuItem(
                          value: p,
                          child: Text(p),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedPeriod = v;
                          _controllers.clear();
                          _progressMap.clear();
                        });
                      }
                    },
                  ),
                ),
                Chip(
                  avatar: const Icon(Icons.people_rounded, size: 16),
                  label: Text('${studentNames.length} Students'),
                  backgroundColor: t.bg,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          AsyncView<List<TeacherRemark>>(
            value: remarksAsync,
            refresh: teacherRemarksForClassProvider((
              classId: _selectedClassId,
              periodName: _selectedPeriod,
            )),
            builder: (existingRemarks) {
              _syncControllers(existingRemarks, studentNames);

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
                          Text(
                            'Student Remarks — ${cls.name} ($_selectedPeriod)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: studentNames.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final sId = 'std-0${index + 1}';
                        final sName = studentNames[index];
                        final controller = _controllers[sId]!;
                        final currentProgress = _progressMap[sId] ?? 'Good';

                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: t.royal.withValues(alpha: 0.12),
                                child: Text(
                                  sName.isNotEmpty ? sName[0] : 'S',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: t.royal,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: t.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Roll #: ${index + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: t.gray,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: 170,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: currentProgress,
                                        decoration: const InputDecoration(
                                          labelText: 'Progress Rating',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        ),
                                        items: [
                                          for (final opt in _progressOptions)
                                            DropdownMenuItem(
                                              value: opt,
                                              child: Text(opt, style: const TextStyle(fontSize: 13)),
                                            ),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() {
                                              _progressMap[sId] = val;
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 4,
                                child: TextFormField(
                                  controller: controller,
                                  maxLines: 3,
                                  minLines: 2,
                                  decoration: InputDecoration(
                                    labelText: 'Teacher Remark / Feedback',
                                    hintText: 'Enter monthly progress notes for $sName...',
                                    alignLabelWithHint: true,
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(t.radiusSm),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
