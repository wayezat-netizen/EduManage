import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme_controller.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';
import 'student_detail_page.dart';

class StudentsPage extends ConsumerStatefulWidget {
  const StudentsPage({super.key});

  @override
  ConsumerState<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends ConsumerState<StudentsPage> {
  String _searchQuery = '';
  String? _selectedClass;
  String? _selectedStatus;

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Jul 29, 2026';
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${months[dt.month - 1]} ${dt.day}, ${dt.year}";
  }

  Widget _buildAvatar(String name) {
    final initials = name.trim().split(RegExp(r'\s+'))
        .map((s) => s.isNotEmpty ? s[0].toUpperCase() : '')
        .join();
    final displayInitials = initials.length > 2 ? initials.substring(0, 2) : initials;
    
    final colors = [
      const Color(0xFFF97316), // Orange
      const Color(0xFF3B82F6), // Blue
      const Color(0xFFEAB308), // Yellow
      const Color(0xFF8B5CF6), // Purple
      const Color(0xFFEC4899), // Pink
      const Color(0xFF10B981), // Green
    ];
    final color = colors[name.hashCode.abs() % colors.length];
    
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Text(
        displayInitials,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsProvider);
    final refUi = ref.watch(referenceUiProvider);
    final classesAsync = ref.watch(classesListProvider);

    if (refUi) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              studentsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (students) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Students',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${students.length} enrolled students',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF5F59F7), Color(0xFF7C3AED)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF5F59F7).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => _showStudentDialog(context, ref),
                        icon: const Icon(Icons.add, color: Colors.white, size: 18),
                        label: const Text(
                          'Add Student',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // White Card Wrapper
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter toolbar
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          // Search field
                          Expanded(
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: TextField(
                                onChanged: (v) => setState(() => _searchQuery = v),
                                decoration: const InputDecoration(
                                  hintText: 'Search students...',
                                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
                                  prefixIcon: Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Class filter dropdown
                          classesAsync.when(
                            loading: () => const SizedBox(width: 140, height: 42),
                            error: (_, _) => const SizedBox(width: 140, height: 42),
                            data: (classes) => Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: _selectedClass,
                                  hint: const Text('All Classes', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                                  items: [
                                    const DropdownMenuItem(value: null, child: Text('All Classes', style: TextStyle(fontSize: 13))),
                                    ...classes.map((c) => DropdownMenuItem(
                                      value: c['name'] as String,
                                      child: Text(c['name'] as String, style: const TextStyle(fontSize: 13)),
                                    )),
                                  ],
                                  onChanged: (v) => setState(() => _selectedClass = v),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Status filter dropdown
                          Container(
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _selectedStatus,
                                hint: const Text('All Statuses', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                                items: const [
                                  DropdownMenuItem(value: null, child: Text('All Statuses', style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(value: 'active', child: Text('Active', style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(value: 'inactive', child: Text('Inactive', style: TextStyle(fontSize: 13))),
                                ],
                                onChanged: (v) => setState(() => _selectedStatus = v),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Table
                    studentsAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Center(child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text('Error: $e'),
                      )),
                      data: (students) {
                        final filtered = students.where((s) {
                          final nameMatch = s.fullName.toLowerCase().contains(_searchQuery.toLowerCase());
                          final emailMatch = (s.email ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
                          final classMatch = _selectedClass == null || s.className == _selectedClass;
                          final statusMatch = _selectedStatus == null || s.status == _selectedStatus;
                          return (nameMatch || emailMatch) && classMatch && statusMatch;
                        }).toList();

                        if (filtered.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(child: Text('No matching students found.', style: TextStyle(color: Colors.grey))),
                          );
                        }

                        return Theme(
                          data: Theme.of(context).copyWith(
                            dividerTheme: const DividerThemeData(color: Color(0xFFF1F5F9)),
                          ),
                          child: DataTable(
                            headingRowColor: const WidgetStatePropertyAll(Color(0xFFFAFAFA)),
                            horizontalMargin: 24,
                            columns: const [
                              DataColumn(label: Text('STUDENT', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                              DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                              DataColumn(label: Text('CLASS', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                              DataColumn(label: Text('STATUS', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                              DataColumn(label: Text('ENROLLED', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                              DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 11))),
                            ],
                            rows: filtered.map((s) {
                              return DataRow(
                                cells: [
                                  // Student (Avatar + Name + Email)
                                  DataCell(
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _buildAvatar(s.fullName),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                s.fullName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF0F172A),
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                s.email ?? '${s.fullName.toLowerCase().replaceAll(' ', '')}@email.com',
                                                style: const TextStyle(
                                                  color: Color(0xFF94A3B8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // ID
                                  DataCell(Text(
                                    s.rollNumber ?? '-',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  )),
                                  // Class
                                  DataCell(Text(
                                    s.className ?? '-',
                                    style: const TextStyle(
                                      color: Color(0xFF334155),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )),
                                  // Status
                                  DataCell(_StatusChip(status: s.status)),
                                  // Enrolled
                                  DataCell(Text(
                                    _formatDate(s.admissionDate),
                                    style: const TextStyle(color: Color(0xFF64748B)),
                                  )),
                                  // Actions
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF94A3B8)),
                                          onPressed: () => _showStudentDialog(
                                            context,
                                            ref,
                                            existing: s,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: Color(0xFFFDA4AF),
                                          ),
                                          onPressed: () =>
                                              _confirmDelete(context, ref, s),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Default Layout
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Students',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Manage student records',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showStudentDialog(context, ref),
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Add Student'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: studentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (students) {
                  if (students.isEmpty) {
                    return const Center(child: Text('No students yet.'));
                  }
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Name')),
                          DataColumn(label: Text('Roll #')),
                          DataColumn(label: Text('Class')),
                          DataColumn(label: Text('Section')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: students.map((s) {
                          return DataRow(
                            cells: [
                              DataCell(
                                InkWell(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          StudentDetailPage(student: s),
                                    ),
                                  ),
                                  child: Text(
                                    s.fullName,
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text(s.rollNumber ?? '-')),
                              DataCell(Text(s.className ?? '-')),
                              DataCell(Text(s.sectionName ?? '-')),
                              DataCell(_StatusChip(status: s.status)),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 18),
                                      onPressed: () => _showStudentDialog(
                                        context,
                                        ref,
                                        existing: s,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        size: 18,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          _confirmDelete(context, ref, s),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Student s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Remove ${s.fullName}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await ref.read(studentRepositoryProvider).deleteStudent(s.id);
              ref.invalidate(studentsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showStudentDialog(
    BuildContext context,
    WidgetRef ref, {
    Student? existing,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _StudentFormDialog(existing: existing),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = status == 'active' ? const Color(0xFF10B981) : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentFormDialog extends ConsumerStatefulWidget {
  const _StudentFormDialog({this.existing});
  final Student? existing;

  @override
  ConsumerState<_StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<_StudentFormDialog> {
  late final _nameController = TextEditingController(
    text: widget.existing?.fullName ?? '',
  );
  late final _rollController = TextEditingController(
    text: widget.existing?.rollNumber ?? '',
  );
  late final _fatherNameController = TextEditingController(
    text: widget.existing?.fatherName ?? '',
  );
  late final _guardianPhoneController = TextEditingController(
    text: widget.existing?.guardianPhone ?? '',
  );
  String? _selectedClassId;
  String? _selectedSectionId;
  String _status = 'active';

  @override
  void initState() {
    super.initState();
    _selectedClassId = widget.existing?.classId;
    _selectedSectionId = widget.existing?.sectionId;
    _status = widget.existing?.status ?? 'active';
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesListProvider);
    final sectionsAsync = ref.watch(sectionsListProvider);
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Student' : 'Add Student'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              TextField(
                controller: _rollController,
                decoration: const InputDecoration(labelText: 'Roll Number'),
              ),
              const SizedBox(height: 8),
              classesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load classes'),
                data: (classes) => DropdownButtonFormField<String>(
                  initialValue: _selectedClassId,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: classes
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['id'] as String,
                          child: Text(c['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClassId = v),
                ),
              ),
              const SizedBox(height: 8),
              sectionsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load sections'),
                data: (sections) => DropdownButtonFormField<String>(
                  initialValue: _selectedSectionId,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: sections
                      .map(
                        (s) => DropdownMenuItem(
                          value: s['id'] as String,
                          child: Text(s['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSectionId = v),
                ),
              ),
              TextField(
                controller: _fatherNameController,
                decoration: const InputDecoration(labelText: 'Father Name'),
              ),
              TextField(
                controller: _guardianPhoneController,
                decoration: const InputDecoration(labelText: 'Guardian Phone'),
              ),
              if (isEditing) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'expelled',
                      child: Text('Expelled'),
                    ),
                    DropdownMenuItem(value: 'frozen', child: Text('Frozen')),
                    DropdownMenuItem(
                      value: 'graduated',
                      child: Text('Graduated'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'active'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final repo = ref.read(studentRepositoryProvider);
            final input = StudentInput(
              fullName: _nameController.text,
              rollNumber: _rollController.text,
              classId: _selectedClassId,
              sectionId: _selectedSectionId,
              fatherName: _fatherNameController.text,
              guardianPhone: _guardianPhoneController.text,
            );
            if (widget.existing != null) {
              await repo.updateStudent(
                id: widget.existing!.id,
                input: input,
                status: _status,
              );
            } else {
              await repo.addStudent(input);
            }
            ref.invalidate(studentsProvider);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(widget.existing != null ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}
