/// Top-bar admin avatar with a dropdown (Edit Profile / Sign out).
/// Clicking Edit Profile navigates to the My Profile page, and displays the
/// dynamic avatar image uploaded by the user.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../app/router/nav_config.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../settings/presentation/pages/my_profile_page.dart';

class AdminProfileMenu extends ConsumerWidget {
  const AdminProfileMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final userId = ref.watch(authControllerProvider).valueOrNull?.id ?? 'guest';
final profile = ref.watch(myProfileProvider(userId));
    final name = profile.fullName;

    final avatarImage = profile.avatarBytes != null
        ? Image.memory(profile.avatarBytes!, fit: BoxFit.cover)
        : Image.asset('assets/images/school_logo.png', fit: BoxFit.cover);

    return PopupMenuButton<String>(
      tooltip: '',
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: ClipOval(child: avatarImage),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      user?.role == AppRole.admin ? 'Admin' : 'Staff',
                      style: TextStyle(color: t.gray, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'edit_profile',
          child: Row(
            children: [
              Icon(Icons.person_outline_rounded, size: 18),
              SizedBox(width: 10),
              Text('Edit Profile'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'sign_out',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
              SizedBox(width: 10),
              Text('Sign out', style: TextStyle(color: Colors.redAccent)),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'edit_profile') {
          final base = AppNav.shellBase(user?.role ?? AppRole.admin);
          context.go('$base/my-profile');
        } else if (value == 'sign_out') {
          _confirmSignOut(context, ref);
        }
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(shape: BoxShape.circle),
        child: ClipOval(child: avatarImage),
      ),
    );
  }

  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to access the admin panel.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(authControllerProvider.notifier).signOut();
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
