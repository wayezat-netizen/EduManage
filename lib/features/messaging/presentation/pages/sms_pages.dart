/// SMS broadcast pages (audit §B.6): Send SMS to Student/Teacher/Staff and the
/// View SMS sent-log. One-way only — there is no inbox/reply (audit: no two-way
/// messaging anywhere).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/sms_message.dart';
import '../controllers/sms_providers.dart';

// Imports for student targets
import '../../../students/presentation/controllers/student_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/data/repositories/mock/mock_student_data.dart' show StudentStatus;

// Imports for teacher/staff targets
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../../teachers/domain/entities/staff.dart';
import '../../../../core/constants/app_constants.dart' show StaffStatus;
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart' as roster;

/// Helper provider to get normal teachers (those assigned to a class)
final _normalTeachersForClassProvider = FutureProvider.autoDispose
    .family<List<Staff>, String>((ref, classId) async {
  final staffList = await ref.watch(staffListControllerProvider.future);
  final List<Staff> matches = [];
  for (final s in staffList) {
    if (s.status == StaffStatus.active) {
      final assignments = await ref.watch(teacherAssignmentsProvider(s.id).future);
      if (assignments.any((a) => a.classId == classId)) {
        matches.add(s);
      }
    }
  }
  return matches;
});

class SendSmsPage extends ConsumerStatefulWidget {
  const SendSmsPage({super.key, required this.recipientGroup});

  final String recipientGroup;

  @override
  ConsumerState<SendSmsPage> createState() => _SendSmsPageState();
}

class _SendSmsPageState extends ConsumerState<SendSmsPage> {
  final _messageController = TextEditingController();
  final _searchController = TextEditingController();
  String? _category = SmsCategory.values.first; // Default category

  // Target modes:
  // Student: 'class' (Full Class), 'specific' (Specific Students)
  // Teacher: 'class_teacher' (Class Teacher), 'normal_teacher' (Normal Teacher), 'by_name' (Search by Name)
  // Staff: 'category' (By Staff Category), 'by_name' (Search by Name)
  late String _targetMode;

  // Selection states
  String? _selectedClassId;
  final Set<String> _selectedStudentIds = {};
  final Set<String> _selectedTeacherIds = {};
  final Set<String> _selectedStaffIds = {};
  String? _selectedStaffPost;

  @override
  void initState() {
    super.initState();
    _initTargetMode();
  }

