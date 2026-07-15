import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/school_profile_providers.dart';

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
    final t = Theme.of(context).extension<AppTokens>()!;
    final profileAsync = ref.watch(schoolProfileProvider);

    return Scaffold(
      backgroundColor: t.bg,
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: TextStyle(color: t.red))),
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
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('School Profile',
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: t.text)),
                        const SizedBox(height: 4),
                        Text('Manage school identity and academic session',
                            style: TextStyle(color: t.gray)),
                      ],
                    ),
                    FilledButton(
                      onPressed: () async {
                        final repo = ref.read(schoolProfileRepositoryProvider);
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
                            SnackBar(
                              content: const Text('Saved successfully'),
                              backgroundColor: t.green,
                            ),
                          );
                        }
                      },
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 200,
                      child: StatCard(
                        label: 'Students',
                        value: '${profile.totalStudents}',
                        icon: Icons.people_rounded,
                        tint: t.royal,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: StatCard(
                        label: 'Staff',
                        value: '${profile.totalStaff}',
                        icon: Icons.badge_rounded,
                        tint: t.green,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: StatCard(
                        label: 'Classes',
                        value: '${profile.totalClasses}',
                        icon: Icons.meeting_room_rounded,
                        tint: t.amber,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: StatCard(
                        label: 'Subjects',
                        value: '${profile.totalSubjects}',
                        icon: Icons.menu_book_rounded,
                        tint: t.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field(t, 'School Name', _nameController)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _field(
                        t,
                        'Academic Year',
                        TextEditingController(text: profile.academicYear ?? ''),
                        enabled: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field(t, 'Principal', _principalController)),
                    const SizedBox(width: 16),
                    Expanded(child: _field(t, 'Phone', _phoneController)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field(t, 'Email', _emailController)),
                    const SizedBox(width: 16),
                    Expanded(child: _field(t, 'Address', _addressController)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(AppTokens t, String label, TextEditingController controller,
      {bool enabled = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13, color: t.text)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            filled: true,
            fillColor: t.bg2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(t.radiusSm),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}