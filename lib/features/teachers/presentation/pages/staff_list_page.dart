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
import '../../domain/entities/staff_details.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';
import 'staff_detail_page.dart';
import 'staff_extra_pages.dart';

/// Which slice of staff a [StaffListPage] shows (audit §2: Teachers vs
/// non-teaching Staff are filtered views of one entity; Staff Vacated is the
/// "left" status view).
enum StaffView { all, teaching, nonTeaching, vacated }

/// Opens the Add/Edit staff form as a full page (not a pop-up). Public so the
/// "Add New Teacher / Staff" nav leaves and the list's Add/Edit actions all
/// reuse the exact same form.
Future<void> showStaffForm(
  BuildContext context, {
  Staff? existing,
  String? defaultPost,
}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            _StaffFormPage(existing: existing, defaultPost: defaultPost),
      ),
    );

class StaffListPage extends ConsumerWidget {
  const StaffListPage({super.key, this.view = StaffView.all});

  final StaffView view;

  static const _nonTeaching = NonTeachingPostOptions.values;

  (String, String) get _header => switch (view) {
        StaffView.teaching => (
            'Teachers',
            'Teaching staff — posts, subjects, privileges, and status.'
          ),
        StaffView.nonTeaching => (
            'Staff (Non-Teaching)',
            'Support staff — security, library, admin, hostel, and more.'
          ),
        StaffView.vacated => (
            'Staff Vacated',
            'Staff who have left the school (reinstate available).'
          ),
        StaffView.all => (
            'Teachers & Staff',
            'Manage staff records, posts, privileges, and status.'
          ),
      };

