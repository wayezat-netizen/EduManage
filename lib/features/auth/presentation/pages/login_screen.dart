import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/persistence/hive_boxes.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../controllers/auth_controller.dart';
import '../portal_palette.dart';

/// EduManage — Modern, Role-Aware Login & Registration Screen
class LoginScreen extends ConsumerStatefulWidget {
  final String role; // 'admin' | 'teacher' | 'student'

  const LoginScreen({super.key, required this.role});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Owned here so "Next" on the email field can hand focus to the password
  // field instead of submitting the form.
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool rememberMe = false;
  bool obscurePassword = true;
  bool isLoading = false;
  String? errorMessage;

  late final AnimationController _entryController;

  // Color Palette as specified in design specs
  static const Color _panelTop = Color(0xFF0A225B);
  static const Color _panelMid = Color(0xFF12306E);
  static const Color _panelBottom = Color(0xFF1A3F8A);
  static const Color _ctaBlue = Color(0xFF2F6BFF);
  static const Color _accentBlue = Color(0xFF4D8DFF);
  static const Color _ink = PortalPalette.ink;
  static const Color _muted = PortalPalette.muted;
  static const Color _surface = PortalPalette.surface;
  static const Color _fieldBorder = PortalPalette.fieldBorder;

  /// Where "Remember Me" stores the email, per portal — a teacher and an admin
  /// signing in on the same device keep their own.
  String get _rememberKey => 'auth.rememberedEmail.${widget.role}';

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..forward();

