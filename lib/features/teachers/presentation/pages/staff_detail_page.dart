/// Read-only Staff / Teacher Detail screen (reference "Teacher Detail" page,
/// audit §2). Reached by clicking a staff member's name in the Staff Dashboard
/// or Teachers list. Shows the full record — identity, posting, the "Teacher
/// Site Authentication Detail", addresses, subject assignments and the
/// repeatable Qualification / Experience / Reference blocks — plus the actions
/// that operate on it.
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
import 'staff_form_page.dart';
import 'staff_subject_assignment_page.dart';

/// Opens the read-only detail screen for [staff].
///
/// Pushed as a full-screen page on the current Navigator rather than a
/// go_router route — so it needs no route-table entry and works reliably
/// regardless of hot reload vs restart. The record is passed as [initial] for
/// an instant paint; the provider stays the source of truth (edits and status
/// changes reflect live).
void openStaffDetail(BuildContext context, Staff staff) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StaffDetailScreen(staffId: staff.id, initial: staff),
    ),
  );
}

/// Full-screen wrapper around [StaffDetailPage], used when the detail is pushed
/// over the admin shell. The page supplies its own header and back control, so
/// no `AppBar` is added here — that produced two stacked title bars.
class StaffDetailScreen extends StatelessWidget {
  const StaffDetailScreen({super.key, required this.staffId, this.initial});

  final String staffId;
  final Staff? initial;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: StaffDetailPage(
          staffId: staffId,
          initial: initial,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

class StaffDetailPage extends ConsumerWidget {
  const StaffDetailPage({
    super.key,
    required this.staffId,
    this.initial,
    this.onBack,
  });

  final String staffId;

  /// Optional pre-fetched record so the page paints instantly; the provider
  /// remains the source of truth.
  final Staff? initial;

  /// Shown as a back control in the header when the page was pushed.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffList = ref.watch(staffListControllerProvider);

    return staffList.when(
      loading: () => initial != null
          ? _Detail(staff: initial!, onBack: onBack)
          : const Center(child: CircularProgressIndicator()),
      error: (error, _) => PageScaffold(
        title: 'Staff Detail',
        subtitle: 'Staff record',
        breadcrumbs: const ['Staff', 'Detail'],
        icon: Icons.badge_rounded,
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load staff',
          message: '$error',
        ),
      ),
      data: (all) {
        final staff = all.where((s) => s.id == staffId).firstOrNull ?? initial;
        if (staff == null) {
          return PageScaffold(
            title: 'Staff Detail',
            subtitle: 'Staff record',
            breadcrumbs: const ['Staff', 'Detail'],
            icon: Icons.badge_rounded,
            child: EmptyState(
              icon: Icons.person_off_rounded,
              title: 'Staff not found',
              message: 'This record may have been removed.',
              action: onBack == null
                  ? null
                  : FilledButton.icon(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back'),
                    ),
            ),
          );
        }
        return _Detail(staff: staff, onBack: onBack);
      },
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.staff, this.onBack});

  final Staff staff;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = staff;

