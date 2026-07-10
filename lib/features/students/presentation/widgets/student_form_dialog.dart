import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';

class StudentFormDialog extends ConsumerStatefulWidget {
  const StudentFormDialog({super.key, this.existing});

  final Student? existing;

  @override
  ConsumerState<StudentFormDialog> createState() =>
      _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<StudentFormDialog> {
  late final _nameController =
      TextEditingController(text: widget.existing?.fullName ?? '');
  late final _rollController =
      TextEditingController(text: widget.existing?.rollNumber ?? '');
  late final _guardianNameController =
      TextEditingController(text: widget.existing?.guardianName ?? '');
  late final _guardianPhoneController =
      TextEditingController(text: widget.existing?.guardianPhone ?? '');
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
  void dispose() {
    _nameController.dispose();
    _rollController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    super.dispose();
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
                error: (_, __) => const Text('Could not load classes'),
                data: (classes) => DropdownButtonFormField<String>(
                  initialValue: _selectedClassId,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: classes
                      .map((c) => DropdownMenuItem(
                            value: c['id'] as String,
                            child: Text(c['name'] as String),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClassId = v),
                ),
              ),
              const SizedBox(height: 8),
              sectionsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Could not load sections'),
                data: (sections) => DropdownButtonFormField<String>(
                  initialValue: _selectedSectionId,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: sections
                      .map((s) => DropdownMenuItem(
                            value: s['id'] as String,
                            child: Text(s['name'] as String),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSectionId = v),
                ),
              ),
              TextField(
                controller: _guardianNameController,
                decoration: const InputDecoration(labelText: 'Guardian Name'),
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
                    DropdownMenuItem(value: 'left', child: Text('Left')),
                    DropdownMenuItem(value: 'graduated', child: Text('Graduated')),
                    DropdownMenuItem(value: 'expelled', child: Text('Expelled')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'active'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            final repo = ref.read(studentRepositoryProvider);
            if (isEditing) {
              await repo.updateStudent(
                id: widget.existing!.id,
                fullName: _nameController.text,
                rollNumber: _rollController.text,
                classId: _selectedClassId,
                sectionId: _selectedSectionId,
                guardianName: _guardianNameController.text,
                guardianPhone: _guardianPhoneController.text,
                status: _status,
              );
            } else {
              await repo.addStudent(
                fullName: _nameController.text,
                rollNumber: _rollController.text,
                classId: _selectedClassId,
                sectionId: _selectedSectionId,
                guardianName: _guardianNameController.text,
                guardianPhone: _guardianPhoneController.text,
              );
            }
            ref.invalidate(studentsProvider);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(isEditing ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}