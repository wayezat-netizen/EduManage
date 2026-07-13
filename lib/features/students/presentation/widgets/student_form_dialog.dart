/// Add / Edit Student form (audit §B.2). Sectioned single dialog — Identity,
/// Academic / Admission, Parent / Guardian, Address — writing a [StudentInput]
/// through the repository. Class/Section dropdowns are fetched from the shared
/// roster so placements always resolve (this was the source of the old
/// dropdown-value assertion failures).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';

class StudentFormDialog extends ConsumerStatefulWidget {
  const StudentFormDialog({super.key, this.existing});

  final Student? existing;

  @override
  ConsumerState<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<StudentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  // Identity
  late final _firstName = _c(widget.existing?.firstName);
  late final _lastName = _c(widget.existing?.lastName);
  late final _bForm = _c(widget.existing?.bFormCnic);
  late final _nationality =
      _c(widget.existing?.nationality ?? 'Pakistani');
  late final _email = _c(widget.existing?.email);
  // Academic
  late final _roll = _c(widget.existing?.rollNumber);
  late final _regNo = _c(widget.existing?.registrationNumber);
  late final _marks = _c(widget.existing?.marksPercent?.toStringAsFixed(0));
  // Parent
  late final _fatherName = _c(widget.existing?.fatherName);
  late final _fatherCnic = _c(widget.existing?.fatherCnic);
  late final _fatherJob = _c(widget.existing?.fatherJob);
  late final _motherName = _c(widget.existing?.motherName);
  late final _motherJob = _c(widget.existing?.motherJob);
  late final _guardianPhone = _c(widget.existing?.guardianPhone);
  // Address
  late final _addrLine = _c(widget.existing?.address?.line);
  late final _addrCity = _c(widget.existing?.address?.city);
  late final _addrPhone = _c(widget.existing?.address?.mobile);

  String? _selectedClassId;
  String? _selectedSectionId;
  String _gender = 'Male';
  String _entryResult = 'PASS';
  String _status = 'active';
  DateTime? _dob;
  DateTime? _entryTestDate;
  DateTime? _admissionDate;

