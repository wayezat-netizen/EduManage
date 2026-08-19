/// Change Password (audit §B.2) — resets a student's login by Roll Number, no
/// old password required. MOCK ONLY: no password is ever stored or displayed
/// (audit Part E #2 — never plaintext). Submitting marks the student's
/// credentials as (re)set; real hashing lands with Supabase Auth in Phase 2.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    // Never store the password itself — just flag credentials as set.
    try {
      await ref
          .read(studentRepositoryProvider)
          .setCredentials(id: match.first.id, username: match.first.username);
    } on UnsupportedError {
      // The school database holds no credential columns — say so instead of
      // failing with a raw error the operator can do nothing about.
      if (mounted) {
        AppSnackbar.error(
          context,
          'Student logins are not stored on the school database, so this '
          'reset cannot be recorded.',
        );
      }
      return;
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not reset the password: $e');
      return;
    }
    ref.invalidate(studentsProvider);
    if (!mounted) return;
    final name = match.first.fullName;
    _formKey.currentState!.reset();
    _roll.clear();
    _pass.clear();
    _confirm.clear();
    AppSnackbar.success(context, 'Password reset for $name.');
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
                    validator: (v) =>
                        v.length < 6 ? 'Min 6 characters' : null,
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
                    onPressed: _submit,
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
