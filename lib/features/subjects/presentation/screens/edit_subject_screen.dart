import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../data/subject_model.dart';
import '../../data/subjects_repository.dart';

class EditSubjectScreen extends StatefulWidget {
  const EditSubjectScreen({super.key, required this.subjectId, this.initial});

  final String subjectId;
  final SubjectModel? initial;

  @override
  State<EditSubjectScreen> createState() => _EditSubjectScreenState();
}

class _EditSubjectScreenState extends State<EditSubjectScreen> {
  late final SubjectsRepository _repo =
      SubjectsRepository(Supabase.instance.client);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  late Future<SubjectModel> _subjectFuture;
  List<Map<String, dynamic>> _teachers = [];
  String? _selectedTeacherId;
  String _status = 'active';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _subjectFuture = widget.initial != null
        ? Future.value(widget.initial)
        : _repo.fetchSubjectById(widget.subjectId);
    _repo.fetchTeachers().then((t) => setState(() => _teachers = t));
  }

  void _hydrate(SubjectModel s) {
    if (_nameController.text.isEmpty) _nameController.text = s.name;
    _selectedTeacherId ??= s.teacherId;
    _status = s.status;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _repo.updateSubject(
        id: widget.subjectId,
        name: _nameController.text.trim(),
        teacherId: _selectedTeacherId,
        status: _status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Subject updated successfully')),
        );
        context.go('/subjects');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Scaffold(
      backgroundColor: t.bg2,
      appBar: AppBar(
        title: const Text('Edit Subject'),
        backgroundColor: t.surface,
        foregroundColor: t.text,
        elevation: 0,
      ),
      body: FutureBuilder<SubjectModel>(
        future: _subjectFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Text('Failed to load subject: ${snapshot.error}',
                  style: TextStyle(color: t.text)),
            );
          }
          final subject = snapshot.data!;
          _hydrate(subject);

          return Center(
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
                        _ReadOnlyField(label: 'Class', value: subject.className, t: t),
                        const SizedBox(height: 14),
                        _ReadOnlyField(label: 'Section', value: subject.sectionName, t: t),
                        const SizedBox(height: 22),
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
                          items: _teachers
                              .map((tch) => DropdownMenuItem(
                                    value: tch['id'] as String,
                                 child: Text((tch['full_name'] as String?) ?? '—'),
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
                                : const Text('UPDATE',
                                    style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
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
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value, required this.t});

  final String label;
  final String value;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(color: t.text, fontSize: 14),
        children: [
          TextSpan(text: '$label  ', style: const TextStyle(fontWeight: FontWeight.w800)),
          TextSpan(text: value),
        ],
      ),
    );
  }
}