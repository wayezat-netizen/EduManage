/// Add / Edit Student form (audit §B.2). Sectioned full page — Identity,
/// Academic / Admission, Parent / Guardian, Address — writing a [StudentInput]
/// through the repository. Class/Section dropdowns are fetched from the shared
/// roster so placements always resolve (this was the source of the old
/// dropdown-value assertion failures). Built on [AppFormBuilder]'s schema
/// (via [AppFormPage]) so the loading/error/submit-feedback flow is the one
/// shared pattern instead of a hand-rolled `Form`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../controllers/student_providers.dart';

class StudentFormDialog extends ConsumerWidget {
  const StudentFormDialog({super.key, this.existing});

  final Student? existing;

  bool get _isEditing => existing != null;

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>> classesAsync,
    AsyncValue<List<(Object, String)>> sectionsAsync,
  ) => [
    const SectionHeader('Identity'),
    const FieldRow([
      TextSpec('firstName', 'First Name', required: true),
      TextSpec('lastName', 'Last Name'),
    ]),
    const FieldRow([
      TextSpec('bFormCnic', 'B-Form / CNIC'),
      TextSpec('nationality', 'Nationality'),
    ]),
    const TextSpec('email', 'Email'),
    FieldRow([
      const DropdownSpec(
        'gender',
        'Gender',
        items: [('Male', 'Male'), ('Female', 'Female')],
      ),
      const DateSpec('dateOfBirth', 'Date of Birth'),
    ]),
    const SectionHeader('Academic & Admission'),
    const FieldRow([
      TextSpec('rollNumber', 'Roll Number'),
      TextSpec('registrationNumber', 'Registration #'),
    ]),
    DropdownSpec('classId', 'Class', itemsAsync: classesAsync),
    DropdownSpec('sectionId', 'Section', itemsAsync: sectionsAsync),
    const FieldRow([
      DateSpec('entryTestDate', 'Entry Test Date'),
      DropdownSpec(
        'entryTestResult',
        'Entry Test Result',
        items: [('PASS', 'PASS'), ('FAIL', 'FAIL')],
      ),
    ]),
    const FieldRow([
      TextSpec('marksPercent', 'Marks (%)', keyboardType: TextInputType.number),
      DateSpec('admissionDate', 'Admission Date'),
    ]),
    const SectionHeader('Parent / Guardian'),
    const FieldRow([
      TextSpec('fatherName', 'Father Name'),
      TextSpec('fatherCnic', 'Father CNIC'),
    ]),
    const FieldRow([
      TextSpec('fatherJob', 'Father Job'),
      TextSpec('guardianPhone', 'Guardian Phone'),
    ]),
    const FieldRow([
      TextSpec('motherName', 'Mother Name'),
      TextSpec('motherJob', 'Mother Job'),
    ]),
    const SectionHeader('Present Address'),
    const TextSpec('addrLine', 'Address'),
    const FieldRow([
      TextSpec('addrCity', 'City'),
      TextSpec('addrPhone', 'Mobile'),
    ]),
    if (_isEditing) ...[
      const SectionHeader('Status'),
      const DropdownSpec(
        'status',
        'Status',
        items: [
          ('active', 'active'),
          ('frozen', 'frozen'),
          ('graduated', 'graduated'),
          ('expelled', 'expelled'),
          ('rejected', 'rejected'),
        ],
      ),
    ],
  ];

  Map<String, dynamic> get _initialValues {
    final e = existing;
    return {
      'firstName': e?.firstName ?? '',
      'lastName': e?.lastName ?? '',
      'bFormCnic': e?.bFormCnic ?? '',
      'nationality': e?.nationality ?? 'Pakistani',
      'email': e?.email ?? '',
      'gender': e?.gender ?? 'Male',
      'dateOfBirth': e?.dateOfBirth,
      'rollNumber': e?.rollNumber ?? '',
      'registrationNumber': e?.registrationNumber ?? '',
      'classId': e?.classId,
      'sectionId': e?.sectionId,
      'entryTestDate': e?.entryTestDate,
      'entryTestResult': e?.entryTestResult ?? 'PASS',
      'marksPercent': e?.marksPercent?.toStringAsFixed(0) ?? '',
      'admissionDate': e?.admissionDate,
      'fatherName': e?.fatherName ?? '',
      'fatherCnic': e?.fatherCnic ?? '',
      'fatherJob': e?.fatherJob ?? '',
      'guardianPhone': e?.guardianPhone ?? '',
      'motherName': e?.motherName ?? '',
      'motherJob': e?.motherJob ?? '',
      'addrLine': e?.address?.line ?? '',
      'addrCity': e?.address?.city ?? '',
      'addrPhone': e?.address?.mobile ?? '',
      'status': e?.status ?? 'active',
    };
  }

  String? _nullIf(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  Future<void> _onSubmit(WidgetRef ref, Map<String, dynamic> v) async {
    final first = (v['firstName'] as String).trim();
    final last = (v['lastName'] as String).trim();
    final full = [first, last].where((s) => s.isNotEmpty).join(' ');
    final input = StudentInput(
      fullName: full.isEmpty ? (existing?.fullName ?? first) : full,
      firstName: first.isEmpty ? null : first,
      lastName: last.isEmpty ? null : last,
      bFormCnic: _nullIf(v['bFormCnic'] as String?),
      nationality: _nullIf(v['nationality'] as String?),
      email: _nullIf(v['email'] as String?),
      gender: v['gender'] as String? ?? 'Male',
      dateOfBirth: v['dateOfBirth'] as DateTime?,
      rollNumber: _nullIf(v['rollNumber'] as String?),
      registrationNumber: _nullIf(v['registrationNumber'] as String?),
      classId: v['classId'] as String?,
      sectionId: v['sectionId'] as String?,
      admissionDate: v['admissionDate'] as DateTime?,
      entryTestDate: v['entryTestDate'] as DateTime?,
      entryTestResult: v['entryTestResult'] as String? ?? 'PASS',
      marksPercent: double.tryParse(v['marksPercent'] as String? ?? ''),
      fatherName: _nullIf(v['fatherName'] as String?),
      fatherCnic: _nullIf(v['fatherCnic'] as String?),
      fatherJob: _nullIf(v['fatherJob'] as String?),
      motherName: _nullIf(v['motherName'] as String?),
      motherJob: _nullIf(v['motherJob'] as String?),
      guardianPhone: _nullIf(v['guardianPhone'] as String?),
      address: StudentAddress(
        line: _nullIf(v['addrLine'] as String?),
        city: _nullIf(v['addrCity'] as String?),
        mobile: _nullIf(v['addrPhone'] as String?),
      ),
    );

    final repo = ref.read(studentRepositoryProvider);
    if (_isEditing) {
      await repo.updateStudent(
        id: existing!.id,
        input: input,
        status: v['status'] as String? ?? 'active',
      );
    } else {
      await repo.addStudent(input);
      // Naya student add hone ke baad, us ka login (email + school123)
      // banane ke liye backfill function ko trigger karo. addStudent void
      // return karti hai (naya id nahi milta), is liye backfill khud un
      // students ko dhoond leti hai jinke abhi tak profile/login nahi bana.
      // Only when there is a backend to call: reading `Supabase.instance`
      // uninitialised throws, so offline every admission raised an exception
      // here before the catch swallowed it.
      if (AppConfig.isConfigured && supabaseIsReady) {
        try {
          await Supabase.instance.client.functions.invoke(
            'backfill-student-logins',
          );
        } catch (e) {
          debugPrint('backfill-student-logins failed: $e');
        }
      }
    }
    ref.invalidate(studentsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    return AppFormPage(
      title: _isEditing ? 'Edit Student' : 'Add Student',
      fields: _fields(classesAsync, sectionsAsync),
      initialValues: _initialValues,
      submitLabel: _isEditing ? 'Update' : 'Add',
      successMessage: _isEditing ? 'Student added.' : 'Student added.',
      onSubmit: (values) => _onSubmit(ref, values),
    );
  }
}