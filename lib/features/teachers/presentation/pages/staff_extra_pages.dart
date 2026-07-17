/// Staff section satellite pages (audit §2): a KPI dashboard, the "Add New
/// Teacher / Staff" shortcuts (which auto-open the shared staff form), and the
/// Administrator (privilege) management pages. All reuse the one staff
/// repository + form — no forked staff data anywhere.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/password_strength.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/staff.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';
import 'staff_detail_page.dart';
import 'staff_list_page.dart';

// ── Staff Dashboard ──────────────────────────────────────────────────────────

class StaffDashboardPage extends ConsumerWidget {
  const StaffDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffListControllerProvider);
    return PageScaffold(
      title: 'Staff Dashboard',
      subtitle: 'Headcount across posts and status.',
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.badge_rounded,
        emptyTitle: 'No staff',
        builder: (list) {
          final active = list.where((s) => s.isActive).toList();
          final teaching = active
              .where((s) => !NonTeachingPostOptions.values.contains(s.post))
              .length;
          final nonTeaching = active.length - teaching;
          final admins = list.where((s) => s.hasAdminPrivilege).length;
          final left = list.where((s) => !s.isActive).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _Kpi(label: 'Total Staff', value: '${list.length}'),
                  _Kpi(label: 'Teaching', value: '$teaching'),
                  _Kpi(label: 'Non-Teaching', value: '$nonTeaching'),
                  _Kpi(label: 'Administrators', value: '$admins'),
                  _Kpi(label: 'Vacated', value: '$left'),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Staff',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              active.isEmpty
                  ? const EmptyState(
                      icon: Icons.badge_rounded,
                      title: 'No active staff',
                    )
                  : AppDataTable<Staff>(
                      rows: active,
                      columns: [
                        AppColumn(
                          label: 'Name',
                          cell: (s) => TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 0),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: () => openStaffDetail(context, s),
                            child: Text(s.fullName),
                          ),
                        ),
                        AppColumn(label: 'Post', cell: (s) => Text(s.post)),
                        AppColumn(
                          label: 'Date Of Joining',
                          cell: (s) => Text(_fmtDate(s.joiningDate)),
                        ),
                        AppColumn(
                          label: 'Action',
                          cell: (s) => Wrap(children: [
                            TextButton(onPressed: () => openStaffDetail(context, s), child: const Text('View')),
                            TextButton(onPressed: () => showStaffForm(context, existing: s), child: const Text('Edit')),
                          ]),
                        ),
                      ],
                    ),
            ],
          );
        },
      ),
    );
  }
}

String _fmtDate(DateTime? d) => d == null
    ? '—'
    : '${d.year}-${d.month.toString().padLeft(2, '0')}'
          '-${d.day.toString().padLeft(2, '0')}';

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

// ── Add New Teacher / Staff (auto-open the shared form) ──────────────────────

class AddStaffPage extends ConsumerStatefulWidget {
  const AddStaffPage({super.key, required this.nonTeaching});

  final bool nonTeaching;

  @override
  ConsumerState<AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends ConsumerState<AddStaffPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    await showStaffForm(
      context,
      defaultPost: widget.nonTeaching
          ? NonTeachingPostOptions.values.first
          : TeacherPostOptions.values.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: widget.nonTeaching ? 'Add New Staff' : 'Add New Teacher',
      subtitle: 'Fill the staff record form.',
      action: FilledButton.icon(
        onPressed: _open,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Open Form'),
      ),
      child: const EmptyState(
        icon: Icons.person_add_alt_1_rounded,
        title: 'New staff record',
        message: 'The form opens automatically — or use "Open Form".',
      ),
    );
  }
}

// ── Administrator (privilege management) ─────────────────────────────────────

