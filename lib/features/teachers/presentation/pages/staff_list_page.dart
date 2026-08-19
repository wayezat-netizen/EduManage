/// Staff list screen — admin-facing. One page serves Teachers, Staff
/// (Non-Teaching) and Staff Vacated, since the audit (§2) defines those as
/// filtered views of a single Staff entity rather than three record types.
///
/// The Add/Edit form lives in `staff_form_page.dart` (a full page, not a
/// modal); this screen owns the list, its KPIs, filters and row actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';
import '../controllers/staff_providers.dart';
import 'staff_detail_page.dart';
import 'staff_extra_pages.dart';
import 'staff_form_page.dart';

export 'staff_form_page.dart' show showStaffForm;

/// Which slice of staff a [StaffListPage] shows.
enum StaffView { all, teaching, nonTeaching, vacated }

class StaffListPage extends ConsumerStatefulWidget {
  const StaffListPage({super.key, this.view = StaffView.all});

  final StaffView view;

  @override
  ConsumerState<StaffListPage> createState() => _StaffListPageState();
}

class _StaffListPageState extends ConsumerState<StaffListPage> {
  static const _nonTeaching = NonTeachingPostOptions.values;

  String _query = '';
  String? _post;

  StaffView get _view => widget.view;

  @override
  void didUpdateWidget(covariant StaffListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The router reuses this State when switching between the Teachers,
    // Non-Teaching and Vacated routes — a filter left over from one view must
    // not silently apply to the next.
    if (oldWidget.view != widget.view) {
      _query = '';
      _post = null;
    }
  }

  (String, String, IconData) get _header => switch (_view) {
    StaffView.teaching => (
      'Teachers',
      'Teaching staff — posts, subjects, privileges and status.',
      Icons.people_alt_rounded,
    ),
    StaffView.nonTeaching => (
      'Staff (Non-Teaching)',
      'Support staff — security, library, admin, hostel and more.',
      Icons.groups_rounded,
    ),
    StaffView.vacated => (
      'Staff Vacated',
      'Staff who have left the school. Reinstating restores them to active rosters.',
      Icons.person_off_rounded,
    ),
    StaffView.all => (
      'Teachers & Staff',
      'Manage staff records, posts, privileges and status.',
      Icons.badge_rounded,
    ),
  };

  bool _matches(Staff s) => switch (_view) {
    StaffView.teaching => s.isActive && !_nonTeaching.contains(s.post),
    StaffView.nonTeaching => s.isActive && _nonTeaching.contains(s.post),
    StaffView.vacated => !s.isActive,
    StaffView.all => true,
  };

  /// The post options offered by the filter — scoped to the current view so the
  /// Teachers page never offers "GARDENER".
  List<String> get _postOptions => switch (_view) {
    StaffView.teaching => TeacherPostOptions.values,
    StaffView.nonTeaching => NonTeachingPostOptions.values,
    _ => StaffPostOptions.values,
  };

  String get _defaultPost => _view == StaffView.nonTeaching
      ? NonTeachingPostOptions.values.first
      : TeacherPostOptions.values.first;

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(staffListControllerProvider);
    final (title, subtitle, icon) = _header;