    // Restore the remembered email. The checkbox used to be pure decoration —
    // its value was written to a field nothing ever read.
    final remembered = AppMetaStore.getString(_rememberKey);
    if (remembered != null && remembered.isNotEmpty) {
      _emailController.text = remembered;
      rememberMe = true;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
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

    final failure = await ref.read(authControllerProvider.notifier).signIn(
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

    // Signed in: honour the checkbox. Only the email is kept — never the
    // password, and never an auto-login token.
    if (rememberMe) {
      await AppMetaStore.setString(
        _rememberKey,
        _emailController.text.trim(),
      );
    } else {
      await AppMetaStore.setString(_rememberKey, '');
    }
  }

  /// There is no self-service reset in the offline build (and no mail gateway),
  /// so the honest answer is to tell the user who can reset it — better than a
  /// styled button that silently does nothing.
  Future<void> _showForgotPassword() async {
    final t = Theme.of(context).extension<AppTokens>()!;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Icon(Icons.lock_reset_rounded, color: t.royal, size: 28),
        title: const Text('Reset your password'),
        content: const Text(
          'Passwords are managed by your school office. Contact the school '
          'administrator to have yours reset — they can issue a new one from '
          'the admin portal straight away.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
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
                Expanded(
                  flex: 5,
                  child: RepaintBoundary(child: _buildBrandingPanel(t)),
                ),
                Expanded(
                  flex: 5,
                  child: DecoratedBox(
                    // Was a flat _surface fill — a faint gradient plus an
                    // echo of the left panel's soft blob gives the pane a
                    // little depth instead of a bare white slab.
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [Color(0xFFF4F7FF), _surface],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -60,
                          right: -60,
                          child: IgnorePointer(
                            child: Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    _ctaBlue.withValues(alpha: 0.08),
                                    _ctaBlue.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SafeArea(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RepaintBoundary(
                                child: _buildTopBar(context, t,
                                    isDarkText: true),
                              ),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 40,
                                      vertical: 16,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                          maxWidth: 440),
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
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile Layout
          return Stack(
            children: [
              _buildBackdrop(),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(context, t, isDarkText: false),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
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

  /// 135deg Gradient Background
  Widget _buildBackdrop() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.0, -1.0), // ~135deg
          end: Alignment(1.0, 1.0),
          colors: [_panelTop, _panelMid, _panelBottom],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: _RadialCircleGradient()),
          SizedBox.expand(),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppTokens t, {
    required bool isDarkText,
  }) {
    final textColor = isDarkText ? _muted : Colors.white70;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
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
        ],
      ),
    );
  }

  Widget _buildBrandingPanel(AppTokens t) {
    final String roleWord = switch (widget.role) {
      'teacher' => 'Teacher',
      'admin' => 'Admin',
      _ => 'Student',
    };

    final features = _featuresForRole(widget.role);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.0, -1.0),
          end: Alignment(1.0, 1.0),
          colors: [_panelTop, _panelMid, _panelBottom],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: ClipRect(
        child: Stack(
          children: [
            // Oversized blurred radial circle in the top right
            const Positioned.fill(
              child: _RadialCircleGradient(),
            ),

            // Prominent darker circle in the top-right with the dot grid
            // clipped INSIDE the circle only.
            Positioned(
              top: -80,
              right: -70,
              child: IgnorePointer(
                child: CustomPaint(
                  size: const Size(250, 250),
                  painter: _CircleWithDotsPainter(
                    fillColor: const Color(0xFF0A1F52).withValues(alpha: 0.30),
                    ringColor: Colors.white.withValues(alpha: 0.10),
                    dotColor: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),

            // Soft Background Wave
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: CustomPaint(
                  size: const Size(double.infinity, 120),
                  painter: _WavePainter(),
                ),
              ),
            ),

            // Main Panel Content — laid out with a LayoutBuilder so it can
            // never overflow: on shorter windows it scrolls instead of
            // clipping the stats card off the bottom of the screen.
            LayoutBuilder(
              builder: (context, constraints) {
                // Below this height the layout compresses its gaps instead
                // of only relying on scrolling, so it still looks intentional
                // on common laptop/tablet heights rather than merely "fitting".
                final bool compact = constraints.maxHeight < 760;
                final double gapXL = compact ? 14 : 18;
                final double gapFeature = compact ? 16 : 22;
                final double vPad = compact ? 20 : 28;

                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: vPad,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - vPad * 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      // Centering the whole block (instead of top-packing it)
                      // spreads the leftover height evenly above the logo and
                      // below the stats card, instead of dumping it all as
                      // one big empty strip under the card.
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo
                        _Reveal(
                          animation: _entryController,
                          start: 0.0,
                          child: Container(
                            width: 46,
                            height: 46,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: _ctaBlue.withValues(alpha: 0.35),
                                  blurRadius: 20,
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
                        SizedBox(height: gapXL),

                        // Two-tone Title
                        _Reveal(
                          animation: _entryController,
                          start: 0.08,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: RichText(
                              text: TextSpan(
                                style: AppFont.display(
                                  const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 38,
                                    height: 1.0,
                                    letterSpacing: -1.2,
                                  ),
                                ),
                                children: [
                                  TextSpan(
                                    text: '$roleWord ',
                                    style:
                                        const TextStyle(color: Color(0xFFF8FAFF)),
                                  ),
                                  const TextSpan(
                                    text: 'Portal',
                                    style: TextStyle(
                                      color: _accentBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _Reveal(
                          animation: _entryController,
                          start: 0.16,
                          child: Text(
                            'The all-in-one platform for students, teachers, and administrators.',
                            style: TextStyle(
                              color:
                                  const Color(0xFFF8FAFF).withValues(alpha: 0.75),
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ),
                        SizedBox(height: gapXL + 6),

                        // Feature list (bold text rows with accent icon tiles)
                        ...features.indexed.map(
                          (e) => _Reveal(
                            animation: _entryController,
                            start: 0.24 + e.$1 * 0.07,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: gapFeature),
                              child:
                                  _FeatureLine(icon: e.$2.icon, text: e.$2.text),
                            ),
                          ),
                        ),
                        // Deliberate breathing room between the feature list
                        // and the stats strip — previously these sat almost
                        // flush against each other.
                        SizedBox(height: compact ? 22 : 34),

                        // Stats card
                        _Reveal(
                          animation: _entryController,
                          start: 0.24 + features.length * 0.07,
                          child: _StatsCard(
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _AnimatedStat(
                                    icon: Icons.account_balance_rounded,
                                    tint: Color(0xFF5B9CFF),
                                    end: 500,
                                    suffix: '+',
                                    label: 'Schools',
                                  ),
                                ),
                                _StatDivider(),
                                Expanded(
                                  child: _AnimatedStat(
                                    icon: Icons.groups_rounded,
                                    tint: Color(0xFF3DD68C),
                                    end: 10,
                                    suffix: 'K+',
                                    label: 'Students',
                                  ),
                                ),
                                _StatDivider(),
                                Expanded(
                                  child: _AnimatedStat(
                                    icon: Icons.trending_up_rounded,
                                    tint: Color(0xFFF5A64B),
                                    end: 99.9,
                                    suffix: '%',
                                    label: 'Uptime',
                                    decimals: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Sign In Form Layout
  Widget _buildLoginForm(AppTokens t) {
    return Column(
      key: const ValueKey('signin-form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Wrapped in a soft chip so it reads as a distinct "school badge"
        // instead of floating loosely above the heading.
        Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _fieldBorder),
            boxShadow: [
              BoxShadow(
                color: _panelBottom.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(3),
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
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Future Foundation',
                    style: AppFont.display(
                      const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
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
                      fontSize: 11,
                      height: 1.3,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        RichText(
          text: TextSpan(
            style: AppFont.display(
              const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -1.0,
                color: _ink,
              ),
            ),
            children: const [
              TextSpan(text: 'Welcome '),
              TextSpan(
                text: 'Back!',
                style: TextStyle(color: _ctaBlue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sign in to continue managing your school with ease.',
          style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 26),
        if (errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: t.redLt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.red.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: t.red, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: TextStyle(color: t.red, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _label('Email Address', t),
        const SizedBox(height: 7),
        _HoverField(
          controller: _emailController,
          focusNode: _emailFocus,
          hint: widget.role == 'teacher'
              ? 'teacher@edumanage.pk'
              : (widget.role == 'student'
                  ? 'student@edumanage.pk'
                  : 'admin@edumanage.pk'),
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          textInputAction: TextInputAction.next,
          // "Next" must move to the password field. It used to run the whole
          // login, so pressing Enter after typing an email submitted an empty
          // password and answered with a validation error — on the app's very
          // first interaction.
          onSubmitted: () => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: 16),
        _label('Password', t),
        const SizedBox(height: 7),
        _HoverField(
          controller: _passwordController,
          focusNode: _passwordFocus,
          hint: 'Enter your password',
          icon: Icons.lock_outline_rounded,
          obscureText: obscurePassword,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: _submit,
          suffix: IconButton(
            icon: Icon(
              obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: _muted,
            ),
            onPressed: () =>
                setState(() => obscurePassword = !obscurePassword),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: rememberMe,
                onChanged: (v) {
                  final on = v ?? false;
                  setState(() => rememberMe = on);
                  // Unticking clears the stored email immediately, rather than
                  // waiting for a successful sign-in that may never come.
                  if (!on) AppMetaStore.setString(_rememberKey, '');
                },
                activeColor: _ctaBlue,
                checkColor: Colors.white,
                side: const BorderSide(color: Color(0xFFC6D2E6), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Remember Me',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: _ink,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: _showForgotPassword,
              style: TextButton.styleFrom(
                foregroundColor: _ctaBlue,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        // Match the login CTA baseline to the branding panel's stats card.
        const SizedBox(height: 28),
        // CTA button — now a subtle gradient fill instead of a flat colour,
        // which reads noticeably more "designed" against the flat form above.
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [_ctaBlue, _accentBlue],
            ),
            boxShadow: [
              BoxShadow(
                color: _ctaBlue.withValues(alpha: 0.38),
                blurRadius: 24,
                offset: const Offset(0, 12),
                spreadRadius: -6,
              ),
            ],
          ),
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              onPressed: isLoading ? null : _handleLogin,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Login',
                          style: AppFont.display(
                            const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.20),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: Colors.white,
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

  Widget _buildMobileCard(AppTokens t) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              blurRadius: 40,
              color: _panelBottom.withValues(alpha: 0.30),
              offset: const Offset(0, 18),
              spreadRadius: -10,
            ),
          ],
        ),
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
        _FeatureItem(
            Icons.assignment_outlined, 'Create assignments & quizzes'),
        _FeatureItem(Icons.menu_book_outlined, 'Publish learning resources'),
        _FeatureItem(
            Icons.campaign_outlined, 'Broadcast school announcements'),
      ];
    } else if (role == 'admin') {
      return const [
        _FeatureItem(Icons.shield_outlined, 'Full administrative control'),
        _FeatureItem(Icons.people_outline, 'Manage students & staff rosters'),
        _FeatureItem(
            Icons.payments_outlined, 'Complete fees & finance panels'),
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _ink,
          letterSpacing: -0.1,
        ),
      );
}

class _FeatureItem {
  final IconData icon;
  final String text;
  const _FeatureItem(this.icon, this.text);
}

/// Oversized blurred radial circle in top right (70% 20% position)
class _RadialCircleGradient extends StatelessWidget {
  const _RadialCircleGradient();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RadialPainter(),
    );
  }
}

class _RadialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.75, size.height * 0.18);
    final radius = size.width * 0.45;

    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        [
          const Color(0xFF5A8CFF).withValues(alpha: 0.18),
          const Color(0xFF5A8CFF).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        [0.0, 0.45, 1.0],
      );

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Prominent darker circle with the dot grid clipped INSIDE it.
class _CircleWithDotsPainter extends CustomPainter {
  _CircleWithDotsPainter({
    required this.fillColor,
    required this.ringColor,
    required this.dotColor,
  });

  final Color fillColor;
  final Color ringColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    final circlePath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    // 1) Darker fill so the circle stands out from the panel.
    final fillPaint = Paint()..color = fillColor;
    canvas.drawCircle(center, radius, fillPaint);

    // 2) Dots clipped so they appear ONLY inside the circle.
    canvas.save();
    canvas.clipPath(circlePath);

    final dotPaint = Paint()..color = dotColor;
    const double gap = 16;
    const double dotR = 1.5;
    for (double y = 0; y < size.height; y += gap) {
      for (double x = 0; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), dotR, dotPaint);
      }
    }
    canvas.restore();

    // 3) Thin ring outline on the circle edge.
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = ringColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0);
    canvas.drawCircle(center, radius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _CircleWithDotsPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.dotColor != dotColor;
}

/// Soft wave SVG painter for bottom background depth
class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A3F8A).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.6)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.2,
        size.width * 0.6,
        size.height * 0.9,
        size.width,
        size.height * 0.4,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Clean glass stats strip. Replaces the previous two-corner glow card,
/// whose stroke painter drew a stray curved line reaching well above the
/// card — it read as a rendering glitch rather than a design flourish.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cardRadius = BorderRadius.circular(20);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071B4A).withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 14),
            spreadRadius: -8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: cardRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: cardRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.10),
                  const Color(0xFF162E63).withValues(alpha: 0.88),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Hoverable input text field
class _HoverField extends StatefulWidget {
  const _HoverField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.textInputAction,
    required this.onSubmitted,
    this.obscureText = false,
    this.suffix,
    this.focusNode,
    this.keyboardType,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputAction textInputAction;
  final VoidCallback onSubmitted;
  final bool obscureText;
  final Widget? suffix;

  /// Supplied by the login form so it can move focus between the two fields.
  /// When null the field owns a private node, as before.
  final FocusNode? focusNode;

  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  @override
  State<_HoverField> createState() => _HoverFieldState();
}

class _HoverFieldState extends State<_HoverField> {
  /// Only created (and therefore only disposed) when the caller did not supply
  /// one — disposing a node we do not own would break the owner.
  FocusNode? _ownedNode;
  FocusNode get _focusNode => widget.focusNode ?? (_ownedNode ??= FocusNode());
  bool _hovering = false;

  static const Color _ctaBlue = Color(0xFF2F6BFF);
  static const Color _muted = PortalPalette.muted;
  static const Color _fieldBorder = PortalPalette.fieldBorder;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Detach from a node we do not own before dropping our own.
    widget.focusNode?.removeListener(_onFocusChanged);
    _ownedNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool focused = _focusNode.hasFocus;
    final bool active = focused || _hovering;

    final Color borderColor = focused
        ? _ctaBlue
        : (_hovering ? _ctaBlue.withValues(alpha: 0.60) : _fieldBorder);
    final double borderWidth = focused ? 1.7 : (_hovering ? 1.4 : 1.0);

    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: [
            if (active)
              BoxShadow(
                color: _ctaBlue.withValues(alpha: focused ? 0.28 : 0.18),
                blurRadius: focused ? 16 : 12,
                spreadRadius: focused ? 1 : 0,
                offset: const Offset(0, 0),
              ),
          ],
        ),
        child: TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          textInputAction: widget.textInputAction,
          onSubmitted: (_) => widget.onSubmitted(),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: TextStyle(
              color: _muted.withValues(alpha: 0.8),
              fontSize: 13.5,
            ),
            prefixIcon: Icon(
              widget.icon,
              size: 18,
              color: active
                  ? _ctaBlue.withValues(alpha: 0.9)
                  : _muted.withValues(alpha: 0.85),
            ),
            suffixIcon: widget.suffix,
            filled: false,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
    );
  }
}

/// Animated counter stat block
class _AnimatedStat extends StatelessWidget {
  const _AnimatedStat({
    required this.icon,
    required this.tint,
    required this.end,
    required this.label,
    this.suffix = '',
    this.decimals = 0,
  });

  final IconData icon;
  final Color tint;
  final double end;
  final String label;
  final String suffix;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: tint.withValues(alpha: 0.16),
            border: Border.all(color: tint.withValues(alpha: 0.30)),
          ),
          child: Icon(icon, color: tint, size: 15),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: end),
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Text(
                '${value.toStringAsFixed(decimals)}$suffix',
                style: const TextStyle(
                  color: Color(0xFFF8FAFF),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFFF8FAFF).withValues(alpha: 0.7),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Feature row — accent icon tile + bold, readable text.
class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Accent icon tile — soft gradient fill instead of a flat tint, so
        // each row reads as a small crafted "chip" rather than a plain icon.
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF4D8DFF).withValues(alpha: 0.22),
                const Color(0xFF4D8DFF).withValues(alpha: 0.08),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF4D8DFF).withValues(alpha: 0.35),
            ),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF9CC1FF),
            size: 22,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFFF8FAFF),
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.12),
    );
  }
}

class _Reveal extends StatefulWidget {
  const _Reveal({
    required this.animation,
    required this.start,
    required this.child,
    this.dy = 18,
  });

  final Animation<double> animation;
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
    _offset = Tween<Offset>(
      begin: Offset(0, widget.dy / 100),
      end: Offset.zero,
    ).animate(_slice);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _slice,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
