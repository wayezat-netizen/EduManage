import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../controllers/auth_controller.dart';

/// EduManage — Role-Aware Responsive Login Screen
class LoginScreen extends ConsumerStatefulWidget {
  final String role; // 'admin' | 'teacher' | 'student'

  const LoginScreen({super.key, required this.role});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool rememberMe = false;
  bool obscurePassword = true;
  bool isLoading = false;
  String? errorMessage;

  _RoleConfig _roleConfigFor(String role, AppTokens t) {
    switch (role) {
      case 'admin':
        return _RoleConfig(
          title: 'Welcome Back!',
          subtitle:
              'Sign in to continue managing your school with ease and efficiency.',
          icon: Icons.admin_panel_settings_outlined,
          color: t.navy,
          hintEmail: 'admin@school.edu.pk',
        );
      case 'teacher':
        return _RoleConfig(
          title: 'Welcome Back, Teacher!',
          subtitle:
              'Sign in to access your classes, grades & attendance panels.',
          icon: Icons.school_outlined,
          color: t.royal,
          hintEmail: 'teacher@school.edu.pk',
        );
      case 'student':
        return _RoleConfig(
          title: 'Welcome Back, Student!',
          subtitle: 'Sign in to view your progress, homework, and fees.',
          icon: Icons.person_outline,
          color: t.green,
          hintEmail: 'student@school.edu.pk',
        );
      default:
        return _RoleConfig(
          title: 'Welcome Back!',
          subtitle: 'Sign in to continue to EduManage',
          icon: Icons.lock_outline,
          color: t.navy,
          hintEmail: 'you@school.edu.pk',
        );
    }
  }

  AppRole? _expectedRole() => switch (widget.role) {
        'admin' => AppRole.admin,
        'teacher' => AppRole.teacher,
        'student' => AppRole.student,
        _ => null,
      };

