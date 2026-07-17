import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/section.dart';
import '../controllers/section_providers.dart';
import '../controllers/class_providers.dart';

class AddEditSectionPage extends ConsumerStatefulWidget {
  const AddEditSectionPage({super.key, this.sectionId, this.initial});

  final String? sectionId;
  final Section? initial;
  bool get isEdit => sectionId != null;

  @override
  ConsumerState<AddEditSectionPage> createState() => _AddEditSectionPageState();
}

class _AddEditSectionPageState extends ConsumerState<AddEditSectionPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(
    text: widget.initial?.name ?? '',
  );
  late final _descCtrl = TextEditingController(
    text: widget.initial?.description ?? '',
  );
  late String _status = widget.initial?.status ?? 'active';
  late String? _vicePrincipalId = widget.initial?.vicePrincipalId;
  late String? _groupType = widget.initial?.groupType;
  late DateTime _addedAt = widget.initial?.createdAt ?? DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(sectionRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateSection(
          id: widget.sectionId!,
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          status: _status,
          vicePrincipalId: _vicePrincipalId,
          vicePrincipalName: _selectedVicePrincipalName,
          groupType: _groupType,
          createdAt: _addedAt,
        );
      } else {
        await repo.addSection(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          vicePrincipalId: _vicePrincipalId,
          vicePrincipalName: _selectedVicePrincipalName,
          groupType: _groupType,
          createdAt: _addedAt,
        );
      }
      ref.invalidate(sectionsProvider);
      if (mounted) context.pop();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save section: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? get _selectedVicePrincipalName {
    final rows = ref.read(classTeachersProvider).valueOrNull;
    for (final row in rows ?? const <Map<String, dynamic>>[]) {
      if (row['id'] == _vicePrincipalId) return row['full_name'] as String?;
    }
    return widget.initial?.vicePrincipalName;
  }

  Future<void> _pickAddedAt() async {
    final date = await showDatePicker(context: context, initialDate: _addedAt,
      firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_addedAt));
    if (time != null) setState(() => _addedAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final title = widget.isEdit ? 'Edit Section' : 'Add Section';
    final subtitle = widget.isEdit
        ? 'Update the section information and availability.'
        : 'Create a section to organise classes and students.';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton.outlined(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      foregroundColor: t.text,
                      side: BorderSide(color: t.border),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 14, color: t.gray),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(t.radiusLg),
                  border: Border.all(color: t.border),
                  boxShadow: t.shadowMd,
                ),
                child: Form(
                  key: _formKey,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 760;
                      final sectionName = _Field(
                        label: 'Section name',
                        child: TextFormField(
                          controller: _nameCtrl,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Section name is required'
                              : null,
                          decoration: _input(
                            t,
                            hint: 'e.g. Grade 10 A',
                            icon: Icons.layers_outlined,
                          ),
                        ),
                      );
                      final status = _StatusControl(
                        value: _status,
                        t: t,
                        onChanged: (value) => setState(() => _status = value),
                      );
                      final teachers = ref.watch(classTeachersProvider);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: t.blueLt,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.layers_outlined,
                                  color: t.royal,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Section details',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: t.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Enter details that will be shown across the school.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: t.gray,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: sectionName),
                                if (widget.isEdit) ...[
                                  const SizedBox(width: 24),
                                  Expanded(child: status),
                                ],
                              ],
                            )
                          else ...[
                            sectionName,
                            if (widget.isEdit) ...[
                              const SizedBox(height: 22),
                              status,
                            ],
                          ],
                          const SizedBox(height: 22),
                          DropdownButtonFormField<String>(
                            initialValue: _vicePrincipalId,
                            decoration: _input(t, hint: 'Choose vice principal', icon: Icons.person_outline).copyWith(labelText: 'Section Vice Principal'),
                            items: teachers.valueOrNull?.map((row) => DropdownMenuItem(value: row['id'] as String, child: Text(row['full_name'] as String))).toList(),
                            onChanged: (value) => setState(() => _vicePrincipalId = value),
                          ),
                          const SizedBox(height: 22),
                          DropdownButtonFormField<String>(
                            initialValue: _groupType,
                            decoration: _input(t, hint: 'Choose group', icon: Icons.group_work_outlined).copyWith(labelText: 'Group type'),
                            items: const ['Junior', 'Middle', 'Board', 'Cambridge'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                            onChanged: (value) => setState(() => _groupType = value),
                          ),
                          const SizedBox(height: 22),
                          OutlinedButton.icon(onPressed: _pickAddedAt, icon: const Icon(Icons.schedule_outlined), label: Text('Added date & time: ${_addedAt.day.toString().padLeft(2, '0')}/${_addedAt.month.toString().padLeft(2, '0')}/${_addedAt.year} ${TimeOfDay.fromDateTime(_addedAt).format(context)}')),
                          const SizedBox(height: 22),
                          _Field(
                            label: 'Description',
                            optional: true,
                            child: TextFormField(
                              controller: _descCtrl,
                              minLines: 4,
                              maxLines: 5,
                              decoration: _input(
                                t,
                                hint:
                                    'Describe the classes, grade, or purpose of this section.',
                                icon: Icons.notes_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Divider(),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: _saving ? null : () => context.pop(),
                                child: const Text('Cancel'),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: _saving ? null : _save,
                                icon: _saving
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        widget.isEdit
                                            ? Icons.save_outlined
                                            : Icons.add,
                                        size: 18,
                                      ),
                                label: Text(
                                  _saving
                                      ? 'Saving...'
                                      : widget.isEdit
                                      ? 'Save Changes'
                                      : 'Create Section',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: t.royal,
                                  foregroundColor: t.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.optional = false,
  });
  final String label;
  final Widget child;
  final bool optional;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 13),
          children: [
            TextSpan(
              text: label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (optional)
              const TextSpan(
                text: '  Optional',
                style: TextStyle(color: Colors.grey),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );
}

class _StatusControl extends StatelessWidget {
  const _StatusControl({
    required this.value,
    required this.t,
    required this.onChanged,
  });
  final String value;
  final AppTokens t;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Availability',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'active',
            icon: Icon(Icons.check_circle_outline, size: 18),
            label: Text('Active'),
          ),
          ButtonSegment(
            value: 'locked',
            icon: Icon(Icons.lock_outline, size: 18),
            label: Text('Locked'),
          ),
        ],
        selected: {value},
        onSelectionChanged: (selected) => onChanged(selected.first),
        style: ButtonStyle(
          visualDensity: VisualDensity.comfortable,
          foregroundColor: MaterialStatePropertyAll(t.text),
        ),
      ),
    ],
  );
}

InputDecoration _input(
  AppTokens t, {
  required String hint,
  required IconData icon,
}) => InputDecoration(
  hintText: hint,
  hintStyle: TextStyle(color: t.gray),
  prefixIcon: Icon(icon, color: t.gray, size: 19),
  filled: true,
  fillColor: t.bg2,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: t.border),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: t.border),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: t.royal, width: 1.5),
  ),
);
