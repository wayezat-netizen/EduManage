import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';

final schoolDirectoryProvider =
    StateNotifierProvider<_SchoolDirectory, _SchoolRecord>(
      (ref) => _SchoolDirectory(),
    );

class _SchoolRecord {
  const _SchoolRecord(this.values);
  final Map<String, String> values;
  _SchoolRecord copy(Map<String, String> next) =>
      _SchoolRecord({...values, ...next});
}

class _SchoolDirectory extends StateNotifier<_SchoolRecord> {
  _SchoolDirectory()
    : super(
        const _SchoolRecord({
          'name': 'EduManage Demo School',
          'description': 'A modern learning community.',
          'email': 'info@edumanage.edu',
          'phone': '+92 300 1234567',
          'fax': '',
          'currency': 'PKR',
          'website': 'www.edumanage.edu',
          'address': 'Main Campus Road',
          'state': 'Punjab',
          'city': 'Lahore',
          'postalCode': '54000',
          'country': 'Pakistan',
          'logo': 'No file selected',
          'financialStart': '01 Jul 2026',
          'financialEnd': '30 Jun 2027',
          'admissionStart': '01 Feb 2026',
        }),
      );
  void update(Map<String, String> values) => state = state.copy(values);
}

class SchoolDirectoryPage extends ConsumerWidget {
  const SchoolDirectoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final school = ref.watch(schoolDirectoryProvider).values;
    return PageScaffold(
      title: 'Schools',
      subtitle: 'School profile, contact details, and financial-year settings.',
      child: AppCard(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('School Name')),
              DataColumn(label: Text('Financial Year')),
              DataColumn(label: Text('Phone / Email')),
              DataColumn(label: Text('Admission Start')),
              DataColumn(label: Text('Actions')),
            ],
            rows: [
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      school['name']!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${school['financialStart']} – ${school['financialEnd']}',
                    ),
                  ),
                  DataCell(Text('${school['phone']}\n${school['email']}')),
                  DataCell(Text(school['admissionStart']!)),
                  DataCell(
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => _openForm(context, ref),
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed: () => _view(context, school),
                          child: const Text('View'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _view(BuildContext context, Map<String, String> values) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(values['name']!),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 32,
                runSpacing: 18,
                children: [
                  for (final entry in _labels.entries)
                    SizedBox(
                      width: 250,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            values[entry.key]!.isEmpty
                                ? '—'
                                : values[entry.key]!,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );

  Future<void> _openForm(BuildContext context, WidgetRef ref) async {
    final original = ref.read(schoolDirectoryProvider).values;
    final controllers = {
      for (final key in _labels.keys)
        key: TextEditingController(text: original[key]),
    };
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _SchoolEditDialog(controllers: controllers),
    );
    if (result != null)
      ref.read(schoolDirectoryProvider.notifier).update(result);
    for (final c in controllers.values) {
      c.dispose();
    }
  }
}

const _labels = <String, String>{
  'name': 'School Name',
  'description': 'Description',
  'email': 'Email',
  'phone': 'Phone',
  'fax': 'Fax',
  'currency': 'Currency',
  'website': 'Website',
  'address': 'Address',
  'state': 'State',
  'city': 'City',
  'postalCode': 'Postal Code',
  'country': 'Country',
  'logo': 'Logo',
  'financialStart': 'Financial Year Start',
  'financialEnd': 'Financial Year End',
  'admissionStart': 'Admission Start Date',
};

class _SchoolEditDialog extends StatefulWidget {
  const _SchoolEditDialog({required this.controllers});
  final Map<String, TextEditingController> controllers;
  @override
  State<_SchoolEditDialog> createState() => _SchoolEditDialogState();
}

class _SchoolEditDialogState extends State<_SchoolEditDialog> {
  Future<void> _date(String key) async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDate: DateTime.now(),
    );
    if (picked != null)
      setState(
        () => widget.controllers[key]!.text =
            '${picked.day.toString().padLeft(2, '0')} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][picked.month - 1]} ${picked.year}',
      );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit School Information'),
    content: SizedBox(
      width: 760,
      child: SingleChildScrollView(
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final entry in _labels.entries)
              SizedBox(
                width: entry.key == 'description' || entry.key == 'address'
                    ? 700
                    : 340,
                child: _field(entry.key, entry.value),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, {
          for (final e in widget.controllers.entries)
            e.key: e.value.text.trim(),
        }),
        child: const Text('Update School Detail'),
      ),
    ],
  );
  Widget _field(String key, String label) {
    if (key == 'logo')
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.controllers[key],
              readOnly: true,
              decoration: InputDecoration(labelText: label),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.image,
              );
              if (result?.files.single.name case final name?)
                setState(() => widget.controllers[key]!.text = name);
            },
            icon: const Icon(Icons.attach_file),
            label: const Text('Choose file'),
          ),
        ],
      );
    if (key == 'financialStart' ||
        key == 'financialEnd' ||
        key == 'admissionStart')
      return TextField(
        controller: widget.controllers[key],
        readOnly: true,
        onTap: () => _date(key),
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
      );
    return TextField(
      controller: widget.controllers[key],
      maxLines: key == 'description' || key == 'address' ? 2 : 1,
      decoration: InputDecoration(labelText: label),
    );
  }
}
