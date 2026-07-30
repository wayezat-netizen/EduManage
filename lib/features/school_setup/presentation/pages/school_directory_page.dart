import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/school_profile.dart';
import '../controllers/school_profile_providers.dart';

/// Session-scoped school record. Persisting this belongs to the School Setup
/// API; until then the values survive navigation but not a restart.
final schoolDirectoryProvider =
    StateNotifierProvider<_SchoolDirectory, Map<String, String>>(
      (ref) => _SchoolDirectory(),
    );

class _SchoolDirectory extends StateNotifier<Map<String, String>> {
  _SchoolDirectory()
    : super(const {
        'name': 'EduManage Demo School',
        'description': 'A modern learning community.',
        'email': 'info@edumanage.edu',
        'phone': '+92 300 1234567',
        'fax': '',
        'currency': 'PKR',
        'website': 'www.edumanage.edu',
        'address': 'Main Campus Road',
        'state': 'Punjab',
        'city': 'Lahore',
        'postalCode': '54000',
        'country': 'Pakistan',
        'logo': '',
        'financialStart': '01 Jul 2026',
        'financialEnd': '30 Jun 2027',
        'admissionStart': '01 Feb 2026',
      }) {
    _load();
  }

  static const _storageKey = 'school_directory_profile';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_storageKey);
    if (encoded == null) return;
    try {
      final stored = Map<String, dynamic>.from(jsonDecode(encoded) as Map);
      state = {...state, for (final e in stored.entries) e.key: '${e.value}'};
    } catch (_) {
      // Ignore a malformed local cache and keep the supplied school defaults.
    }
  }

  Future<void> update(Map<String, String> values) async {
    state = {...state, ...values};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(state));
  }
}

/// School Profile — the school's own identity record: who it is, how to reach
/// it, where it is, and the financial/admission calendar the rest of the
/// calendar dates against.
class SchoolDirectoryPage extends ConsumerWidget {
  const SchoolDirectoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final school = ref.watch(schoolDirectoryProvider);
    final profileAsync = ref.watch(schoolProfileProvider);
    final t = Theme.of(context).extension<AppTokens>()!;

    return PageScaffold(
      title: 'School Profile',
      subtitle: 'Your school details, contact information and academic dates.',
      breadcrumbs: const ['School Setup', 'School Profile'],
      icon: Icons.business_rounded,
      action: FilledButton.icon(
        onPressed: () => _edit(context, ref, school),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit Profile'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdentityCard(
            school: school,
            onChangeLogo: () => _pickSchoolLogo(context, ref),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final cardWidth = wide
                  ? (constraints.maxWidth - 32) / 3
                  : constraints.maxWidth;

              final contact = _DetailCard(
                width: cardWidth,
                title: 'Contact Information',
                icon: Icons.contact_phone_outlined,
                accentColor: t.royal,
                entries: [
                  ('Phone', school['phone']),
                  ('Email', school['email']),
                  ('Website', school['website']),
                  ('Fax', school['fax']),
                ],
                footerLabel: 'View All Contact Details',
                onFooterTap: () => AppSnackbar.info(
                  context,
                  'Full contact directory — Phase 2.',
                ),
              );
              final address = _DetailCard(
                width: cardWidth,
                title: 'Address',
                icon: Icons.location_on_outlined,
                accentColor: t.green,
                entries: [
                  ('Street', school['address']),
                  ('City', school['city']),
                  ('State / Province', school['state']),
                  ('Postal Code', school['postalCode']),
                  ('Country', school['country']),
                ],
                footerLabel: 'View Full Address',
                onFooterTap: () => AppSnackbar.info(
                  context,
                  'Map view — Phase 2.',
                ),
              );
              final calendar = _DetailCard(
                width: cardWidth,
                title: 'Academic Calendar',
                icon: Icons.event_note_outlined,
                accentColor: t.amber,
                entries: [
                  ('Financial Year Start', school['financialStart']),
                  ('Financial Year End', school['financialEnd']),
                  ('Admission Start', school['admissionStart']),
                  ('Currency', school['currency']),
                ],
                footerLabel: 'View Academic Calendar',
                onFooterTap: () => AppSnackbar.info(
                  context,
                  'Academic calendar detail view — Phase 2.',
                ),
              );

              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    contact,
                    const SizedBox(height: 16),
                    address,
                    const SizedBox(height: 16),
                    calendar,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: contact),
                    const SizedBox(width: 16),
                    Expanded(child: address),
                    const SizedBox(width: 16),
                    Expanded(child: calendar),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          // Quick-glance totals strip along the bottom of the page, matching
          // the reference: four compact icon+number tiles in a single row
          // (stacking to 2x2 on narrow screens), sourced from the real
          // school-profile summary rather than the session-only directory
          // fields above.
          _QuickStatsRow(profileAsync: profileAsync),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> school,
  ) async {
    await AppFormPage.push(
      context,
      title: 'Edit School Profile',
      subtitle: 'These details appear on challans, report cards and letters.',
      icon: Icons.business_rounded,
      breadcrumbs: const ['School Setup', 'School Profile'],
      submitLabel: 'Save Profile',
      successMessage: 'School profile updated.',
      fields: const [
        TextSpec('name', 'School Name', required: true),
        TextSpec('description', 'Description', maxLines: 2),
        FieldRow([
          TextSpec('phone', 'Phone', keyboardType: TextInputType.phone),
          TextSpec('email', 'Email', keyboardType: TextInputType.emailAddress),
        ]),
        FieldRow([
          TextSpec('website', 'Website'),
          TextSpec('fax', 'Fax'),
        ]),
        TextSpec('address', 'Street Address', maxLines: 2),
        FieldRow([
          TextSpec('city', 'City'),
          TextSpec('state', 'State / Province'),
        ]),
        FieldRow([
          TextSpec('postalCode', 'Postal Code'),
          TextSpec('country', 'Country'),
        ]),
        FieldRow([
          TextSpec(
            'financialStart',
            'Financial Year Start',
            hintText: 'e.g. 01 Jul 2026',
          ),
          TextSpec(
            'financialEnd',
            'Financial Year End',
            hintText: 'e.g. 30 Jun 2027',
          ),
        ]),
        FieldRow([
          TextSpec(
            'admissionStart',
            'Admission Start Date',
            hintText: 'e.g. 01 Feb 2026',
          ),
          TextSpec('currency', 'Currency', hintText: 'e.g. PKR'),
        ]),
      ],
      initialValues: {...school},
      onSubmit: (values) async {
        await ref.read(schoolDirectoryProvider.notifier).update({
              for (final entry in values.entries)
                entry.key: (entry.value as String?)?.trim() ?? '',
            });
      },
    );
  }

