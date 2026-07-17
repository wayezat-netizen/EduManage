/// Read-only Staff / Teacher Detail screen (reference "Teacher Detail" page,
/// audit §2). Reached by clicking a staff member's name in the Staff Dashboard
/// or Teachers list. Shows the full record — identity, posting, the "Teacher
/// Site Authentication Detail" (username/password), addresses, and the
/// repeatable Qualification / Experience / Reference blocks — plus an Edit
/// shortcut that opens the shared staff form.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/staff_details.dart';
import '../../domain/entities/teacher_assignment.dart';
import '../controllers/staff_list_controller.dart';
import '../controllers/staff_providers.dart';
import 'staff_subject_assignment_page.dart';
import 'staff_list_page.dart';

/// Opens the read-only detail screen for [staff]. Used by the Staff Dashboard
/// and Teachers list when a staff name is clicked.
///
/// Pushed as a full-screen page on the current Navigator (the same mechanism as
/// the Add/Edit form dialog) rather than a go_router route — so it needs no
/// route-table entry and works reliably regardless of hot reload vs restart.
/// The record is passed as [initial] for an instant paint; the provider stays
/// the source of truth (edits/status changes reflect live).
void openStaffDetail(BuildContext context, Staff staff) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StaffDetailScreen(staffId: staff.id, initial: staff),
    ),
  );
}

/// Full-screen wrapper (own [Scaffold] + back button) around [StaffDetailPage],
/// used when the detail is pushed over the admin shell.
class StaffDetailScreen extends StatelessWidget {
  const StaffDetailScreen({super.key, required this.staffId, this.initial});

  final String staffId;
  final Staff? initial;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.bg,
        foregroundColor: t.text,
        elevation: 0,
        title: Text(initial?.fullName ?? 'Teacher Detail'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: StaffDetailPage(staffId: staffId, initial: initial),
    );
  }
}

class StaffDetailPage extends ConsumerWidget {
  const StaffDetailPage({super.key, required this.staffId, this.initial});

  final String staffId;

  /// Optional pre-fetched record passed via `context.go(..., extra: staff)` so
  /// the page paints instantly; the provider remains the source of truth.
  final Staff? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffList = ref.watch(staffListControllerProvider);

    return staffList.when(
      loading: () => initial != null
          ? _Detail(staff: initial!)
          : const Center(child: CircularProgressIndicator()),
      error: (error, _) => PageScaffold(
        title: 'Teacher Detail',
        subtitle: 'Staff record',
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load staff',
          message: '$error',
        ),
      ),
      data: (all) {
        final staff = all.where((s) => s.id == staffId).firstOrNull ?? initial;
        if (staff == null) {
          return const PageScaffold(
            title: 'Teacher Detail',
            subtitle: 'Staff record',
            child: EmptyState(
              icon: Icons.person_off_rounded,
              title: 'Staff not found',
              message: 'This record may have been removed.',
            ),
          );
        }
        return _Detail(staff: staff);
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.staff});

  final Staff staff;

  @override
  Widget build(BuildContext context) {
    final s = staff;
    return PageScaffold(
      title: 'Teacher Detail',
      subtitle: s.fullName,
      action: FilledButton.icon(
        onPressed: () => showStaffForm(context, existing: s),
        icon: const Icon(Icons.edit_rounded),
        label: const Text('Edit'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IdentityHeader(staff: s),
          const SizedBox(height: 20),

          _Section('Personal Information', [
            _KV('ID Card Number', s.idCardNumber),
            _KV('Nationality', s.nationality),
            _KV('First Name', s.firstName),
            _KV('Last Name', s.lastName),
            _KV('Gender', s.gender),
            _KV('Marital Status', s.maritalStatus),
            _KV('Date Of Birth', _fmtDate(s.dateOfBirth)),
            _KV('Email', s.email),
            _KV(
              'NOC Availability',
              s.nocConfirmed ? 'Available' : 'Not Available',
            ),
            _KV('Teacher Branch', s.teacherSubject),
            _KV('School', s.schoolName),
            _KV('Class Teacher', s.classTeacherOf),
            _KV('Comments', s.comments),
          ]),

          _Section('Teacher Site Authentication Detail', [
            _KV('Username', s.username),
            _KV('Password', s.password),
          ]),

          _AssignmentsSection(staff: s),

          if (s.presentAddress != null)
            _Section('Present Address', _addressPairs(s.presentAddress!)),
          if (s.permanentAddress != null)
            _Section('Permanent Address', _addressPairs(s.permanentAddress!)),

          if (s.qualifications.isNotEmpty)
            _RepeatableSection(
              'Qualification',
              headers: const ['Exam Passed', 'Institute', 'Year / Session'],
              rows: [
                for (final q in s.qualifications)
                  [q.examPassed, q.institute, q.yearSession],
              ],
            ),
          if (s.experiences.isNotEmpty)
            _RepeatableSection(
              'Experience',
              headers: const ['Organization', 'Position', 'Period'],
              rows: [
                for (final e in s.experiences)
                  [e.organization, e.position, e.period],
              ],
            ),
          if (s.references.isNotEmpty)
            _RepeatableSection(
              'Reference',
              headers: const ['Name', 'Designation', 'Institute', 'Email'],
              rows: [
                for (final r in s.references)
                  [r.name, r.designation, r.institute, r.email],
              ],
            ),

          _Section('Posting', [
            _KV('Post', s.post),
            _KV('Status', s.isActive ? 'Active' : 'Left'),
            _KV('Previous Package', s.previousPackage?.toString()),
            _KV('Basic', s.basicSalary?.toString()),
            _KV('Date Of Joining', _fmtDate(s.joiningDate)),
            _KV('Remarks', s.remarks),
          ]),
        ],
      ),
    );
  }

  List<_KV> _addressPairs(StaffAddress a) => [
    _KV('Address', a.address),
    _KV('Town', a.town),
    _KV('City', a.city),
    _KV('State', a.state),
    _KV('Postal Code', a.postalCode),
    _KV('Phone', a.phone),
    _KV('Mobile', a.mobile),
    _KV('Country', a.country),
  ];
}

