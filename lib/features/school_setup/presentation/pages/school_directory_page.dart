import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      });

  void update(Map<String, String> values) => state = {...state, ...values};
}

/// School Profile — the school's own identity record: who it is, how to reach
/// it, where it is, and the financial/admission calendar the rest of the
/// product dates against.
///
/// Presented as a profile, not a one-row table: there is only ever a single
/// school, so a table with one row and a horizontal scrollbar was the wrong
/// shape for the data.
class SchoolDirectoryPage extends ConsumerWidget {
  const SchoolDirectoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final school = ref.watch(schoolDirectoryProvider);

    return PageScaffold(
      title: 'School Profile',
      subtitle:
          'Identity, contact details and the financial year every module dates against.',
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
          _IdentityCard(school: school),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              // All three groups side by side on desktop, one stacked column
              // below. Three across (rather than the old two columns, which
              // stacked Contact above Financial Year) keeps the whole profile
              // on one screen: the detail block is one card tall instead of
              // two, which is what lets a 768px-tall laptop show the page
              // without scrolling.
              final wide = constraints.maxWidth >= 900;
              // Each card is told its own width instead of measuring itself,
              // so the row below can size all three to a single height —
              // intrinsic measurement can't see through a LayoutBuilder.
              final cardWidth = wide
                  ? (constraints.maxWidth - 32) / 3
                  : constraints.maxWidth;

              final contact = _DetailCard(
                width: cardWidth,
                title: 'Contact',
                icon: Icons.contact_phone_outlined,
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
                title: 'Financial Year & Admissions',
                icon: Icons.event_note_outlined,
                entries: [
                  ('Financial Year Start', school['financialStart']),
                  ('Financial Year End', school['financialEnd']),
                  ('Admission Start', school['admissionStart']),
                  ('Currency', school['currency']),
                ],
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
              // Equal width (Expanded) and equal height (IntrinsicHeight sizes
              // the row to the tallest card, stretch pulls the other two up to
              // it) so the three groups read as one band rather than a ragged
              // set of boxes. Stretch alone can't do it — the page's scroll
              // view leaves the height unbounded.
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
        SectionHeader(
          'Identity',
          subtitle: 'How the school is named across the product.',
        ),
        TextSpec('name', 'School Name', required: true),
        TextSpec('description', 'Description', maxLines: 2),
        FileSpec('logo', 'School Logo'),
        SectionHeader('Contact', subtitle: 'How families reach the school.'),
        FieldRow([
          TextSpec('phone', 'Phone', keyboardType: TextInputType.phone),
          TextSpec('email', 'Email', keyboardType: TextInputType.emailAddress),
        ]),
        FieldRow([
          TextSpec('website', 'Website'),
          TextSpec('fax', 'Fax'),
        ]),
        SectionHeader('Address', subtitle: 'The campus postal address.'),
        TextSpec('address', 'Street Address', maxLines: 2),
        FieldRow([
          TextSpec('city', 'City'),
          TextSpec('state', 'State / Province'),
        ]),
        FieldRow([
          TextSpec('postalCode', 'Postal Code'),
          TextSpec('country', 'Country'),
        ]),
        SectionHeader(
          'Financial year & admissions',
          subtitle: 'Drives fee cycles, reports and the admission window.',
        ),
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
        ref
            .read(schoolDirectoryProvider.notifier)
            .update({
              for (final entry in values.entries)
                entry.key: (entry.value as String?)?.trim() ?? '',
            });
      },
    );
  }
}

/// The hero band: crest, school name, description and the at-a-glance contact
/// chips an administrator most often needs to read off the screen.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.school});

  final Map<String, String> school;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final name = school['name'] ?? '';
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    final crest = Container(
      width: 68,
      height: 68,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: t.accentGradientDeep,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name.isEmpty ? 'Unnamed school' : name,
          style: TextStyle(
            fontSize: narrow ? 20 : 23,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: t.text,
          ),
        ),
        if (school['description']?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 5),
          Text(
            school['description']!,
            style: TextStyle(fontSize: 13.5, color: t.gray, height: 1.45),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Chip(icon: Icons.place_outlined, label: _location()),
            if (school['phone']?.trim().isNotEmpty ?? false)
              _Chip(icon: Icons.phone_outlined, label: school['phone']!),
            if (school['email']?.trim().isNotEmpty ?? false)
              _Chip(icon: Icons.mail_outline_rounded, label: school['email']!),
            if (school['website']?.trim().isNotEmpty ?? false)
              _Chip(icon: Icons.language_rounded, label: school['website']!),
            if (school['logo']?.trim().isNotEmpty ?? false)
              _Chip(icon: Icons.image_outlined, label: school['logo']!),
          ],
        ),
      ],
    );

    return AppCard(
      padding: EdgeInsets.all(narrow ? 20 : 26),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [crest, const SizedBox(height: 16), details],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                crest,
                const SizedBox(width: 20),
                Expanded(child: details),
              ],
            ),
    );
  }

  String _location() {
    final parts = [
      school['city'],
      school['country'],
    ].where((p) => p != null && p.trim().isNotEmpty).cast<String>();
    return parts.isEmpty ? 'Location not set' : parts.join(', ');
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border),
      ),
      // A long value (an email, a full website) must ellipsize rather than
      // push the chip past the width Wrap allows it on a phone.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: t.gray),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: t.text,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled group of label/value rows.
class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.width,
    required this.title,
    required this.icon,
    required this.entries,
  });

  /// The width the card will be laid out at. Passed in rather than measured,
  /// so the card stays intrinsic-friendly and the three cards can share one
  /// height (a `LayoutBuilder` in here would block that).
  final double width;
  final String title;
  final IconData icon;
  final List<(String, String?)> entries;

  static const _hPadding = 22.0;

  static Widget _label(String label, AppTokens t) =>
      Text(label, style: TextStyle(fontSize: 12.5, color: t.gray));

  static Widget _value(String? value, AppTokens t) {
    final empty = value?.trim().isEmpty ?? true;
    return Text(
      empty ? '—' : value!.trim(),
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: empty ? t.grayLt : t.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final inner = width - _hPadding * 2;
    // Label beside value where there's room; stacked only once the card is too
    // narrow to give both a readable column. Three of these sit side by side on
    // desktop, so the beside layout has to survive a ~295px inner width —
    // stacking there costs ~120px of page height (each row grows from one line
    // to two) and puts the profile back into scrolling.
    final stacked = inner < 260;
    // Give the label a proportional column so it doesn't crowd the value out of
    // a narrow card, capped at the width the longest label ("Financial Year
    // Start") needs on one line.
    final labelWidth = math.min(132.0, inner * 0.40);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(_hPadding, 20, _hPadding, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: t.royal),
              const SizedBox(width: 10),
              // A long group title ("Financial Year & Admissions") has to wrap
              // rather than run off the card on a phone.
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
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, value) in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(label, t),
                            const SizedBox(height: 3),
                            _value(value, t),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: labelWidth,
                              child: _label(label, t),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _value(value, t)),
                          ],
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
