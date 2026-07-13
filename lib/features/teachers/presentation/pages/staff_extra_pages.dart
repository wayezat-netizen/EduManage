/// Staff section satellite pages (audit §2): a KPI dashboard, the "Add New
/// Teacher / Staff" shortcuts (which auto-open the shared staff form), and the
/// Administrator (privilege) management pages. All reuse the one staff
/// repository + form — no forked staff data anywhere.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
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
              Text('Staff',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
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
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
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
              Text(value,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700)),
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
    return PageScaffold(
      title: 'Administrator',
      subtitle: 'Staff granted admin-panel access (privilege layer).',
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.admin_panel_settings_rounded,
        emptyTitle: 'No administrators',
        builder: (list) {
          final admins = list.where((s) => s.hasAdminPrivilege).toList();
          if (admins.isEmpty) {
            return const EmptyState(
              icon: Icons.admin_panel_settings_rounded,
              title: 'No administrators yet',
              message: 'Grant admin privilege from "Add Administrator".',
            );
          }
          return AppDataTable<Staff>(
            rows: admins,
            columns: [
              AppColumn(label: 'Name', cell: (s) => Text(s.fullName)),
              AppColumn(label: 'Post', cell: (s) => Text(s.post)),
              AppColumn(
                label: 'Contact',
                cell: (s) => Text(s.email ?? s.phone ?? '—'),
              ),
              AppColumn(
                label: '',
                cell: (s) => TextButton(
                  onPressed: () => _revoke(context, ref, s),
                  child: const Text('Revoke'),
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
  }
}

// ── Staff branch transfers (audit §2) ────────────────────────────────────────

/// A staff branch transfer (Phase-1 mock plain record; promoted to a freezed
/// entity + table with the Staff backend in Phase 2).
class StaffTransfer {
  const StaffTransfer({
    required this.staffName,
    required this.branch,
    required this.date,
    required this.inbound,
  });
  final String staffName;
  final String branch;
  final DateTime date;
  final bool inbound;
}

final staffTransfersProvider =
    NotifierProvider<StaffTransfersController, List<StaffTransfer>>(
        StaffTransfersController.new);

class StaffTransfersController extends Notifier<List<StaffTransfer>> {
  @override
  List<StaffTransfer> build() => [
        StaffTransfer(
            staffName: 'Radia Kausar',
            branch: 'City Campus',
            date: DateTime(2026, 5, 4),
            inbound: true),
        StaffTransfer(
            staffName: 'Imran Shah',
            branch: 'North Campus',
            date: DateTime(2026, 4, 1),
            inbound: false),
      ];

  void add(StaffTransfer t) => state = [...state, t];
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
      action: inbound
          ? FilledButton.icon(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Incoming'),
            )
          : null,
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
              ],
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final branch = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Incoming Transfer'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Staff Name')),
              TextField(
                  controller: branch,
                  decoration: const InputDecoration(labelText: 'From Branch')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    ref.read(staffTransfersProvider.notifier).add(
          StaffTransfer(
            staffName: name.text.trim(),
            branch: branch.text.trim(),
            date: DateTime.now(),
            inbound: true,
          ),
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

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(staffListControllerProvider);
    return PageScaffold(
      title: 'Add Administrator',
      subtitle: 'Grant admin-panel access to an existing staff member '
          '(audit §2 — admins are derived from Staff, not standalone).',
      child: AsyncView<List<Staff>>(
        value: staff,
        refresh: staffListControllerProvider,
        emptyIcon: Icons.badge_rounded,
        emptyTitle: 'No staff',
        builder: (list) {
          final eligible =
              list.where((s) => s.isActive && !s.hasAdminPrivilege).toList();
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _staffId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Staff Member'),
                  items: [
                    for (final s in eligible)
                      DropdownMenuItem(
                          value: s.id, child: Text('${s.fullName} — ${s.post}')),
                  ],
                  onChanged: (v) => setState(() => _staffId = v),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _staffId == null
                        ? null
                        : () => _grant(list.firstWhere((s) => s.id == _staffId)),
                    icon: const Icon(Icons.add_moderator_rounded),
                    label: const Text('Grant Admin Access'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _grant(Staff s) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(staffListControllerProvider.notifier)
        .updateStaff(s.copyWith(privilege: StaffPrivilege.admin));
    if (!mounted) return;
    setState(() => _staffId = null);
    messenger.showSnackBar(
      SnackBar(content: Text('${s.fullName} granted admin access.')),
    );
  }
}
