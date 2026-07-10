import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final profileAsync = ref.watch(schoolProfileProvider);

    return Scaffold(
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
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
                      children: const [
                        Text('School Profile',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Manage school identity and academic session',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                    ElevatedButton(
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
                            const SnackBar(content: Text('Saved successfully')),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _StatCard(label: 'Students', value: profile.totalStudents, color: Colors.blue),
                    _StatCard(label: 'Staff', value: profile.totalStaff, color: Colors.green),
                    _StatCard(label: 'Classes', value: profile.totalClasses, color: Colors.orange),
                    _StatCard(label: 'Subjects', value: profile.totalSubjects, color: Colors.red),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field('School Name', _nameController)),
                    const SizedBox(width: 16),
                    Expanded(child: _field('Academic Year', TextEditingController(text: profile.academicYear ?? ''), enabled: false)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field('Principal', _principalController)),
                    const SizedBox(width: 16),
                    Expanded(child: _field('Phone', _phoneController)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field('Email', _emailController)),
                    const SizedBox(width: 16),
                    Expanded(child: _field('Address', _addressController)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {bool enabled = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF7F8FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}