/// Registration — Stage 1 of the admission pipeline (audit §B.2). Captures the
/// applicant's B-Form, names, section/class and entry-test date; on submit the
/// record enters the Admission queue (no fee/payment at this stage). All fields
/// the audit marks required are validated by the one [AppFormBuilder] schema —
/// no second hand-checked validation path outside the `Form`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/repositories/registration_repository.dart';
import '../controllers/student_providers.dart';

class RegistrationPage extends ConsumerStatefulWidget {
  const RegistrationPage({super.key});

  @override
  ConsumerState<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends ConsumerState<RegistrationPage> {
  var _formKey = GlobalKey<FormState>();
  var _builderKey = GlobalKey<AppFormBuilderState>();
  var _submitting = false;

  static const _initialValues = <String, dynamic>{
    'bFormCnic': '',
    'nationality': 'Pakistani',
    'firstName': '',
    'lastName': '',
    'gender': 'Male',
    'dateOfBirth': null,
    'email': '',
    'fatherName': '',
    'fatherCnic': '',
    'sectionId': null,
    'classId': null,
    'address': '',
    'entryTestDate': null,
  };

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>> sectionsAsync,
    AsyncValue<List<(Object, String)>> classesAsync,
  ) => [
    const FieldRow([
      TextSpec('bFormCnic', 'B-Form / CNIC No', required: true),
      TextSpec('nationality', 'Nationality'),
    ]),
    const FieldRow([
      TextSpec('firstName', 'First Name', required: true),
      TextSpec('lastName', 'Last Name', required: true),
    ]),
    FieldRow([
      const DropdownSpec(
        'gender',
        'Gender',
        items: [('Male', 'Male'), ('Female', 'Female')],
      ),
      const DateSpec('dateOfBirth', 'Date of Birth'),
    ]),
    const TextSpec('email', 'Email'),
    const FieldRow([
      TextSpec('fatherName', 'Father Name', required: true),
      TextSpec('fatherCnic', 'Father CNIC'),
    ]),
    FieldRow([
      DropdownSpec(
        'sectionId',
        'Section',
        required: true,
        itemsAsync: sectionsAsync,
      ),
      DropdownSpec(
        'classId',
        'Class',
        required: true,
        itemsAsync: classesAsync,
      ),
    ]),
    const TextSpec('address', 'Present Address'),
    const DateSpec('entryTestDate', 'Entry Test Date', required: true),
  ];

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final v = _builderKey.currentState!.values;

    setState(() => _submitting = true);
    try {
      await ref
          .read(registrationRepositoryProvider)
          .submitRegistration(
            RegistrationInput(
              bFormCnic: (v['bFormCnic'] as String).trim(),
              firstName: (v['firstName'] as String).trim(),
              lastName: (v['lastName'] as String).trim(),
              nationality: (v['nationality'] as String).trim(),
              email: (v['email'] as String).trim(),
              gender: v['gender'] as String? ?? 'Male',
              dateOfBirth: v['dateOfBirth'] as DateTime?,
              fatherName: (v['fatherName'] as String).trim(),
              fatherCnic: (v['fatherCnic'] as String).trim(),
              sectionId: v['sectionId'] as String?,
              classId: v['classId'] as String?,
              address: (v['address'] as String).trim(),
              entryTestDate: v['entryTestDate'] as DateTime?,
            ),
          );
      ref.invalidate(registrationsProvider);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        'Registration submitted to the Admission queue.',
      );
      // Remount the form fresh (new GlobalKeys) rather than relying on
      // Form.reset(), which doesn't reliably clear controller-bound fields.
      setState(() {
        _submitting = false;
        _formKey = GlobalKey<FormState>();
        _builderKey = GlobalKey<AppFormBuilderState>();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not submit registration: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref
        .watch(classesListProvider)
        .whenData(
          (list) => [
            for (final c in list) (c['id'] as String, c['name'] as String),
          ],
        );
    final sectionsAsync = ref
        .watch(sectionsListProvider)
        .whenData(
          (list) => [
            for (final s in list) (s['id'] as String, s['name'] as String),
          ],
        );

    return PageScaffold(
      title: 'Registration',
      subtitle:
          'Stage 1 — capture an applicant, then send to the Admission queue.',
      child: AppCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppFormBuilder(
              key: _builderKey,
              formKey: _formKey,
              fields: _fields(sectionsAsync, classesAsync),
              initialValues: _initialValues,
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Submit Registration',
                icon: Icons.how_to_reg_rounded,
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