  bool _matches(Staff s) => switch (view) {
        StaffView.teaching => s.isActive && !_nonTeaching.contains(s.post),
        StaffView.nonTeaching => s.isActive && _nonTeaching.contains(s.post),
        StaffView.vacated => !s.isActive,
        StaffView.all => true,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final staff = ref.watch(staffListControllerProvider);
    final (title, subtitle) = _header;
    final defaultPost = view == StaffView.nonTeaching
        ? NonTeachingPostOptions.values.first
        : TeacherPostOptions.values.first;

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
                      title,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: t.gray)),
                  ],
                ),
              ),
              if (view != StaffView.vacated)
                FilledButton.icon(
                  onPressed: () =>
                      showStaffForm(context, defaultPost: defaultPost),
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
            data: (all) {
              final list = all.where(_matches).toList();
              return list.isEmpty
                  ? const EmptyState(
                      icon: Icons.badge_rounded,
                      title: 'No staff here',
                      message: 'No staff match this view yet.',
                    )
                  : _StaffTable(staff: list);
            },
          ),
        ],
      ),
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
              DataColumn(label: Text('ADDRESS')),
              DataColumn(label: Text('DATE OF JOINING')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('')),
            ],
            rows: [
              for (final s in staff)
                DataRow(
                  cells: [
                    DataCell(
                      InkWell(
                        onTap: () => openStaffDetail(context, s),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.fullName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: t.royal,
                              ),
                            ),
                            if (s.qualification != null)
                              Text(
                                s.qualification!,
                                style: TextStyle(fontSize: 11, color: t.gray),
                              ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(Text(s.post)),
                    DataCell(Text(_addressLine(s) ?? '—',
                        style: TextStyle(color: t.gray))),
                    DataCell(Text(_joiningLine(s))),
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
          onPressed: () => showStaffForm(context, existing: staff),
          child: const Text('Edit'),
        ),
        TextButton(
          onPressed: () => _toggleStatus(context, ref),
          child: Text(markingLeft ? 'Left' : 'Reinstate'),
        ),
        if (markingLeft)
          TextButton(
            onPressed: () => _transfer(context, ref),
            child: const Text('Transfer'),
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

  /// Transfers the staff member to another branch: records an outbound transfer
  /// and marks them left from this branch (audit §2 "Transferred (Out)").
  Future<void> _transfer(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'Transfer ${staff.fullName}',
      fields: const [
        TextSpec('branch', 'To Branch', required: true, hintText: 'Destination branch / campus'),
      ],
      initialValues: const {'branch': ''},
      submitLabel: 'Transfer',
      successMessage: '${staff.fullName} transferred.',
      onSubmit: (values) async {
        final branch = (values['branch'] as String).trim();
        ref.read(staffTransfersProvider.notifier).add(
              StaffTransfer(
                staffName: staff.fullName,
                branch: branch,
                date: DateTime.now(),
                inbound: false,
              ),
            );
        await ref.read(staffListControllerProvider.notifier).setStatus(
              staffId: staff.id,
              status: StaffStatus.left,
            );
      },
    );
  }
}

/// A one-line address summary for the Teachers table (city / state, from the
/// present address).
String? _addressLine(Staff s) {
  final a = s.presentAddress;
  if (a == null) return null;
  final parts = [a.city, a.state, a.country]
      .where((p) => p != null && p.trim().isNotEmpty)
      .cast<String>()
      .toList();
  return parts.isEmpty ? null : parts.join(', ');
}

String _joiningLine(Staff s) => s.joiningDate == null
    ? '—'
    : '${s.joiningDate!.year}-${s.joiningDate!.month.toString().padLeft(2, '0')}'
        '-${s.joiningDate!.day.toString().padLeft(2, '0')}';

/// Add/Edit staff form. Hand-rolled dialog (Phase 1) — replace with
/// `AppFormBuilder` when it lands. Carries the full "Add New Teacher" field set
/// documented in the audit (§2): basic info + NOC + subject/nationality, the
/// Compensation block, Present/Permanent Address, and the repeatable
/// Qualification/Experience/Reference 1–3 blocks.
///
/// Unlike the reference site, Add and Edit expose the SAME fields (the audit's
/// Edit-omits-Qualification/Experience/Reference asymmetry was deliberately not
/// copied — see plan §Phase 1). Login username/password are intentionally absent
/// (hashed credentials via Edge Function, plan §1/§2).
class _StaffFormPage extends ConsumerStatefulWidget {
  const _StaffFormPage({this.existing, this.defaultPost});

  final Staff? existing;
  final String? defaultPost;

  @override
  ConsumerState<_StaffFormPage> createState() => _StaffFormPageState();
}

/// The 8 sub-fields of one Present/Permanent Address block (audit §2).
class _AddressControllers {
  _AddressControllers(StaffAddress? a)
      : address = TextEditingController(text: a?.address ?? ''),
        town = TextEditingController(text: a?.town ?? ''),
        city = TextEditingController(text: a?.city ?? ''),
        state = TextEditingController(text: a?.state ?? ''),
        postalCode = TextEditingController(text: a?.postalCode ?? ''),
        phone = TextEditingController(text: a?.phone ?? ''),
        mobile = TextEditingController(text: a?.mobile ?? ''),
        country = TextEditingController(text: a?.country ?? '');

  final TextEditingController address;
  final TextEditingController town;
  final TextEditingController city;
  final TextEditingController state;
  final TextEditingController postalCode;
  final TextEditingController phone;
  final TextEditingController mobile;
  final TextEditingController country;

  void disposeAll() {
    for (final c in [
      address, town, city, state, postalCode, phone, mobile, country,
    ]) {
      c.dispose();
    }
  }

  StaffAddress? toEntityOrNull() {
    final a = StaffAddress(
      address: _blankToNull(address.text),
      town: _blankToNull(town.text),
      city: _blankToNull(city.text),
      state: _blankToNull(state.text),
      postalCode: _blankToNull(postalCode.text),
      phone: _blankToNull(phone.text),
      mobile: _blankToNull(mobile.text),
      country: _blankToNull(country.text),
    );
    final empty = a.address == null &&
        a.town == null &&
        a.city == null &&
        a.state == null &&
        a.postalCode == null &&
        a.phone == null &&
        a.mobile == null &&
        a.country == null;
    return empty ? null : a;
  }
}

/// One repeatable Qualification/Experience/Reference row's controllers. Uses a
/// generic 4-slot bag so the same widget builds all three block types.
class _RepeatableRow {
  _RepeatableRow(List<String?> initial)
      : fields = List.generate(
          4,
          (i) => TextEditingController(
            text: (i < initial.length ? initial[i] : null) ?? '',
          ),
        );

  final List<TextEditingController> fields;

  bool get isEmpty => fields.every((c) => c.text.trim().isEmpty);

  void disposeAll() {
    for (final c in fields) {
      c.dispose();
    }
  }
}

class _StaffFormPageState extends ConsumerState<_StaffFormPage> {
  final _formKey = GlobalKey<FormState>();

  // Basic info.
  late final TextEditingController _fullName;
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _idCardNumber;
  late final TextEditingController _nationality;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _comments;
  late final TextEditingController _pictureUrl;

  // Site login (reference "Teacher Site Authentication Detail"). New/Retype
  // password are write-only; blank means "keep the current password".
  late final TextEditingController _username;
  late final TextEditingController _newPassword;
  late final TextEditingController _retypePassword;

  // Compensation + meta.
  late final TextEditingController _previousPackage;
  late final TextEditingController _basicSalary;
  late final TextEditingController _remarks;
  late final TextEditingController _qualification; // legacy summary field

  // Non-text selections.
  late String _post;
  late String _privilege;
  String? _teacherSubject;
  String? _gender;
  String? _maritalStatus;
  bool _nocConfirmed = false;
  DateTime? _dateOfBirth;
  late DateTime _joiningDate;

  // Address blocks.
  late final _AddressControllers _presentAddress;
  late final _AddressControllers _permanentAddress;

  // Repeatable blocks — 3 rows each (audit: Qualification/Experience/Reference 1–3).
  late final List<_RepeatableRow> _qualifications;
  late final List<_RepeatableRow> _experiences;
  late final List<_RepeatableRow> _references;

  var _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _fullName = TextEditingController(text: e?.fullName ?? '');
    _firstName = TextEditingController(text: e?.firstName ?? '');
    _lastName = TextEditingController(text: e?.lastName ?? '');
    _idCardNumber = TextEditingController(text: e?.idCardNumber ?? '');
    _nationality = TextEditingController(text: e?.nationality ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _comments = TextEditingController(text: e?.comments ?? '');
    _pictureUrl = TextEditingController(text: e?.pictureUrl ?? '');
    _username = TextEditingController(text: e?.username ?? '');
    _newPassword = TextEditingController();
    _retypePassword = TextEditingController();
    _previousPackage =
        TextEditingController(text: e?.previousPackage?.toString() ?? '');
    _basicSalary =
        TextEditingController(text: e?.basicSalary?.toString() ?? '');
    _remarks = TextEditingController(text: e?.remarks ?? '');
    _qualification = TextEditingController(text: e?.qualification ?? '');

    _post = e?.post ?? widget.defaultPost ?? TeacherPostOptions.values.first;
    _privilege = e?.privilege ?? StaffPrivilege.none;
    _teacherSubject = e?.teacherSubject;
    _gender = e?.gender;
    _maritalStatus = e?.maritalStatus;
    _nocConfirmed = e?.nocConfirmed ?? false;
    _dateOfBirth = e?.dateOfBirth;
    _joiningDate = e?.joiningDate ?? DateTime.now();

    _presentAddress = _AddressControllers(e?.presentAddress);
    _permanentAddress = _AddressControllers(e?.permanentAddress);

    List<_RepeatableRow> rows(int count, List<String?> Function(int) at) =>
        List.generate(3, (i) => _RepeatableRow(i < count ? at(i) : const []));

    final quals = e?.qualifications ?? const <Qualification>[];
    _qualifications = rows(quals.length,
        (i) => [quals[i].institute, quals[i].examPassed, quals[i].yearSession]);

    final exps = e?.experiences ?? const <Experience>[];
    _experiences = rows(exps.length,
        (i) => [exps[i].organization, exps[i].position, exps[i].period]);

    final refs = e?.references ?? const <StaffReference>[];
    _references = rows(refs.length,
        (i) => [refs[i].name, refs[i].designation, refs[i].institute, refs[i].email]);
  }

  @override
  void dispose() {
    for (final c in [
      _fullName, _firstName, _lastName, _idCardNumber, _nationality,
      _email, _phone, _comments, _pictureUrl, _previousPackage, _basicSalary,
      _remarks, _qualification, _username, _newPassword, _retypePassword,
    ]) {
      c.dispose();
    }
    _presentAddress.disposeAll();
    _permanentAddress.disposeAll();
    for (final r in [..._qualifications, ..._experiences, ..._references]) {
      r.disposeAll();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final username = _username.text.trim();
    if (username.isNotEmpty && username.length < 6) {
      _snack('Username must be at least 6 characters.');
      return;
    }
    final newPass = _newPassword.text;
    if (newPass.isNotEmpty) {
      if (newPass.length < 6) {
        _snack('Password must be at least 6 characters.');
        return;
      }
      if (newPass != _retypePassword.text) {
        _snack('Passwords do not match.');
        return;
      }
    }
    setState(() => _submitting = true);

    final base = widget.existing;
    final staff = Staff(
      id: base?.id ?? 'new',
      schoolId: base?.schoolId ?? 'demo-school',
      fullName: _fullName.text.trim(),
      post: _post,
      privilege: _privilege,
      status: base?.status ?? StaffStatus.active,
      profileId: base?.profileId,
      firstName: _blankToNull(_firstName.text),
      lastName: _blankToNull(_lastName.text),
      idCardNumber: _blankToNull(_idCardNumber.text),
      nocConfirmed: _nocConfirmed,
      teacherSubject: _teacherSubject,
      nationality: _blankToNull(_nationality.text),
      gender: _gender,
      maritalStatus: _maritalStatus,
      dateOfBirth: _dateOfBirth,
      email: _blankToNull(_email.text),
      phone: _blankToNull(_phone.text),
      comments: _blankToNull(_comments.text),
      pictureUrl: _blankToNull(_pictureUrl.text),
      username: _blankToNull(_username.text),
      // Blank new-password keeps the existing one (edit); on add it stays null.
      password: _blankToNull(_newPassword.text) ?? base?.password,
      qualification: _blankToNull(_qualification.text),
      previousPackage: double.tryParse(_previousPackage.text.trim()),
      basicSalary: double.tryParse(_basicSalary.text.trim()),
      remarks: _blankToNull(_remarks.text),
      joiningDate: _joiningDate,
      presentAddress: _presentAddress.toEntityOrNull(),
      permanentAddress: _permanentAddress.toEntityOrNull(),
      qualifications: [
        for (final r in _qualifications)
          if (!r.isEmpty)
            Qualification(
              institute: _blankToNull(r.fields[0].text),
              examPassed: _blankToNull(r.fields[1].text),
              yearSession: _blankToNull(r.fields[2].text),
            ),
      ],
      experiences: [
        for (final r in _experiences)
          if (!r.isEmpty)
            Experience(
              organization: _blankToNull(r.fields[0].text),
              position: _blankToNull(r.fields[1].text),
              period: _blankToNull(r.fields[2].text),
            ),
      ],
      references: [
        for (final r in _references)
          if (!r.isEmpty)
            StaffReference(
              name: _blankToNull(r.fields[0].text),
              designation: _blankToNull(r.fields[1].text),
              institute: _blankToNull(r.fields[2].text),
              email: _blankToNull(r.fields[3].text),
            ),
      ],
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

  void _snack(String message) => AppSnackbar.error(context, message);

  @override
  Widget build(BuildContext context) {
    // Post dropdown must always contain the current value (post is an
    // extensible string, plan §2 — a custom/legacy value stays selectable).
    final postOptions = <String>{
      ...StaffPostOptions.values,
      _post,
    }.toList();

    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: Text(_isEdit ? 'Edit Staff' : 'Add Staff')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ---- Basic info -------------------------------------------
                const _FormSection('Basic Information'),
                _TwoUp(
                  left: DropdownButtonFormField<String>(
                    initialValue: _post,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Post *'),
                    items: [
                      for (final p in postOptions)
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) =>
                        setState(() => _post = v ?? postOptions.first),
                  ),
                  right: TextFormField(
                    controller: _idCardNumber,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'ID Card Number *'),
                  ),
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _firstName,
                    decoration:
                        const InputDecoration(labelText: 'First Name *'),
                  ),
                  right: TextFormField(
                    controller: _lastName,
                    decoration:
                        const InputDecoration(labelText: 'Last Name *'),
                  ),
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _fullName,
                    decoration: const InputDecoration(
                      labelText: 'Full name (display) *',
                    ),
                    validator: _required,
                  ),
                  right: DropdownButtonFormField<String>(
                    initialValue: _teacherSubject,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Teacher Subject'),
                    items: [
                      for (final s in TeacherSubjectOptions.values)
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: (v) => setState(() => _teacherSubject = v),
                  ),
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _nationality,
                    decoration: const InputDecoration(
                      labelText: 'Nationality',
                      hintText: 'Country',
                    ),
                  ),
                  right: TextFormField(
                    controller: _username,
                    decoration: const InputDecoration(
                      labelText: 'User Name',
                      hintText: 'Min. 6 characters',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      hintText: 'Min. 6 characters',
                    ),
                  ),
                  right: TextFormField(
                    controller: _retypePassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Re-type Password',
                    ),
                  ),
                ),
                if (_isEdit)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Leave password blank to keep the current one.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).extension<AppTokens>()!.gray,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                _RadioRow(
                  label: 'Gender',
                  options: GenderOptions.values,
                  value: _gender,
                  onChanged: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 8),
                _RadioRow(
                  label: 'Marital Status',
                  options: MaritalStatusOptions.values,
                  value: _maritalStatus,
                  onChanged: (v) => setState(() => _maritalStatus = v),
                ),
                const SizedBox(height: 8),
                _DateField(
                  label: 'Date of Birth',
                  value: _dateOfBirth,
                  onChanged: (d) => setState(() => _dateOfBirth = d),
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _pictureUrl,
                    decoration: const InputDecoration(
                      labelText: 'Picture (URL / path)',
                      hintText: 'Upload wired later',
                    ),
                  ),
                  right: DropdownButtonFormField<String>(
                    initialValue: _privilege,
                    isExpanded: true,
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
                ),
                const SizedBox(height: 12),
                _TwoUp(
                  left: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty) return null; // optional
                      return s.contains('@') ? null : 'Enter a valid email';
                    },
                  ),
                  right: TextFormField(
                    controller: _phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _comments,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Comments'),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _nocConfirmed,
                  onChanged: (v) => setState(() => _nocConfirmed = v ?? false),
                  title: const Text('NOC provided'),
                  subtitle: const Text(
                    'Optional — check if a No Objection Certificate is on file.',
                  ),
                ),

                // ---- Qualification 1–3 ------------------------------------
                const _FormSection('Qualification (1–3)'),
                for (var i = 0; i < _qualifications.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _RepeatableFields(
                    title: 'Qualification ${i + 1}',
                    labels: const ['Institute', 'Exam Passed', 'Year / Session'],
                    row: _qualifications[i],
                  ),
                ],

                // ---- Experience 1–3 ---------------------------------------
                const _FormSection('Experience (1–3)'),
                for (var i = 0; i < _experiences.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _RepeatableFields(
                    title: 'Experience ${i + 1}',
                    labels: const ['Organization', 'Position', 'Period'],
                    row: _experiences[i],
                  ),
                ],

                // ---- Present Address --------------------------------------
                const _FormSection('Present Address'),
                _AddressFields(controllers: _presentAddress),

                // ---- Permanent Address ------------------------------------
                const _FormSection('Permanent Address'),
                _AddressFields(controllers: _permanentAddress),

                // ---- Reference 1–3 ----------------------------------------
                const _FormSection('Reference (1–3)'),
                for (var i = 0; i < _references.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _RepeatableFields(
                    title: 'Reference ${i + 1}',
                    labels: const [
                      'Name',
                      'Designation',
                      'Institute',
                      'Email',
                    ],
                    row: _references[i],
                  ),
                ],

                // ---- Compensation -----------------------------------------
                const _FormSection('Compensation'),
                _TwoUp(
                  left: TextFormField(
                    controller: _previousPackage,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Previous Package'),
                  ),
                  right: TextFormField(
                    controller: _basicSalary,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Basic (salary)'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _qualification,
                  decoration: const InputDecoration(
                    labelText: 'Qualification (summary)',
                  ),
                ),
                const SizedBox(height: 8),
                _DateField(
                  label: 'Date of Joining *',
                  value: _joiningDate,
                  onChanged: (d) => setState(() => _joiningDate = d),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _remarks,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Remarks'),
                ),
              ],
                ),
              ),
            ),
          ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(top: BorderSide(color: t.border)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.text,
                onPressed:
                    _submitting ? null : () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
              AppButton(
                label: _isEdit ? 'Save' : 'Add',
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
}

String? _blankToNull(String v) => v.trim().isEmpty ? null : v.trim();

/// A bold section header used to group the form's sub-sections.
class _FormSection extends StatelessWidget {
  const _FormSection(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        title,
        // Match the shared schema forms' section label (see _SectionLabel in
        // core/widgets/app_form_builder.dart) so all forms read consistently.
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: t.navy,
        ),
      ),
    );
  }
}