class AdministratorPage extends ConsumerWidget {
  const AdministratorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffListControllerProvider);
    final signedInUser = ref.watch(authControllerProvider).valueOrNull;
    return PageScaffold(
      title: 'Administrator',
      subtitle: 'Administrator accounts and their assigned privileges.',
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.admin_panel_settings_rounded,
        emptyTitle: 'No administrators',
        builder: (list) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (signedInUser != null)
                _AdministratorCard(
                  name: signedInUser.fullName,
                  date: DateTime.now(),
                  onChangePassword: () => showDialog<void>(
                    context: context,
                    builder: (_) => const _ChangeAdministratorPasswordDialog(),
                  ),
                ),
              for (final privilege in StaffPrivilege.administratorValues.skip(1)) ...[
                const SizedBox(height: 16),
                _AdministratorGroup(
                  title: StaffPrivilege.labelOf(privilege),
                  staff: list.where((s) => s.privilege == privilege).toList(),
                  onRevoke: (s) => _revoke(context, ref, s),
                ),
              ],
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
  }
}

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
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (staff.isEmpty)
          const Text('No administrator assigned.')
        else
          AppDataTable<Staff>(
            rows: staff,
            columns: [
              AppColumn(label: 'Name', cell: (s) => Text(s.fullName)),
              AppColumn(
                label: 'Date',
                cell: (s) => Text(_fmtDate(s.joiningDate)),
              ),
              AppColumn(
                label: 'Action',
                cell: (s) => TextButton(
                  onPressed: () => onRevoke(s),
                  child: const Text('Remove privilege'),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _AdministratorCard extends StatelessWidget {
  const _AdministratorCard({
    required this.name,
    required this.date,
    required this.onChangePassword,
  });

  final String name;
  final DateTime date;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        const Icon(Icons.admin_panel_settings_rounded),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Administrator', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('Name: $name'),
              Text('Date: ${_fmtDate(date)}'),
            ],
          ),
        ),
        AppButton(
          label: 'Change Password',
          icon: Icons.password_rounded,
          onPressed: onChangePassword,
        ),
      ],
    ),
  );
}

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
    final failure = await ref.read(authControllerProvider.notifier).changePassword(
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
  Widget build(BuildContext context) => AppDialog(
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
          const SizedBox(height: 12),
          AppTextField(
            label: 'New Password',
            controller: _newPassword,
            required: true,
            obscureText: true,
            onChanged: (_) => setState(() {}),
            validator: PasswordStrength.validate,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(PasswordStrength.label(_newPassword.text)),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Re-enter Password',
            controller: _repeatPassword,
            required: true,
            obscureText: true,
            validator: (value) => value == _newPassword.text
                ? null
                : 'Passwords do not match.',
          ),
        ],
      ),
    ),
    actions: [
      AppButton(
        label: 'Cancel',
        variant: AppButtonVariant.ghost,
        onPressed: _saving ? null : () => Navigator.pop(context),
      ),
      AppButton(label: 'Change', loading: _saving, onPressed: _submit),
    ],
  );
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
  void update(StaffTransfer transfer) => state = [for (final t in state) if (t.id == transfer.id) transfer else t];
}

class StaffTransfersPage extends ConsumerWidget {
  const StaffTransfersPage({super.key, required this.inbound});

  final bool inbound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(staffTransfersProvider);
    final rows = all.where((t) => t.inbound == inbound).toList();
    return PageScaffold(
      title: inbound ? 'Transferred (In)' : 'Transferred (Out)',
      subtitle: inbound
          ? 'Incoming staff from other branches — finalise with Add.'
          : 'Staff transferred to other branches (read-only log).',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(inbound ? 'New Incoming' : 'New Outgoing'),
      ),
      child: rows.isEmpty
          ? EmptyState(
              icon: inbound ? Icons.login_rounded : Icons.logout_rounded,
              title: 'No transfers',
            )
          : AppDataTable<StaffTransfer>(
              rows: rows,
              columns: [
                AppColumn(label: 'Staff', cell: (t) => Text(t.staffName)),
                AppColumn(label: 'Branch', cell: (t) => Text(t.branch)),
                AppColumn(
                  label: 'Date',
                  cell: (t) =>
                      Text('${t.date.day}/${t.date.month}/${t.date.year}'),
                ),
                AppColumn(label: 'Action', cell: (t) => Wrap(children: [
                  TextButton(onPressed: () => _view(context, t), child: const Text('View')),
                  TextButton(onPressed: () => _add(context, ref, existing: t), child: const Text('Edit')),
                ])),
              ],
            ),
    );
  }

  Future<void> _view(BuildContext context, StaffTransfer transfer) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(title: const Text('Transferred Teacher Details'), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Staff: ${transfer.staffName}'), Text('Branch: ${transfer.branch}'), Text('Date: ${_fmtDate(transfer.date)}'),
      Text('Transfer: ${transfer.inbound ? 'Transferred In' : 'Transferred Out'}'),
    ]), actions: [
      if (transfer.inbound)
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            showStaffForm(context, defaultPost: TeacherPostOptions.values.first);
          },
          icon: const Icon(Icons.person_add_rounded),
          label: const Text('Add to Staff'),
        ),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
    ]),
  );

  Future<void> _add(BuildContext context, WidgetRef ref, {StaffTransfer? existing}) async {
    await AppFormDialog.show(
      context,
      title: existing == null ? (inbound ? 'New Incoming Transfer' : 'New Outgoing Transfer') : 'Edit Transfer',
      fields: const [
        TextSpec('staffName', 'Staff Name', required: true),
        TextSpec('branch', 'From Branch'),
      ],
      initialValues: {'staffName': existing?.staffName ?? '', 'branch': existing?.branch ?? ''},
      submitLabel: existing == null ? 'Add' : 'Save',
      successMessage: 'Transfer added.',
      onSubmit: (values) async {
        final transfer = StaffTransfer(
          id: existing?.id ?? 'transfer-${DateTime.now().microsecondsSinceEpoch}',
          staffName: (values['staffName'] as String).trim(),
          branch: (values['branch'] as String).trim(),
          date: existing?.date ?? DateTime.now(),
          inbound: inbound,
        );
        final controller = ref.read(staffTransfersProvider.notifier);
        if (existing == null) {
          controller.add(transfer);
        } else {
          controller.update(transfer);
        }
      },
    );
  }
}

