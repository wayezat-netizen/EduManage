/// Admin-only password resets for existing student Auth accounts. Passwords
/// travel only to the protected Edge Function and are never stored in Dart.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/password_strength.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/student_providers.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _roll = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _roll.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final students = await ref.read(studentsProvider.future);
    if (!mounted) return;
    final roll = _roll.text.trim();
    final match = students.where((s) => s.rollNumber == roll).toList();
    if (match.isEmpty) {
      AppSnackbar.error(context, 'No student found with roll number "$roll".');
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(studentRepositoryProvider)
          .resetStudentPasswords(
            studentId: match.first.id,
            temporaryPassword: _pass.text,
          );
      if (!mounted) return;
      if (result.resetCount == 0) {
        AppSnackbar.error(
          context,
          'This student has no provisioned login. Create their login first.',
        );
        return;
      }
      AppSnackbar.success(context, 'Password reset for ${match.first.fullName}.');
    } on UnsupportedError {
      if (mounted) {
        AppSnackbar.error(
          context,
          'Connect to Supabase to reset a student password.',
        );
      }
      return;
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not reset the password: $e');
      return;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _resetAllProvisioned() async {
    final passwordError = PasswordStrength.validate(_pass.text);
    if (passwordError != null) {
      AppSnackbar.error(context, passwordError);
      return;
    }
    if (_pass.text != _confirm.text) {
      AppSnackbar.error(context, 'Passwords do not match.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset all student passwords?'),
        content: const Text(
          'Every provisioned student login in this school will receive this '
          'temporary password and must change it at their next sign-in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(studentRepositoryProvider)
          .resetStudentPasswords(temporaryPassword: _pass.text);
      if (!mounted) return;
      final details = [
        '${result.resetCount} reset',
        if (result.skippedCount > 0) '${result.skippedCount} without logins skipped',
        if (result.failedCount > 0) '${result.failedCount} failed',
      ].join('; ');
      if (result.failedCount > 0) {
        AppSnackbar.error(context, 'Password reset completed with issues: $details.');
      } else {
        AppSnackbar.success(context, 'Student passwords reset: $details.');
      }
      _pass.clear();
      _confirm.clear();
    } on UnsupportedError {
      if (mounted) AppSnackbar.error(context, 'Connect to Supabase to reset student passwords.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not reset passwords: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Change Password',
      subtitle:
          'Reset a student login by roll number (no old password needed).',
      // One short form on an otherwise empty page: centred and capped rather
      // than a narrow box pinned to the left edge of a 1400px column. The
      // fields fill that width, so they read as one block instead of three
      // stubs. Same shape the other single-purpose forms use.
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    label: 'Roll Number',
                    controller: _roll,
                    required: true,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'New Password',
                    controller: _pass,
                    required: true,
                    obscureText: true,
                    validator: PasswordStrength.validate,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Confirm Password',
                    controller: _confirm,
                    required: true,
                    obscureText: true,
                    validator: (v) =>
                        v != _pass.text ? 'Passwords do not match' : null,
                  ),
                  const SizedBox(height: 22),
                  AppButton(
                    label: 'Reset Password',
                    icon: Icons.lock_reset_rounded,
                    loading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _submit,
                    expand: true,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Reset All Provisioned Student Logins',
                    icon: Icons.warning_amber_rounded,
                    variant: AppButtonVariant.destructive,
                    loading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _resetAllProvisioned,
                    expand: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
