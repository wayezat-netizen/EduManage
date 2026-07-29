import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../controllers/auth_controller.dart';

/// EduManage — Role-Aware Redesigned Login & Registration Screen
class LoginScreen extends ConsumerStatefulWidget {
  final String role; // 'admin' | 'teacher' | 'student'

  const LoginScreen({super.key, required this.role});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with TickerProviderStateMixin {
  // Sign In Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Sign Up Controllers
  final _nameController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmPasswordController = TextEditingController();
  
  String _selectedSignUpRole = 'student'; // 'student' | 'teacher'

  bool rememberMe = false;
  bool obscurePassword = true;
  bool obscureSignUpPassword = true;
  bool obscureSignUpConfirmPassword = true;
  bool isLoading = false;
  bool isSignUp = false;
  String? errorMessage;

  // Sliding door transition animation controllers
  late final AnimationController _doorController;
  bool _isAnimatingDoors = false;
  bool _doorTargetSignUp = false;

  // Sampler logo brand color
  static const Color brandNavy = Color(0xFF0B3B80); // Sampled from school logo
  static const Color brandLightBlue = Color(0xFF8CA8D8);

  @override
  void initState() {
    super.initState();
    _selectedSignUpRole = widget.role == 'teacher' ? 'teacher' : 'student';
    _doorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _doorController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          isSignUp = _doorTargetSignUp;
          errorMessage = null;
        });
        _doorController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        setState(() {
          _isAnimatingDoors = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    _doorController.dispose();
    super.dispose();
  }

  void _toggleForm(bool targetSignUp) {
    if (_isAnimatingDoors) return;
    setState(() {
      _isAnimatingDoors = true;
      _doorTargetSignUp = targetSignUp;
    });
    _doorController.forward();
  }

  AppRole? _expectedRole() => switch (widget.role) {
        'admin' => AppRole.admin,
        'teacher' => AppRole.teacher,
        'student' => AppRole.student,
        _ => null,
      };

  AppRole _signUpRole() => switch (_selectedSignUpRole) {
        'teacher' => AppRole.teacher,
        _ => AppRole.student,
      };

  Future<void> _handleLogin() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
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
  }