    return PageScaffold(
      title: s.fullName,
      subtitle: '${s.post}${s.teacherSubject != null ? ' · ${s.teacherSubject}' : ''}',
      breadcrumbs: const ['Staff', 'Staff Detail'],
      icon: Icons.badge_rounded,
      actions: [
        if (onBack != null)
          OutlinedButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
        FilledButton.icon(
          onPressed: () => showStaffForm(context, existing: s),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Edit Record'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdentityHeader(staff: s),
          const SizedBox(height: 24),

          PageSection(
            title: 'Record',
            subtitle: 'Everything captured for this staff member.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Section('Personal Information', Icons.person_outline_rounded, [
                  _KV('ID Card Number', s.idCardNumber),
                  _KV('First Name', s.firstName),
                  _KV('Last Name', s.lastName),
                  _KV('Nationality', s.nationality),
                  _KV('Gender', s.gender),
                  _KV('Marital Status', s.maritalStatus),
                  _KV('Date of Birth', _fmtDate(s.dateOfBirth)),
                  _KV('Email', s.email),
                  _KV('Phone', s.phone),
                  _KV(
                    'NOC Availability',
                    s.nocConfirmed ? 'Available' : 'Not available',
                  ),
                  _KV('Teacher Subject', s.teacherSubject),
                  _KV('School', s.schoolName),
                  _KV('Class Teacher Of', s.classTeacherOf),
                  _KV('Comments', s.comments),
                ]),
                const SizedBox(height: 16),
                _Section('Posting', Icons.work_outline_rounded, [
                  _KV('Post', s.post),
                  _KV('Status', s.isActive ? 'Active' : 'Left'),
                  _KV('Privilege', StaffPrivilege.labelOf(s.privilege)),
                  _KV('Date of Joining', _fmtDate(s.joiningDate)),
                  _KV('Previous Package', s.previousPackage?.toString()),
                  _KV('Basic Salary', s.basicSalary?.toString()),
                  _KV('Qualification', s.qualification),
                  _KV('Remarks', s.remarks),
                ]),
                const SizedBox(height: 16),
                _Section('Site Authentication', Icons.key_outlined, [
                  _KV('Username', s.username),
                  _KV('Password', s.password == null ? null : '••••••••'),
                  _KV(
                    'Login account',
                    s.hasLoginAccount ? 'Provisioned' : 'Not provisioned',
                  ),
                ]),
                if (s.presentAddress != null) ...[
                  const SizedBox(height: 16),
                  _Section(
                    'Present Address',
                    Icons.home_outlined,
                    _addressPairs(s.presentAddress!),
                  ),
                ],
                if (s.permanentAddress != null) ...[
                  const SizedBox(height: 16),
                  _Section(
                    'Permanent Address',
                    Icons.location_city_outlined,
                    _addressPairs(s.permanentAddress!),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),
          _AssignmentsSection(staff: s),

          if (s.qualifications.isNotEmpty ||
              s.experiences.isNotEmpty ||
              s.references.isNotEmpty) ...[
            const SizedBox(height: 24),
            PageSection(
              title: 'Background',
              subtitle: 'Qualifications, experience and references on file.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.qualifications.isNotEmpty)
                    _RepeatableSection(
                      'Qualification',
                      Icons.school_outlined,
                      headers: const [
                        'Exam Passed',
                        'Institute',
                        'Year / Session',
                      ],
                      rows: [
                        for (final q in s.qualifications)
                          [q.examPassed, q.institute, q.yearSession],
                      ],
                    ),
                  if (s.experiences.isNotEmpty)
                    _RepeatableSection(
                      'Experience',
                      Icons.timeline_outlined,
                      headers: const ['Organization', 'Position', 'Period'],
                      rows: [
                        for (final e in s.experiences)
                          [e.organization, e.position, e.period],
                      ],
                    ),
                  if (s.references.isNotEmpty)
                    _RepeatableSection(
                      'References',
                      Icons.contact_page_outlined,
                      headers: const [
                        'Name',
                        'Designation',
                        'Institute',
                        'Email',
                      ],
                      rows: [
                        for (final r in s.references)
                          [r.name, r.designation, r.institute, r.email],
                      ],
                    ),
                ],
              ),
            ),
          ],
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

/// The teacher's subject assignments, grouped by curriculum track.
class _AssignmentsSection extends ConsumerWidget {
  const _AssignmentsSection({required this.staff});

  final Staff staff;

  static const _tracks = [
    (CurriculumType.middle, 'School Subjects'),
    (CurriculumType.cambridge, 'Cambridge Subjects'),
    (CurriculumType.board, 'Board Subjects'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(teacherAssignmentsProvider(staff.id));

    return PageSection(
      title: 'Subject assignments',
      subtitle: 'What this teacher is scheduled to teach.',
      trailing: FilledButton.icon(
        onPressed: () => _assign(context),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Assign Subject'),
      ),
      child: assignments.when(
        loading: () => const AppCard(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
        error: (e, _) => AppCard(
          child: EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Could not load assignments',
            message: '$e',
          ),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return AppCard(
              child: EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'No subjects assigned',
                message:
                    '${staff.fullName} has no subject assignments yet.',
                action: FilledButton.icon(
                  onPressed: () => _assign(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Assign Subject'),
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (track, label) in _tracks)
                if (rows.any((a) => a.curriculumType == track))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _AssignmentTable(
                      title: label,
                      staff: staff,
                      rows: rows
                          .where((a) => a.curriculumType == track)
                          .toList(),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  void _assign(BuildContext context, {TeacherAssignment? editing}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            StaffSubjectAssignmentPage(staff: staff, editing: editing),
      ),
    );
  }
}

class _AssignmentTable extends ConsumerWidget {
  const _AssignmentTable({
    required this.title,
    required this.staff,
    required this.rows,
  });

  final String title;
  final Staff staff;
  final List<TeacherAssignment> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: t.gray,
            ),
          ),
        ),
        AppDataTable<TeacherAssignment>(
          rows: rows,
          rowsPerPage: 8,
          columns: [
            AppColumn(
              label: 'Subject',
              sortBy: (a) => a.subjectName.toLowerCase(),
              cell: (a) =>
                  NameCell(a.subjectName, icon: Icons.menu_book_rounded),
            ),
            AppColumn(
              label: 'Class / Section / Period',
              sortBy: (a) => a.className.toLowerCase(),
              cell: (a) => ValueCell(a.className, maxWidth: 340),
            ),
            AppColumn(
              label: 'Actions',
              cell: (a) => RowActions([
                RowAction(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit assignment',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StaffSubjectAssignmentPage(
                        staff: staff,
                        editing: a,
                      ),
                    ),
                  ),
                ),
                RowAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Remove assignment',
                  danger: true,
                  onPressed: () => _remove(context, ref, a),
                ),
              ]),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    TeacherAssignment a,
  ) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Remove assignment?',
      message:
          '${staff.fullName} will no longer be assigned to ${a.subjectName}.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(staffRepositoryProvider).removeAssignment(a.id);
    ref.invalidate(teacherAssignmentsProvider(staff.id));
    if (context.mounted) AppSnackbar.success(context, 'Assignment removed.');
  }
}

/// Avatar + name + post + status strip at the top of the detail.
class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({required this.staff});

  final Staff staff;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final s = staff;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final initials = s.fullName.trim().isEmpty
        ? '?'
        : s.fullName
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((w) => w[0].toUpperCase())
              .join();

    final avatar = Container(
      width: 68,
      height: 68,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: t.accentGradientDeep,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.fullName,
                style: TextStyle(
                  fontSize: narrow ? 19 : 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: t.text,
                ),
              ),
            ),
            const SizedBox(width: 12),
            StatusBadge.forStatus(s.status),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Chip(icon: Icons.work_outline_rounded, label: s.post),
            if (s.teacherSubject case final subject?)
              _Chip(icon: Icons.menu_book_outlined, label: subject),
            if (s.hasAdminPrivilege)
              _Chip(
                icon: Icons.admin_panel_settings_outlined,
                label: StaffPrivilege.labelOf(s.privilege),
              ),
            if (s.email case final email?)
              _Chip(icon: Icons.mail_outline_rounded, label: email),
            if (s.phone case final phone?)
              _Chip(icon: Icons.phone_outlined, label: phone),
            if (_fmtDate(s.joiningDate) case final joined?)
              _Chip(icon: Icons.event_outlined, label: 'Joined $joined'),
          ],
        ),
      ],
    );

    return AppCard(
      padding: EdgeInsets.all(narrow ? 20 : 26),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [avatar, const SizedBox(height: 16), details],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                avatar,
                const SizedBox(width: 20),
                Expanded(child: details),
              ],
            ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: t.gray),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: t.text,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled card holding a responsive grid of label/value pairs.