  @override
  void didUpdateWidget(covariant SendSmsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipientGroup != widget.recipientGroup) {
      _initTargetMode();
      _resetSelection();
    }
  }

  void _initTargetMode() {
    if (widget.recipientGroup == SmsRecipient.student) {
      _targetMode = 'class';
    } else if (widget.recipientGroup == SmsRecipient.teacher) {
      _targetMode = 'class_teacher';
    } else {
      _targetMode = 'category';
    }
  }

  void _resetSelection() {
    _selectedClassId = null;
    _selectedStudentIds.clear();
    _selectedTeacherIds.clear();
    _selectedStaffIds.clear();
    _selectedStaffPost = null;
    _searchController.clear();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  bool get _isStudent => widget.recipientGroup == SmsRecipient.student;
  bool get _isTeacher => widget.recipientGroup == SmsRecipient.teacher;
  bool get _isStaff => widget.recipientGroup == SmsRecipient.staff;

  String _formatCategory(String? category) {
    if (category == null) return '—';
    final words = category.split(' ');
    return words.map((w) {
      if (w.isEmpty) return '';
      if (['SSC', 'HSSC'].contains(w.toUpperCase())) return w.toUpperCase();
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }

  /// The display name for a class id, resolved from the SAME list the class
  /// dropdown was built from ([classesListProvider]).
  ///
  /// It used to look the id up in the offline `seedClasses` with a bare
  /// `firstWhere`. Once the roster comes from the school database the dropdown
  /// offers Supabase `sections` ids, which are not in the seed — so choosing a
  /// class and pressing Send threw a StateError and the button did nothing.
  String _classNameFor(String? id) {
    if (id == null) return '';
    for (final c in ref.read(classesListProvider).valueOrNull ?? const []) {
      if (c['id'] == id) return (c['name'] as String?) ?? id;
    }
    for (final c in roster.seedClasses) {
      if (c.id == id) return c.name;
    }
    return id;
  }


  Future<void> _send() async {
    final messageText = _messageController.text.trim();
    if (messageText.isEmpty) {
      AppSnackbar.error(context, 'Please enter a message.');
      return;
    }

    if (_category == null) {
      AppSnackbar.error(context, 'Please select a message type.');
      return;
    }

    // Resolve targeting details
    int recipientCount = 0;
    String targetDescription = '';

    final students = ref.read(studentsProvider).valueOrNull ?? [];
    final staffList = ref.read(staffListControllerProvider).valueOrNull ?? [];

    if (_isStudent) {
      if (_selectedClassId == null) {
        AppSnackbar.error(context, 'Please select a target class.');
        return;
      }
      final className = _classNameFor(_selectedClassId);
      final classStudents = students.where((s) => s.classId == _selectedClassId && s.status == StudentStatus.active).toList();

      if (_targetMode == 'class') {
        recipientCount = classStudents.length;
        targetDescription = 'Full Class: $className';
      } else {
        if (_selectedStudentIds.isEmpty) {
          AppSnackbar.error(context, 'Please select at least one student.');
          return;
        }
        recipientCount = _selectedStudentIds.length;
        final selectedNames = classStudents
            .where((s) => _selectedStudentIds.contains(s.id))
            .map((s) => s.displayName)
            .toList();
        targetDescription = 'Class: $className | Student(s): ${selectedNames.join(', ')}';
      }
    } else if (_isTeacher) {
      if (_targetMode == 'class_teacher') {
        if (_selectedClassId == null) {
          AppSnackbar.error(context, 'Please select a class to find the Class Teacher.');
          return;
        }
        final className = _classNameFor(_selectedClassId);
        Staff? classTeacher;
        for (final s in staffList) {
          if (s.status == StaffStatus.active && s.classTeacherOf == className) {
            classTeacher = s;
            break;
          }
        }
        if (classTeacher == null) {
          AppSnackbar.error(context, 'No Class Teacher assigned to $className.');
          return;
        }
        recipientCount = 1;
        targetDescription = 'Class Teacher of $className: ${classTeacher.fullName}';
      } else if (_targetMode == 'normal_teacher') {
        if (_selectedClassId == null) {
          AppSnackbar.error(context, 'Please select a class.');
          return;
        }
        if (_selectedTeacherIds.isEmpty) {
          AppSnackbar.error(context, 'Please select at least one normal teacher.');
          return;
        }
        final className = _classNameFor(_selectedClassId);
        recipientCount = _selectedTeacherIds.length;
        final selectedNames = staffList
            .where((s) => _selectedTeacherIds.contains(s.id))
            .map((s) => s.fullName)
            .toList();
        targetDescription = 'Normal Teacher(s) of $className: ${selectedNames.join(', ')}';
      } else {
        if (_selectedTeacherIds.isEmpty) {
          AppSnackbar.error(context, 'Please select at least one teacher.');
          return;
        }
        recipientCount = _selectedTeacherIds.length;
        final selectedNames = staffList
            .where((s) => _selectedTeacherIds.contains(s.id))
            .map((s) => s.fullName)
            .toList();
        targetDescription = 'Teacher(s) by Name: ${selectedNames.join(', ')}';
      }
    } else if (_isStaff) {
      if (_targetMode == 'category') {
        if (_selectedStaffPost == null) {
          AppSnackbar.error(context, 'Please select a staff category.');
          return;
        }
        final categoryStaff = staffList.where((s) => s.status == StaffStatus.active && s.post.toUpperCase() == _selectedStaffPost!.toUpperCase()).toList();
        recipientCount = categoryStaff.length;
        targetDescription = 'Staff Category: $_selectedStaffPost';
      } else {
        if (_selectedStaffIds.isEmpty) {
          AppSnackbar.error(context, 'Please select at least one staff member.');
          return;
        }
        recipientCount = _selectedStaffIds.length;
        final selectedNames = staffList
            .where((s) => _selectedStaffIds.contains(s.id))
            .map((s) => s.fullName)
            .toList();
        targetDescription = 'Staff by Name: ${selectedNames.join(', ')}';
      }
    }

    if (recipientCount == 0) {
      AppSnackbar.error(context, 'No recipients selected or matching the target.');
      return;
    }

    // A send that throws must not fall through to the success message — the
    // failure would otherwise be invisible (an uncaught async error in a
    // button callback only reaches the console).
    try {
      await ref.read(smsControllerProvider.notifier).send(
            recipientGroup: widget.recipientGroup,
            category: _category,
            message: messageText,
            recipientCount: recipientCount,
            targetDescription: targetDescription,
          );
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Could not send the SMS: $e');
      return;
    }

    if (!mounted) return;
    _messageController.clear();
    _resetSelection();
    AppSnackbar.success(context, 'SMS sent successfully to $recipientCount recipient(s).');
  }

  Widget _buildTargetModeSelector() {
    final t = Theme.of(context).extension<AppTokens>()!;
    final List<(String, String)> options = switch (widget.recipientGroup) {
      SmsRecipient.student => [
          ('class', 'Full Class'),
          ('specific', 'Specific Students'),
        ],
      SmsRecipient.teacher => [
          ('class_teacher', 'Class Teacher'),
          ('normal_teacher', 'Normal Teacher'),
          ('by_name', 'Search by Name'),
        ],
      SmsRecipient.staff => [
          ('category', 'By Category'),
          ('by_name', 'Search by Name'),
        ],
      _ => [],
    };

    return Row(
      children: [
        for (final opt in options) ...[
          Expanded(
            child: InkWell(
              onTap: () => setState(() {
                _targetMode = opt.$1;
                _selectedStudentIds.clear();
                _selectedTeacherIds.clear();
                _selectedStaffIds.clear();
                _searchController.clear();
              }),
              borderRadius: BorderRadius.circular(t.radiusSm),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _targetMode == opt.$1 ? t.royal : Colors.transparent,
                  border: Border.all(
                    color: _targetMode == opt.$1 ? t.royal : t.border,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(t.radiusSm),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_targetMode == opt.$1) ...[
                      Icon(Icons.check_circle_rounded, color: t.white, size: 16),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      opt.$2,
                      style: TextStyle(
                        color: _targetMode == opt.$1 ? t.white : t.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _buildChecklist<E>({
    required List<E> items,
    required bool Function(E item) isSelected,
    required void Function(E item, bool checked) onSelectedChanged,
    required String Function(E item) titleOf,
    String Function(E item)? subtitleOf,
    required String title,
  }) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final filtered = items.where((item) {
      final query = _searchController.text.toLowerCase().trim();
      if (query.isEmpty) return true;
      final text = '${titleOf(item).toLowerCase()} ${subtitleOf?.call(item).toLowerCase() ?? ''}';
      return text.contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$title (${filtered.length} visible / ${items.length} total)',
              style: TextStyle(fontWeight: FontWeight.bold, color: t.text, fontSize: 13),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      for (final item in filtered) {
                        onSelectedChanged(item, true);
                      }
                    });
                  },
                  child: Text('Select All', style: TextStyle(color: t.royal, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      for (final item in filtered) {
                        onSelectedChanged(item, false);
                      }
                    });
                  },
                  child: Text('Clear All', style: TextStyle(color: t.red, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: _searchController,
          style: TextStyle(color: t.text, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search...',
            prefixIcon: Icon(Icons.search_rounded, size: 18, color: t.gray),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(t.radiusSm),
              borderSide: BorderSide(color: t.border),
            ),
          ),
          onChanged: (v) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Container(
          height: 200,
          decoration: BoxDecoration(
            border: Border.all(color: t.border),
            borderRadius: BorderRadius.circular(t.radiusSm),
            color: t.bg2,
          ),
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No items match search.',
                    style: TextStyle(color: t.gray, fontSize: 13),
                  ),
                )
              : ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: t.border),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final checked = isSelected(item);
                    return CheckboxListTile(
                      value: checked,
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => onSelectedChanged(item, v));
                        }
                      },
                      activeColor: t.royal,
                      title: Text(
                        titleOf(item),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: t.text,
                        ),
                      ),
                      subtitle: subtitleOf != null
                          ? Text(
                              subtitleOf(item),
                              style: TextStyle(fontSize: 11.5, color: t.gray),
                            )
                          : null,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStudentSelector(List<Student> allStudents, List<Map<String, dynamic>> classes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedClassId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Target Class',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final c in classes)
              DropdownMenuItem(
                value: c['id'] as String,
                child: Text(c['name'] as String),
              ),
          ],
          onChanged: (v) {
            setState(() {
              _selectedClassId = v;
              _selectedStudentIds.clear();
              _searchController.clear();
            });
          },
        ),
        if (_targetMode == 'specific' && _selectedClassId != null) ...[
          const SizedBox(height: 16),
          _buildChecklist<Student>(
            title: 'Select Students',
            items: allStudents
                .where((s) => s.classId == _selectedClassId && s.status == StudentStatus.active)
                .toList(),
            isSelected: (s) => _selectedStudentIds.contains(s.id),
            onSelectedChanged: (s, checked) {
              if (checked) {
                _selectedStudentIds.add(s.id);
              } else {
                _selectedStudentIds.remove(s.id);
              }
            },
            titleOf: (s) => s.displayName,
            subtitleOf: (s) => 'Roll No: ${s.rollNumber ?? '—'}',
          ),
        ],
      ],
    );
  }

  Widget _buildTeacherSelector(List<Staff> staffList, List<Map<String, dynamic>> classes) {
    final t = Theme.of(context).extension<AppTokens>()!;

    if (_targetMode == 'class_teacher') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedClassId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Class',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in classes)
                DropdownMenuItem(
                  value: c['id'] as String,
                  child: Text(c['name'] as String),
                ),
            ],
            onChanged: (v) => setState(() => _selectedClassId = v),
          ),
          if (_selectedClassId != null) ...[
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final className = _classNameFor(_selectedClassId);
                Staff? classTeacher;
                for (final s in staffList) {
                  if (s.status == StaffStatus.active && s.classTeacherOf == className) {
                    classTeacher = s;
                    break;
                  }
                }

                if (classTeacher == null) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t.amberLt.withValues(alpha: 0.2),
                      border: Border.all(color: t.amber),
                      borderRadius: BorderRadius.circular(t.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_rounded, color: t.goldDark, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No Class Teacher is currently assigned to $className.',
                            style: TextStyle(color: t.text, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Card(
                  color: t.bg2,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: t.green, width: 1.5),
                    borderRadius: BorderRadius.circular(t.radiusSm),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: t.greenLt.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.person_rounded, color: t.green, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                classTeacher.fullName,
                                style: TextStyle(fontWeight: FontWeight.bold, color: t.text, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${classTeacher.post} · Class Teacher of $className',
                                style: TextStyle(color: t.gray, fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Phone: ${classTeacher.phone ?? '—'} · Email: ${classTeacher.email ?? '—'}',
                                style: TextStyle(color: t.gray, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: t.green,
                            borderRadius: BorderRadius.circular(t.radiusSm),
                          ),
                          child: Text(
                            'TARGETED',
                            style: TextStyle(color: t.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      );
    } else if (_targetMode == 'normal_teacher') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedClassId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Class',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in classes)
                DropdownMenuItem(
                  value: c['id'] as String,
                  child: Text(c['name'] as String),
                ),
            ],
            onChanged: (v) {
              setState(() {
                _selectedClassId = v;
                _selectedTeacherIds.clear();
                _searchController.clear();
              });
            },
          ),
          if (_selectedClassId != null) ...[
            const SizedBox(height: 16),
            ref.watch(_normalTeachersForClassProvider(_selectedClassId!)).when(
                  data: (assignedTeachers) {
                    if (assignedTeachers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No normal teachers found with subject assignments to this class.',
                            style: TextStyle(color: t.gray, fontSize: 13, fontStyle: FontStyle.italic),
                          ),
                        ),
                      );
                    }
                    return _buildChecklist<Staff>(
                      title: 'Select Assigned Teachers',
                      items: assignedTeachers,
                      isSelected: (s) => _selectedTeacherIds.contains(s.id),
                      onSelectedChanged: (s, checked) {
                        if (checked) {
                          _selectedTeacherIds.add(s.id);
                        } else {
                          _selectedTeacherIds.remove(s.id);
                        }
                      },
                      titleOf: (s) => s.fullName,
                      subtitleOf: (s) => 'Subject: ${s.teacherSubject ?? '—'} · Phone: ${s.phone ?? '—'}',
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error loading teachers: $e', style: TextStyle(color: t.red)),
                ),
          ],
        ],
      );
    } else {
      // By Name - list all teachers
      final teachers = staffList
          .where((s) => s.status == StaffStatus.active && (s.post.toUpperCase() == 'TEACHER' || s.teacherSubject != null))
          .toList();
      return _buildChecklist<Staff>(
        title: 'Select Teachers',
        items: teachers,
        isSelected: (s) => _selectedTeacherIds.contains(s.id),
        onSelectedChanged: (s, checked) {
          if (checked) {
            _selectedTeacherIds.add(s.id);
          } else {
            _selectedTeacherIds.remove(s.id);
          }
        },
        titleOf: (s) => s.fullName,
        subtitleOf: (s) => 'Post: ${s.post} · Subject: ${s.teacherSubject ?? '—'}',
      );
    }
  }

  Widget _buildStaffSelector(List<Staff> staffList) {
    if (_targetMode == 'category') {
      final posts = staffList
          .where((s) => s.status == StaffStatus.active)
          .map((s) => s.post.toUpperCase())
          .toSet()
          .toList()
        ..sort();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedStaffPost,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Staff Category',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in posts)
                DropdownMenuItem(
                  value: p,
                  child: Text(p),
                ),
            ],
            onChanged: (v) => setState(() => _selectedStaffPost = v),
          ),
          if (_selectedStaffPost != null) ...[
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final categoryCount = staffList
                    .where((s) => s.status == StaffStatus.active && s.post.toUpperCase() == _selectedStaffPost!.toUpperCase())
                    .length;
                final t = Theme.of(context).extension<AppTokens>()!;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: t.royalLight.withValues(alpha: 0.1),
                    border: Border.all(color: t.royal.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(t.radiusSm),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_rounded, color: t.royal, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Total Recipients in "$_selectedStaffPost": $categoryCount staff member(s).',
                        style: TextStyle(fontWeight: FontWeight.bold, color: t.text, fontSize: 13),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      );
    } else {
      // By Name - list all active staff
      final staff = staffList.where((s) => s.status == StaffStatus.active).toList();
      return _buildChecklist<Staff>(
        title: 'Select Staff Members',
        items: staff,
        isSelected: (s) => _selectedStaffIds.contains(s.id),
        onSelectedChanged: (s, checked) {
          if (checked) {
            _selectedStaffIds.add(s.id);
          } else {
            _selectedStaffIds.remove(s.id);
          }
        },
        titleOf: (s) => s.fullName,
        subtitleOf: (s) => 'Post: ${s.post} · Phone: ${s.phone ?? '—'}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(classesListProvider);
    final studentsAsync = ref.watch(studentsProvider);
    final staffAsync = ref.watch(staffListControllerProvider);

    return PageScaffold(
      title: 'Send SMS to ${widget.recipientGroup}',
      subtitle: 'Compose a one-way broadcast text message.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '1. Select Message Type',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: t.royal,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Message Type (Category)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final c in SmsCategory.values)
                      DropdownMenuItem(
                        value: c,
                        child: Text(_formatCategory(c)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: 24),
                Text(
                  '2. Target Selection',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: t.royal,
                  ),
                ),
                const SizedBox(height: 10),
                _buildTargetModeSelector(),
                const SizedBox(height: 16),

                // Content of Target Selection
                classesAsync.when(
                  data: (classes) => studentsAsync.when(
                    data: (allStudents) => staffAsync.when(
                      data: (staffList) {
                        if (_isStudent) {
                          return _buildStudentSelector(allStudents, classes);
                        } else if (_isTeacher) {
                          return _buildTeacherSelector(staffList, classes);
                        } else {
                          return _buildStaffSelector(staffList);
                        }
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text('Error: $e', style: TextStyle(color: t.red)),
                    ),
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error: $e', style: TextStyle(color: t.red)),
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e', style: TextStyle(color: t.red)),
                ),

                const SizedBox(height: 24),
                Text(
                  '3. Broadcast Message',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: t.royal,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _messageController,
                  maxLines: 5,
                  maxLength: 160,
                  style: TextStyle(color: t.text),
                  decoration: const InputDecoration(
                    labelText: 'Compose Message',
                    hintText: 'Type your announcement here... (limit 160 chars)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: AppButton(
                    label: 'Send SMS',
                    icon: Icons.send_rounded,
                    onPressed: _send,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ViewSmsPage extends ConsumerStatefulWidget {
  const ViewSmsPage({super.key});

  @override
  ConsumerState<ViewSmsPage> createState() => _ViewSmsPageState();
}

class _ViewSmsPageState extends ConsumerState<ViewSmsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatCategory(String? category) {
    if (category == null) return '—';
    final words = category.split(' ');
    return words.map((w) {
      if (w.isEmpty) return '';
      if (['SSC', 'HSSC'].contains(w.toUpperCase())) return w.toUpperCase();
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final sentAsync = ref.watch(smsMessagesStreamProvider);
    final t = Theme.of(context).extension<AppTokens>()!;

    return PageScaffold(
      title: 'View SMS Log',
      subtitle: 'Sent-message history log and broadcast analytics.',
      child: AsyncView<List<SmsMessage>>(
        value: sentAsync,
        refresh: smsMessagesStreamProvider,
        emptyIcon: Icons.sms_rounded,
        emptyTitle: 'No SMS sent yet',
        builder: (list) {
          // Compute KPIs
          final now = DateTime.now();
          final startOfToday = DateTime(now.year, now.month, now.day);
          final startOf7DaysAgo = startOfToday.subtract(const Duration(days: 7));
          final startOf30DaysAgo = startOfToday.subtract(const Duration(days: 30));

          int todayCount = 0;
          int sevenDaysCount = 0;
          int thirtyDaysCount = 0;
          int allTimeCount = 0;

          for (final m in list) {
            final sentDate = m.sentAt;
            allTimeCount += m.recipientCount;
            if (sentDate.isAfter(startOfToday)) {
              todayCount += m.recipientCount;
            }
            if (sentDate.isAfter(startOf7DaysAgo)) {
              sevenDaysCount += m.recipientCount;
            }
            if (sentDate.isAfter(startOf30DaysAgo)) {
              thirtyDaysCount += m.recipientCount;
            }
          }

          // Build Sparkline for 7 days daily counts
          final dailyCounts = List<double>.generate(7, (index) {
            final date = startOfToday.subtract(Duration(days: 6 - index));
            final dayStart = DateTime(date.year, date.month, date.day);
            final dayEnd = dayStart.add(const Duration(days: 1));

            final count = list
                .where((m) => m.sentAt.isAfter(dayStart) && m.sentAt.isBefore(dayEnd))
                .fold<int>(0, (sum, m) => sum + m.recipientCount);
            return count.toDouble();
          });

          final maxVal = dailyCounts.reduce((a, b) => a > b ? a : b);
          final sparkPoints = maxVal > 0
              ? dailyCounts.map((v) => v / maxVal).toList()
              : List<double>.filled(7, 0.0);

          // Filtering
          final query = _searchController.text.toLowerCase().trim();
          final filteredRows = list.where((m) {
            if (query.isEmpty) return true;
            return m.message.toLowerCase().contains(query) ||
                m.recipientGroup.toLowerCase().contains(query) ||
                (m.category?.toLowerCase().contains(query) ?? false) ||
                (m.targetDescription?.toLowerCase().contains(query) ?? false);
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatCardGrid(
                maxColumns: 4,
                children: [
                  StatCard(
                    label: 'Today\'s Sent',
                    value: '$todayCount',
                    icon: Icons.today_rounded,
                    tint: t.royal,
                    caption: 'SMS delivered today',
                    sparkline: sparkPoints,
                  ),
                  StatCard(
                    label: 'Last 7 Days',
                    value: '$sevenDaysCount',
                    icon: Icons.date_range_rounded,
                    tint: t.violet,
                    caption: 'SMS sent in last week',
                  ),
                  StatCard(
                    label: 'Last 30 Days',
                    value: '$thirtyDaysCount',
                    icon: Icons.calendar_month_rounded,
                    tint: t.green,
                    caption: 'SMS sent in last month',
                  ),
                  StatCard(
                    label: 'All-Time Logs',
                    value: '$allTimeCount',
                    icon: Icons.analytics_rounded,
                    tint: t.amber,
                    caption: 'Total broadcast SMS count',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AppDataTable<SmsMessage>(
                rows: filteredRows,
                rowsPerPage: 10,
                initialSortColumn: 0,
                initialSortAscending: false,
                emptyTitle: 'No sent SMS match search filters',
                emptyMessage: 'Try adjusting your search criteria.',
                emptyIcon: Icons.search_off_rounded,
                header: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: TextStyle(color: t.text, fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'Search sent messages by text, target, group...',
                            prefixIcon: Icon(Icons.search_rounded, color: t.gray),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(t.radiusSm),
                            ),
                          ),
                          onChanged: (v) => setState(() {}),
                        ),
                      ),
                      if (query.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () {
                            setState(() => _searchController.clear());
                          },
                          icon: Icon(Icons.clear_rounded, color: t.red, size: 16),
                          label: Text('Reset', style: TextStyle(color: t.red)),
                        ),
                      ],
                    ],
                  ),
                ),
                columns: [
                  AppColumn(
                    label: 'Sent At',
                    sortBy: (m) => m.sentAt,
                    cell: (m) {
                      String pad(int v) => v.toString().padLeft(2, '0');
                      return Text(
                        '${m.sentAt.year}-${pad(m.sentAt.month)}-${pad(m.sentAt.day)} ${pad(m.sentAt.hour)}:${pad(m.sentAt.minute)}',
                        style: TextStyle(color: t.text, fontSize: 12.5, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                  AppColumn(
                    label: 'To Group',
                    sortBy: (m) => m.recipientGroup,
                    cell: (m) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: switch (m.recipientGroup) {
                          SmsRecipient.student => t.royalLight.withValues(alpha: 0.2),
                          SmsRecipient.teacher => t.greenLt.withValues(alpha: 0.2),
                          SmsRecipient.staff => t.amberLt.withValues(alpha: 0.2),
                          _ => t.grayLt,
                        },
                        borderRadius: BorderRadius.circular(t.radiusSm),
                      ),
                      child: Text(
                        m.recipientGroup,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: switch (m.recipientGroup) {
                            SmsRecipient.student => t.royal,
                            SmsRecipient.teacher => t.green,
                            SmsRecipient.staff => t.goldDark,
                            _ => t.text,
                          },
                        ),
                      ),
                    ),
                  ),
                  AppColumn(
                    label: 'Type / Category',
                    sortBy: (m) => m.category ?? '',
                    cell: (m) => Text(
                      _formatCategory(m.category),
                      style: TextStyle(fontSize: 12.5, color: t.text, fontWeight: FontWeight.w500),
                    ),
                  ),
                  AppColumn(
                    label: 'Target Scope / Description',
                    sortBy: (m) => m.targetDescription ?? '',
                    cell: (m) => ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 250),
                      child: Text(
                        m.targetDescription ?? '—',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                        style: TextStyle(fontSize: 12, color: t.text, fontWeight: FontWeight.w400),
                      ),
                    ),
                  ),
                  AppColumn(
                    label: 'Message',
                    cell: (m) => ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        m.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: t.text),
                      ),
                    ),
                  ),
                  AppColumn(
                    label: 'Recipients',
                    numeric: true,
                    sortBy: (m) => m.recipientCount,
                    cell: (m) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: t.bg2,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: t.border),
                      ),
                      child: Text(
                        '${m.recipientCount}',
                        style: TextStyle(
                          color: t.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
