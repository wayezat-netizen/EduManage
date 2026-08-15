import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';

/// Session-scoped school record. Persisting this belongs to the School Setup
/// API; until then the values survive navigation but not a restart.
final schoolDirectoryProvider =
    StateNotifierProvider<_SchoolDirectory, Map<String, String>>(
      (ref) => _SchoolDirectory(),
    );

class _SchoolDirectory extends StateNotifier<Map<String, String>> {
  _SchoolDirectory()
    : super(const {
        'name': SchoolIdentity.name,
        'description': 'A modern learning community.',
        'email': 'info@futurefoundation.edu.pk',
        'phone': '+92 300 1234567',
        'fax': '',
        'currency': 'PKR',
        'website': 'www.futurefoundation.edu.pk',
        'address': 'Main Campus Road',
        'state': 'Sindh',
        'city': SchoolIdentity.city,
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
    final t = Theme.of(context).extension<AppTokens>()!;

    return PageScaffold(
      title: 'School Profile',
      subtitle: '',
      icon: Icons.business_rounded,
      action: FilledButton.icon(
        onPressed: () => _edit(context, ref, school),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit Profile'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdentityCard(school: school),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 16.0;
              final maxW = constraints.maxWidth;

              // 3 across on wide, 2 across on small/medium, 1 on very narrow.
              final columns = maxW >= 900 ? 3 : (maxW >= 500 ? 2 : 1);
              final cardWidth = (maxW - gap * (columns - 1)) / columns;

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
              );

              final cards = [contact, address, calendar];

              // Single column: simple stacked layout.
              if (columns == 1) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(height: gap),
                      cards[i],
                    ],
                  ],
                );
              }

              // Multi-column: build rows of `columns`, each row equal-height.
              // The last row is padded with empty Expanded slots so a lone card
              // keeps its width and stays left-aligned (e.g. 3 cards in 2
              // columns -> 2 + 1).
              final rows = <Widget>[];
              for (var i = 0; i < cards.length; i += columns) {
                final rowChildren = <Widget>[];
                for (var j = 0; j < columns; j++) {
                  if (j > 0) rowChildren.add(const SizedBox(width: gap));
                  final index = i + j;
                  rowChildren.add(
                    Expanded(
                      child: index < cards.length
                          ? cards[index]
                          : const SizedBox(),
                    ),
                  );
                }
                rows.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rowChildren,
                    ),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) const SizedBox(height: gap),
                    rows[i],
                  ],
                ],
              );
            },
          ),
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
}

/// The beautiful hero banner: school building image, white overlapping crest,
/// and verified information chips.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.school});

  final Map<String, String> school;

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
          // Banner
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
          // Profile overlapping section — smaller upward pull + a little
          // top padding so the name/description no longer sit flush against
          // the banner.
          Transform.translate(
            offset: const Offset(0, -20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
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

  // Camera icon removed — crest is now a plain circular logo/initials
  // avatar with no edit affordance layered on top of it.
  Widget _crestWidget(AppTokens t, String logoPath, String initials) {
    Uint8List? logoBytes;
    if (logoPath.isNotEmpty) {
      try {
        logoBytes = base64Decode(logoPath);
      } catch (_) {
        // Old session-only file-name values fall back to the default crest.
      }
    }
    return Container(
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
                SchoolIdentity.logoAsset,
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
    );
  }

  Widget _infoWidget(AppTokens t, String name, String description, bool narrow) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: narrow ? 21 : 24,
            fontWeight: FontWeight.w800,
            color: t.text,
            letterSpacing: -0.5,
          ),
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
  });

  final double width;
  final String title;
  final IconData icon;
  final List<(String, String?)> entries;
  final Color accentColor;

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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Faint dot-grid texture painted in the top-left of the banner.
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
