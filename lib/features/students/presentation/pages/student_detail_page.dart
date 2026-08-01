/// Student Detail — read-only view of a single student's full record.
/// Every field shown here maps 1:1 to the [Student] entity (see
/// domain/entities/student.dart), which is the same entity populated by the
/// Add/Edit Student form. Reached by tapping a student's name in any list
/// (roster, students table).
///
/// Built on [PageScaffold] + [DetailSection] — the same chrome and the same
/// responsive label/value grid as Staff Detail, so the two read-only record
/// screens in the app are one pattern rather than two.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/repositories/mock/mock_student_data.dart';
import '../../domain/entities/student.dart';

/// Routed wrapper: gives the pushed detail route its own [Scaffold] background
/// while the page body itself stays plain [PageScaffold], so no second title
/// bar stacks on top of the page heading.
class StudentDetailPage extends StatelessWidget {
  const StudentDetailPage({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: StudentDetailView(
          student: student,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

/// The detail body with no [Scaffold] of its own — usable both inside the app
/// shell and inside a pushed route.
class StudentDetailView extends StatelessWidget {
  const StudentDetailView({super.key, required this.student, this.onBack});

  final Student student;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = student;

    return PageScaffold(
      title: s.fullName,
      subtitle: [
        if (s.className != null) s.className!,
        if (s.rollNumber != null) 'Roll #${s.rollNumber}',
      ].join(' · '),
      breadcrumbs: const ['Students', 'Student Detail'],
      icon: Icons.person_rounded,
      actions: [
        StatusBadge.forStatus(s.status),
        if (onBack != null)
          OutlinedButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSection('Basic Information', Icons.person_outline_rounded, [
            DetailField('Full Name', s.fullName),
            DetailField('Roll Number', s.rollNumber),
            DetailField('Registration Number', s.registrationNumber),
            DetailField('Gender', s.gender),
            DetailField('Date of Birth', _fmtDate(s.dateOfBirth)),
            DetailField('Email', s.email),
            DetailField('Nationality', s.nationality),
            DetailField('B-Form / CNIC', s.bFormCnic),
          ]),
          const SizedBox(height: 16),
          DetailSection('Class Information', Icons.class_outlined, [
            DetailField('Class', s.className),
            DetailField('Section', s.sectionName),
            DetailField('Status', s.status),
            if (s.status == StudentStatus.expelled)
              DetailField('Expulsion Reason', s.expulsionReason),
            if (s.status == StudentStatus.frozen)
              DetailField('Freeze Reason', s.freezeReason),
            if (s.status == StudentStatus.graduated)
              DetailField('Graduation Year', s.graduationYear?.toString()),
          ]),
          const SizedBox(height: 16),
          DetailSection('Admission & Entry Test', Icons.how_to_reg_outlined, [
            DetailField('Admission Date', _fmtDate(s.admissionDate)),
            DetailField('Entry Test Date', _fmtDate(s.entryTestDate)),
            DetailField('Entry Test Result', s.entryTestResult),
            DetailField('Marks %', s.marksPercent?.toStringAsFixed(2)),
            DetailField('Scholarship', s.hasScholarship ? 'Yes' : 'No'),
            DetailField('Hostel Student', s.isHostelStudent ? 'Yes' : 'No'),
          ]),
          const SizedBox(height: 16),
          DetailSection('Parent / Guardian', Icons.family_restroom_outlined, [
            DetailField('Father Name', s.fatherName),
            DetailField('Father CNIC', s.fatherCnic),
            DetailField('Father Occupation', s.fatherJob),
            DetailField('Mother Name', s.motherName),
            DetailField('Mother Occupation', s.motherJob),
            DetailField('Guardian Phone', s.guardianPhone),
          ]),
          if (s.address != null) ...[
            const SizedBox(height: 16),
            DetailSection('Address', Icons.location_on_outlined, [
              DetailField('Line', s.address!.line),
              DetailField('Town', s.address!.town),
              DetailField('City', s.address!.city),
              DetailField('State', s.address!.state),
              DetailField('Postal Code', s.address!.postalCode),
              DetailField('Phone', s.address!.phone),
              DetailField('Mobile', s.address!.mobile),
              DetailField('Country', s.address!.country),
            ]),
          ],
        ],
      ),
    );
  }

  static String? _fmtDate(DateTime? d) {
    if (d == null) return null;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}
