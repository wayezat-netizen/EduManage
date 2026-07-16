import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/school_profile_providers.dart';

/// Premium palette for this page (Stripe / Linear / Vercel-style dashboard).
class _Palette {
  static const primary = Color(0xFF2563EB);
  static const primaryLight = Color(0xFF3B82F6);
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const title = Color(0xFF0F172A);
  static const body = Color(0xFF475569);
  static const muted = Color(0xFF94A3B8);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  // Soft pastel wash for the page background — very light blue drifting into
  // a faint lavender/pink, so the page doesn't feel like flat gray.
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3F6FF), Color(0xFFFCF7FB), Color(0xFFF2F9F7)],
  );
}

class SchoolProfilePage extends ConsumerStatefulWidget {
  const SchoolProfilePage({super.key});

  @override
  ConsumerState<SchoolProfilePage> createState() => _SchoolProfilePageState();
}

class _SchoolProfilePageState extends ConsumerState<SchoolProfilePage> {
  final _nameController = TextEditingController();
  final _principalController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(schoolProfileProvider);

    return Scaffold(
      backgroundColor: _Palette.background,
      body: Container(
        decoration: const BoxDecoration(gradient: _Palette.backgroundGradient),
        child: profileAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              'Error: $e',
              style: const TextStyle(color: _Palette.danger),
            ),
          ),
          data: (profile) {
            if (!_initialized) {
              _nameController.text = profile.name;
              _principalController.text = profile.principal ?? '';
              _phoneController.text = profile.phone ?? '';
              _emailController.text = profile.email ?? '';
              _addressController.text = profile.address ?? '';
              _initialized = true;
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---- Header ----
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'School Profile',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  color: _Palette.title,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "Manage your school's information and academic session.",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: _Palette.body,
                                ),
                              ),
                            ],
                          ),
                          _PrimaryButton(
                            label: 'Save Changes',
                            onPressed: () async {
                              final repo = ref.read(
                                schoolProfileRepositoryProvider,
                              );
                              await repo.updateProfile(
                                name: _nameController.text,
                                principal: _principalController.text,
                                phone: _phoneController.text,
                                email: _emailController.text,
                                address: _addressController.text,
                              );
                              ref.invalidate(schoolProfileProvider);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Saved successfully'),
                                    backgroundColor: _Palette.success,
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ---- Stat cards ----
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 720;
                          final cards = [
                            _ProfileStatCard(
                              label: 'Students',
                              value: '${profile.totalStudents}',
                              caption: 'Total registered students',
                              icon: Icons.people_outline_rounded,
                              color: _Palette.primary,
                            ),
                            _ProfileStatCard(
                              label: 'Staff',
                              value: '${profile.totalStaff}',
                              caption: 'Total teaching & admin staff',
                              icon: Icons.badge_outlined,
                              color: _Palette.success,
                            ),
                            _ProfileStatCard(
                              label: 'Classes',
                              value: '${profile.totalClasses}',
                              caption: 'Active classes this session',
                              icon: Icons.meeting_room_outlined,
                              color: _Palette.warning,
                            ),
                            _ProfileStatCard(
                              label: 'Subjects',
                              value: '${profile.totalSubjects}',
                              caption: 'Subjects currently offered',
                              icon: Icons.menu_book_outlined,
                              color: _Palette.danger,
                            ),
                          ];
                          if (isNarrow) {
                            return GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 1.3,
                              children: cards,
                            );
                          }
                          return Row(
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                if (i > 0) const SizedBox(width: 16),
                                Expanded(child: cards[i]),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // ---- School Information card ----
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                        decoration: BoxDecoration(
                          color: _Palette.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _Palette.border),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0D0F172A),
                              blurRadius: 20,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'School Information',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: _Palette.title,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Basic information about your institution.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: _Palette.body,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(color: _Palette.border, height: 1),
                            const SizedBox(height: 20),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _field(
                                    label: 'School Name',
                                    controller: _nameController,
                                    icon: Icons.apartment_outlined,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _field(
                                    label: 'Principal',
                                    controller: _principalController,
                                    hint: 'Enter principal name',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _field(
                                    label: 'Academic Year',
                                    controller: TextEditingController(
                                      text: profile.academicYear ?? '',
                                    ),
                                    enabled: false,
                                    icon: Icons.calendar_today_outlined,
                                    trailingIcon: Icons.expand_more_rounded,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _field(
                                    label: 'Phone',
                                    controller: _phoneController,
                                    hint: 'Enter phone number',
                                    icon: Icons.call_outlined,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _field(
                                    label: 'Email',
                                    controller: _emailController,
                                    hint: 'Enter email address',
                                    icon: Icons.mail_outline_rounded,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _field(
                                    label: 'Address',
                                    controller: _addressController,
                                    hint: 'Enter school address',
                                    icon: Icons.location_on_outlined,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool enabled = true,
    String? hint,
    IconData? trailingIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: _Palette.body,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 38,
          child: TextField(
            controller: controller,
            enabled: enabled,
            style: const TextStyle(
              color: _Palette.title,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: _Palette.muted),
              filled: true,
              fillColor: enabled ? _Palette.surface : _Palette.background,
              isDense: true,
              prefixIcon: Icon(icon, size: 16, color: _Palette.muted),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 34,
                minHeight: 16,
              ),
              suffixIcon: trailingIcon != null
                  ? Icon(trailingIcon, color: _Palette.muted, size: 16)
                  : null,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 30,
                minHeight: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _Palette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: enabled ? const Color(0xFFCBD5E1) : _Palette.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: _Palette.primary,
                  width: 1.5,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _Palette.border),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Premium stat card: white surface, subtle border + shadow, a 48x48 colored
/// icon badge, a large neutral number, and a supporting caption. Lifts
/// slightly and deepens its shadow on hover.
class _ProfileStatCard extends StatefulWidget {
  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;

  @override
  State<_ProfileStatCard> createState() => _ProfileStatCardState();
}

class _ProfileStatCardState extends State<_ProfileStatCard> {
  bool _hovering = false;

  // Darkens a color by reducing its HSL lightness — used for the gradient
  // bar's dark end so each card gets a "dark → light" version of its color.
  Color _darken(Color color, [double amount = 0.22]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final numericValue = int.tryParse(widget.value) ?? 0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovering ? -3 : 0, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _Palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovering
                ? widget.color.withValues(alpha: 0.35)
                : _Palette.border,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x0D0F172A),
              blurRadius: _hovering ? 30 : 20,
              offset: Offset(0, _hovering ? 12 : 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thin dark-to-light gradient accent line across the top.
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    _darken(widget.color),
                    widget.color.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 22),
                  ),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: numericValue.toDouble(),
                    ),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedValue, child) {
                      return Text(
                        '${animatedValue.round()}',
                        style: const TextStyle(
                          color: _Palette.title,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: _Palette.title,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.caption,
                    style: const TextStyle(
                      color: _Palette.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradient primary button with a hover lift and a press-down scale, matching
/// the premium interaction spec (Stripe/Linear-style micro-interactions).
class _PrimaryButton extends StatefulWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton> {
  bool _hovering = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            transform: Matrix4.translationValues(0, _hovering ? -2 : 0, 0),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_Palette.primary, _Palette.primaryLight],
              ),
              boxShadow: [
                BoxShadow(
                  color: _Palette.primary.withValues(
                    alpha: _hovering ? 0.35 : 0.22,
                  ),
                  blurRadius: _hovering ? 20 : 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.save_outlined, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
