/// Staff (Teachers) management screen — admin-facing. Lists all staff with
/// post, admin privilege, and status, plus the write actions: add, edit, and a
/// confirmed transfer/mark-left toggle. Renders loading / empty / error states.
///
/// TODO(team): migrate the inline [DataTable] to the shared `AppDataTable` and
/// the form to `AppFormBuilder` once those design-system widgets land.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../controllers/staff_list_controller.dart';

class StaffListPage extends ConsumerWidget {
  const StaffListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staff = ref.watch(staffListControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teachers & Staff',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Manage staff records, posts, privileges, and status.',
                      style: TextStyle(color: t.gray),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.person_add_rounded),
                label: const Text('Add Staff'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          staff.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load staff',
              message: error is Failure ? error.message : error.toString(),
              action: FilledButton(
                onPressed: () => ref.invalidate(staffListControllerProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (list) => list.isEmpty
                ? EmptyState(
                    icon: Icons.badge_rounded,
                    title: 'No staff yet',
                    message: 'Add your first staff member to get started.',
                    action: FilledButton.icon(
                      onPressed: () => _openForm(context, ref),
                      icon: const Icon(Icons.person_add_rounded),
                      label: const Text('Add Staff'),
                    ),
                  )
                : _StaffTable(staff: list),
          ),
        ],
      ),
    );
  }

  static Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    Staff? existing,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _StaffFormDialog(existing: existing),
    );
  }
}

class _StaffTable extends ConsumerWidget {
  const _StaffTable({required this.staff});

  final List<Staff> staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingTextStyle: TextStyle(
              color: t.gray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            dataTextStyle: TextStyle(color: t.text, fontSize: 13),
            columns: const [
              DataColumn(label: Text('NAME')),
              DataColumn(label: Text('POST')),
              DataColumn(label: Text('PRIVILEGE')),
              DataColumn(label: Text('CONTACT')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('')),
            ],
            rows: [
              for (final s in staff)
                DataRow(
                  cells: [
                    DataCell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (s.qualification != null)
                            Text(
                              s.qualification!,
                              style: TextStyle(fontSize: 11, color: t.gray),
                            ),
                        ],
                      ),
                    ),
                    DataCell(Text(s.post)),
                    DataCell(
                      s.hasAdminPrivilege
                          ? const StatusBadge('Admin', tone: BadgeTone.info)
                          : Text('—', style: TextStyle(color: t.gray)),
                    ),
                    DataCell(Text(s.email ?? s.phone ?? '—')),
                    DataCell(StatusBadge.forStatus(s.status)),
                    DataCell(_RowActions(staff: s)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowActions extends ConsumerWidget {
  const _RowActions({required this.staff});

  final Staff staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final markingLeft = staff.isActive;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () =>
              StaffListPage._openForm(context, ref, existing: staff),
          child: const Text('Edit'),
        ),
        TextButton(
          onPressed: () => _toggleStatus(context, ref),
          child: Text(markingLeft ? 'Mark left' : 'Reinstate'),
        ),
      ],
    );
  }

  Future<void> _toggleStatus(BuildContext context, WidgetRef ref) async {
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
    await ref.read(staffListControllerProvider.notifier).setStatus(
          staffId: staff.id,
          status: markingLeft ? StaffStatus.left : StaffStatus.active,
        );
  }
}

/// Add/Edit staff form. Hand-rolled dialog (Phase 1) — replace with
/// `AppFormBuilder` when it lands.
class _StaffFormDialog extends ConsumerStatefulWidget {
  const _StaffFormDialog({this.existing});

  final Staff? existing;

  @override
  ConsumerState<_StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends ConsumerState<_StaffFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _post;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _qualification;
  late final TextEditingController _experience;
  late String _privilege;
  var _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _fullName = TextEditingController(text: e?.fullName ?? '');
    _post = TextEditingController(text: e?.post ?? 'Teacher');
    _email = TextEditingController(text: e?.email ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _qualification = TextEditingController(text: e?.qualification ?? '');
    _experience =
        TextEditingController(text: e?.experienceYears?.toString() ?? '');
    _privilege = e?.privilege ?? StaffPrivilege.none;
  }

  @override
  void dispose() {
    _fullName.dispose();
    _post.dispose();
    _email.dispose();
    _phone.dispose();
    _qualification.dispose();
    _experience.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final base = widget.existing;
    final staff = Staff(
      id: base?.id ?? 'new',
      schoolId: base?.schoolId ?? 'demo-school',
      fullName: _fullName.text.trim(),
      post: _post.text.trim(),
      privilege: _privilege,
      status: base?.status ?? StaffStatus.active,
      profileId: base?.profileId,
      email: _email.text.trim().isEmpty ? null : _email.text.trim(),
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      gender: base?.gender,
      qualification:
          _qualification.text.trim().isEmpty ? null : _qualification.text.trim(),
      experienceYears: int.tryParse(_experience.text.trim()),
      joiningDate: base?.joiningDate ?? DateTime.now(),
    );

    final notifier = ref.read(staffListControllerProvider.notifier);
    if (_isEdit) {
      await notifier.updateStaff(staff);
    } else {
      await notifier.addStaff(staff);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit Staff' : 'Add Staff'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _fullName,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _post,
                  decoration: const InputDecoration(
                    labelText: 'Post',
                    hintText: 'e.g. Teacher, Coordinator, Librarian',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _privilege,
                  decoration: const InputDecoration(labelText: 'Privilege'),
                  items: const [
                    DropdownMenuItem(
                      value: StaffPrivilege.none,
                      child: Text('None'),
                    ),
                    DropdownMenuItem(
                      value: StaffPrivilege.admin,
                      child: Text('Admin access'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _privilege = v ?? StaffPrivilege.none),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return null; // optional
                    return s.contains('@') ? null : 'Enter a valid email';
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _qualification,
                  decoration:
                      const InputDecoration(labelText: 'Qualification'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _experience,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Experience (years)',
                  ),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return null;
                    return int.tryParse(s) == null ? 'Enter a number' : null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
}
