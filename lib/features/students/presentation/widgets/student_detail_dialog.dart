/// Read-only Student Detail view (audit §B.2 "Student Detail (read-only)") —
/// shows the full record grouped into the same blocks as the reference site,
/// with a "Get Admission Slip Here" action that renders a printable slip.
/// Real print/PDF is Phase 2; this is the functional slip.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';

Future<void> showStudentDetail(BuildContext context, Student s) => showDialog<void>(
      context: context,
      builder: (_) => _StudentDetailDialog(student: s),
    );

String _date(DateTime? d) =>
    d == null ? '—' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _StudentDetailDialog extends StatelessWidget {
  const _StudentDetailDialog({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;
    return AppDialog(
      title: s.fullName,
      content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Heading('Identity'),
              _row('B-Form / CNIC', s.bFormCnic),
              _row('Nationality', s.nationality),
              _row('Gender', s.gender),
              _row('Date of Birth', _date(s.dateOfBirth)),
              _row('Email', s.email),
              const _Heading('Academic'),
              _row('Registration #', s.registrationNumber),
              _row('Roll #', s.rollNumber),
              _row('Class', s.className),
              _row('Section', s.sectionName),
              _row('Admission Date', _date(s.admissionDate)),
              _row('Entry Test Date', _date(s.entryTestDate)),
              _row('Entry Test Result', s.entryTestResult),
              _row('Marks (%)', s.marksPercent?.toStringAsFixed(0)),
              _row('Scholarship', s.hasScholarship ? 'Yes' : 'No'),
              _row('Hostel Student', s.isHostelStudent ? 'Yes' : 'No'),
              const _Heading('Parent / Guardian'),
              _row('Father Name', s.fatherName),
              _row('Father CNIC', s.fatherCnic),
              _row('Father Job', s.fatherJob),
              _row('Mother Name', s.motherName),
              _row('Mother Job', s.motherJob),
              _row('Guardian Phone', s.guardianPhone),
              if (s.address != null) ...[
                const _Heading('Present Address'),
                _row('Address', s.address!.line),
                _row('City', s.address!.city),
                _row('Mobile', s.address!.mobile),
              ],
              const _Heading('Login'),
              _row('Username', s.username),
              _row('Credentials Set', s.credentialSet ? 'Yes' : 'No — (password never shown)'),
              if (s.legacyHistoryNote != null) ...[
                const _Heading('Legacy Exam History'),
                Text(s.legacyHistoryNote!),
              ],
            ],
          ),
        ),
      actions: [
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          label: 'Get Admission Slip Here',
          icon: Icons.receipt_long_rounded,
          onPressed: () => _admissionSlip(context, s),
        ),
      ],
    );
  }

  Future<void> _admissionSlip(BuildContext context, Student s) async {
    final t = Theme.of(context).extension<AppTokens>()!;
    await AppDialog.show<void>(
      context,
      title: 'Admission Slip',
      width: 380,
      content: Container(
        decoration: BoxDecoration(
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('EduManage — Admission Slip',
                style: TextStyle(fontWeight: FontWeight.w700, color: t.text)),
            const Divider(height: 20),
            _row('Name', s.fullName),
            _row('Registration #', s.registrationNumber),
            _row('Class', s.className),
            _row('Section', s.sectionName),
            _row('Roll #', s.rollNumber),
            _row('Admission Date', _date(s.admissionDate)),
            const SizedBox(height: 8),
            Text('This slip confirms the student\'s admission.',
                style: TextStyle(fontSize: 11, color: t.gray)),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Close',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _row(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Text(label, style: const TextStyle(fontSize: 13)),
            ),
            Expanded(
              child: Text(
                (value == null || value.isEmpty) ? '—' : value,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              ),
            ),
          ],
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
}
