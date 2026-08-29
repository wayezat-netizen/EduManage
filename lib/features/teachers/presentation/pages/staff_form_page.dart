import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/staff_details.dart';
import '../../domain/staff_options.dart';
import '../controllers/staff_list_controller.dart';

/// ---------------------------------------------------------------------------
/// Palette — 1 primary + 2 accents + neutrals. Section headers are colour
/// coded so the long form reads as separate, scannable blocks.
/// ---------------------------------------------------------------------------
class _P {
  static const primary = Color(0xFF2F6BFF); // Profile
  static const teal = Color(0xFF0E9384); // Qualifications
  static const amber = Color(0xFFB25E09); // Experience
  static const slate = Color(0xFF5A6B8C); // Address

  static const bg = Color(0xFFF4F7FC);
  static const card = Colors.white;
  static const border = Color(0xFFE2E8F3);
  static const ink = Color(0xFF10203C);
  static const muted = Color(0xFF6B7A99);
}

/// Opens the Add/Edit staff form as a full page pushed over the shell.
Future<bool> showStaffForm(
  BuildContext context, {
  Staff? existing,
  String? defaultPost,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    appPageRoute(
      (_) => Consumer(
        builder: (context, ref, _) => Scaffold(
          backgroundColor:
              Theme.of(context).extension<AppTokens>()?.bg ?? _P.bg,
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

  final _formKey = GlobalKey<FormState>();
  final _scrollCtrl = ScrollController();
  bool _saving = false;

  // ── Profile ───────────────────────────────────────────────────────────────
  // NOTE: not `late` on purpose — a `late` field survives a hot reload
  // uninitialized (initState does not re-run), which throws
  // LateInitializationError inside build. An empty default is always safe.
  String _post = '';
  String? _teacherSubject;
  String? _gender;
  String _privilege = StaffPrivilege.none;
  DateTime? _dateOfBirth;
  DateTime _joiningDate = DateTime.now();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _fullName = TextEditingController();
  final _idCard = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _classTeacherOf = TextEditingController();
  final _qualificationSummary = TextEditingController();
  final _comments = TextEditingController();

  // ── Qualifications (2 slots) ──────────────────────────────────────────────
  final _qualInstitute = [TextEditingController(), TextEditingController()];
  final _qualExam = [TextEditingController(), TextEditingController()];
  final _qualYear = [TextEditingController(), TextEditingController()];

  // ── Experience (2 slots) ──────────────────────────────────────────────────
  final _expOrg = [TextEditingController(), TextEditingController()];
  final _expPosition = [TextEditingController(), TextEditingController()];
  final _expPeriod = [TextEditingController(), TextEditingController()];

  // ── Address ───────────────────────────────────────────────────────────────
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController();

  /// Photo — picked from the device, uploaded to Supabase Storage immediately,
  /// the public URL is what gets saved with the staff record.
  String? _avatarUrl;
  bool _uploadingPhoto = false;

  /// One certificate/degree document per qualification slot.
  final List<String?> _qualDocUrls = [null, null];
  final List<bool> _qualDocUploading = [false, false];

  bool _fullNameTouchedByUser = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;

    _post = _resolveInitialPost(e?.post ?? widget.defaultPost);
    _teacherSubject = e?.teacherSubject;
    _gender = e?.gender;
    // Anything that isn't one of the administrator grants means no admin
    // access — which is how `StaffPrivilege.labelOf` already reads an
    // unrecognised value, and what a record holding a role ('teacher') means.
    final privilege = e?.privilege ?? StaffPrivilege.none;
    _privilege = StaffPrivilege.administratorValues.contains(privilege)
        ? privilege
        : StaffPrivilege.none;
    _dateOfBirth = e?.dateOfBirth;
    _joiningDate = e?.joiningDate ?? DateTime.now();

    _firstName.text = e?.firstName ?? '';
    _lastName.text = e?.lastName ?? '';
    _fullName.text = e?.fullName ?? '';
    _idCard.text = e?.idCardNumber ?? '';
    _email.text = e?.email ?? '';
    _phone.text = e?.phone ?? '';
    _classTeacherOf.text = e?.classTeacherOf ?? '';
    _qualificationSummary.text = e?.qualification ?? '';
    _comments.text = e?.comments ?? '';

    final a = e?.presentAddress;
    _address.text = a?.address ?? '';
    _city.text = a?.city ?? '';
    _country.text = a?.country ?? '';

    final quals = e?.qualifications ?? const [];
    for (var i = 0; i < 2 && i < quals.length; i++) {
      _qualInstitute[i].text = quals[i].institute ?? '';
      _qualExam[i].text = quals[i].examPassed ?? '';
      _qualYear[i].text = quals[i].yearSession ?? '';
      _qualDocUrls[i] = quals[i].documentUrl;
    }

    final exps = e?.experiences ?? const [];
    for (var i = 0; i < 2 && i < exps.length; i++) {
      _expOrg[i].text = exps[i].organization ?? '';
      _expPosition[i].text = exps[i].position ?? '';
      _expPeriod[i].text = exps[i].period ?? '';
    }

    _avatarUrl = e?.pictureUrl;

    // Keep the display name in sync while it hasn't been edited by hand.
    _firstName.addListener(_syncFullName);
    _lastName.addListener(_syncFullName);
  }

  /// Picks a valid starting value for the Post dropdown. Never throws, even if
  /// [StaffPostOptions.values] happens to be empty.
  String _resolveInitialPost(String? preferred) {
    if (preferred != null && preferred.trim().isNotEmpty) return preferred;
    final options = StaffPostOptions.values;
    return options.isNotEmpty ? options.first : 'Teacher';
  }

  void _syncFullName() {
    if (_isEdit || _fullNameTouchedByUser) return;
    final joined = [_firstName.text.trim(), _lastName.text.trim()]
        .where((p) => p.isNotEmpty)
        .join(' ');
    if (_fullName.text != joined) _fullName.text = joined;
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    for (final c in [
      _firstName,
      _lastName,
      _fullName,
      _idCard,
      _email,
      _phone,
      _classTeacherOf,
      _qualificationSummary,
      _comments,
      _address,
      _city,
      _country,
      ..._qualInstitute,
      ..._qualExam,
      ..._qualYear,
      ..._expOrg,
      ..._expPosition,
      ..._expPeriod,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ───────────────────────────── uploads ──────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true, // required for web; harmless elsewhere
      );
    } catch (e) {
      // The picker itself can fail (no platform implementation, permission
      // denied). Outside the try it escaped uncaught and the button read dead.
      _toast('Could not open the file picker: $e', error: true);
      return;
    }
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final path =
          'staff/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      await supabase.storage.from(StorageBuckets.avatars).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
      final url =
          supabase.storage.from(StorageBuckets.avatars).getPublicUrl(path);
      setState(() => _avatarUrl = url);
    } catch (e) {
      _toast('Photo upload failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  /// Picks and uploads a certificate/degree document for qualification [i]
  /// (0 or 1). Accepts any file type — degree scans are often PDFs.
  Future<void> _pickAndUploadQualDoc(int i) async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
    } catch (e) {
      _toast('Could not open the file picker: $e', error: true);
      return;
    }
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;

    setState(() => _qualDocUploading[i] = true);
    try {
      final path =
          'staff/qualifications/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      await supabase.storage.from(StorageBuckets.documents).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
      final url =
          supabase.storage.from(StorageBuckets.documents).getPublicUrl(path);
      setState(() => _qualDocUrls[i] = url);
    } catch (e) {
      _toast('Document upload failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _qualDocUploading[i] = false);
    }
  }

  void _toast(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFB42318) : _P.ink,
      ),
    );
  }

  // ───────────────────────────── build ────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Self-heals after a hot reload where initState did not re-run.
    if (_post.isEmpty) _post = _resolveInitialPost(widget.defaultPost);

    final postOptions = <String>{...StaffPostOptions.values, _post}.toList();
    final subjectOptions = <String>{
      ...TeacherSubjectOptions.values,
      if (_teacherSubject != null && _teacherSubject!.isNotEmpty)
        _teacherSubject!,
    }.toList();

    return Column(
      children: [
        _TopBar(
          title: _isEdit ? 'Edit Staff' : 'Add Staff',
          onClose: _saving ? null : widget.onCancel,
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 760;
                return ListView(
                  controller: _scrollCtrl,
                  padding: EdgeInsets.fromLTRB(
                    wide ? 28 : 16,
                    20,
                    wide ? 28 : 16,
                    28,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1 ── PROFILE
                            _SectionCard(
                              accent: _P.primary,
                              icon: Icons.badge_rounded,
                              title: 'Profile Information',
                              subtitle: _isEdit
                                  ? 'Update ${widget.existing!.fullName}\u2019s personal details and role.'
                                  : 'Start with who this staff member is and their role at the school.',
                              children: [
                                _PhotoPicker(
                                  url: _avatarUrl,
                                  uploading: _uploadingPhoto,
                                  onTap: _pickAndUploadPhoto,
                                ),
                                const _Gap(),
                                const _Divider(),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _text(
                                    _firstName,
                                    'First Name',
                                    required: true,
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  _text(
                                    _lastName,
                                    'Last Name',
                                    required: true,
                                    icon: Icons.person_outline_rounded,
                                  ),
                                ),
                                const _Gap(),
                                _text(
                                  _fullName,
                                  'Full Name (as shown on rosters & reports)',
                                  required: true,
                                  icon: Icons.drive_file_rename_outline_rounded,
                                  onChanged: (_) =>
                                      _fullNameTouchedByUser = true,
                                ),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _dropdown<String>(
                                    label: 'Post (job title)',
                                    value: _post,
                                    required: true,
                                    icon: Icons.work_outline_rounded,
                                    items: [for (final p in postOptions) (p, p)],
                                    onChanged: (v) =>
                                        setState(() => _post = v ?? _post),
                                  ),
                                  _dropdown<String?>(
                                    label: 'Subject Taught',
                                    value: _teacherSubject,
                                    icon: Icons.menu_book_rounded,
                                    hint: 'Not applicable',
                                    items: [
                                      for (final s in subjectOptions) (s, s),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _teacherSubject = v),
                                  ),
                                ),
                                const _Gap(),
                                _GenderPicker(
                                  value: _gender,
                                  onChanged: (v) => setState(() => _gender = v),
                                ),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _dateField(
                                    label: 'Date of Birth',
                                    value: _dateOfBirth,
                                    onPick: (d) =>
                                        setState(() => _dateOfBirth = d),
                                  ),
                                  _dateField(
                                    label: 'Date of Joining',
                                    value: _joiningDate,
                                    required: true,
                                    onPick: (d) => setState(
                                      () => _joiningDate = d ?? _joiningDate,
                                    ),
                                  ),
                                ),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _text(
                                    _phone,
                                    'Phone',
                                    required: true,
                                    icon: Icons.call_outlined,
                                    hint: 'A number they can be reached on',
                                    keyboardType: TextInputType.phone,
                                  ),
                                  _text(
                                    _email,
                                    'Email',
                                    icon: Icons.mail_outline_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) {
                                      final t = (v ?? '').trim();
                                      if (t.isEmpty) return null;
                                      return t.contains('@')
                                          ? null
                                          : 'Enter a valid email address';
                                    },
                                  ),
                                ),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _text(
                                    _idCard,
                                    'ID Card Number',
                                    icon: Icons.credit_card_rounded,
                                    hint: 'CNIC or staff ID, if they have one',
                                    keyboardType: TextInputType.number,
                                  ),
                                  _text(
                                    _classTeacherOf,
                                    'Class Teacher Of',
                                    icon: Icons.groups_2_outlined,
                                    hint: 'e.g. Junior 5 - A (optional)',
                                  ),
                                ),
                                const _Gap(),
                                _dropdown<String>(
                                  label: 'Admin Access',
                                  value: _privilege,
                                  icon: Icons.admin_panel_settings_outlined,
                                  items: [
                                    (
                                      StaffPrivilege.none,
                                      'No administrator access'
                                    ),
                                    for (final p
                                        in StaffPrivilege.administratorValues)
                                      (p, StaffPrivilege.labelOf(p)),
                                  ],
                                  onChanged: (v) => setState(
                                    () => _privilege = v ?? StaffPrivilege.none,
                                  ),
                                ),
                                const _Gap(),
                                _text(
                                  _comments,
                                  'Comments',
                                  icon: Icons.sticky_note_2_outlined,
                                  maxLines: 3,
                                  hint:
                                      'Any other notes about this staff member',
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // 2 ── QUALIFICATIONS + certificate uploads
                            _SectionCard(
                              accent: _P.teal,
                              icon: Icons.school_rounded,
                              title: 'Educational Qualifications',
                              subtitle:
                                  'Most recent first. Attach the degree or certificate with each entry. Up to two.',
                              children: [
                                _text(
                                  _qualificationSummary,
                                  'Highest Qualification (short summary)',
                                  icon: Icons.workspace_premium_outlined,
                                  hint: 'e.g. MSc Computer Science',
                                  accent: _P.teal,
                                ),
                                const SizedBox(height: 18),
                                for (var i = 0; i < 2; i++) ...[
                                  _SlotBlock(
                                    accent: _P.teal,
                                    index: i + 1,
                                    label: i == 0
                                        ? 'Qualification 1'
                                        : 'Qualification 2 (optional)',
                                    children: [
                                      _text(
                                        _qualInstitute[i],
                                        'School / College / University',
                                        icon: Icons.account_balance_outlined,
                                        hint: 'Where they studied',
                                        accent: _P.teal,
                                      ),
                                      const _Gap(),
                                      _pair(
                                        wide,
                                        _text(
                                          _qualExam[i],
                                          'Degree or Exam Name',
                                          icon: Icons.description_outlined,
                                          hint: 'e.g. BSc Computer Science',
                                          accent: _P.teal,
                                        ),
                                        _text(
                                          _qualYear[i],
                                          'Year Passed',
                                          icon: Icons.event_outlined,
                                          hint: 'e.g. 2019',
                                          keyboardType: TextInputType.number,
                                          accent: _P.teal,
                                        ),
                                      ),
                                      const _Gap(),
                                      _DocumentPicker(
                                        label: 'Degree / Certificate file',
                                        url: _qualDocUrls[i],
                                        uploading: _qualDocUploading[i],
                                        accent: _P.teal,
                                        onTap: () => _pickAndUploadQualDoc(i),
                                        onClear: _qualDocUrls[i] == null
                                            ? null
                                            : () => setState(
                                                () => _qualDocUrls[i] = null),
                                      ),
                                    ],
                                  ),
                                  if (i == 0) const SizedBox(height: 14),
                                ],
                              ],
                            ),

                            const SizedBox(height: 18),

                            // 3 ── EXPERIENCE
                            _SectionCard(
                              accent: _P.amber,
                              icon: Icons.timeline_rounded,
                              title: 'Work Experience',
                              subtitle:
                                  'Prior schools or workplaces. Optional — up to two.',
                              children: [
                                for (var i = 0; i < 2; i++) ...[
                                  _SlotBlock(
                                    accent: _P.amber,
                                    index: i + 1,
                                    label: 'Experience ${i + 1} (optional)',
                                    children: [
                                      _text(
                                        _expOrg[i],
                                        'Organization',
                                        icon: Icons.business_outlined,
                                        hint: 'Previous school or workplace',
                                        accent: _P.amber,
                                      ),
                                      const _Gap(),
                                      _pair(
                                        wide,
                                        _text(
                                          _expPosition[i],
                                          'Position Held',
                                          icon: Icons.badge_outlined,
                                          accent: _P.amber,
                                        ),
                                        _text(
                                          _expPeriod[i],
                                          'Period',
                                          icon: Icons.date_range_outlined,
                                          hint: 'e.g. 2018 - 2021',
                                          accent: _P.amber,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (i == 0) const SizedBox(height: 14),
                                ],
                              ],
                            ),

                            const SizedBox(height: 18),

                            // 4 ── ADDRESS
                            _SectionCard(
                              accent: _P.slate,
                              icon: Icons.location_on_outlined,
                              title: 'Address',
                              subtitle:
                                  'Where this staff member currently lives. Optional.',
                              children: [
                                _text(
                                  _address,
                                  'Street Address',
                                  icon: Icons.home_outlined,
                                  hint: 'House number, street, area',
                                  accent: _P.slate,
                                ),
                                const _Gap(),
                                _pair(
                                  wide,
                                  _text(
                                    _city,
                                    'City',
                                    icon: Icons.location_city_outlined,
                                    accent: _P.slate,
                                  ),
                                  _text(
                                    _country,
                                    'Country',
                                    icon: Icons.public_outlined,
                                    accent: _P.slate,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        _ActionBar(
          saving: _saving,
          submitLabel: _isEdit ? 'Save Changes' : 'Add Staff',
          onCancel: _saving ? null : widget.onCancel,
          onSubmit: _saving ? null : _submit,
        ),
      ],
    );
  }

  // ─────────────────────────── field builders ─────────────────────────────

  Widget _pair(bool wide, Widget a, Widget b) {
    if (!wide) {
      return Column(children: [a, const _Gap(), b]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 18),
        Expanded(child: b),
      ],
    );
  }

  Widget _text(
    TextEditingController controller,
    String label, {
    bool required = false,
    String? hint,
    IconData? icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Color accent = _P.primary,
    ValueChanged<String>? onChanged,
  }) {
    return _Labeled(
      label: label,
      required: required,
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: const TextStyle(
            fontSize: 14.5, color: _P.ink, fontWeight: FontWeight.w500),
        decoration: _inputDecoration(hint: hint, icon: icon, accent: accent),
        validator: validator ??
            (required
                ? (v) => (v == null || v.trim().isEmpty)
                    ? 'This field is required'
                    : null
                : null),
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<(T, String)> items,
    required ValueChanged<T?> onChanged,
    bool required = false,
    String? hint,
    IconData? icon,
    Color accent = _P.primary,
  }) {
    final known = items.any((it) => it.$1 == value);
    return _Labeled(
      label: label,
      required: required,
      child: DropdownButtonFormField<T>(
        initialValue: known ? value : null,
        isExpanded: true,
        icon: Icon(Icons.expand_more_rounded, color: accent),
        style: const TextStyle(
            fontSize: 14.5, color: _P.ink, fontWeight: FontWeight.w500),
        decoration: _inputDecoration(hint: hint, icon: icon, accent: accent),
        hint: hint == null ? null : Text(hint),
        items: [
          if (!required && null is T)
            DropdownMenuItem<T>(
              value: null as T,
              child: Text(hint ?? 'Not selected',
                  style: const TextStyle(color: _P.muted)),
            ),
          for (final it in items)
            DropdownMenuItem<T>(value: it.$1, child: Text(it.$2)),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime?> onPick,
    bool required = false,
    Color accent = _P.primary,
  }) {
    final text = value == null
        ? 'Select a date'
        : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
    return _Labeled(
      label: label,
      required: required,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime(now.year - 25, now.month, now.day),
            firstDate: DateTime(1940),
            lastDate: DateTime(now.year + 5),
          );
          if (picked != null) onPick(picked);
        },
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFD),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 18, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: value == null ? _P.muted : _P.ink,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint, IconData? icon, required Color accent}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF8FAFD),
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 13.5),
      prefixIcon: icon == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Icon(icon, size: 18, color: accent),
            ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(accent.withValues(alpha: 0.22)),
      border: border(accent.withValues(alpha: 0.22)),
      focusedBorder: border(accent, 1.6),
      errorBorder: border(const Color(0xFFD92D20)),
      focusedErrorBorder: border(const Color(0xFFD92D20), 1.6),
    );
  }

  // ───────────────────────────── submit ───────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _toast('Please fix the highlighted fields.', error: true);
      return;
    }
    if (_gender == null || _gender!.isEmpty) {
      _toast('Please select a gender.', error: true);
      return;
    }

    String? s(TextEditingController c) {
      final t = c.text.trim();
      return t.isEmpty ? null : t;
    }

    // Real school_id comes from the signed-in admin's own profile — never a
    // hardcoded placeholder.
    final schoolId = widget.existing?.schoolId ??
        ref.read(authControllerProvider).valueOrNull?.schoolId;
    if (schoolId == null) {
      _toast('Not signed in — cannot determine school.', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      StaffAddress? presentAddress() {
        final addr = StaffAddress(
          address: s(_address),
          city: s(_city),
          country: s(_country),
        );
        final empty =
            [addr.address, addr.city, addr.country].every((f) => f == null);
        return empty ? null : addr;
      }

      final qualifications = [
        for (var i = 0; i < 2; i++)
          if (s(_qualInstitute[i]) != null ||
              s(_qualExam[i]) != null ||
              s(_qualYear[i]) != null ||
              _qualDocUrls[i] != null)
            Qualification(
              institute: s(_qualInstitute[i]),
              examPassed: s(_qualExam[i]),
              yearSession: s(_qualYear[i]),
              documentUrl: _qualDocUrls[i],
            ),
      ];

      final experiences = [
        for (var i = 0; i < 2; i++)
          if (s(_expOrg[i]) != null ||
              s(_expPosition[i]) != null ||
              s(_expPeriod[i]) != null)
            Experience(
              organization: s(_expOrg[i]),
              position: s(_expPosition[i]),
              period: s(_expPeriod[i]),
            ),
      ];

      final base = widget.existing;
      final staff = Staff(
        id: base?.id ?? 'new',
        schoolId: schoolId,
        fullName: _fullName.text.trim(),
        post: _post,
        privilege: _privilege,
        status: base?.status ?? StaffStatus.active,
        profileId: base?.profileId,
        firstName: s(_firstName),
        lastName: s(_lastName),
        idCardNumber: s(_idCard),
        teacherSubject: _teacherSubject,
        gender: _gender,
        dateOfBirth: _dateOfBirth,
        email: s(_email),
        phone: s(_phone),
        comments: s(_comments),
        pictureUrl: _avatarUrl,
        classTeacherOf: s(_classTeacherOf),
        qualification: s(_qualificationSummary),
        qualifications: qualifications,
        experiences: experiences,
        joiningDate: _joiningDate,
        presentAddress: presentAddress(),
      );

      final notifier = ref.read(staffListControllerProvider.notifier);
      if (_isEdit) {
        await notifier.updateStaff(staff);
      } else {
        await notifier.addStaff(staff);
      }

      _toast(_isEdit ? 'Staff record updated.' : 'Staff member added.');
      widget.onSaved?.call();
    } catch (e) {
      _toast('Could not save: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// ---------------------------------------------------------------------------
/// Small layout helpers
/// ---------------------------------------------------------------------------

class _Gap extends StatelessWidget {
  const _Gap();
  @override
  Widget build(BuildContext context) => const SizedBox(height: 18);
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: _P.border);
}

class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 7, left: 2),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                  color: Color(0xFF3B4A66),
                ),
              ),
              if (required)
                const Text(' *',
                    style: TextStyle(
                        color: Color(0xFFD92D20), fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// Page header with the form title and a close button.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onClose,
  });

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: const BoxDecoration(
        color: _P.card,
        border: Border(bottom: BorderSide(color: _P.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _P.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.badge_rounded, color: _P.primary, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _P.ink,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: _P.muted),
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }
}

/// A colour-coded card with a tinted header strip — the main visual unit.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _P.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _P.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10203C).withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(bottom: BorderSide(color: _P.border)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A numbered sub-block used for the repeated qualification / experience slots.
class _SlotBlock extends StatelessWidget {
  const _SlotBlock({
    required this.accent,
    required this.index,
    required this.label,
    required this.children,
  });

  final Color accent;
  final int index;
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFCFE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _P.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$index',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _P.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// Gender as selectable pills instead of cramped radio rows.
class _GenderPicker extends StatelessWidget {
  const _GenderPicker({required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return _Labeled(
      label: 'Gender',
      required: true,
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final g in GenderOptions.values)
            _Pill(
              label: g,
              selected: value == g,
              onTap: () => onChanged(g),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _P.primary : const Color(0xFFF8FAFD),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? _P.primary : _P.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 16,
              color: selected ? Colors.white : _P.muted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : _P.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tap-to-pick document tile — sits with the qualification it belongs to.
class _DocumentPicker extends StatelessWidget {
  const _DocumentPicker({
    required this.label,
    required this.url,
    required this.uploading,
    required this.accent,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String? url;
  final bool uploading;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final hasFile = url != null && url!.isNotEmpty;
    return _Labeled(
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: uploading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color:
                hasFile ? accent.withValues(alpha: 0.06) : const Color(0xFFF8FAFD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasFile ? accent.withValues(alpha: 0.45) : _P.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: hasFile ? accent.withValues(alpha: 0.14) : _P.border,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: uploading
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Icon(
                        hasFile
                            ? Icons.description_rounded
                            : Icons.cloud_upload_outlined,
                        size: 18,
                        color: hasFile ? accent : _P.muted,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uploading
                          ? 'Uploading…'
                          : (hasFile ? 'File attached' : 'Attach from device'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: hasFile ? accent : _P.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasFile
                          ? 'Tap to replace · PDF or image'
                          : 'PDF or image scan of the certificate',
                      style: const TextStyle(fontSize: 11.8, color: _P.muted),
                    ),
                  ],
                ),
              ),
              if (hasFile && !uploading && onClear != null)
                IconButton(
                  onPressed: onClear,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: _P.muted),
                  tooltip: 'Remove file',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tap-to-pick circular photo — first thing in the Profile card.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.url,
    required this.uploading,
    required this.onTap,
  });

  final String? url;
  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = url != null && url!.isNotEmpty;
    return Row(
      children: [
        GestureDetector(
          onTap: uploading ? null : onTap,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: _P.primary.withValues(alpha: 0.25), width: 2),
                ),
                padding: const EdgeInsets.all(3),
                child: CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFFE9EEF9),
                  backgroundImage: hasPhoto ? NetworkImage(url!) : null,
                  child: hasPhoto
                      ? null
                      : const Icon(Icons.person_rounded,
                          size: 32, color: Color(0xFF9AA7C7)),
                ),
              ),
              if (uploading) const CircularProgressIndicator(strokeWidth: 2.4),
              if (!uploading)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _P.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        size: 12, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile photo',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _P.ink,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Square image works best. Optional.',
                style: TextStyle(fontSize: 12.2, color: _P.muted),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: uploading ? null : onTap,
                icon: Icon(
                  uploading
                      ? Icons.hourglass_top_rounded
                      : (hasPhoto
                          ? Icons.swap_horiz_rounded
                          : Icons.photo_camera_outlined),
                  size: 17,
                ),
                label: Text(
                  uploading
                      ? 'Uploading…'
                      : (hasPhoto ? 'Change photo' : 'Choose photo'),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _P.primary,
                  side: const BorderSide(color: _P.border),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sticky footer with Cancel / Save.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.saving,
    required this.submitLabel,
    required this.onCancel,
    required this.onSubmit,
  });

  final bool saving;
  final String submitLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: _P.card,
        border: const Border(top: BorderSide(color: _P.border)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10203C).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Expanded(
            child: Text(
              'Fields marked * are required.',
              style: TextStyle(fontSize: 12.3, color: _P.muted),
            ),
          ),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
              foregroundColor: _P.muted,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: onSubmit,
            icon: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: Text(saving ? 'Saving…' : submitLabel),
            style: FilledButton.styleFrom(
              backgroundColor: _P.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
