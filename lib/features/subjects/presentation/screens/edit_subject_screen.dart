import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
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
  late final SubjectsRepository _repo = SubjectsRepository(
    Supabase.instance.client,
  );
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  late Future<SubjectModel> _subjectFuture;
  List<Map<String, dynamic>> _teachers = [];
  String? _selectedTeacherId;
  String _status = 'active';
  bool _saving = false;
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    _subjectFuture = widget.initial != null
        ? Future.value(widget.initial)
        : _repo.fetchSubjectById(widget.subjectId);
    _loadTeachers();
  }

  Future<void> _loadTeachers() async {
    final teachers = await _repo.fetchTeachers();
    if (mounted) setState(() => _teachers = teachers);
  }

  void _hydrate(SubjectModel subject) {
    if (_hydrated) return;
    _nameController.text = subject.name;
    _selectedTeacherId = subject.teacherId;
    _status = subject.status;
    _hydrated = true;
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
        AppSnackbar.success(context, 'Subject updated successfully');
        context.go('/subjects');
      }
    } catch (error) {
      if (mounted) AppSnackbar.error(context, 'Update failed: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg2,
      body: FutureBuilder<SubjectModel>(
        future: _subjectFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError || !snapshot.hasData)
            return Center(
              child: Text(
                'Failed to load subject: ${snapshot.error}',
                style: TextStyle(color: t.text),
              ),
            );

          final subject = snapshot.data!;
          _hydrate(subject);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PageHeader(t: t, onBack: () => context.go('/subjects')),
                    const SizedBox(height: 24),
                    _SubjectContext(subject: subject, t: t),
                    const SizedBox(height: 20),
                    _FormCard(
                      formKey: _formKey,
                      nameController: _nameController,
                      teachers: _teachers,
                      selectedTeacherId: _selectedTeacherId,
                      status: _status,
                      t: t,
                      onTeacherChanged: (value) =>
                          setState(() => _selectedTeacherId = value),
                      onStatusChanged: (value) =>
                          setState(() => _status = value ?? 'active'),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => context.go('/subjects'),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined, size: 18),
                          label: Text(_saving ? 'Saving...' : 'Save Changes'),
                          style: FilledButton.styleFrom(
                            backgroundColor: t.royal,
                            foregroundColor: t.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.t, required this.onBack});
  final AppTokens t;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.outlined(
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_rounded),
        style: IconButton.styleFrom(
          foregroundColor: t.text,
          side: BorderSide(color: t.border),
        ),
      ),
      const SizedBox(width: 14),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Edit Subject',
            style: TextStyle(
              color: t.text,
              fontWeight: FontWeight.w700,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Update the subject details, teacher assignment and availability.',
            style: TextStyle(color: t.gray, fontSize: 14),
          ),
        ],
      ),
    ],
  );
}

class _SubjectContext extends StatelessWidget {
  const _SubjectContext({required this.subject, required this.t});
  final SubjectModel subject;
  final AppTokens t;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: t.surface,
      borderRadius: BorderRadius.circular(t.radius),
      border: Border.all(color: t.border),
      boxShadow: t.shadow,
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: t.blueLt,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.menu_book_outlined, color: t.royal),
        ),
        const SizedBox(width: 14),
        _ContextItem(label: 'Class', value: subject.className, t: t),
        Container(
          height: 38,
          width: 1,
          color: t.border,
          margin: const EdgeInsets.symmetric(horizontal: 32),
        ),
        _ContextItem(label: 'Section', value: subject.sectionName, t: t),
      ],
    ),
  );
}

class _ContextItem extends StatelessWidget {
  const _ContextItem({
    required this.label,
    required this.value,
    required this.t,
  });
  final String label;
  final String value;
  final AppTokens t;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: t.gray, fontSize: 12)),
      const SizedBox(height: 3),
      Text(
        value,
        style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.formKey,
    required this.nameController,
    required this.teachers,
    required this.selectedTeacherId,
    required this.status,
    required this.t,
    required this.onTeacherChanged,
    required this.onStatusChanged,
  });
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final List<Map<String, dynamic>> teachers;
  final String? selectedTeacherId;
  final String status;
  final AppTokens t;
  final ValueChanged<String?> onTeacherChanged;
  final ValueChanged<String?> onStatusChanged;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: t.surface,
      borderRadius: BorderRadius.circular(t.radiusLg),
      border: Border.all(color: t.border),
      boxShadow: t.shadowMd,
    ),
    child: Form(
      key: formKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          final fields = [
            _FormField(
              label: 'Subject Name',
              child: TextFormField(
                controller: nameController,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Subject name is required'
                    : null,
                decoration: _decoration(
                  t,
                  'e.g. Mathematics',
                  Icons.menu_book_outlined,
                ),
              ),
            ),
            _FormField(
              label: 'Teacher',
              child: DropdownButtonFormField<String>(
                initialValue: selectedTeacherId,
                isExpanded: true,
                decoration: _decoration(
                  t,
                  'Assign a teacher',
                  Icons.person_outline,
                ),
                items: teachers
                    .map(
                      (teacher) => DropdownMenuItem(
                        value: teacher['id'] as String,
                        child: Text((teacher['full_name'] as String?) ?? '—'),
                      ),
                    )
                    .toList(),
                onChanged: onTeacherChanged,
              ),
            ),
            _FormField(
              label: 'Status',
              child: DropdownButtonFormField<String>(
                initialValue: status,
                decoration: _decoration(t, null, Icons.toggle_on_outlined),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                ],
                onChanged: onStatusChanged,
              ),
            ),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Subject details',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Keep the information below accurate for teachers and students.',
                style: TextStyle(fontSize: 13, color: t.gray),
              ),
              const SizedBox(height: 24),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fields[0]),
                    const SizedBox(width: 20),
                    Expanded(child: fields[1]),
                  ],
                )
              else ...[
                fields[0],
                const SizedBox(height: 20),
                fields[1],
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: wide ? (constraints.maxWidth - 20) / 2 : double.infinity,
                child: fields[2],
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _FormField extends StatelessWidget {
  const _FormField({required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );
}

InputDecoration _decoration(AppTokens t, String? hint, IconData icon) =>
    InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: t.gray),
      prefixIcon: Icon(icon, color: t.gray, size: 19),
      filled: true,
      fillColor: t.bg2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.royal, width: 1.5),
      ),
    );
