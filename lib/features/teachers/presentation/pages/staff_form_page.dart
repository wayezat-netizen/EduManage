/// The one Add/Edit Staff form, for teachers and non-teaching staff alike.
///
/// Every field the audit (§2) requires is here — basic info, site login,
/// compensation, both address blocks and the repeatable Qualification /
/// Experience / Reference 1–3 blocks — but expressed as an [AppFormFieldSpec]
/// schema rather than ~650 lines of hand-wired controllers. It used to be a
/// 560px-wide modal, which is the wrong container for a 50-field record: the
/// form is now a full page, matching the "forms as pages" convention.
///
/// Add and Edit deliberately expose the SAME fields (the reference site's
/// Edit-omits-Qualification asymmetry was not copied — plan §Phase 1).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/staff_details.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';

/// Opens the Add/Edit staff form as a full page pushed over the shell. Public
/// so every entry point (Teachers list, Staff Dashboard, detail view, the
/// Transferred-In "Add to Staff" action) reuses the exact same form.
Future<bool> showStaffForm(
  BuildContext context, {
  Staff? existing,
  String? defaultPost,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => Consumer(
        builder: (context, ref, _) => Scaffold(
          backgroundColor: Theme.of(context).extension<AppTokens>()!.bg,
          body: SafeArea(
            child: StaffFormView(
              existing: existing,
              defaultPost: defaultPost,
              onCancel: () => Navigator.of(context).pop(false),
              onSaved: () => Navigator.of(context).pop(true),
            ),
          ),
        ),
      ),
    ),
  );
  return saved ?? false;
}

/// The form body. Rendered directly by the "Add New Teacher / Staff" routes
/// (so the sidebar stays visible) and wrapped by [showStaffForm] elsewhere.
class StaffFormView extends ConsumerStatefulWidget {
  const StaffFormView({
    super.key,
    this.existing,
    this.defaultPost,
    this.onSaved,
    this.onCancel,
  });

  final Staff? existing;
  final String? defaultPost;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;

  @override
  ConsumerState<StaffFormView> createState() => _StaffFormViewState();
}

class _StaffFormViewState extends ConsumerState<StaffFormView> {
  bool get _isEdit => widget.existing != null;

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    // Post is an extensible string (plan §2), so a custom/legacy value must
    // stay selectable rather than silently resetting to the first option.
    final post = e?.post ?? widget.defaultPost ?? TeacherPostOptions.values.first;
    final postOptions = <String>{...StaffPostOptions.values, post}.toList();

