/// Read-only Staff / Teacher Detail screen (reference "Teacher Detail" page,
/// audit §2). Reached by clicking a staff member's name in the Staff Dashboard
/// or Teachers list. Shows the full record — identity, posting, the "Teacher
/// Site Authentication Detail", addresses, subject assignments and the
/// repeatable Qualification / Experience / Reference blocks — plus the actions
/// that operate on it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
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
    appPageRoute<void>(
      (_) => StaffDetailScreen(staffId: staff.id, initial: staff),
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
      subtitle:
          '${s.post}${s.teacherSubject != null ? ' · ${s.teacherSubject}' : ''}',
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
        if (!s.hasLoginAccount && AppConfig.isConfigured && supabaseIsReady)
          FilledButton.icon(
            onPressed: () => _provisionTeacherLogin(context, ref, s),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Create Teacher Login'),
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
                DetailSection(
                  'Personal Information',
                  Icons.person_outline_rounded,
                  [
                    DetailField('ID Card Number', s.idCardNumber),
                    DetailField('First Name', s.firstName),
                    DetailField('Last Name', s.lastName),
                    DetailField('Nationality', s.nationality),
                    DetailField('Gender', s.gender),
                    DetailField('Marital Status', s.maritalStatus),
                    DetailField('Date of Birth', _fmtDate(s.dateOfBirth)),
                    DetailField('Email', s.email),
                    DetailField('Phone', s.phone),
                    DetailField(
                      'NOC Availability',
                      s.nocConfirmed ? 'Available' : 'Not available',
                    ),
                    DetailField('Teacher Subject', s.teacherSubject),
                    DetailField('School', s.schoolName),
                    DetailField('Class Teacher Of', s.classTeacherOf),
                    DetailField('Comments', s.comments),
                  ],
                ),
                const SizedBox(height: 16),
                DetailSection('Posting', Icons.work_outline_rounded, [
                  DetailField('Post', s.post),
                  DetailField('Status', s.isActive ? 'Active' : 'Left'),
                  DetailField('Privilege', StaffPrivilege.labelOf(s.privilege)),
                  DetailField('Date of Joining', _fmtDate(s.joiningDate)),
                  DetailField(
                    'Previous Package',
                    s.previousPackage?.toString(),
                  ),
                  DetailField('Basic Salary', s.basicSalary?.toString()),
                  DetailField('Qualification', s.qualification),
                  DetailField('Remarks', s.remarks),
                ]),
                const SizedBox(height: 16),
                DetailSection('Site Authentication', Icons.key_outlined, [
                  DetailField('Username', s.username),
                  DetailField(
                    'Password',
                    s.password == null ? null : '••••••••',
                  ),
                  DetailField(
                    'Login account',
                    s.hasLoginAccount ? 'Provisioned' : 'Not provisioned',
                  ),
                ]),
                if (s.presentAddress != null) ...[
                  const SizedBox(height: 16),
                  DetailSection(
                    'Present Address',
                    Icons.home_outlined,
                    _addressPairs(s.presentAddress!),
                  ),
                ],
                if (s.permanentAddress != null) ...[
                  const SizedBox(height: 16),
                  DetailSection(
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

  List<DetailField> _addressPairs(StaffAddress a) => [
    DetailField('Address', a.address),
    DetailField('Town', a.town),
    DetailField('City', a.city),
    DetailField('State', a.state),
    DetailField('Postal Code', a.postalCode),
    DetailField('Phone', a.phone),
    DetailField('Mobile', a.mobile),
    DetailField('Country', a.country),
  ];
}

/// Creates the Auth/profile account through the admin-only Edge Function.
/// Passwords are never stored in Staff; the teacher is forced to replace this
/// temporary password on their first sign-in.
Future<void> _provisionTeacherLogin(
  BuildContext context,
  WidgetRef ref,
  Staff staff,
) async {
  if ((staff.email ?? '').trim().isEmpty) {
    AppSnackbar.warning(context, 'Add the teacher email first, then create their login.');
    return;
  }
  final password = TextEditingController();
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setLocal) => AlertDialog(
        title: const Text('Create Teacher Login'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A login will be created for ${staff.email}.',),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                enabled: !busy,
                decoration: const InputDecoration(
                  labelText: 'Temporary password',
                  hintText: 'At least 10 characters',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Share this password securely. The teacher must change it after first sign-in.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(dialog).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (password.text.trim().length < 10) {
                      AppSnackbar.warning(context, 'Use a temporary password of at least 10 characters.');
                      return;
                    }
                    setLocal(() => busy = true);
                    try {
                      await Supabase.instance.client.functions.invoke(
                        'provision-teacher-login',
                        body: {
                          'staffId': staff.id,
                          'temporaryPassword': password.text,
                        },
                      );
                      if (!dialog.mounted) return;
                      Navigator.of(dialog).pop();
                      ref.invalidate(staffListControllerProvider);
                      ref.invalidate(staffRepositoryProvider);
                      AppSnackbar.success(context, 'Teacher login created for ${staff.email}.');
                    } on FunctionException catch (e) {
                      final detail = e.details;
                      final message = detail is Map && detail['error'] is String
                          ? detail['error'] as String
                          : 'Could not create teacher login.';
                      if (dialog.mounted) AppSnackbar.error(context, message);
                    } catch (_) {
                      if (dialog.mounted) AppSnackbar.error(context, 'Could not create teacher login.');
                    } finally {
                      if (dialog.mounted) setLocal(() => busy = false);
                    }
                  },
            child: busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Create Login'),
          ),
        ],
      ),
    ),
  );
  password.dispose();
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
                message: '${staff.fullName} has no subject assignments yet.',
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
      appPageRoute<void>(
        (_) => StaffSubjectAssignmentPage(staff: staff, editing: editing),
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
              cell: (a) => ValueCell(a.classWithSlot, maxWidth: 340),
            ),
            AppColumn(
              label: 'Actions',
              cell: (a) => RowActions([
                RowAction(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit assignment',
                  onPressed: () => Navigator.of(context).push(
                    appPageRoute<void>(
                      (_) =>
                          StaffSubjectAssignmentPage(staff: staff, editing: a),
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
    try {
      await ref.read(staffRepositoryProvider).removeAssignment(a.id);
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Could not remove the assignment: $e');
      }
      return;
    }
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
