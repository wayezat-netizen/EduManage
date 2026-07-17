/// Student Detail — read-only view of a single student's full record.
/// Every field shown here maps 1:1 to the [Student] entity (see
/// domain/entities/student.dart), which is the same entity populated by the
/// Add/Edit Student form (students_page.dart). Reached by tapping a
/// student's name in any list (roster, students table).
library;

import 'package:flutter/material.dart';

import '../../domain/entities/student.dart';

class StudentDetailPage extends StatelessWidget {
  const StudentDetailPage({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;
    return Scaffold(
      appBar: AppBar(title: Text(s.fullName)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionCard(
              title: 'Basic Information',
              rows: [
                _row('Full Name', s.fullName),
                _row('Roll Number', s.rollNumber),
                _row('Registration Number', s.registrationNumber),
                _row('Gender', s.gender),
                _row('Date of Birth', _fmtDate(s.dateOfBirth)),
                _row('Email', s.email),
                _row('Nationality', s.nationality),
                _row('B-Form / CNIC', s.bFormCnic),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Class Information',
              rows: [
                _row('Class', s.className),
                _row('Section', s.sectionName),
                _row('Status', s.status),
                if (s.status == 'expelled')
                  _row('Expulsion Reason', s.expulsionReason),
                if (s.status == 'frozen') _row('Freeze Reason', s.freezeReason),
                if (s.status == 'graduated')
                  _row('Graduation Year', s.graduationYear?.toString()),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Admission / Entry Test',
              rows: [
                _row('Admission Date', _fmtDate(s.admissionDate)),
                _row('Entry Test Date', _fmtDate(s.entryTestDate)),
                _row('Entry Test Result', s.entryTestResult),
                _row('Marks %', s.marksPercent?.toStringAsFixed(2)),
                _row('Scholarship', s.hasScholarship ? 'Yes' : 'No'),
                _row('Hostel Student', s.isHostelStudent ? 'Yes' : 'No'),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Parent / Guardian',
              rows: [
                _row('Father Name', s.fatherName),
                _row('Father CNIC', s.fatherCnic),
                _row('Father Occupation', s.fatherJob),
                _row('Mother Name', s.motherName),
                _row('Mother Occupation', s.motherJob),
                _row('Guardian Phone', s.guardianPhone),
              ],
            ),
            if (s.address != null) ...[
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Address',
                rows: [
                  _row('Line', s.address!.line),
                  _row('Town', s.address!.town),
                  _row('City', s.address!.city),
                  _row('State', s.address!.state),
                  _row('Postal Code', s.address!.postalCode),
                  _row('Phone', s.address!.phone),
                  _row('Mobile', s.address!.mobile),
                  _row('Country', s.address!.country),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String? _fmtDate(DateTime? d) {
    if (d == null) return null;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  (String, String) _row(String label, String? value) =>
      (label, (value == null || value.isEmpty) ? '—' : value);
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          for (final (label, value) in rows)
            _FieldRow(label: label, value: value),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
