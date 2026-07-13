/// Registration — Stage 1 of the admission pipeline (audit §B.2). Captures the
/// applicant's B-Form, names, section/class and entry-test date; on submit the
/// record enters the Admission queue (no fee/payment at this stage). All fields
/// the audit marks required are validated here.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/repositories/registration_repository.dart';
import '../controllers/student_providers.dart';

class RegistrationPage extends ConsumerStatefulWidget {
  const RegistrationPage({super.key});

  @override
  ConsumerState<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends ConsumerState<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <TextEditingController>[];

  late final _bForm = _c();
  late final _first = _c();
  late final _last = _c();
  late final _nationality = _c(text: 'Pakistani');
  late final _email = _c();
  late final _fatherName = _c();
  late final _fatherCnic = _c();
  late final _address = _c();

  String _gender = 'Male';
  String? _classId;
  String? _sectionId;
  DateTime? _dob;
  DateTime? _entryTestDate;

  TextEditingController _c({String text = ''}) {
    final c = TextEditingController(text: text);
    _controllers.add(c);
    return c;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_classId == null || _sectionId == null || _entryTestDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Section, Class and Entry Test Date are required.'),
        ),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(registrationRepositoryProvider).submitRegistration(
          RegistrationInput(
            bFormCnic: _bForm.text.trim(),
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            nationality: _nationality.text.trim(),
            email: _email.text.trim(),
            gender: _gender,
            dateOfBirth: _dob,
            fatherName: _fatherName.text.trim(),
            fatherCnic: _fatherCnic.text.trim(),
            sectionId: _sectionId,
            classId: _classId,
            address: _address.text.trim(),
            entryTestDate: _entryTestDate,
          ),
        );
    ref.invalidate(registrationsProvider);
    if (!mounted) return;
    _formKey.currentState!.reset();
    for (final c in _controllers) {
      c.clear();
    }
    setState(() {
      _classId = null;
      _sectionId = null;
      _dob = null;
      _entryTestDate = null;
    });
    messenger.showSnackBar(
      const SnackBar(content: Text('Registration submitted to the Admission queue.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesListProvider);
    final sections = ref.watch(sectionsListProvider);
    return PageScaffold(
      title: 'Registration',
      subtitle: 'Stage 1 — capture an applicant, then send to the Admission queue.',
      child: AppCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row([
                _field(_bForm, 'B-Form / CNIC No', required: true),
                _field(_nationality, 'Nationality'),
              ]),
              _row([
                _field(_first, 'First Name', required: true),
                _field(_last, 'Last Name', required: true),
              ]),
              _row([
                _dropdown('Gender', _gender, const ['Male', 'Female'],
                    (v) => setState(() => _gender = v ?? 'Male')),
                _dateField('Date of Birth', _dob, (d) => setState(() => _dob = d)),
              ]),
              _field(_email, 'Email'),
              _row([
                _field(_fatherName, 'Father Name', required: true),
                _field(_fatherCnic, 'Father CNIC'),
              ]),
              _row([
                sections.maybeWhen(
                  data: (list) => _dropdown(
                    'Section',
                    _sectionId,
                    [for (final s in list) s['id'] as String],
                    (v) => setState(() => _sectionId = v),
                    labels: {for (final s in list) s['id'] as String: s['name'] as String},
                  ),
                  orElse: () => const LinearProgressIndicator(),
                ),
                classes.maybeWhen(
                  data: (list) => _dropdown(
                    'Class',
                    _classId,
                    [for (final c in list) c['id'] as String],
                    (v) => setState(() => _classId = v),
                    labels: {for (final c in list) c['id'] as String: c['name'] as String},
                  ),
                  orElse: () => const LinearProgressIndicator(),
                ),
              ]),
              _field(_address, 'Present Address'),
              _dateField('Entry Test Date', _entryTestDate,
                  (d) => setState(() => _entryTestDate = d)),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.how_to_reg_rounded),
                  label: const Text('Submit Registration'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: children[i]),
            ],
          ],
        ),
      );

  Widget _field(TextEditingController c, String label, {bool required = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: TextFormField(
          controller: c,
          decoration: InputDecoration(labelText: label, isDense: true),
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
        ),
      );

  Widget _dropdown(String label, String? value, List<String> values,
          ValueChanged<String?> onChanged, {Map<String, String>? labels}) =>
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

  Widget _dateField(String label, DateTime? value, ValueChanged<DateTime> onC) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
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
                style: TextStyle(color: value == null ? t.gray : t.text),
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
}