class AddAdministratorPage extends ConsumerStatefulWidget {
  const AddAdministratorPage({super.key});

  @override
  ConsumerState<AddAdministratorPage> createState() =>
      _AddAdministratorPageState();
}

class _AddAdministratorPageState extends ConsumerState<AddAdministratorPage> {
  String? _staffId;
  String? _privilege;
  String? _postCategory;
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _repeatPassword = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _repeatPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(staffListControllerProvider);
    return PageScaffold(
      title: 'Add Administrator',
      subtitle:
          'Grant admin-panel access to an existing staff member '
          '(audit §2 — admins are derived from Staff, not standalone).',
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.badge_rounded,
        emptyTitle: 'No staff',
        builder: (list) {
          final eligible = list
              .where((s) => s.isActive && !s.hasAdminPrivilege)
              .toList();
          return AppCard(
            child: Form(
              key: _formKey,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: 'demo-school',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'School'),
                  items: const [
                    DropdownMenuItem(
                      value: 'demo-school',
                      child: Text('Smartech School'),
                    ),
                  ],
                  onChanged: (_) {},
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _postCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Post Category'),
                  items: const [
                    DropdownMenuItem(value: 'Teachers', child: Text('Teachers')),
                    DropdownMenuItem(value: 'Admin Staff', child: Text('Admin Staff')),
                    DropdownMenuItem(value: 'Other Staff', child: Text('Other Staff')),
                  ],
                  validator: (v) => v == null ? 'Required' : null,
                  onChanged: (v) => setState(() => _postCategory = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _staffId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Staff Name'),
                  items: [
                    for (final s in eligible)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.fullName} — ${s.post}'),
                      ),
                  ],
                  validator: (v) => v == null ? 'Required' : null,
                  onChanged: (v) => setState(() => _staffId = v),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Username',
                  controller: _username,
                  required: true,
                  validator: (v) => v.length < 6 ? 'Use at least 6 characters.' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Password',
                  controller: _password,
                  required: true,
                  obscureText: true,
                  validator: PasswordStrength.validate,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Re-enter Password',
                  controller: _repeatPassword,
                  required: true,
                  obscureText: true,
                  validator: (v) => v == _password.text ? null : 'Passwords do not match.',
                ),
                const SizedBox(height: 16),
                Text('Select Privilege', style: Theme.of(context).textTheme.titleSmall),
                RadioGroup<String>(
                  groupValue: _privilege,
                  onChanged: (value) => setState(() => _privilege = value),
                  child: Column(
                    children: [
                      for (final privilege
                          in StaffPrivilege.administratorValues.skip(1))
                        RadioListTile<String>(
                          contentPadding: EdgeInsets.zero,
                          title: Text(StaffPrivilege.labelOf(privilege)),
                          value: privilege,
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: AppButton(
                    label: 'Add Administrator',
                    icon: Icons.add_moderator_rounded,
                    onPressed: () => _submit(list),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(List<Staff> staff) async {
    if (!_formKey.currentState!.validate()) return;
    if (_privilege == null) {
      AppSnackbar.error(context, 'Select an administrator privilege.');
      return;
    }
    await _grant(staff.firstWhere((s) => s.id == _staffId));
  }

  Future<void> _grant(Staff s) async {
    await ref
        .read(staffListControllerProvider.notifier)
        .updateStaff(s.copyWith(
          privilege: _privilege!,
          username: _username.text.trim(),
          password: _password.text,
        ));
    if (!mounted) return;
    setState(() {
      _staffId = null;
      _privilege = null;
      _username.clear();
      _password.clear();
      _repeatPassword.clear();
    });
    AppSnackbar.success(context, '${s.fullName} was added as an administrator.');
  }
}
