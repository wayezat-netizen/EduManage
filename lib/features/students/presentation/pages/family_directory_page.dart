/// Family and sibling lookup. Students are linked only by explicit guardian
/// identifiers (father CNIC first, guardian phone second); matching names alone
/// is deliberately never treated as a family relationship.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student.dart';
import '../controllers/student_providers.dart';

class FamilyDirectoryPage extends ConsumerStatefulWidget {
  const FamilyDirectoryPage({super.key});

  @override
  ConsumerState<FamilyDirectoryPage> createState() => _FamilyDirectoryPageState();
}

class _FamilyDirectoryPageState extends ConsumerState<FamilyDirectoryPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _key(Student student) {
    final cnic = student.fatherCnic?.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').trim();
    if (cnic != null && cnic.isNotEmpty) return 'cnic:$cnic';
    final phone = student.guardianPhone?.replaceAll(RegExp(r'[^0-9+]'), '').trim();
    if (phone != null && phone.isNotEmpty) return 'phone:$phone';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final students = ref.watch(studentsProvider);
    return PageScaffold(
      title: 'Family & Sibling Search',
      subtitle: 'Find siblings through the recorded guardian CNIC or phone number.',
      icon: Icons.account_tree_rounded,
      child: students.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load families', message: '$error'),
        data: (all) {
          final query = _search.text.trim().toLowerCase();
          final grouped = <String, List<Student>>{};
          for (final student in all) {
            final key = _key(student);
            if (key.isEmpty) continue;
            grouped.putIfAbsent(key, () => []).add(student);
          }
          final families = grouped.values.where((members) {
            final haystack = members.map((s) => '${s.fullName} ${s.fatherName ?? ''} ${s.guardianPhone ?? ''} ${s.fatherCnic ?? ''}').join(' ').toLowerCase();
            return query.isEmpty || haystack.contains(query);
          }).toList()
            ..sort((a, b) => a.first.fullName.compareTo(b.first.fullName));

          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppTextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              label: 'Search family, student, guardian phone or father CNIC',
              hintText: 'Type a student, guardian phone or father CNIC',
            ),
            const SizedBox(height: 16),
            if (families.isEmpty)
              const EmptyState(
                icon: Icons.family_restroom_outlined,
                title: 'No matching family found',
                message: 'Add a guardian CNIC or phone number to link siblings safely.',
              )
            else
              for (final family in families) ...[
                _FamilyCard(members: family, t: t),
                const SizedBox(height: 12),
              ],
          ]);
        },
      ),
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.members, required this.t});

  final List<Student> members;
  final AppTokens t;

  @override
  Widget build(BuildContext context) {
    final first = members.first;
    final guardian = first.fatherName?.trim().isNotEmpty == true
        ? first.fatherName!
        : 'Guardian record';
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: t.royal.withValues(alpha: .12), borderRadius: BorderRadius.circular(t.radiusSm)),
            child: Icon(Icons.account_tree_rounded, color: t.royal),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(guardian, style: TextStyle(fontWeight: FontWeight.w800, color: t.text)),
            Text('${members.length} linked student${members.length == 1 ? '' : 's'} - ${first.guardianPhone ?? 'No phone recorded'}', style: TextStyle(color: t.gray, fontSize: 12)),
          ])),
        ]),
        const SizedBox(height: 12),
        for (var index = 0; index < members.length; index++)
          Padding(
            padding: EdgeInsets.only(left: 8, bottom: index == members.length - 1 ? 0 : 8),
            child: Row(children: [
              Icon(index == members.length - 1 ? Icons.turn_right_rounded : Icons.vertical_align_center_rounded, size: 17, color: t.gray),
              const SizedBox(width: 8),
              Expanded(child: Text(members[index].fullName, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${members[index].className ?? 'Class not assigned'} ${members[index].sectionName ?? ''}'.trim(), style: TextStyle(color: t.gray, fontSize: 12)),
            ]),
          ),
      ]),
    );
  }
}