class _AssignmentsSection extends ConsumerWidget {
  const _AssignmentsSection({required this.staff});
  final Staff staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(teacherAssignmentsProvider(staff.id));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: assignments.when(
          loading: () => const Padding(padding: EdgeInsets.all(20), child: LinearProgressIndicator()),
          error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: Text('$e')),
          data: (rows) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 8), child: Row(children: [
              Expanded(child: Text('Subjects', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).extension<AppTokens>()!.royal))),
              FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StaffSubjectAssignmentPage(staff: staff))), icon: const Icon(Icons.add_rounded), label: const Text('Assign Subject')),
            ])),
            for (final type in [CurriculumType.middle, CurriculumType.cambridge, CurriculumType.board])
              _assignmentTable(context, ref, type, rows.where((a) => a.curriculumType == type).toList()),
          ]),
        ),
      ),
    );
  }

  Widget _assignmentTable(BuildContext context, WidgetRef ref, String type, List<TeacherAssignment> rows) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(type == CurriculumType.cambridge ? 'Cambridge Subjects' : type == CurriculumType.board ? 'Board Subjects' : 'Subjects'),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(columns: const [DataColumn(label: Text('Subject')), DataColumn(label: Text('Class / Section / Period')), DataColumn(label: Text('Action'))], rows: [
        for (final a in rows) DataRow(cells: [DataCell(Text(a.subjectName)), DataCell(Text(a.className)), DataCell(Row(children: [
          TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StaffSubjectAssignmentPage(staff: staff, editing: a))), child: const Text('Edit')),
          TextButton(onPressed: () async { await ref.read(staffRepositoryProvider).removeAssignment(a.id); ref.invalidate(teacherAssignmentsProvider(staff.id)); }, child: const Text('Delete')),
        ]))]),
      ])),
    ]),
  );
}

/// Avatar + name + post + status strip at the top of the detail.
class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({required this.staff});

  final Staff staff;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final s = staff;
    final initials = s.fullName.trim().isEmpty
        ? '?'
        : s.fullName
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((w) => w[0].toUpperCase())
              .join();
    return AppCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: t.royal.withValues(alpha: 0.12),
            foregroundColor: t.royal,
            child: Text(
              initials,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.fullName,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${s.post}${s.teacherSubject != null ? ' · ${s.teacherSubject}' : ''}',
                  style: TextStyle(color: t.gray),
                ),
              ],
            ),
          ),
          StatusBadge.forStatus(s.status),
        ],
      ),
    );
  }
}

/// A titled card holding a two-column grid of label/value pairs.
class _Section extends StatelessWidget {
  const _Section(this.title, this.pairs);

  final String title;
  final List<_KV> pairs;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: t.royal,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                // Two columns when wide enough, one when narrow.
                final twoCol = constraints.maxWidth >= 560;
                final colWidth = twoCol
                    ? (constraints.maxWidth - 24) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    for (final p in pairs) SizedBox(width: colWidth, child: p),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// One "Label: value" pair. Renders an em dash for empty values.
class _KV extends StatelessWidget {
  const _KV(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final v = (value == null || value!.trim().isEmpty) ? '—' : value!.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w600, color: t.text),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(v, style: TextStyle(color: t.gray)),
        ),
      ],
    );
  }
}

/// A titled card rendering a small table for the repeatable
/// Qualification / Experience / Reference blocks.
class _RepeatableSection extends StatelessWidget {
  const _RepeatableSection(
    this.title, {
    required this.headers,
    required this.rows,
  });

  final String title;
  final List<String> headers;
  final List<List<String?>> rows;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: t.royal,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingTextStyle: TextStyle(
                  color: t.gray,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                dataTextStyle: TextStyle(color: t.text, fontSize: 13),
                columns: [for (final h in headers) DataColumn(label: Text(h))],
                rows: [
                  for (final r in rows)
                    DataRow(
                      cells: [
                        for (var i = 0; i < headers.length; i++)
                          DataCell(
                            Text(
                              (i < r.length &&
                                      (r[i]?.trim().isNotEmpty ?? false))
                                  ? r[i]!.trim()
                                  : '—',
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _fmtDate(DateTime? d) => d == null
    ? null
    : '${d.year}-${d.month.toString().padLeft(2, '0')}'
          '-${d.day.toString().padLeft(2, '0')}';