  final _controllers = <TextEditingController>[];
  TextEditingController _c(String? v) {
    final c = TextEditingController(text: v ?? '');
    _controllers.add(c);
    return c;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedClassId = e?.classId;
    _selectedSectionId = e?.sectionId;
    _gender = e?.gender ?? 'Male';
    _entryResult = e?.entryTestResult ?? 'PASS';
    _status = e?.status ?? 'active';
    _dob = e?.dateOfBirth;
    _entryTestDate = e?.entryTestDate;
    _admissionDate = e?.admissionDate;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isEditing => widget.existing != null;

  StudentInput _buildInput() {
    final first = _firstName.text.trim();
    final last = _lastName.text.trim();
    final full = [first, last].where((s) => s.isNotEmpty).join(' ');
    return StudentInput(
      fullName: full.isEmpty ? (widget.existing?.fullName ?? first) : full,
      firstName: first.isEmpty ? null : first,
      lastName: last.isEmpty ? null : last,
      bFormCnic: _nullIf(_bForm.text),
      nationality: _nullIf(_nationality.text),
      email: _nullIf(_email.text),
      gender: _gender,
      dateOfBirth: _dob,
      rollNumber: _nullIf(_roll.text),
      registrationNumber: _nullIf(_regNo.text),
      classId: _selectedClassId,
      sectionId: _selectedSectionId,
      admissionDate: _admissionDate,
      entryTestDate: _entryTestDate,
      entryTestResult: _entryResult,
      marksPercent: double.tryParse(_marks.text.trim()),
      fatherName: _nullIf(_fatherName.text),
      fatherCnic: _nullIf(_fatherCnic.text),
      fatherJob: _nullIf(_fatherJob.text),
      motherName: _nullIf(_motherName.text),
      motherJob: _nullIf(_motherJob.text),
      guardianPhone: _nullIf(_guardianPhone.text),
      address: StudentAddress(
        line: _nullIf(_addrLine.text),
        city: _nullIf(_addrCity.text),
        mobile: _nullIf(_addrPhone.text),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(studentRepositoryProvider);
    final input = _buildInput();
    if (_isEditing) {
      await repo.updateStudent(
        id: widget.existing!.id,
        input: input,
        status: _status,
      );
    } else {
      await repo.addStudent(input);
    }
    ref.invalidate(studentsProvider);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesListProvider);
    final sectionsAsync = ref.watch(sectionsListProvider);

    return AlertDialog(
      title: Text(_isEditing ? 'Edit Student' : 'Add Student'),
      content: SizedBox(
        width: responsiveDialogWidth(context),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel('Identity'),
                Row(
                  children: [
                    Expanded(
                      child: _field(_firstName, 'First Name', required: true),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_lastName, 'Last Name')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(_bForm, 'B-Form / CNIC')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_nationality, 'Nationality')),
                  ],
                ),
                _field(_email, 'Email'),
                Row(
                  children: [
                    Expanded(
                      child: _dropdown(
                        'Gender',
                        _gender,
                        const ['Male', 'Female'],
                        (v) => setState(() => _gender = v ?? 'Male'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dateField(
                        'Date of Birth',
                        _dob,
                        (d) => setState(() => _dob = d),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _SectionLabel('Academic & Admission'),
                Row(
                  children: [
                    Expanded(child: _field(_roll, 'Roll Number')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_regNo, 'Registration #')),
                  ],
                ),
                classesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Could not load classes'),
                  data: (classes) => _dropdown(
                    'Class',
                    _selectedClassId,
                    [for (final c in classes) c['id'] as String],
                    (v) => setState(() => _selectedClassId = v),
                    labels: {
                      for (final c in classes)
                        c['id'] as String: c['name'] as String,
                    },
                  ),
                ),
                const SizedBox(height: 8),
                sectionsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Could not load sections'),
                  data: (sections) => _dropdown(
                    'Section',
                    _selectedSectionId,
                    [for (final s in sections) s['id'] as String],
                    (v) => setState(() => _selectedSectionId = v),
                    labels: {
                      for (final s in sections)
                        s['id'] as String: s['name'] as String,
                    },
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _dateField(
                        'Entry Test Date',
                        _entryTestDate,
                        (d) => setState(() => _entryTestDate = d),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dropdown(
                        'Entry Test Result',
                        _entryResult,
                        const ['PASS', 'FAIL'],
                        (v) => setState(() => _entryResult = v ?? 'PASS'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(_marks, 'Marks (%)',
                        keyboardType: TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dateField(
                        'Admission Date',
                        _admissionDate,
                        (d) => setState(() => _admissionDate = d),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _SectionLabel('Parent / Guardian'),
                Row(
                  children: [
                    Expanded(child: _field(_fatherName, 'Father Name')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_fatherCnic, 'Father CNIC')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(_fatherJob, 'Father Job')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_guardianPhone, 'Guardian Phone')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(_motherName, 'Mother Name')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_motherJob, 'Mother Job')),
                  ],
                ),
                const SizedBox(height: 12),
                const _SectionLabel('Present Address'),
                _field(_addrLine, 'Address'),
                Row(
                  children: [
                    Expanded(child: _field(_addrCity, 'City')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_addrPhone, 'Mobile')),
                  ],
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 12),
                  const _SectionLabel('Status'),
                  _dropdown(
                    'Status',
                    _status,
                    const [
                      'active',
                      'frozen',
                      'graduated',
                      'expelled',
                      'rejected',
                    ],
                    (v) => setState(() => _status = v ?? 'active'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'Update' : 'Add'),
        ),
      ],
    );
  }

  // ── Field builders ─────────────────────────────────────────────────────────

  String? _nullIf(String v) => v.trim().isEmpty ? null : v.trim();

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(labelText: label, isDense: true),
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
        ),
      );

  Widget _dropdown(
    String label,
    String? value,
    List<String> values,
    ValueChanged<String?> onChanged, {
    Map<String, String>? labels,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, isDense: true),
          items: [
            for (final v in values)
              DropdownMenuItem(value: v, child: Text(labels?[v] ?? v)),
          ],
          onChanged: onChanged,
        ),
      );

  Widget _dateField(String label, DateTime? value, ValueChanged<DateTime> onC) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label, isDense: true),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value == null
                      ? '—'
                      : '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
                ),
              ),
              TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: value ?? DateTime(2015),
                    firstDate: DateTime(1990),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) onC(picked);
                },
                child: const Text('Pick'),
              ),
            ],
          ),
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4, top: 4),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
}