class _Section extends StatelessWidget {
  const _Section(this.title, this.icon, this.pairs);

  final String title;
  final IconData icon;
  final List<_KV> pairs;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: t.royal),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              // Up to three columns on a wide desktop, two on a tablet, one on
              // a phone — a 14-row block reads badly as a single tall column.
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              const gap = 24.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  for (final p in pairs) SizedBox(width: width, child: p),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One "Label / value" pair. Renders an em dash for empty values.
class _KV extends StatelessWidget {
  const _KV(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final empty = value == null || value!.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: t.gray)),
        const SizedBox(height: 3),
        Text(
          empty ? '—' : value!.trim(),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: empty ? t.grayLt : t.text,
          ),
        ),
      ],
    );
  }
}

/// A titled card rendering the repeatable Qualification / Experience /
/// Reference blocks as a compact table.
class _RepeatableSection extends StatelessWidget {
  const _RepeatableSection(
    this.title,
    this.icon, {
    required this.headers,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<String> headers;
  final List<List<String?>> rows;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(icon, size: 16, color: t.gray),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: t.gray,
                  ),
                ),
              ],
            ),
          ),
          AppDataTable<List<String?>>(
            rows: rows,
            rowsPerPage: 5,
            columns: [
              for (var i = 0; i < headers.length; i++)
                AppColumn(
                  label: headers[i],
                  cell: (r) => i == 0
                      ? NameCell(
                          (i < r.length && (r[i]?.trim().isNotEmpty ?? false))
                              ? r[i]!.trim()
                              : '—',
                        )
                      : ValueCell(i < r.length ? r[i] : null, maxWidth: 240),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String? _fmtDate(DateTime? d) => d == null
    ? null
    : '${d.day.toString().padLeft(2, '0')} '
          '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} '
          '${d.year}';