  Future<void> _pickSchoolLogo(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      final bytes = result?.files.singleOrNull?.bytes;
      if (bytes == null) return;
      await ref.read(schoolDirectoryProvider.notifier).update({
        'logo': base64Encode(bytes),
      });
      if (context.mounted) AppSnackbar.success(context, 'School logo updated.');
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Could not select that image.');
      }
    }
  }
}

/// The beautiful hero banner: school building image, white overlapping crest,
/// and verified information chips.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.school, required this.onChangeLogo});

  final Map<String, String> school;
  final VoidCallback onChangeLogo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final name = school['name'] ?? '';
    final description = school['description'] ?? 'A modern learning community.';
    final logoPath = school['logo'] ?? '';
    final narrow = MediaQuery.sizeOf(context).width < 700;

    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner: photo is the base layer at full clarity, aligned to
          // bottomCenter so the crop cuts into the sky rather than the
          // building (BoxFit.cover on a wide, short banner otherwise crops
          // from the image's vertical center, which was chopping the
          // building's base off). A light gradient tint sits on top only
          // for badge/text contrast — not a heavy opaque overlay — so the
          // photo actually reads instead of looking like flat navy. Falls
          // back to gradient + dot texture alone if the asset is missing.
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            child: SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [t.navyDeep, t.royalHover],
                      ),
                    ),
                  ),
                  Image.asset(
                    'assets/images/school_banner.png',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.35),
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                  CustomPaint(
                    painter: _DotGridPainter(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          t.navyDeep.withValues(alpha: 0.38),
                          t.royalHover.withValues(alpha: 0.18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Profile Overlapping section
          Transform.translate(
            offset: const Offset(0, -32),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _crestWidget(t, logoPath, initials),
                        const SizedBox(height: 16),
                        _infoWidget(t, name, description, narrow),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _crestWidget(t, logoPath, initials),
                        const SizedBox(width: 20),
                        Expanded(child: _infoWidget(t, name, description, narrow)),
                      ],
                    ),
            ),
          ),
          // Quick Info Chips
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (school['city']?.isNotEmpty ?? false)
                  _Chip(
                    icon: Icons.place_rounded,
                    label: '${school['city']!}, ${school['country'] ?? ''}',
                    color: t.royal,
                  ),
                if (school['phone']?.isNotEmpty ?? false)
                  _Chip(
                    icon: Icons.phone_rounded,
                    label: school['phone']!,
                    color: t.green,
                  ),
                if (school['email']?.isNotEmpty ?? false)
                  _Chip(
                    icon: Icons.mail_rounded,
                    label: school['email']!,
                    color: t.violet,
                  ),
                if (school['website']?.isNotEmpty ?? false)
                  _Chip(
                    icon: Icons.language_rounded,
                    label: school['website']!,
                    color: t.amber,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _crestWidget(AppTokens t, String logoPath, String initials) {
    Uint8List? logoBytes;
    if (logoPath.isNotEmpty) {
      try {
        logoBytes = base64Decode(logoPath);
      } catch (_) {
        // Old session-only file-name values fall back to the default crest.
      }
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: t.royal,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: ClipOval(
            child: logoBytes != null
                ? Image.memory(logoBytes, fit: BoxFit.cover)
                : Image.asset(
                    'assets/images/school_logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Tooltip(
            message: 'Change school logo',
            child: Material(
              color: t.royal,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onChangeLogo,
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(7),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoWidget(AppTokens t, String name, String description, bool narrow) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: narrow ? 21 : 24,
                  fontWeight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: t.greenLt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Active Tenant',
                style: TextStyle(
                  color: t.green,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(
            fontSize: 14,
            color: t.gray,
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: t.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled group of label/value rows, enhanced with accent coloring and field icons.
class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.width,
    required this.title,
    required this.icon,
    required this.entries,
    required this.accentColor,
    this.footerLabel,
    this.onFooterTap,
  });

  final double width;
  final String title;
  final IconData icon;
  final List<(String, String?)> entries;
  final Color accentColor;
  final String? footerLabel;
  final VoidCallback? onFooterTap;

  static const _hPadding = 20.0;

  IconData _iconForField(String field) {
    return switch (field.toLowerCase()) {
      'phone' => Icons.phone_rounded,
      'email' => Icons.email_rounded,
      'website' => Icons.language_rounded,
      'fax' => Icons.print_rounded,
      'street' || 'street address' || 'address' => Icons.home_work_rounded,
      'city' => Icons.location_city_rounded,
      'state / province' || 'state' => Icons.map_rounded,
      'postal code' => Icons.pin_drop_rounded,
      'country' => Icons.public_rounded,
      'financial year start' || 'financial year end' => Icons.calendar_month_rounded,
      'admission start' => Icons.app_registration_rounded,
      'currency' => Icons.monetization_on_rounded,
      _ => Icons.info_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final inner = width - _hPadding * 2;
    final stacked = inner < 270;
    final labelWidth = math.min(132.0, inner * 0.40);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Accent colored bar at top of card
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(_hPadding, 16, _hPadding, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: accentColor),
                    const SizedBox(width: 8),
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
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (label, value) in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: stacked
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _iconForField(label),
                                        size: 14,
                                        color: t.grayLt,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: t.gray,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 20),
                                    child: Text(
                                      value?.trim().isEmpty ?? true ? '—' : value!.trim(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: value?.trim().isEmpty ?? true ? t.grayLt : t.text,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _iconForField(label),
                                    size: 14,
                                    color: t.grayLt,
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: labelWidth - 22,
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: t.gray,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      value?.trim().isEmpty ?? true ? '—' : value!.trim(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: value?.trim().isEmpty ?? true ? t.grayLt : t.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                  ],
                ),
                if (footerLabel != null) ...[
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: onFooterTap,
                    borderRadius: BorderRadius.circular(t.radiusSm),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(t.radiusSm),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            footerLabel!,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 17,
                            color: accentColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom quick-glance totals strip: "24 Total Classes · 386 Total Students ·
/// 48 Total Teachers · 18 Total Subjects" — one row of compact icon+number
/// tiles on wide screens, wrapping to a 2x2 grid on narrow ones. Reads the
/// real [SchoolProfile] summary (not the session-only directory fields used
/// by the cards above), so these numbers stay accurate once the repository
/// is backed by Supabase instead of the current mock.
class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow({required this.profileAsync});

  final AsyncValue<SchoolProfile> profileAsync;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return profileAsync.when(
      loading: () => _tiles(t, null),
      error: (_, _) => _tiles(t, null),
      data: (profile) => _tiles(t, profile),
    );
  }

  Widget _tiles(AppTokens t, SchoolProfile? profile) {
    final items = [
      (
        icon: Icons.account_balance_rounded,
        color: t.royal,
        value: profile?.totalClasses,
        label: 'Total Classes',
      ),
      (
        icon: Icons.groups_rounded,
        color: t.green,
        value: profile?.totalStudents,
        label: 'Total Students',
      ),
      (
        icon: Icons.school_rounded,
        color: t.violet,
        value: profile?.totalStaff,
        label: 'Total Teachers',
      ),
      (
        icon: Icons.menu_book_rounded,
        color: t.amber,
        value: profile?.totalSubjects,
        label: 'Total Subjects',
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 640;
          final children = [
            for (var i = 0; i < items.length; i++)
              _QuickStatTile(
                icon: items[i].icon,
                color: items[i].color,
                value: items[i].value,
                label: items[i].label,
              ),
          ];

          if (wide) {
            return Row(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  Expanded(child: children[i]),
                  if (i != children.length - 1)
                    Container(
                      width: 1,
                      height: 36,
                      color: t.border,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                ],
              ],
            );
          }

          return Wrap(
            spacing: 4,
            runSpacing: 8,
            children: [
              for (final c in children)
                SizedBox(width: (constraints.maxWidth - 4) / 2, child: c),
            ],
          );
        },
      ),
    );
  }
}

class _QuickStatTile extends StatelessWidget {
  const _QuickStatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final int? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value == null ? '—' : '$value',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: t.gray),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Faint dot-grid texture painted in the top-left of the banner — the small
/// decorative detail visible in the reference design, confined to a corner
/// so it reads as texture rather than noise across the whole banner.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});

  final Color color;

  static const _spacing = 14.0;
  static const _dotRadius = 1.3;
  static const _cols = 8;
  static const _rows = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _cols; col++) {
        final dx = 20 + col * _spacing;
        final dy = 20 + row * _spacing;
        canvas.drawCircle(Offset(dx, dy), _dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}