/// Two form fields laid out side by side, stacking on narrow widths.
class _TwoUp extends StatelessWidget {
  const _TwoUp({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    );
  }
}

/// A labelled radio group (used for Gender and Marital Status).
class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return RadioGroup<String>(
      groupValue: value,
      onChanged: onChanged,
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(color: t.gray)),
          ),
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onChanged(o),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Radio<String>(value: o),
                    Text(o),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A read-only date field with a picker button.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value == null
                  ? 'Not set'
                  : '${value!.year}-${value!.month.toString().padLeft(2, '0')}'
                      '-${value!.day.toString().padLeft(2, '0')}',
            ),
          ),
          TextButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: value ?? DateTime(2000),
                firstDate: DateTime(1950),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) onChanged(picked);
            },
            child: const Text('Pick'),
          ),
        ],
      ),
    );
  }
}

/// The 8 sub-fields of a Present/Permanent Address block.
class _AddressFields extends StatelessWidget {
  const _AddressFields({required this.controllers});

  final _AddressControllers controllers;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: controllers.address,
          decoration: const InputDecoration(labelText: 'Address'),
        ),
        const SizedBox(height: 10),
        _TwoUp(
          left: TextFormField(
            controller: controllers.town,
            decoration: const InputDecoration(labelText: 'Town'),
          ),
          right: TextFormField(
            controller: controllers.city,
            decoration: const InputDecoration(labelText: 'City'),
          ),
        ),
        const SizedBox(height: 10),
        _TwoUp(
          left: TextFormField(
            controller: controllers.state,
            decoration: const InputDecoration(labelText: 'State'),
          ),
          right: TextFormField(
            controller: controllers.postalCode,
            decoration: const InputDecoration(labelText: 'Postal Code'),
          ),
        ),
        const SizedBox(height: 10),
        _TwoUp(
          left: TextFormField(
            controller: controllers.phone,
            decoration: const InputDecoration(labelText: 'Phone'),
          ),
          right: TextFormField(
            controller: controllers.mobile,
            decoration: const InputDecoration(labelText: 'Mobile'),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controllers.country,
          decoration: const InputDecoration(labelText: 'Country'),
        ),
      ],
    );
  }
}

/// A single Qualification/Experience/Reference row, built from a shared
/// [_RepeatableRow] and a label list (3 or 4 fields).
class _RepeatableFields extends StatelessWidget {
  const _RepeatableFields({
    required this.title,
    required this.labels,
    required this.row,
  });

  final String title;
  final List<String> labels;
  final _RepeatableRow row;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 12, color: t.gray),
        ),
        const SizedBox(height: 6),
        // Lay the row's short fields side by side so each repeatable block is a
        // single line instead of a tall stack (keeps the form low-scroll).
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: row.fields[i],
                  decoration: InputDecoration(labelText: labels[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