  Future<void> _handleSignUp() async {
    final name = _nameController.text.trim();
    final email = _signUpEmailController.text.trim();
    final password = _signUpPasswordController.text;
    final confirmPassword = _signUpConfirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      setState(() => errorMessage = 'All fields are required.');
      return;
    }

    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      setState(() => errorMessage = 'Please enter a valid email address.');
      return;
    }

    if (password.length < 8) {
      setState(() => errorMessage = 'Password must be at least 8 characters long.');
      return;
    }

    if (password != confirmPassword) {
      setState(() => errorMessage = 'Passwords do not match.');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final failure = await ref.read(authControllerProvider.notifier).signUp(
          email: email,
          password: password,
          fullName: name,
          role: _signUpRole(),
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
    if (isSignUp) {
      _handleSignUp();
    } else {
      _handleLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isLargeScreen = constraints.maxWidth >= 900;

              if (isLargeScreen) {
                final double brandingWidth = constraints.maxWidth * 0.58;
                final double formWidth = constraints.maxWidth * 0.42;

                return Stack(
                  children: [
                    // Sliding Branding Panel
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOutCubic,
                      left: isSignUp ? formWidth : 0,
                      width: brandingWidth,
                      top: 0,
                      bottom: 0,
                      child: _buildBrandingPanel(t),
                    ),
                    
                    // Sliding Form Panel
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOutCubic,
                      left: isSignUp ? 0 : brandingWidth,
                      width: formWidth,
                      top: 0,
                      bottom: 0,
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
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 300),
                                        child: isSignUp
                                            ? _buildSignUpForm(t)
                                            : _buildLoginForm(t),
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

              // Mobile Layout: Centered Card with beautiful background
              return Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: brandNavy,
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
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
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
          
          // Sliding Doors Overlay
          if (_isAnimatingDoors)
            AnimatedBuilder(
              animation: _doorController,
              builder: (context, child) {
                final progress = _doorController.value;
                return Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final doorWidth = width / 2;
                      
                      final leftDoorLeft = -doorWidth * (1.0 - progress);
                      final rightDoorLeft = width - (doorWidth * progress);
                      
                      return Stack(
                        children: [
                          // Left Door Panel
                          Positioned(
                            left: leftDoorLeft,
                            top: 0,
                            bottom: 0,
                            width: doorWidth,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: brandNavy,
                                border: Border(
                                  right: BorderSide(
                                    color: brandLightBlue,
                                    width: 2.0,
                                  ),
                                ),
                              ),
                              child: ClipRect(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FractionalTranslation(
                                    translation: const Offset(0.5, 0.0),
                                    child: Image.asset(
                                      'assets/images/school_logo.png',
                                      width: 180,
                                      height: 180,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          
                          // Right Door Panel
                          Positioned(
                            left: rightDoorLeft,
                            top: 0,
                            bottom: 0,
                            width: doorWidth,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: brandNavy,
                                border: Border(
                                  left: BorderSide(
                                    color: brandLightBlue,
                                    width: 2.0,
                                  ),
                                ),
                              ),
                              child: ClipRect(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionalTranslation(
                                    translation: const Offset(-0.5, 0.0),
                                    child: Image.asset(
                                      'assets/images/school_logo.png',
                                      width: 180,
                                      height: 180,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
        ],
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
            onPressed: () {
              if (isSignUp) {
                _toggleForm(false);
              } else {
                context.go('/welcome');
              }
            },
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
                  color: isDarkText ? Colors.white : brandNavy,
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

  /// Redesigned left-side Branding Panel matching Picture 1 exact layout
  Widget _buildBrandingPanel(AppTokens t) {
    final String portalTitle = switch (widget.role) {
      'teacher' => 'Teacher\nPortal',
      'admin' => 'Admin\nPortal',
      _ => 'Student\nPortal',
    };

    final features = _featuresForRole(widget.role);

    return Container(
      decoration: const BoxDecoration(
        color: brandNavy,
      ),
      child: Stack(
        children: [
          // Subtle glow decorations
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: brandLightBlue.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 64.0, vertical: 48.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                
                // Circular White Frame with Logo
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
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
                
                const SizedBox(height: 36),
                
                // Heading
                Text(
                  portalTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 48,
                    height: 1.1,
                    letterSpacing: -1.0,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Subtitle
                Text(
                  'The all-in-one platform for students, teachers, and administrators.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                
                const SizedBox(height: 48),
                
                // Bulleted list of features
                ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        child: Icon(
                          f.icon,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          f.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
                
                const Spacer(flex: 2),
                
                // Bottom link to toggle Sign In / Sign Up
                if (widget.role != 'admin')
                  Center(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _toggleForm(!isSignUp),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            isSignUp ? '← Back to sign in' : 'New here? Sign up →',
                            key: ValueKey<bool>(isSignUp),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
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
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.royal.withValues(alpha: 0.1),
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
                  const Text(
                    'Future Foundation',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: brandNavy,
                    ),
                  ),
                  const Text(
                    'Higher Secondary School',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: brandNavy,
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
        
        const SizedBox(height: 40),
        
        // Welcome Text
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
          'Sign in to continue managing your school with ease and efficiency.',
          style: TextStyle(color: t.gray, fontSize: 14, height: 1.4),
        ),
        
        const SizedBox(height: 32),
        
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
            hint: widget.role == 'teacher'
                ? 'teacher@edumanage.pk'
                : (widget.role == 'student' ? 'student@edumanage.pk' : 'admin@edumanage.pk'),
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
              onPressed: () => setState(() => obscurePassword = !obscurePassword),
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

  /// Sign Up (Create account) Form matching Picture 4 styling
  Widget _buildSignUpForm(AppTokens t) {
    return Column(
      key: const ValueKey('signup-form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Create account',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: brandNavy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Join the portal and get started today.',
          style: TextStyle(color: t.gray, fontSize: 14),
        ),
        
        const SizedBox(height: 28),
        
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
        
        _label('Full name *', t),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          textInputAction: TextInputAction.next,
          decoration: _fieldDecoration(
            t,
            hint: 'Alex Johnson',
            icon: Icons.person_outline_rounded,
          ),
        ),
        
        const SizedBox(height: 20),
        
        _label('Email address *', t),
        const SizedBox(height: 8),
        TextField(
          controller: _signUpEmailController,
          textInputAction: TextInputAction.next,
          decoration: _fieldDecoration(
            t,
            hint: 'you@school.edu.pk',
            icon: Icons.mail_outline_rounded,
          ),
        ),
        
        const SizedBox(height: 20),
        
        _label('I am a...', t),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedSignUpRole,
          decoration: _fieldDecoration(
            t,
            hint: '',
            icon: Icons.badge_outlined,
          ),
          items: const [
            DropdownMenuItem(value: 'student', child: Text('Student')),
            DropdownMenuItem(value: 'teacher', child: Text('Teacher')),
          ],
          onChanged: (v) => setState(() => _selectedSignUpRole = v ?? 'student'),
        ),
        
        const SizedBox(height: 20),
        
        _label('Password *', t),
        const SizedBox(height: 8),
        TextField(
          controller: _signUpPasswordController,
          obscureText: obscureSignUpPassword,
          textInputAction: TextInputAction.next,
          decoration: _fieldDecoration(
            t,
            hint: 'Min. 8 characters',
            icon: Icons.lock_outline_rounded,
            suffix: IconButton(
              icon: Icon(
                obscureSignUpPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: t.gray,
              ),
              onPressed: () => setState(() => obscureSignUpPassword = !obscureSignUpPassword),
            ),
          ),
        ),
        
        const SizedBox(height: 20),
        
        _label('Confirm password *', t),
        const SizedBox(height: 8),
        TextField(
          controller: _signUpConfirmPasswordController,
          obscureText: obscureSignUpConfirmPassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: _fieldDecoration(
            t,
            hint: 'Repeat your password',
            icon: Icons.lock_outline_rounded,
            suffix: IconButton(
              icon: Icon(
                obscureSignUpConfirmPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: t.gray,
              ),
              onPressed: () => setState(() => obscureSignUpConfirmPassword = !obscureSignUpConfirmPassword),
            ),
          ),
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
            onPressed: isLoading ? null : _handleSignUp,
            icon: isLoading
                ? const SizedBox.shrink()
                : const Icon(
                    Icons.arrow_forward_rounded,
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
                    'Create account',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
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
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              blurRadius: 40,
              color: Colors.black.withValues(alpha: 0.15),
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // White circular logo badge
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: t.border),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/school_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            isSignUp ? _buildSignUpForm(t) : _buildLoginForm(t),
            
            if (widget.role != 'admin') ...[
              const SizedBox(height: 24),
              Center(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => _toggleForm(!isSignUp),
                    child: Text(
                      isSignUp ? '← Back to sign in' : 'New here? Sign up →',
                      style: TextStyle(
                        color: t.royal,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<_FeatureItem> _featuresForRole(String role) {
    if (role == 'teacher') {
      return const [
        _FeatureItem(Icons.school_outlined, 'Manage student grades & attendance'),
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
        _FeatureItem(Icons.assignment_outlined, 'Submit assignments & homework'),
        _FeatureItem(Icons.edit_note_outlined, 'Take quizzes with auto-grading'),
        _FeatureItem(Icons.campaign_outlined, 'School-wide announcements'),
      ];
    }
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
    AppTokens t, {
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
      fillColor: const Color(0xFFF8FAFC),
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

class _FeatureItem {
  final IconData icon;
  final String text;
  const _FeatureItem(this.icon, this.text);
}