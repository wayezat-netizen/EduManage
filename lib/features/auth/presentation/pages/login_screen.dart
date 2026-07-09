import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../controllers/auth_controller.dart';

/// EduManage — Role-Aware Login Screen
///
/// Pass in which role was selected on the Welcome screen
/// ('admin' | 'teacher' | 'student'). The screen changes its
/// icon/title/accent color to match. Authentication is delegated to
/// [authControllerProvider]; on success the router's redirect guard routes the
/// user to their dashboard, so there is no manual navigation here.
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

  static const navy = Color(0xFF1D2951);
  static const navyDeep = Color(0xFF12172E);
  static const accentBlue = Color(0xFF8FAEFF);

  // ---- Role-specific config ----
  late final _RoleConfig _config = _roleConfigFor(widget.role);

  _RoleConfig _roleConfigFor(String role) {
    switch (role) {
      case 'admin':
        return _RoleConfig(
          title: 'Administrator Login',
          subtitle: 'Sign in to manage the entire school system',
          icon: Icons.admin_panel_settings_outlined,
          color: navy,
          hintEmail: 'admin@school.edu.pk',
        );
      case 'teacher':
        return _RoleConfig(
          title: 'Teacher Login',
          subtitle: 'Sign in to access your classes & attendance',
          icon: Icons.school_outlined,
          color: const Color(0xFF4A7BF7),
          hintEmail: 'teacher@school.edu.pk',
        );
      case 'student':
        return _RoleConfig(
          title: 'Student Login',
          subtitle: 'Sign in to view your progress & fees',
          icon: Icons.person_outline,
          color: const Color(0xFF2BA471),
          hintEmail: 'student@school.edu.pk',
        );
      default:
        return _RoleConfig(
          title: 'Login',
          subtitle: 'Sign in to continue to EduManage',
          icon: Icons.lock_outline,
          color: navy,
          hintEmail: 'you@school.edu.pk',
        );
    }
  }

  Future<void> _handleLogin() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    // Real auth: awaited, then explicitly checked for success/failure. On
    // success the auth state flips and the router's redirect guard navigates to
    // this user's dashboard — we never navigate manually, so a failed or
    // unresolved sign-in can never reach a dashboard.
    await ref
        .read(authControllerProvider.notifier)
        .signIn(_emailController.text, _passwordController.text);

    if (!mounted) return;

    final state = ref.read(authControllerProvider);
    if (state case AsyncError(:final error)) {
      final message = error is Failure ? error.message : '$error';
      setState(() {
        isLoading = false;
        errorMessage = message;
      });
      return;
    }
    if (state.valueOrNull == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Invalid email or password.';
      });
      return;
    }
    // Success: leave isLoading true — the router redirect is already tearing
    // this screen down as the auth state propagates.
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ---- Solid brand gradient background (no photo) ----
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [navyDeep, navy, Color(0xFF2A3B7A)],
              ),
            ),
          ),

          // ---- Soft decorative glow shapes ----
          Positioned(
            top: -120,
            right: -100,
            child: _GlowCircle(size: 380, color: _config.color.withValues(alpha: 0.22)),
          ),
          Positioned(
            bottom: -140,
            left: -120,
            child: _GlowCircle(size: 420, color: accentBlue.withValues(alpha: 0.12)),
          ),

          // ---- Content ----
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => context.go('/welcome'),
                        style: TextButton.styleFrom(foregroundColor: Colors.white70),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back to Home'),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.white, accentBlue],
                              ),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(Icons.school, color: navy, size: 17),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'EduManage',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: _loginCard(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _loginCard() {
    // Responsive width: keeps Ayesha's 440px card on desktop but shrinks to fit
    // narrow/phone widths (with a 24px gutter each side) instead of overflowing.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              blurRadius: 40,
              color: Colors.black.withValues(alpha: 0.25),
              offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_config.color, _config.color.withValues(alpha: 0.7)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(_config.icon, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _config.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _config.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 26),

          // ---- Error banner (shown only on failed / unauthorized login) ----
          if (errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF5C2C2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFD64545), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          _label('Email Address'),
          const SizedBox(height: 8),
          TextField(
            controller: _emailController,
            decoration: _fieldDecoration(
              hint: _config.hintEmail,
              icon: Icons.email_outlined,
            ),
          ),
          const SizedBox(height: 18),

          _label('Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordController,
            obscureText: obscurePassword,
            decoration: _fieldDecoration(
              hint: '••••••••',
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                  obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => obscurePassword = !obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: rememberMe,
                  onChanged: (v) => setState(() => rememberMe = v ?? false),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                ),
              ),
              const SizedBox(width: 8),
              const Text('Remember Me', style: TextStyle(fontSize: 13.5)),
              const Spacer(),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(foregroundColor: _config.color, padding: EdgeInsets.zero),
                child: const Text('Forgot Password?', style: TextStyle(fontSize: 13.5)),
              ),
            ],
          ),
          const SizedBox(height: 22),

          SizedBox(
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _config.color,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: isLoading ? null : _handleLogin,
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4),
                    )
                  : const Text(
                      'LOGIN',
                      style: TextStyle(
                        fontSize: 15.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey.shade300)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text('OR', style: TextStyle(color: Colors.grey, fontSize: 12.5)),
              ),
              Expanded(child: Divider(color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(height: 22),

          Center(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.grey, fontSize: 13.5),
                children: [
                  const TextSpan(text: "Don't have an account? "),
                  TextSpan(
                    text: 'Contact Administrator',
                    style: TextStyle(color: _config.color, fontWeight: FontWeight.w700),
                    recognizer: TapGestureRecognizer()..onTap = () {},
                  ),
                ],
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black54),
      );

  InputDecoration _fieldDecoration({required String hint, required IconData icon, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade600),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF7F8FA),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _config.color, width: 1.6),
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
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}