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
  ConsumerState<ChangePasswordPage> createState() =>
      _ChangePasswordPageState();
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
    final messenger = ScaffoldMessenger.of(context);
    final students = await ref.read(studentsProvider.future);
    final roll = _roll.text.trim();
    final match =
        students.where((s) => s.rollNumber == roll).toList();
    if (match.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text('No student found with roll number "$roll".')),
      );
      return;
    }
    // Never store the password itself — just flag credentials as set.
    await ref
        .read(studentRepositoryProvider)
        .setCredentials(id: match.first.id, username: match.first.username);
    ref.invalidate(studentsProvider);
    if (!mounted) return;
    _formKey.currentState!.reset();
    _roll.clear();
    _pass.clear();
    _confirm.clear();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Password reset for ${match.first.fullName}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Change Password',
      subtitle: 'Reset a student login by roll number (no old password needed).',
      child: AppCard(
        child: SizedBox(
          width: 380,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _roll,
                  decoration: const InputDecoration(labelText: 'Roll Number'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New Password'),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 characters' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Confirm Password'),
                  validator: (v) =>
                      v != _pass.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.lock_reset_rounded),
                    label: const Text('Reset Password'),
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