    return PageScaffold(
      title: title,
      subtitle: subtitle,
      icon: icon,
      action: _view == StaffView.vacated
          ? null
          : FilledButton.icon(
              onPressed: () => showStaffForm(context, defaultPost: _defaultPost),
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('Add Staff'),
            ),
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.badge_rounded,
        emptyTitle: 'No staff yet',
        emptyMessage: 'Add your first staff record to get started.',
        builder: (all) {
          final scoped = all.where(_matches).toList();
          final filtered = scoped.where((s) {
            final haystack = [
              s.fullName,
              s.post,
              s.teacherSubject ?? '',
              s.email ?? '',
              s.phone ?? '',
              _addressLine(s) ?? '',
            ].join(' ').toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_post != null && s.post != _post) return false;
            return true;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(scoped, all),
              const SizedBox(height: 24),
              PageSection(
                title: title,
                subtitle: 'Search by name, post, subject or contact details.',
                child: AppDataTable<Staff>(
                  rows: filtered,
                  rowsPerPage: 12,
                  initialSortColumn: 0,
                  emptyIcon: scoped.isEmpty
                      ? Icons.badge_rounded
                      : Icons.filter_alt_off_rounded,
                  emptyTitle: scoped.isEmpty
                      ? 'No staff in this view'
                      : 'No matching staff',
                  emptyMessage: scoped.isEmpty
                      ? _view == StaffView.vacated
                            ? 'Nobody has left the school — this list stays empty until someone is marked as left.'
                            : 'No staff match this view yet. Add one to get started.'
                      : 'Nothing matches your search or filters.',
                  emptyAction: scoped.isEmpty && _view != StaffView.vacated
                      ? FilledButton.icon(
                          onPressed: () =>
                              showStaffForm(context, defaultPost: _defaultPost),
                          icon: const Icon(Icons.person_add_rounded, size: 18),
                          label: const Text('Add Staff'),
                        )
                      : null,
                  header: AppToolbar(
                    search: AppSearchField(
                      hintText: 'Search staff by name, post or contact…',
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                    filters: [
                      AppFilterDropdown<String>(
                        label: 'Post',
                        value: _post,
                        allLabel: 'All posts',
                        items: [for (final p in _postOptions) (p, p)],
                        onChanged: (v) => setState(() => _post = v),
                      ),
                    ],
                    trailing: [
                      AppResultCount(
                        shown: filtered.length,
                        total: scoped.length,
                        noun: 'record',
                      ),
                    ],
                  ),
                  columns: _columns(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<AppColumn<Staff>> _columns() {
    final t = Theme.of(context).extension<AppTokens>()!;
    return [
      AppColumn(
        label: 'Name',
        sortBy: (s) => s.fullName.toLowerCase(),
        cell: (s) => InkWell(
          onTap: () => openStaffDetail(context, s),
          borderRadius: BorderRadius.circular(t.radiusSm),
          child: NameCell(
            s.fullName,
            subtitle: s.qualification ?? s.teacherSubject,
            icon: Icons.person_rounded,
          ),
        ),
      ),
      AppColumn(
        label: 'Post',
        sortBy: (s) => s.post,
        cell: (s) => ValueCell(s.post),
      ),
      AppColumn(
        label: 'Assigned Subjects',
        cell: (s) => Consumer(
          builder: (context, ref, child) {
            final assignmentsAsync = ref.watch(teacherAssignmentsProvider(s.id));
            return assignmentsAsync.when(
              loading: () => const SizedBox(
                width: 14,
                height: 14,
                child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
              ),
              error: (err, stack) => Text('—', style: TextStyle(color: t.grayLt)),
              data: (list) {
                if (list.isEmpty) {
                  return Text('—', style: TextStyle(color: t.grayLt, fontSize: 13));
                }
                final formatted = list.map((a) => '${a.subjectName} (${a.className})').join(', ');
                return ValueCell(formatted, maxWidth: 220);
              },
            );
          },
        ),
      ),
      AppColumn(
        label: 'Contact',
        sortBy: (s) => s.email ?? '',
        cell: (s) => ValueCell(s.email ?? s.phone, maxWidth: 200),
      ),
      AppColumn(
        label: 'Location',
        sortBy: (s) => _addressLine(s) ?? '',
        cell: (s) => ValueCell(_addressLine(s), maxWidth: 200),
      ),
      AppColumn(
        label: 'Joined',
        sortBy: (s) => s.joiningDate ?? DateTime.fromMillisecondsSinceEpoch(0),
        cell: (s) => DateCell(s.joiningDate),
      ),
      AppColumn(
        label: 'Privilege',
        sortBy: (s) => s.privilege,
        cell: (s) => s.hasAdminPrivilege
            ? StatusBadge(
                StaffPrivilege.labelOf(s.privilege),
                tone: BadgeTone.info,
              )
            : const ValueCell(null),
      ),
      AppColumn(
        label: 'Status',
        sortBy: (s) => s.status,
        cell: (s) => StatusBadge.forStatus(s.status),
      ),
      AppColumn(
        label: 'Actions',
        cell: (s) => RowActions([
          RowAction(
            icon: Icons.visibility_outlined,
            tooltip: 'View full record',
            onPressed: () => openStaffDetail(context, s),
          ),
          RowAction(
            icon: Icons.edit_outlined,
            tooltip: 'Edit staff',
            onPressed: () => showStaffForm(context, existing: s),
          ),
          if (s.isActive)
            RowAction(
              icon: Icons.swap_horiz_rounded,
              tooltip: 'Transfer to another branch',
              onPressed: () => _transfer(s),
            ),
          RowAction(
            icon: s.isActive
                ? Icons.person_remove_outlined
                : Icons.restore_rounded,
            tooltip: s.isActive ? 'Mark as left' : 'Reinstate',
            danger: s.isActive,
            onPressed: () => _toggleStatus(s),
          ),
        ]),
      ),
    ];
  }

  Widget _summary(List<Staff> scoped, List<Staff> all) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final admins = scoped.where((s) => s.hasAdminPrivilege).length;
    final withLogin = scoped.where((s) => s.username != null).length;
    final posts = scoped.map((s) => s.post).toSet().length;

    // The vacated view counts different things than an active roster does.
    if (_view == StaffView.vacated) {
      final active = all.where((s) => s.isActive).length;
      return StatCardGrid(
        children: [
          StatCard(
            label: 'Vacated',
            value: '${scoped.length}',
            icon: Icons.person_off_rounded,
            tint: t.red,
            caption: 'Marked as left',
          ),
          StatCard(
            label: 'Still Active',
            value: '$active',
            icon: Icons.check_circle_outline_rounded,
            tint: t.green,
            caption: 'On active rosters',
          ),
          StatCard(
            label: 'Posts Affected',
            value: '$posts',
            icon: Icons.work_outline_rounded,
            tint: t.violet,
            caption: 'Distinct posts vacated',
          ),
          StatCard(
            label: 'Total Records',
            value: '${all.length}',
            icon: Icons.badge_rounded,
            tint: t.amber,
            caption: 'Active and vacated',
          ),
        ],
      );
    }

    return StatCardGrid(
      children: [
        StatCard(
          label: _view == StaffView.nonTeaching
              ? 'Support Staff'
              : _view == StaffView.teaching
              ? 'Teachers'
              : 'Total Staff',
          value: '${scoped.length}',
          icon: Icons.badge_rounded,
          caption: 'Currently active',
        ),
        StatCard(
          label: 'Distinct Posts',
          value: '$posts',
          icon: Icons.work_outline_rounded,
          tint: t.violet,
          caption: 'Represented in this view',
        ),
        StatCard(
          label: 'Administrators',
          value: '$admins',
          icon: Icons.admin_panel_settings_rounded,
          tint: t.green,
          caption: 'Hold admin privilege',
        ),
        StatCard(
          label: 'Site Logins',
          value: '$withLogin',
          icon: Icons.key_rounded,
          tint: t.amber,
          caption: '${scoped.length - withLogin} without a username',
        ),
      ],
    );
  }

  Future<void> _toggleStatus(Staff staff) async {
    final markingLeft = staff.isActive;
    // Explicit confirmation gate before the state-changing mutation (plan §1).
    final confirmed = await ConfirmDialog.show(
      context,
      title: markingLeft ? 'Mark staff as left?' : 'Reinstate staff?',
      message: markingLeft
          ? '${staff.fullName} will be marked as left and removed from active '
                'rosters. You can reinstate them later.'
          : '${staff.fullName} will be reinstated to active status.',
      confirmLabel: markingLeft ? 'Mark left' : 'Reinstate',
      destructive: markingLeft,
    );
    if (!confirmed) return;
    try {
      await ref
          .read(staffListControllerProvider.notifier)
          .setStatus(
            staffId: staff.id,
            status: markingLeft ? StaffStatus.left : StaffStatus.active,
          );
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not update the status: $e');
      return;
    }
    if (!mounted) return;
    AppSnackbar.success(
      context,
      markingLeft
          ? '${staff.fullName} marked as left.'
          : '${staff.fullName} reinstated.',
    );
  }

  /// Transfers the staff member to another branch: records an outbound transfer
  /// and marks them left from this branch (audit §2 "Transferred (Out)").
  /// Stays a small dialog on purpose — it is one field on an existing record,
  /// not a create/edit flow.
  Future<void> _transfer(Staff staff) async {
    await AppFormDialog.show(
      context,
      title: 'Transfer ${staff.fullName}',
      fields: const [
        TextSpec(
          'branch',
          'To Branch',
          required: true,
          hintText: 'Destination branch / campus',
        ),
      ],
      initialValues: const {'branch': ''},
      submitLabel: 'Transfer',
      successMessage: '${staff.fullName} transferred.',
      onSubmit: (values) async {
        final branch = (values['branch'] as String).trim();
        ref
            .read(staffTransfersProvider.notifier)
            .add(
              StaffTransfer(
                id: 'transfer-${DateTime.now().microsecondsSinceEpoch}',
                staffName: staff.fullName,
                branch: branch,
                date: DateTime.now(),
                inbound: false,
              ),
            );
        await ref
            .read(staffListControllerProvider.notifier)
            .setStatus(staffId: staff.id, status: StaffStatus.left);
      },
    );
  }
}

/// A one-line address summary (city / state / country, from the present
/// address) for the list's Location column.
String? _addressLine(Staff s) {
  final a = s.presentAddress;
  if (a == null) return null;
  final parts = [
    a.city,
    a.state,
    a.country,
  ].where((p) => p != null && p.trim().isNotEmpty).cast<String>().toList();
  return parts.isEmpty ? null : parts.join(', ');
}
