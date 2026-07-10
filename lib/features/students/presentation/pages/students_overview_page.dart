import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/student_form_dialog.dart';
import '../controllers/student_providers.dart';
import 'class_roster_page.dart';

class StudentsOverviewPage extends ConsumerWidget {
  const StudentsOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider);

  return Scaffold(
  appBar: AppBar(
    title: const Text("Students"),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: FilledButton.icon(
          onPressed: () {
            showDialog(
              context: context,
              builder: (_) => const StudentFormDialog(),
            );
          },
          icon: const Icon(Icons.person_add),
          label: const Text("Add Student"),
        ),
      ),
    ],
  ),

      body: sectionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (sections) {
          if (sections.isEmpty) {
            return const Center(child: Text('Koi section nahi mila.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              return _SectionTile(
                sectionId: section['id'] as String,
                sectionName: section['name'] as String,
              );
            },
          );
        },
      ),
    );
  }
}

class _SectionTile extends ConsumerWidget {
  const _SectionTile({required this.sectionId, required this.sectionName});

  final String sectionId;
  final String sectionName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(classesForSectionProvider(sectionId));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(
          sectionName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        children: [
          classesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (classes) {
              if (classes.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Is section mein koi class nahi hai.'),
                );
              }
              return Column(
                children: classes.map((c) {
                  return ListTile(
                    title: Text(c['name'] as String),
                    trailing: Chip(label: Text('${c['count']} students')),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ClassRosterPage(
                            classId: c['id'] as String,
                            className: c['name'] as String,
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}