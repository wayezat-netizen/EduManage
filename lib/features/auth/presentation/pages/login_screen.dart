import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../controllers/auth_controller.dart';
import '../portal_palette.dart';

/// EduManage — Role-Aware Redesigned Login & Registration Screen
class LoginScreen extends ConsumerStatefulWidget {
  final String role; // 'admin' | 'teacher' | 'student'

  const LoginScreen({super.key, required this.role});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  // Sign In Controllers. There is no self-service sign up in any portal —
  // accounts are created by the administrator, so this screen only signs in.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool rememberMe = false;
  bool obscurePassword = true;
  bool isLoading = false;
  String? errorMessage;

  // One-shot staggered entrance for the branding column + form.
  late final AnimationController _entryController;

  // Short names for the shared portal palette (see [PortalPalette]) — the
  // welcome screen reads the same values, so the two can't drift.
  static const Color _panelTop = PortalPalette.panelTop;
  static const Color _panelMid = PortalPalette.panelMid;
  static const Color _panelBottom = PortalPalette.panelBottom;
  static const Color _accent = PortalPalette.accent;
  static const Color _ink = PortalPalette.ink;
  static const Color _muted = PortalPalette.muted;
  static const Color _surface = PortalPalette.surface;
  static const Color _fieldBorder = PortalPalette.fieldBorder;

  @override
  void initState() {
    super.initState();
    // Short: the staggered entrance should feel instant-but-alive, not like
    // the page is still loading. Slices run inside this one clock.
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  AppRole? _expectedRole() => switch (widget.role) {
    'admin' => AppRole.admin,
    'teacher' => AppRole.teacher,
    'student' => AppRole.student,
    _ => null,
  };

  Future<void> _handleLogin() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      setState(() => errorMessage = 'Please enter both email and password.');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final failure = await ref
        .read(authControllerProvider.notifier)
        .signIn(
          _emailController.text.trim(),
          _passwordController.text,
          expectedRole: _expectedRole(),
        );

    if (!mounted) return;

    if (failure != null) {
      setState(() {
        isLoading = false;
        errorMessage = failure.message;
      });
      return;
    }
  }

