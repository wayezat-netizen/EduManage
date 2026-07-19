/// Staff section satellite pages (audit §2): the KPI dashboard, the "Add New
/// Teacher / Staff" routes, the branch-transfer logs, and the Administrator
/// (privilege) pages. All reuse the one staff repository + form — no forked
/// staff data anywhere.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/password_strength.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/staff.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';
import 'staff_detail_page.dart';
import 'staff_form_page.dart';

// ── Staff Dashboard ──────────────────────────────────────────────────────────

class StaffDashboardPage extends ConsumerStatefulWidget {
  const StaffDashboardPage({super.key});

  @override
  ConsumerState<StaffDashboardPage> createState() => _StaffDashboardPageState();
}

class _StaffDashboardPageState extends ConsumerState<StaffDashboardPage> {
  String _query = '';
  String? _post;

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(staffListControllerProvider);
    return PageScaffold(
      title: 'Staff Dashboard',
      subtitle: 'Headcount across posts and status, and the full active roster.',
      breadcrumbs: const ['Staff', 'Staff Dashboard'],
      icon: Icons.dashboard_rounded,
      action: FilledButton.icon(
        onPressed: () => showStaffForm(context),
        icon: const Icon(Icons.person_add_rounded, size: 18),
        label: const Text('Add Staff'),
      ),
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.badge_rounded,
        emptyTitle: 'No staff yet',
        emptyMessage: 'Add your first staff record to populate the dashboard.',
        builder: (list) {
          final active = list.where((s) => s.isActive).toList();
          final filtered = active.where((s) {
            final haystack = '${s.fullName} ${s.post}'.toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_post != null && s.post != _post) return false;
            return true;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(list, active),
              const SizedBox(height: 24),
              _PostBreakdown(active: active),
              const SizedBox(height: 24),
              PageSection(
                title: 'Active roster',
                subtitle: 'Everyone currently on staff.',
                child: AppDataTable<Staff>(
                  rows: filtered,
                  rowsPerPage: 10,
                  initialSortColumn: 0,
                  emptyIcon: Icons.filter_alt_off_rounded,
                  emptyTitle: active.isEmpty
                      ? 'No active staff'
                      : 'No matching staff',
                  emptyMessage: active.isEmpty
                      ? 'Every staff record is currently marked as left.'
                      : 'Nothing matches your search or filters.',
                  header: AppToolbar(
                    search: AppSearchField(
                      hintText: 'Search the roster…',
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                    filters: [
                      AppFilterDropdown<String>(
                        label: 'Post',
                        value: _post,
                        allLabel: 'All posts',
                        items: [
                          for (final p in active.map((s) => s.post).toSet())
                            (p, p),
                        ],
                        onChanged: (v) => setState(() => _post = v),
                      ),
                    ],
                    trailing: [
                      AppResultCount(
                        shown: filtered.length,
                        total: active.length,
                        noun: 'person',
                      ),
                    ],
                  ),
                  columns: [
                    AppColumn(
                      label: 'Name',
                      sortBy: (s) => s.fullName.toLowerCase(),
                      cell: (s) => InkWell(
                        onTap: () => openStaffDetail(context, s),
                        child: NameCell(
                          s.fullName,
                          subtitle: s.teacherSubject,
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
                      label: 'Date of Joining',
                      sortBy: (s) =>
                          s.joiningDate ??
                          DateTime.fromMillisecondsSinceEpoch(0),
                      cell: (s) => DateCell(s.joiningDate),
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
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(List<Staff> list, List<Staff> active) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final teaching = active
        .where((s) => !NonTeachingPostOptions.values.contains(s.post))
        .length;
    final nonTeaching = active.length - teaching;
    final admins = list.where((s) => s.hasAdminPrivilege).length;
    final left = list.length - active.length;

    return StatCardGrid(
      children: [
        StatCard(
          label: 'Total Staff',
          value: '${list.length}',
          icon: Icons.badge_rounded,
          caption: '$left vacated',
        ),
        StatCard(
          label: 'Teaching',
          value: '$teaching',
          icon: Icons.school_rounded,
          tint: t.green,
          caption: 'Active teachers',
        ),
        StatCard(
          label: 'Non-Teaching',
          value: '$nonTeaching',
          icon: Icons.groups_rounded,
          tint: t.violet,
          caption: 'Active support staff',
        ),
        StatCard(
          label: 'Administrators',
          value: '$admins',
          icon: Icons.admin_panel_settings_rounded,
          tint: t.amber,
          caption: 'Hold admin privilege',
        ),
      ],
    );
  }
}

/// Headcount per post, as proportional bars — turns the roster into something
/// an administrator can read at a glance instead of counting table rows.
class _PostBreakdown extends StatelessWidget {
  const _PostBreakdown({required this.active});

  final List<Staff> active;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    if (active.isEmpty) return const SizedBox.shrink();

    final counts = <String, int>{};
    for (final s in active) {
      counts[s.post] = (counts[s.post] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(6).toList();
    final max = top.first.value;

    return PageSection(
      title: 'Headcount by post',
      subtitle: top.length < entries.length
          ? 'Top ${top.length} of ${entries.length} posts'
          : 'Across every active post',
      child: AppCard(
        child: Column(
          children: [
            for (final e in top)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: 190,
                      child: Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: e.value / max,
                          minHeight: 8,
                          backgroundColor: t.bg2,
                          valueColor: AlwaysStoppedAnimation(t.royal),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(width: 28, child: CountCell(e.value)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Add New Teacher / Staff ─────────────────────────────────────────────────

/// The "Add New Teacher" / "Add New Staff" nav leaves. These render the shared
/// staff form inline (the sidebar stays visible) instead of the old behaviour
/// of showing an empty placeholder that auto-popped a modal over it.
class AddStaffPage extends ConsumerWidget {
  const AddStaffPage({super.key, required this.nonTeaching});

  final bool nonTeaching;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StaffFormView(
      defaultPost: nonTeaching
          ? NonTeachingPostOptions.values.first
          : TeacherPostOptions.values.first,
      // This route IS the shell's content, so there is nothing to pop —
      // both actions navigate to the list the new record lands in.
      onCancel: () => _leave(context),
      onSaved: () => _leave(context),
    );
  }

  void _leave(BuildContext context) {
    context.go(nonTeaching ? '/admin/staff-non-teaching' : '/admin/teachers');
  }
}

// ── Administrator (privilege management) ─────────────────────────────────────

class AdministratorPage extends ConsumerWidget {
  const AdministratorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffListControllerProvider);
    final signedInUser = ref.watch(authControllerProvider).valueOrNull;
    final t = Theme.of(context).extension<AppTokens>()!;

    return PageScaffold(
      title: 'Administrator',
      subtitle: 'Administrator accounts and the privileges assigned to them.',
      breadcrumbs: const ['Administrator'],
      icon: Icons.admin_panel_settings_rounded,
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.admin_panel_settings_rounded,
        emptyTitle: 'No staff records',
        emptyMessage: 'Administrators are granted from existing staff records.',
        builder: (list) {
          final admins = list.where((s) => s.hasAdminPrivilege).toList();
          final grantable = list
              .where((s) => s.isActive && !s.hasAdminPrivilege)
              .length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatCardGrid(
                maxColumns: 3,
                children: [
                  StatCard(
                    label: 'Administrators',
                    value: '${admins.length}',
                    icon: Icons.admin_panel_settings_rounded,
                    caption: 'With admin-panel access',
                  ),
                  StatCard(
                    label: 'Privilege Levels',
                    value: '${admins.map((s) => s.privilege).toSet().length}',
                    icon: Icons.workspace_premium_rounded,
                    tint: t.violet,
                    caption: 'In use across admins',
                  ),
                  StatCard(
                    label: 'Eligible Staff',
                    value: '$grantable',
                    icon: Icons.person_add_alt_rounded,
                    tint: t.green,
                    caption: 'Active, no privilege yet',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (signedInUser != null) ...[
                PageSection(
                  title: 'Signed in as',
                  subtitle: 'Your own administrator account.',
                  child: _SignedInCard(
                    name: signedInUser.fullName,
                    onChangePassword: () => showDialog<void>(
                      context: context,
                      builder: (_) =>
                          const _ChangeAdministratorPasswordDialog(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              PageSection(
                title: 'By privilege',
                subtitle:
                    'Revoking a privilege removes admin-panel access immediately.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final privilege
                        in StaffPrivilege.administratorValues) ...[
                      _AdministratorGroup(
                        title: StaffPrivilege.labelOf(privilege),
                        staff: list
                            .where((s) => s.privilege == privilege)
                            .toList(),
                        onRevoke: (s) => _revoke(context, ref, s),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref, Staff s) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Revoke admin access?',
      message: '${s.fullName} will lose admin-panel access.',
      confirmLabel: 'Revoke',
      destructive: true,
    );
    if (!ok) return;
    await ref
        .read(staffListControllerProvider.notifier)
        .updateStaff(s.copyWith(privilege: StaffPrivilege.none));
    if (context.mounted) {
      AppSnackbar.success(context, 'Admin access revoked for ${s.fullName}.');
    }
  }
}

/// One privilege level and everyone holding it. Renders a compact inline list
/// rather than a nested [AppDataTable] — a table inside a card inside a card
/// was double-chrome for what is usually one or two rows.
class _AdministratorGroup extends StatelessWidget {
  const _AdministratorGroup({
    required this.title,
    required this.staff,
    required this.onRevoke,
  });

  final String title;
  final List<Staff> staff;
  final ValueChanged<Staff> onRevoke;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: StatusBadge(
                  '${staff.length}',
                  tone: staff.isEmpty ? BadgeTone.neutral : BadgeTone.info,
                ),
              ),
            ],
          ),
          if (staff.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 8),
              child: Text(
                'No administrator assigned to this level.',
                style: TextStyle(fontSize: 13, color: t.grayLt),
              ),
            )
          else
            for (final s in staff)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: NameCell(
                        s.fullName,
                        subtitle: s.post,
                        icon: Icons.shield_rounded,
                      ),
                    ),
                    Expanded(child: ValueCell(s.username, muted: true)),
                    SizedBox(width: 120, child: DateCell(s.joiningDate)),
                    RowActions([
                      RowAction(
                        icon: Icons.remove_moderator_outlined,
                        tooltip: 'Revoke privilege',
                        danger: true,
                        onPressed: () => onRevoke(s),
                      ),
                    ]),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _SignedInCard extends StatelessWidget {
  const _SignedInCard({required this.name, required this.onChangePassword});

  final String name;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final narrow = MediaQuery.sizeOf(context).width < 640;
    final identity = Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.admin_panel_settings_rounded,
            color: t.royal,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Administrator',
                style: TextStyle(fontSize: 12.5, color: t.gray),
              ),
            ],
          ),
        ),
      ],
    );

    final action = AppButton(
      label: 'Change Password',
      icon: Icons.password_rounded,
      variant: AppButtonVariant.ghost,
      onPressed: onChangePassword,
    );

    return AppCard(
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [identity, const SizedBox(height: 14), action],
            )
          : Row(children: [Expanded(child: identity), action]),
    );
  }
}

/// Kept as a dialog on purpose: three fields, one focused action, and it must
/// stay available from anywhere without losing the page behind it.
class _ChangeAdministratorPasswordDialog extends ConsumerStatefulWidget {
  const _ChangeAdministratorPasswordDialog();

  @override
  ConsumerState<_ChangeAdministratorPasswordDialog> createState() =>
      _ChangeAdministratorPasswordDialogState();
}

class _ChangeAdministratorPasswordDialogState
    extends ConsumerState<_ChangeAdministratorPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _repeatPassword = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _repeatPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .changePassword(
          oldPassword: _oldPassword.text,
          newPassword: _newPassword.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      AppSnackbar.error(context, failure.message);
      return;
    }
    Navigator.pop(context);
    AppSnackbar.success(context, 'Your password has been changed.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppDialog(
      title: 'Change Password',
      width: responsiveDialogWidth(context, 460),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Old Password',
              controller: _oldPassword,
              required: true,
              obscureText: true,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'New Password',
              controller: _newPassword,
              required: true,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              validator: PasswordStrength.validate,
            ),
            if (_newPassword.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  PasswordStrength.label(_newPassword.text),
                  style: TextStyle(fontSize: 12, color: t.gray),
                ),
              ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Re-enter Password',
              controller: _repeatPassword,
              required: true,
              obscureText: true,
              validator: (value) =>
                  value == _newPassword.text ? null : 'Passwords do not match.',
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        AppButton(label: 'Change', loading: _saving, onPressed: _submit),
      ],
    );
  }
}

// ── Staff branch transfers (audit §2) ────────────────────────────────────────

/// A staff branch transfer (Phase-1 mock plain record; promoted to a freezed
/// entity + table with the Staff backend in Phase 2).
class StaffTransfer {
  const StaffTransfer({
    required this.id,
    required this.staffName,
    required this.branch,
    required this.date,
    required this.inbound,
  });

  final String id;
  final String staffName;
  final String branch;
  final DateTime date;
  final bool inbound;
}

final staffTransfersProvider =
    NotifierProvider<StaffTransfersController, List<StaffTransfer>>(
      StaffTransfersController.new,
    );

class StaffTransfersController extends Notifier<List<StaffTransfer>> {
  @override
  List<StaffTransfer> build() => [
    StaffTransfer(
      id: 'transfer-in-1',
      staffName: 'Radia Kausar',
      branch: 'City Campus',
      date: DateTime(2026, 5, 4),
      inbound: true,
    ),
    StaffTransfer(
      id: 'transfer-out-1',
      staffName: 'Imran Shah',
      branch: 'North Campus',
      date: DateTime(2026, 4, 1),
      inbound: false,
    ),
  ];

  void add(StaffTransfer t) => state = [...state, t];

  void update(StaffTransfer transfer) => state = [
    for (final t in state)
      if (t.id == transfer.id) transfer else t,
  ];
}

class StaffTransfersPage extends ConsumerStatefulWidget {
  const StaffTransfersPage({super.key, required this.inbound});

  final bool inbound;

  @override
  ConsumerState<StaffTransfersPage> createState() => _StaffTransfersPageState();
}

class _StaffTransfersPageState extends ConsumerState<StaffTransfersPage> {
  String _query = '';

  bool get _inbound => widget.inbound;

  @override
  void didUpdateWidget(covariant StaffTransfersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inbound != widget.inbound) _query = '';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final all = ref.watch(staffTransfersProvider);
    final scoped = all.where((x) => x.inbound == _inbound).toList();
    final filtered = scoped
        .where(
          (x) =>
              '${x.staffName} ${x.branch}'.toLowerCase().contains(_query),
        )
        .toList();

    final title = _inbound ? 'Transferred (In)' : 'Transferred (Out)';
    final thisYear = scoped
        .where((x) => x.date.year == DateTime.now().year)
        .length;

    return PageScaffold(
      title: title,
      subtitle: _inbound
          ? 'Staff arriving from other branches — finalise each one by adding them to Staff.'
          : 'Staff transferred out to other branches.',
      breadcrumbs: ['Staff', title],
      icon: _inbound ? Icons.login_rounded : Icons.logout_rounded,
      action: FilledButton.icon(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(_inbound ? 'New Incoming' : 'New Outgoing'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatCardGrid(
            maxColumns: 3,
            children: [
              StatCard(
                label: _inbound ? 'Incoming' : 'Outgoing',
                value: '${scoped.length}',
                icon: _inbound ? Icons.login_rounded : Icons.logout_rounded,
                tint: _inbound ? t.green : t.amber,
                caption: 'Recorded transfers',
              ),
              StatCard(
                label: 'This Year',
                value: '$thisYear',
                icon: Icons.calendar_today_rounded,
                caption: 'Since January',
              ),
              StatCard(
                label: 'Branches',
                value: '${scoped.map((x) => x.branch).toSet().length}',
                icon: Icons.apartment_rounded,
                tint: t.violet,
                caption: _inbound ? 'Sending staff here' : 'Receiving staff',
              ),
            ],
          ),
          const SizedBox(height: 24),
          PageSection(
            title: 'Transfer log',
            subtitle: _inbound
                ? 'Use "Add to Staff" to create the full staff record.'
                : 'A record of everyone who moved to another branch.',
            child: AppDataTable<StaffTransfer>(
              rows: filtered,
              rowsPerPage: 12,
              initialSortColumn: 2,
              initialSortAscending: false,
              emptyIcon: _inbound ? Icons.login_rounded : Icons.logout_rounded,
              emptyTitle: scoped.isEmpty
                  ? 'No transfers recorded'
                  : 'No matching transfers',
              emptyMessage: scoped.isEmpty
                  ? _inbound
                        ? 'Nobody has transferred in yet.'
                        : 'Nobody has transferred out yet.'
                  : 'Nothing matches your search.',
              header: AppToolbar(
                search: AppSearchField(
                  hintText: 'Search by staff name or branch…',
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
                trailing: [
                  AppResultCount(
                    shown: filtered.length,
                    total: scoped.length,
                    noun: 'transfer',
                  ),
                ],
              ),
              columns: [
                AppColumn(
                  label: 'Staff',
                  sortBy: (x) => x.staffName.toLowerCase(),
                  cell: (x) => NameCell(x.staffName, icon: Icons.person_rounded),
                ),
                AppColumn(
                  label: _inbound ? 'From Branch' : 'To Branch',
                  sortBy: (x) => x.branch.toLowerCase(),
                  cell: (x) => ValueCell(x.branch),
                ),
                AppColumn(
                  label: 'Date',
                  sortBy: (x) => x.date,
                  cell: (x) => DateCell(x.date),
                ),
                AppColumn(
                  label: 'Direction',
                  cell: (x) => StatusBadge(
                    x.inbound ? 'Transferred In' : 'Transferred Out',
                    tone: x.inbound ? BadgeTone.success : BadgeTone.warning,
                  ),
                ),
                AppColumn(
                  label: 'Actions',
                  cell: (x) => RowActions([
                    if (x.inbound)
                      RowAction(
                        icon: Icons.person_add_rounded,
                        tooltip: 'Add to staff',
                        onPressed: () => showStaffForm(
                          context,
                          defaultPost: TeacherPostOptions.values.first,
                        ),
                      ),
                    RowAction(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit transfer',
                      onPressed: () => _openForm(existing: x),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm({StaffTransfer? existing}) async {
    final editing = existing != null;
    await AppFormPage.push(
      context,
      title: editing
          ? 'Edit Transfer'
          : _inbound
          ? 'New Incoming Transfer'
          : 'New Outgoing Transfer',
      subtitle: _inbound
          ? 'Record a staff member arriving from another branch.'
          : 'Record a staff member moving to another branch.',
      icon: _inbound ? Icons.login_rounded : Icons.logout_rounded,
      breadcrumbs: [
        'Staff',
        _inbound ? 'Transferred (In)' : 'Transferred (Out)',
      ],
      submitLabel: editing ? 'Save Changes' : 'Record Transfer',
      successMessage: editing ? 'Transfer updated.' : 'Transfer recorded.',
      fields: [
        const SectionHeader(
          'Transfer details',
          subtitle: 'Who moved, and which branch they moved between.',
        ),
        const TextSpec('staffName', 'Staff Name', required: true),
        TextSpec(
          'branch',
          _inbound ? 'From Branch' : 'To Branch',
          required: true,
          hintText: 'Branch / campus name',
        ),
        const DateSpec('date', 'Transfer Date'),
      ],
      initialValues: {
        'staffName': existing?.staffName ?? '',
        'branch': existing?.branch ?? '',
        'date': existing?.date ?? DateTime.now(),
      },
      onSubmit: (values) async {
        final transfer = StaffTransfer(
          id: existing?.id ?? 'transfer-${DateTime.now().microsecondsSinceEpoch}',
          staffName: (values['staffName'] as String).trim(),
          branch: (values['branch'] as String).trim(),
          date: values['date'] as DateTime? ?? existing?.date ?? DateTime.now(),
          inbound: _inbound,
        );
        final controller = ref.read(staffTransfersProvider.notifier);
        if (editing) {
          controller.update(transfer);
        } else {
          controller.add(transfer);
        }
      },
    );
  }
}

// ── Add Administrator ────────────────────────────────────────────────────────

class AddAdministratorPage extends ConsumerWidget {
  const AddAdministratorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffListControllerProvider);

    return AsyncView<List<Staff>>(
      value: staff,
      refresh: staffListControllerProvider,
      emptyIcon: Icons.badge_rounded,
      emptyTitle: 'No staff records',
      emptyMessage:
          'Administrators are granted from existing staff, so add a staff '
          'member first.',
      builder: (list) {
        final eligible = list
            .where((s) => s.isActive && !s.hasAdminPrivilege)
            .toList();

        if (eligible.isEmpty) {
          return const PageScaffold(
            title: 'Add Administrator',
            subtitle: 'Grant admin-panel access to an existing staff member.',
            breadcrumbs: ['Administrator', 'Add Administrator'],
            icon: Icons.add_moderator_rounded,
            child: EmptyState(
              icon: Icons.how_to_reg_rounded,
              title: 'Everyone already has access',
              message:
                  'Every active staff member already holds an administrator '
                  'privilege. Revoke one first, or add a new staff member.',
            ),
          );
        }

        return AppFormView(
          title: 'Add Administrator',
          subtitle:
              'Admins are derived from Staff records (audit §2) — pick a staff '
              'member and grant them a privilege.',
          icon: Icons.add_moderator_rounded,
          breadcrumbs: const ['Administrator', 'Add Administrator'],
          sectionLabel: 'Administrator access',
          submitLabel: 'Grant Access',
          successMessage: 'Administrator added.',
          fields: [
            const SectionHeader(
              'Who',
              subtitle: 'Only active staff without a privilege are listed.',
            ),
            const DropdownSpec(
              'school',
              'School',
              required: true,
              items: [('demo-school', 'Smartech School')],
            ),
            const DropdownSpec(
              'postCategory',
              'Post Category',
              required: true,
              items: [
                ('Teachers', 'Teachers'),
                ('Admin Staff', 'Admin Staff'),
                ('Other Staff', 'Other Staff'),
              ],
            ),
            DropdownSpec(
              'staffId',
              'Staff Name',
              required: true,
              items: [
                for (final s in eligible) (s.id, '${s.fullName} — ${s.post}'),
              ],
            ),
            const SectionHeader(
              'Credentials',
              subtitle: 'Used to sign in to the administrator area.',
            ),
            TextSpec(
              'username',
              'Username',
              required: true,
              hintText: 'Min. 6 characters',
              validator: (v) =>
                  v.trim().length < 6 ? 'Use at least 6 characters.' : null,
            ),
            const FieldRow([
              TextSpec(
                'password',
                'Password',
                required: true,
                obscureText: true,
              ),
              TextSpec(
                'repeatPassword',
                'Re-enter Password',
                required: true,
                obscureText: true,
              ),
            ]),
            const SectionHeader(
              'Privilege',
              subtitle: 'Determines which parts of the admin area they see.',
            ),
            DropdownSpec(
              'privilege',
              'Privilege',
              required: true,
              items: [
                for (final p in StaffPrivilege.administratorValues)
                  (p, StaffPrivilege.labelOf(p)),
              ],
            ),
          ],
          initialValues: const {
            'school': 'demo-school',
            'postCategory': null,
            'staffId': null,
            'username': '',
            'password': '',
            'repeatPassword': '',
            'privilege': null,
          },
          onCancel: () {
            final nav = Navigator.of(context);
            if (nav.canPop()) nav.pop();
          },
          onSubmit: (v) async {
            final password = v['password'] as String? ?? '';
            final strength = PasswordStrength.validate(password);
            if (strength != null) throw Exception(strength);
            if (password != (v['repeatPassword'] as String? ?? '')) {
              throw Exception('Passwords do not match.');
            }
            final target = eligible.firstWhere((s) => s.id == v['staffId']);
            await ref
                .read(staffListControllerProvider.notifier)
                .updateStaff(
                  target.copyWith(
                    privilege: v['privilege'] as String,
                    username: (v['username'] as String).trim(),
                    password: password,
                  ),
                );
          },
        );
      },
    );
  }
}