  Future<void> _handleLogin() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final failure = await ref.read(authControllerProvider.notifier).signIn(
          _emailController.text,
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

  /// Submit from a keyboard action (Enter) — ignored while a sign-in is already
  /// in flight so Enter can't double-fire the login.
  void _submit() {
    if (!isLoading) _handleLogin();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final config = _roleConfigFor(widget.role, t);

    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Breakpoint for Desktop/Tablet split view (e.g., 900px)
          final isLargeScreen = constraints.maxWidth >= 900;

          if (isLargeScreen) {
            return Row(
              children: [
                // Left Panel: Dashboard Teaser / Marketing Area (approx 58% width)
                Expanded(flex: 7, child: _buildMarketingPanel(t, config)),
                // Right Panel: Form Section — credentials live on the right.
                Expanded(
                  flex: 5,
                  child: Container(
                    color: Colors.white,
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTopBar(context, t, isDarkText: true),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 48,
                                  vertical: 24,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 420,
                                  ),
                                  child: _buildLoginForm(t, config),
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

          // Mobile Layout: Centered Card with beautiful background
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      t.navy,
                      Color.lerp(t.navy, t.royal, 0.55)!,
                      t.royal,
                    ],
                  ),
                ),
              ),
              Positioned(
                top: -120,
                right: -100,
                child: _GlowCircle(
                  size: 380,
                  color: config.color.withValues(alpha: 0.22),
                ),
              ),
              Positioned(
                bottom: -140,
                left: -120,
                child: _GlowCircle(
                  size: 420,
                  color: t.gold.withValues(alpha: 0.16),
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
                          child: _buildMobileCard(t, config),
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
    final textColor = isDarkText ? t.text : Colors.white70;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/welcome'),
            style: TextButton.styleFrom(foregroundColor: textColor),
            icon: const Icon(Icons.arrow_back, size: 18),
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
                        ? [t.royal, t.royalLight]
                        : [Colors.white, t.royalLight],
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.school,
                  color: isDarkText ? Colors.white : t.navy,
                  size: 17,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'EduManage',
                style: TextStyle(
                  color: isDarkText ? t.text : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The inner core login form inputs, matches left panel in design image
  Widget _buildLoginForm(AppTokens t, _RoleConfig config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Custom branding section mimicking "Future Foundation Higher Secondary School"
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.royal.withValues(alpha: 0.1),
              ),
              child: Icon(Icons.menu_book_rounded, color: t.royal, size: 32),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Future Foundation',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: t.navy,
                    ),
                  ),
                  Text(
                    'Higher Secondary School',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: t.royal,
                    ),
                  ),
                  Text(
                    'Khairpur, Pakistan',
                    style: TextStyle(fontSize: 11, color: t.gray),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 48),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: t.text,
            ),
            children: [
              const TextSpan(text: 'Welcome '),
              TextSpan(
                text: 'Back!',
                style: TextStyle(color: t.royal),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          config.subtitle,
          style: TextStyle(color: t.gray, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 36),
        if (errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: t.redLt,
              borderRadius: BorderRadius.circular(12),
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
        const SizedBox(height: 8),
        TextField(
          controller: _emailController,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _submit(),
          decoration: _fieldDecoration(
            t,
            config,
            hint: config.hintEmail,
            icon: Icons.mail_outline_rounded,
          ),
        ),
        const SizedBox(height: 20),
        _label('Password', t),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          obscureText: obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: _fieldDecoration(
            t,
            config,
            hint: 'Enter your password',
            icon: Icons.lock_outline_rounded,
            suffix: IconButton(
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: t.gray,
              ),
              onPressed: () =>
                  setState(() => obscurePassword = !obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: rememberMe,
                onChanged: (v) => setState(() => rememberMe = v ?? false),
                activeColor: t.royal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Remember Me',
              style: TextStyle(fontSize: 13.5, color: t.text),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                foregroundColor: t.royal,
                padding: EdgeInsets.zero,
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        SizedBox(
          height: 54,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: t.royal,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: isLoading ? null : _handleLogin,
            icon: isLoading
                ? const SizedBox.shrink()
                : const Icon(
                    Icons.security_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
            label: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  )
                : const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(child: Divider(color: t.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'OR',
                style: TextStyle(
                  color: t.gray.withValues(alpha: 0.6),
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(child: Divider(color: t.border)),
          ],
        ),
        const SizedBox(height: 28),
        Center(
          child: RichText(
            text: TextSpan(
              style: TextStyle(color: t.gray, fontSize: 13.5),
              children: [
                const TextSpan(text: "Don't have an account? "),
                TextSpan(
                  text: 'Contact Administrator',
                  style: TextStyle(color: t.royal, fontWeight: FontWeight.w700),
                  recognizer: TapGestureRecognizer()..onTap = () {},
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Mobile-only card container to wrap the login form
  Widget _buildMobileCard(AppTokens t, _RoleConfig config) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              blurRadius: 40,
              color: Colors.black.withValues(alpha: 0.15),
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: _buildLoginForm(t, config),
      ),
    );
  }

  /// Right side Panel with gradient background and product teaser mockup
  Widget _buildMarketingPanel(AppTokens t, _RoleConfig config) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.royal, t.navy],
        ),
      ),
      child: Stack(
        children: [
          // Background subtle design grids or circles
          Positioned(
            top: 40,
            right: 40,
            child: _GlowCircle(
              size: 250,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(64.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                // Eyebrow badge — identical for every role, for one consistent portal.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'EduManage School Portal',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  'Smarter Management.\nStronger Education.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 56,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 24),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Text(
                    'All the tools you need to run your school efficiently & '
                    'effectively — admissions, attendance, fees, exams, and '
                    'more, in one place.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 20,
                      height: 1.55,
                    ),
                  ),
                ),
                const Spacer(),

                const Spacer(flex: 2),

                // Footer Pillars (Secure, Live Analytics, Connected Platform)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildPillarItem(
                      Icons.verified_user_outlined,
                      'Secure & Reliable',
                      'Your data is always protected.',
                    ),
                    _buildPillarItem(
                      Icons.bar_chart_rounded,
                      'Live Analytics',
                      'Real-time insights & reports.',
                    ),
                    _buildPillarItem(
                      Icons.hub_outlined,
                      'Connected Platform',
                      'All modules in one place.',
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

  Widget _buildPillarItem(IconData icon, String title, String desc) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text, AppTokens t) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: t.text.withValues(alpha: 0.8),
    ),
  );

  InputDecoration _fieldDecoration(
    AppTokens t,
    _RoleConfig config, {
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: t.gray.withValues(alpha: 0.5), fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: t.gray.withValues(alpha: 0.7)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: t.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: t.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: t.royal, width: 1.8),
      ),
    );
  }
}

class _RoleConfig {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String hintEmail;

  const _RoleConfig({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.hintEmail,
  });
}

class _GlowCircle extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0.0)]),
      ),
    );
  }
}