  void _submit() {
    if (isLoading) return;
    _handleLogin();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Scaffold(
      backgroundColor: _surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isLargeScreen = constraints.maxWidth >= 900;

          if (isLargeScreen) {
            return Row(
              children: [
                // Branding panel — half the canvas, per the reference split.
                // Isolated: it's static once the entrance lands, so nothing the
                // form does (typing, focus, errors) repaints its gradient.
                Expanded(
                  child: RepaintBoundary(child: _buildBrandingPanel(t)),
                ),

                // Form panel — a calm lavender surface so the white fields
                // read as raised cards rather than holes in the page.
                Expanded(
                  child: ColoredBox(
                    color: _surface,
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RepaintBoundary(
                            child: _buildTopBar(context, t, isDarkText: true),
                          ),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 56,
                                  vertical: 28,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  // RepaintBoundary so typing repaints only
                                  // the form — without it every keystroke also
                                  // re-rasterised the panel's big soft shadow.
                                  child: RepaintBoundary(
                                    child: _Reveal(
                                      animation: _entryController,
                                      start: 0.30,
                                      child: _buildLoginForm(t),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile Layout: Centered Card over the lit violet backdrop.
          return Stack(
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_panelTop, _panelMid, _panelBottom],
                  ),
                ),
                child: SizedBox.expand(),
              ),
              // Soft glow, mirroring the desktop branding panel.
              Positioned(
                top: -120,
                right: -90,
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(context, t, isDarkText: false),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 24,
                          ),
                          child: _Reveal(
                            animation: _entryController,
                            start: 0.15,
                            dy: 28,
                            child: _buildMobileCard(t),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// App bar with back button & Logo
  Widget _buildTopBar(
    BuildContext context,
    AppTokens t, {
    required bool isDarkText,
  }) {
    final textColor = isDarkText ? _muted : Colors.white70;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 24, 0),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/welcome'),
            style: TextButton.styleFrom(
              foregroundColor: textColor,
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
          const Spacer(),
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDarkText
                        ? [_accent, PortalPalette.accentLight]
                        : [Colors.white, Color(0xFFCFE0FB)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.school_rounded,
                  color: isDarkText ? Colors.white : _panelMid,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'EduManage',
                style: AppFont.display(
                  TextStyle(
                    color: isDarkText ? _ink : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Redesigned left-side Branding Panel matching Picture 1 exact layout.
  Widget _buildBrandingPanel(AppTokens t) {
    final String portalTitle = switch (widget.role) {
      'teacher' => 'Teacher\nPortal',
      'admin' => 'Admin\nPortal',
      _ => 'Student\nPortal',
    };

    final features = _featuresForRole(widget.role);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_panelTop, _panelMid, _panelBottom],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Oversized soft discs, bled off the top-right and bottom-left
          // corners — the depth cue the reference leans on.
          Positioned(
            top: -190,
            right: -150,
            child: Container(
              width: 520,
              height: 520,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          Positioned(
            bottom: -230,
            left: -170,
            child: Container(
              width: 480,
              height: 480,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(64, 56, 56, 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Identity sits at the TOP of the panel, not floating in the
                // middle — logo, then title, then the promise line.
                _Reveal(
                  animation: _entryController,
                  start: 0.0,
                  child: Container(
                    width: 62,
                    height: 62,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withValues(alpha: 0.45),
                          blurRadius: 28,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/school_logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Heading — display face, tight leading, two short lines.
                _Reveal(
                  animation: _entryController,
                  start: 0.08,
                  child: Text(
                    portalTitle,
                    style: AppFont.display(
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 46,
                        height: 1.08,
                        letterSpacing: -1.4,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Subtitle — capped so it wraps like the reference instead of
                // running the full width of the panel.
                _Reveal(
                  animation: _entryController,
                  start: 0.16,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Text(
                      'The all-in-one platform for students, teachers, and administrators.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 15.5,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),

                const Spacer(),

                // Feature list — bare outline glyphs (no chips), so the eye
                // reads the words first. Each lands a beat after the last.
                ...features.indexed.map(
                  (e) => _Reveal(
                    animation: _entryController,
                    start: 0.24 + e.$1 * 0.07,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 26.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            e.$2.icon,
                            color: Colors.white.withValues(alpha: 0.92),
                            size: 22,
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Text(
                              e.$2.text,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sign In Form matching Picture 2 exact styling (school info, welcome back, inputs)
  Widget _buildLoginForm(AppTokens t) {
    return Column(
      key: const ValueKey('signin-form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Custom school branding header mimicking Picture 2
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _fieldBorder),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/school_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Future Foundation',
                    style: AppFont.display(
                      const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        height: 1.2,
                        letterSpacing: -0.2,
                        color: _ink,
                      ),
                    ),
                  ),
                  const Text(
                    'Higher Secondary School',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      height: 1.3,
                      color: _ink,
                    ),
                  ),
                  const Text(
                    'Khairpur, Pakistan',
                    style: TextStyle(fontSize: 11.5, color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 44),

        // Welcome Text — display face, large and tight, like the reference.
        RichText(
          text: TextSpan(
            style: AppFont.display(
              const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 1.1,
                letterSpacing: -1.0,
                color: _ink,
              ),
            ),
            children: const [
              TextSpan(text: 'Welcome '),
              TextSpan(
                text: 'Back!',
                style: TextStyle(color: _accent),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'Sign in to continue managing your school with ease and efficiency.',
          style: TextStyle(color: _muted, fontSize: 14.5, height: 1.5),
        ),

        const SizedBox(height: 34),

        if (errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: t.redLt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.red.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: t.red, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: TextStyle(color: t.red, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        _label('Email Address', t),
        const SizedBox(height: 9),
        TextField(
          controller: _emailController,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _submit(),
          decoration: _fieldDecoration(
            t,
            hint: widget.role == 'teacher'
                ? 'teacher@edumanage.pk'
                : (widget.role == 'student'
                      ? 'student@edumanage.pk'
                      : 'admin@edumanage.pk'),
            icon: Icons.mail_outline_rounded,
          ),
        ),

        const SizedBox(height: 22),

        _label('Password', t),
        const SizedBox(height: 9),
        TextField(
          controller: _passwordController,
          obscureText: obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: _fieldDecoration(
            t,
            hint: 'Enter your password',
            icon: Icons.lock_outline_rounded,
            suffix: IconButton(
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: _muted,
              ),
              onPressed: () =>
                  setState(() => obscurePassword = !obscurePassword),
            ),
          ),
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: rememberMe,
                onChanged: (v) => setState(() => rememberMe = v ?? false),
                activeColor: _accent,
                checkColor: Colors.white,
                side: const BorderSide(color: Color(0xFFC6D2E6), width: 1.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            // Flexible so the pair never overflows on a narrow phone.
            const Flexible(
              child: Text(
                'Remember Me',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _ink,
                ),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                foregroundColor: _accent,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),

        const SizedBox(height: 30),

        // Full-width pill — the reference's single strong call to action.
        SizedBox(
          height: 56,
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              disabledBackgroundColor: _accent.withValues(alpha: 0.55),
              foregroundColor: Colors.white,
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: const StadiumBorder(),
            ),
            onPressed: isLoading ? null : _handleLogin,
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  )
                : Text(
                    'Login',
                    style: AppFont.display(
                      const TextStyle(
                        fontSize: 17,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 30),

        Row(
          children: [
            const Expanded(child: Divider(color: _fieldBorder, height: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'OR',
                style: TextStyle(
                  color: _muted.withValues(alpha: 0.75),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const Expanded(child: Divider(color: _fieldBorder, height: 1)),
          ],
        ),

        const SizedBox(height: 28),

        Center(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: _muted, fontSize: 13.5),
              children: [
                const TextSpan(text: "Don't have an account? "),
                TextSpan(
                  text: 'Contact Administrator',
                  style: const TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w700,
                  ),
                  recognizer: TapGestureRecognizer()..onTap = () {},
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Mobile container card
  Widget _buildMobileCard(AppTokens t) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
        decoration: BoxDecoration(
          // Lavender, like the desktop form panel, so the white fields inside
          // stay raised instead of dissolving into a white card.
          color: _surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              blurRadius: 44,
              color: _panelBottom.withValues(alpha: 0.38),
              offset: const Offset(0, 22),
              spreadRadius: -10,
            ),
          ],
        ),
        // The form already opens with the school logo + name, so the card
        // doesn't repeat the badge above it.
        child: _buildLoginForm(t),
      ),
    );
  }

  List<_FeatureItem> _featuresForRole(String role) {
    if (role == 'teacher') {
      return const [
        _FeatureItem(
          Icons.school_outlined,
          'Manage student grades & attendance',
        ),
        _FeatureItem(Icons.assignment_outlined, 'Create assignments & quizzes'),
        _FeatureItem(Icons.menu_book_outlined, 'Publish learning resources'),
        _FeatureItem(Icons.campaign_outlined, 'Broadcast school announcements'),
      ];
    } else if (role == 'admin') {
      return const [
        _FeatureItem(Icons.shield_outlined, 'Full administrative control'),
        _FeatureItem(Icons.people_outline, 'Manage students & staff rosters'),
        _FeatureItem(Icons.payments_outlined, 'Complete fees & finance panels'),
        _FeatureItem(Icons.settings_outlined, 'School-wide configuration'),
      ];
    } else {
      return const [
        _FeatureItem(Icons.school_outlined, 'Track attendance & grades'),
        _FeatureItem(
          Icons.assignment_outlined,
          'Submit assignments & homework',
        ),
        _FeatureItem(
          Icons.edit_note_outlined,
          'Take quizzes with auto-grading',
        ),
        _FeatureItem(Icons.campaign_outlined, 'School-wide announcements'),
      ];
    }
  }

  Widget _label(String text, AppTokens t) => Text(
    text,
    style: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: _ink,
      letterSpacing: -0.1,
    ),
  );

  InputDecoration _fieldDecoration(
    AppTokens t, {
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    // White fields on the lavender surface, with a hairline lilac border that
    // thickens to the accent on focus.
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _muted.withValues(alpha: 0.65),
        fontSize: 14.5,
      ),
      prefixIcon: Icon(icon, size: 20, color: _muted.withValues(alpha: 0.85)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 16),
      border: border(_fieldBorder, 1),
      enabledBorder: border(_fieldBorder, 1),
      focusedBorder: border(_accent, 1.6),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String text;
  const _FeatureItem(this.icon, this.text);
}

/// Fades + lifts its child into place over a slice of a shared timeline, so a
/// column of them arrives as a stagger instead of all at once.
/// Collapses to a plain child when the platform asks for reduced motion.
///
/// PERF: the slice animation is built once (not per `build`), and the motion
/// runs through [FadeTransition]/[SlideTransition] instead of rebuilding an
/// `Opacity` + `Transform` wrapper on every tick. With eight of these on the
/// login screen the old version meant eight rebuilds and eight live
/// `saveLayer`s per frame; these animate at the render-object level and drop
/// their layers when they finish.
class _Reveal extends StatefulWidget {
  const _Reveal({
    required this.animation,
    required this.start,
    required this.child,
    this.dy = 18,
  });

  final Animation<double> animation;

  /// Where this element's slice begins on the parent timeline (0..1).
  final double start;
  final double dy;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  late Animation<double> _slice;
  late Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(covariant _Reveal old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation ||
        old.start != widget.start ||
        old.dy != widget.dy) {
      _build();
    }
  }

  void _build() {
    _slice = CurvedAnimation(
      parent: widget.animation,
      curve: Interval(
        widget.start.clamp(0.0, 1.0),
        (widget.start + 0.45).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    // Fractional offset so no layout work is needed to translate.
    _offset = Tween<Offset>(
      begin: Offset(0, widget.dy / 100),
      end: Offset.zero,
    ).animate(_slice);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return FadeTransition(
      opacity: _slice,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