    return AppFormView(
      title: _isEdit ? 'Edit Staff' : 'Add Staff',
      subtitle: _isEdit
          ? 'Update ${e!.fullName}’s record.'
          : 'Create a staff record — teaching or non-teaching.',
      icon: Icons.badge_rounded,
      breadcrumbs: ['Staff', _isEdit ? 'Edit Staff' : 'Add Staff'],
      sectionLabel: 'Staff record',
      submitLabel: _isEdit ? 'Save Changes' : 'Add Staff',
      successMessage: _isEdit ? 'Staff record updated.' : 'Staff member added.',
      onCancel: widget.onCancel,
      onSaved: widget.onSaved,
      fields: _fields(postOptions),
      initialValues: _initialValues(),
      onSubmit: _submit,
    );
  }

  List<AppFormFieldSpec> _fields(List<String> postOptions) => [
    // ---- Basic information --------------------------------------------
    const SectionHeader(
      'Basic information',
      subtitle: 'Identity and posting.',
    ),
    FieldRow([
      DropdownSpec(
        'post',
        'Post',
        required: true,
        items: [for (final p in postOptions) (p, p)],
      ),
      const TextSpec(
        'idCardNumber',
        'ID Card Number',
        required: true,
        keyboardType: TextInputType.number,
      ),
    ]),
    const FieldRow([
      TextSpec('firstName', 'First Name', required: true),
      TextSpec('lastName', 'Last Name', required: true),
    ]),
    const TextSpec(
      'fullName',
      'Full Name (display)',
      required: true,
      hintText: 'Shown across rosters, timetables and reports',
    ),
    FieldRow([
      DropdownSpec(
        'teacherSubject',
        'Teacher Subject',
        items: [for (final s in TeacherSubjectOptions.values) (s, s)],
      ),
      const TextSpec('nationality', 'Nationality'),
    ]),
    const FieldRow([
      RadioSpec(
        'gender',
        'Gender',
        required: true,
        options: GenderOptions.values,
      ),
      RadioSpec(
        'maritalStatus',
        'Marital Status',
        options: MaritalStatusOptions.values,
      ),
    ]),
    const FieldRow([
      DateSpec('dateOfBirth', 'Date of Birth', required: true),
      DateSpec('joiningDate', 'Date of Joining', required: true),
    ]),
    const FieldRow([
      TextSpec(
        'email',
        'Email',
        required: true,
        keyboardType: TextInputType.emailAddress,
      ),
      TextSpec('phone', 'Phone', required: true),
    ]),
    const FieldRow([
      TextSpec('schoolName', 'School'),
      TextSpec('classTeacherOf', 'Class Teacher Of'),
    ]),
    const TextSpec(
      'pictureUrl',
      'Picture (URL / path)',
      hintText: 'Upload wired later — path placeholder for now',
    ),
    const TextSpec('comments', 'Comments', maxLines: 2),
    const CheckboxSpec(
      'nocConfirmed',
      'NOC provided',
      subtitle: 'Check if a No Objection Certificate is on file.',
    ),

    // ---- Site login ----------------------------------------------------
    SectionHeader(
      'Site login',
      subtitle: _isEdit
          ? 'Leave the password blank to keep the current one.'
          : 'Optional — a login can be provisioned later.',
    ),
    FieldRow([
      const TextSpec(
        'username',
        'User Name',
        hintText: 'Min. 6 characters',
      ),
      DropdownSpec(
        'privilege',
        'Privilege',
        required: true,
        items: [
          (StaffPrivilege.none, 'No administrator access'),
          for (final p in StaffPrivilege.administratorValues)
            (p, StaffPrivilege.labelOf(p)),
        ],
      ),
    ]),
    const FieldRow([
      TextSpec(
        'newPassword',
        'New Password',
        obscureText: true,
        hintText: 'Min. 6 characters',
      ),
      TextSpec('retypePassword', 'Re-type Password', obscureText: true),
    ]),

    // ---- Qualification / Experience / Reference 1–3 --------------------
    const SectionHeader(
      'Qualification',
      subtitle: 'Up to three entries — leave a row blank to skip it.',
    ),
    for (var i = 0; i < 3; i++)
      FieldRow([
        TextSpec('qual${i}Institute', 'Institute ${i + 1}'),
        TextSpec('qual${i}Exam', 'Exam Passed ${i + 1}'),
        TextSpec('qual${i}Year', 'Year / Session ${i + 1}'),
      ]),

    const SectionHeader(
      'Experience',
      subtitle: 'Up to three entries — leave a row blank to skip it.',
    ),
    for (var i = 0; i < 3; i++)
      FieldRow([
        TextSpec('exp${i}Org', 'Organization ${i + 1}'),
        TextSpec('exp${i}Position', 'Position ${i + 1}'),
        TextSpec('exp${i}Period', 'Period ${i + 1}'),
      ]),

    const SectionHeader(
      'References',
      subtitle: 'Up to three entries — leave a row blank to skip it.',
    ),
    for (var i = 0; i < 3; i++) ...[
      FieldRow([
        TextSpec('ref${i}Name', 'Name ${i + 1}'),
        TextSpec('ref${i}Designation', 'Designation ${i + 1}'),
      ]),
      FieldRow([
        TextSpec('ref${i}Institute', 'Institute ${i + 1}'),
        TextSpec('ref${i}Email', 'Email ${i + 1}'),
      ]),
    ],

    // ---- Addresses ------------------------------------------------------
    const SectionHeader('Present address'),
    ..._addressFields('present'),
    const SectionHeader('Permanent address'),
    ..._addressFields('permanent'),

    // ---- Compensation ---------------------------------------------------
    const SectionHeader(
      'Compensation',
      subtitle: 'Package details and any joining remarks.',
    ),
    const FieldRow([
      MoneySpec('previousPackage', 'Previous Package'),
      MoneySpec('basicSalary', 'Basic Salary'),
    ]),
    const TextSpec('qualification', 'Qualification (summary)'),
    const TextSpec('remarks', 'Remarks', maxLines: 2),
  ];

  static List<AppFormFieldSpec> _addressFields(String prefix) => [
    TextSpec('${prefix}Address', 'Address'),
    FieldRow([
      TextSpec('${prefix}Town', 'Town'),
      TextSpec('${prefix}City', 'City'),
    ]),
    FieldRow([
      TextSpec('${prefix}State', 'State'),
      TextSpec('${prefix}PostalCode', 'Postal Code'),
    ]),
    FieldRow([
      TextSpec('${prefix}Phone', 'Phone'),
      TextSpec('${prefix}Mobile', 'Mobile'),
    ]),
    TextSpec('${prefix}Country', 'Country'),
  ];

  Map<String, dynamic> _initialValues() {
    final e = widget.existing;
    final quals = e?.qualifications ?? const <Qualification>[];
    final exps = e?.experiences ?? const <Experience>[];
    final refs = e?.references ?? const <StaffReference>[];

    return {
      'post': e?.post ?? widget.defaultPost ?? TeacherPostOptions.values.first,
      'idCardNumber': e?.idCardNumber ?? '',
      'firstName': e?.firstName ?? '',
      'lastName': e?.lastName ?? '',
      'fullName': e?.fullName ?? '',
      'teacherSubject': e?.teacherSubject,
      'nationality': e?.nationality ?? '',
      'gender': e?.gender,
      'maritalStatus': e?.maritalStatus,
      'dateOfBirth': e?.dateOfBirth,
      'joiningDate': e?.joiningDate ?? DateTime.now(),
      'email': e?.email ?? '',
      'phone': e?.phone ?? '',
      'schoolName': e?.schoolName ?? '',
      'classTeacherOf': e?.classTeacherOf ?? '',
      'pictureUrl': e?.pictureUrl ?? '',
      'comments': e?.comments ?? '',
      'nocConfirmed': e?.nocConfirmed ?? false,
      'username': e?.username ?? '',
      'privilege': e?.privilege ?? StaffPrivilege.none,
      'newPassword': '',
      'retypePassword': '',
      for (var i = 0; i < 3; i++) ...{
        'qual${i}Institute': i < quals.length ? quals[i].institute ?? '' : '',
        'qual${i}Exam': i < quals.length ? quals[i].examPassed ?? '' : '',
        'qual${i}Year': i < quals.length ? quals[i].yearSession ?? '' : '',
        'exp${i}Org': i < exps.length ? exps[i].organization ?? '' : '',
        'exp${i}Position': i < exps.length ? exps[i].position ?? '' : '',
        'exp${i}Period': i < exps.length ? exps[i].period ?? '' : '',
        'ref${i}Name': i < refs.length ? refs[i].name ?? '' : '',
        'ref${i}Designation': i < refs.length ? refs[i].designation ?? '' : '',
        'ref${i}Institute': i < refs.length ? refs[i].institute ?? '' : '',
        'ref${i}Email': i < refs.length ? refs[i].email ?? '' : '',
      },
      ..._addressValues('present', e?.presentAddress),
      ..._addressValues('permanent', e?.permanentAddress),
      'previousPackage': e?.previousPackage ?? 0.0,
      'basicSalary': e?.basicSalary ?? 0.0,
      'qualification': e?.qualification ?? '',
      'remarks': e?.remarks ?? '',
    };
  }

  static Map<String, dynamic> _addressValues(String p, StaffAddress? a) => {
    '${p}Address': a?.address ?? '',
    '${p}Town': a?.town ?? '',
    '${p}City': a?.city ?? '',
    '${p}State': a?.state ?? '',
    '${p}PostalCode': a?.postalCode ?? '',
    '${p}Phone': a?.phone ?? '',
    '${p}Mobile': a?.mobile ?? '',
    '${p}Country': a?.country ?? '',
  };

  Future<void> _submit(Map<String, dynamic> v) async {
    String? s(String key) {
      final raw = v[key];
      final text = raw is String ? raw.trim() : '';
      return text.isEmpty ? null : text;
    }

    // Credential rules preserved from the original form; thrown so
    // AppFormView surfaces them through its own error path.
    final username = s('username');
    if (username != null && username.length < 6) {
      throw Exception('Username must be at least 6 characters.');
    }
    final newPassword = v['newPassword'] as String? ?? '';
    if (newPassword.isNotEmpty) {
      if (newPassword.length < 6) {
        throw Exception('Password must be at least 6 characters.');
      }
      if (newPassword != (v['retypePassword'] as String? ?? '')) {
        throw Exception('Passwords do not match.');
      }
    }
    final email = s('email');
    if (email != null && !email.contains('@')) {
      throw Exception('Enter a valid email address.');
    }

    StaffAddress? address(String p) {
      final a = StaffAddress(
        address: s('${p}Address'),
        town: s('${p}Town'),
        city: s('${p}City'),
        state: s('${p}State'),
        postalCode: s('${p}PostalCode'),
        phone: s('${p}Phone'),
        mobile: s('${p}Mobile'),
        country: s('${p}Country'),
      );
      final empty = [
        a.address,
        a.town,
        a.city,
        a.state,
        a.postalCode,
        a.phone,
        a.mobile,
        a.country,
      ].every((f) => f == null);
      return empty ? null : a;
    }

    final base = widget.existing;
    double? money(String key) {
      final raw = v[key];
      final value = raw is num ? raw.toDouble() : null;
      return (value == null || value == 0) ? null : value;
    }

    final staff = Staff(
      id: base?.id ?? 'new',
      schoolId: base?.schoolId ?? 'demo-school',
      fullName: (v['fullName'] as String).trim(),
      post: v['post'] as String,
      privilege: v['privilege'] as String? ?? StaffPrivilege.none,
      status: base?.status ?? StaffStatus.active,
      profileId: base?.profileId,
      firstName: s('firstName'),
      lastName: s('lastName'),
      idCardNumber: s('idCardNumber'),
      nocConfirmed: v['nocConfirmed'] as bool? ?? false,
      teacherSubject: v['teacherSubject'] as String?,
      nationality: s('nationality'),
      gender: v['gender'] as String?,
      maritalStatus: v['maritalStatus'] as String?,
      dateOfBirth: v['dateOfBirth'] as DateTime?,
      email: email,
      phone: s('phone'),
      comments: s('comments'),
      pictureUrl: s('pictureUrl'),
      schoolName: s('schoolName'),
      classTeacherOf: s('classTeacherOf'),
      username: username,
      // A blank new password keeps the existing one on edit.
      password: newPassword.isEmpty ? base?.password : newPassword,
      qualification: s('qualification'),
      previousPackage: money('previousPackage'),
      basicSalary: money('basicSalary'),
      remarks: s('remarks'),
      joiningDate: v['joiningDate'] as DateTime? ?? DateTime.now(),
      presentAddress: address('present'),
      permanentAddress: address('permanent'),
      qualifications: [
        for (var i = 0; i < 3; i++)
          if (s('qual${i}Institute') != null ||
              s('qual${i}Exam') != null ||
              s('qual${i}Year') != null)
            Qualification(
              institute: s('qual${i}Institute'),
              examPassed: s('qual${i}Exam'),
              yearSession: s('qual${i}Year'),
            ),
      ],
      experiences: [
        for (var i = 0; i < 3; i++)
          if (s('exp${i}Org') != null ||
              s('exp${i}Position') != null ||
              s('exp${i}Period') != null)
            Experience(
              organization: s('exp${i}Org'),
              position: s('exp${i}Position'),
              period: s('exp${i}Period'),
            ),
      ],
      references: [
        for (var i = 0; i < 3; i++)
          if (s('ref${i}Name') != null ||
              s('ref${i}Designation') != null ||
              s('ref${i}Institute') != null ||
              s('ref${i}Email') != null)
            StaffReference(
              name: s('ref${i}Name'),
              designation: s('ref${i}Designation'),
              institute: s('ref${i}Institute'),
              email: s('ref${i}Email'),
            ),
      ],
    );

    final notifier = ref.read(staffListControllerProvider.notifier);
    if (_isEdit) {
      await notifier.updateStaff(staff);
    } else {
      await notifier.addStaff(staff);
    }
  }
}
