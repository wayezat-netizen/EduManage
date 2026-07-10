import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../data/subjects_repository.dart';

class AddSubjectScreen extends StatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  State<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends State<AddSubjectScreen> {
  late final SubjectsRepository _repo =
      SubjectsRepository(Supabase.instance.client);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _teachers = [];
  String? _selectedClassId;
  String? _selectedTeacherId;
  String _status = 'active';
  bool _loadingOptions = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final classes = await _repo.fetchClasses();
    final teachers = await _repo.fetchTeachers();
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _teachers = teachers;
      _loadingOptions = false;
    });
  }

  String _classLabel(Map<String, dynamic> c) {
    final section = c['sections'] as Map<String, dynamic>?;
    final sectionName = section?['name'] as String?;
    return sectionName != null ? '${c['name']} ($sectionName)' : c['name'] as String;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a class')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _repo.insertSubject(
        classId: _selectedClassId!,
        name: _nameController.text.trim(),
        teacherId: _selectedTeacherId,
        status: _status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Subject added successfully')),
        );
        context.go('/admin/subjects');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add subject: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration(AppTokens t) {
    return InputDecoration(
      filled: true,
      fillColor: t.bg2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: t.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Scaffold(
      backgroundColor: t.bg2,
      appBar: AppBar(
        title: const Text('Add Subject'),
        backgroundColor: t.surface,
        foregroundColor: t.text,
        elevation: 0,
      ),
      body: _loadingOptions
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: t.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Class *',
                              style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedClassId,
                            decoration: _inputDecoration(t),
                            hint: const Text('Select class'),
                            items: _classes
                                .map((c) => DropdownMenuItem(
                                      value: c['id'] as String,
                                      child: Text(_classLabel(c)),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedClassId = v),
                            validator: (v) => v == null ? 'Required' : null,
                          ),
                          const SizedBox(height: 20),
                          Text('Subject Name *',
                              style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _nameController,
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Required' : null,
                            decoration: _inputDecoration(t),
                          ),
                          const SizedBox(height: 20),
                          Text('Teacher',
                              style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedTeacherId,
                            decoration: _inputDecoration(t),
                            hint: const Text('Select teacher (optional)'),
                            items: _teachers
                                .map((tch) => DropdownMenuItem(
                                      value: tch['id'] as String,
                                      child: Text(tch['full_name'] as String),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedTeacherId = v),
                          ),
                          const SizedBox(height: 20),
                          Text('Status',
                              style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _status,
                            decoration: _inputDecoration(t),
                            items: const [
                              DropdownMenuItem(value: 'active', child: Text('Active')),
                              DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                            ],
                            onChanged: (v) => setState(() => _status = v ?? 'active'),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: t.royal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: _saving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('SAVE SUBJECT',
                                      style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}