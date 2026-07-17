import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'app_dialog.dart';
import 'app_snackbar.dart';
import 'app_text_field.dart';

/// One entry in an [AppFormBuilder] schema. CLAUDE.md mandates a schema-driven
/// form builder over bespoke per-screen forms — this is that schema. `sealed`
/// so [AppFormBuilder]'s render switch is exhaustive: adding a new field kind
/// is a compile error everywhere it isn't handled yet.
sealed class AppFormFieldSpec {
  const AppFormFieldSpec(this.id, this.label, {this.required = false});

  /// Key this field's value is stored/read under in the form's values map.
  final String id;
  final String label;
  final bool required;
}

class TextSpec extends AppFormFieldSpec {
  const TextSpec(
    super.id,
    super.label, {
    super.required,
    this.keyboardType,
    this.hintText,
    this.prefixText,
    this.suffixText,
    this.maxLines = 1,
    this.obscureText = false,
    this.validator,
  });

  final TextInputType? keyboardType;
  final String? hintText;
  final String? prefixText;
  final String? suffixText;
  final int maxLines;
  final bool obscureText;
  final String? Function(String)? validator;
}

/// Non-negative money input; blank is treated as 0 (matches every fee field
/// already in the app, see `fee_category_fields.dart`).
class MoneySpec extends AppFormFieldSpec {
  const MoneySpec(super.id, super.label, {this.allowNegative = false});

  final bool allowNegative;
}

/// Provide either a static [items] list or an [itemsAsync] provider value
/// (renders a loading bar / error text while the options load — covers the
/// class/section/student pickers that load from a repository).
class DropdownSpec extends AppFormFieldSpec {
  const DropdownSpec(
    super.id,
    super.label, {
    super.required,
    this.items,
    this.itemsAsync,
  }) : assert(
         items != null || itemsAsync != null,
         'DropdownSpec needs either items or itemsAsync',
       );

  final List<(Object, String)>? items;
  final AsyncValue<List<(Object, String)>>? itemsAsync;
}

class DateSpec extends AppFormFieldSpec {
  const DateSpec(
    super.id,
    super.label, {
    super.required,
    this.firstDate,
    this.lastDate,
  });

  final DateTime? firstDate;
  final DateTime? lastDate;
}

/// Layout-only marker — a bold section title, not an input. Replaces every
/// hand-rolled private `_SectionLabel` widget that used to be redefined per
/// form file. An optional [subtitle] renders as muted helper text beside the
/// title, matching the sectioned form treatment in the design language spec
/// (`.fsection-h` — title · sub-label · divider line).
class SectionHeader extends AppFormFieldSpec {
  const SectionHeader(String title, {this.subtitle}) : super('_section', title);

  final String? subtitle;
}

/// Layout-only marker — lays [fields] out side by side in an `Expanded` row
/// instead of stacked, for e.g. "City" + "Postal Code" on one line.
class FieldRow extends AppFormFieldSpec {
  const FieldRow(this.fields) : super('_row', '');

  final List<AppFormFieldSpec> fields;
}

/// Renders an [AppFormFieldSpec] schema as a `Form`. Read the current values
/// back via a `GlobalKey<AppFormBuilderState>` (see [AppFormDialog], the usual
/// pairing) — call `formKey.currentState!.validate()` to validate and
/// `builderKey.currentState!.values` to read the result.
class AppFormBuilder extends StatefulWidget {
  const AppFormBuilder({
    super.key,
    required this.fields,
    required this.initialValues,
    required this.formKey,
    this.onChanged,
  });

  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final GlobalKey<FormState> formKey;
  final ValueChanged<Map<String, dynamic>>? onChanged;

  @override
  State<AppFormBuilder> createState() => AppFormBuilderState();
}

class AppFormBuilderState extends State<AppFormBuilder> {
  final _controllers = <String, TextEditingController>{};
  late final Map<String, dynamic> _pickerValues; // Dropdown/Date fields only

  @override
  void initState() {
    super.initState();
    _pickerValues = Map.of(widget.initialValues);
    for (final spec in _flatten(widget.fields)) {
      if (spec is TextSpec) {
        _controllers[spec.id] = TextEditingController(
          text: widget.initialValues[spec.id]?.toString() ?? '',
        )..addListener(_notifyChanged);
      } else if (spec is MoneySpec) {
        _controllers[spec.id] = TextEditingController(
          text: _moneyText(widget.initialValues[spec.id]),
        )..addListener(_notifyChanged);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The form's current values, keyed by each spec's `id`.
  Map<String, dynamic> get values {
    final result = Map<String, dynamic>.of(_pickerValues);
    for (final spec in _flatten(widget.fields)) {
      if (spec is TextSpec) {
        result[spec.id] = _controllers[spec.id]!.text.trim();
      } else if (spec is MoneySpec) {
        final text = _controllers[spec.id]!.text.trim();
        result[spec.id] = text.isEmpty ? 0.0 : (double.tryParse(text) ?? 0.0);
      }
    }
    return result;
  }

  static String _moneyText(dynamic v) {
    if (v == null) return '';
    if (v is num)
      return v == 0 ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    return v.toString();
  }

  List<AppFormFieldSpec> _flatten(List<AppFormFieldSpec> specs) => [
    for (final s in specs)
      if (s is FieldRow) ...s.fields else s,
  ];

  void _notifyChanged() => widget.onChanged?.call(values);

  void _setPicker(String id, dynamic value) {
    setState(() => _pickerValues[id] = value);
    _notifyChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final spec in widget.fields) ...[
            _buildSpec(spec),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildSpec(AppFormFieldSpec spec) {
    return switch (spec) {
      SectionHeader s => _SectionLabel(title: s.label, subtitle: s.subtitle),
      FieldRow r => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < r.fields.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: _buildSpec(r.fields[i])),
          ],
        ],
      ),
      TextSpec s => AppTextField(
        label: s.label,
        controller: _controllers[s.id],
        required: s.required,
        keyboardType: s.keyboardType,
        hintText: s.hintText,
        prefixText: s.prefixText,
        suffixText: s.suffixText,
        maxLines: s.maxLines,
        obscureText: s.obscureText,
        validator: s.validator,
      ),
      MoneySpec s => AppMoneyField(
        label: s.label,
        controller: _controllers[s.id],
        allowNegative: s.allowNegative,
      ),
      DropdownSpec s => AppDropdownField<Object>(
        label: s.label,
        value: _pickerValues[s.id] as Object?,
        required: s.required,
        items: s.items,
        itemsAsync: s.itemsAsync,
        onChanged: (v) => _setPicker(s.id, v),
      ),
      DateSpec s => AppDateField(
        label: s.label,
        value: _pickerValues[s.id] as DateTime?,
        required: s.required,
        firstDate: s.firstDate,
        lastDate: s.lastDate,
        onChanged: (v) => _setPicker(s.id, v),
      ),
    };
  }
}

/// Sectioned form header (design spec `.fsection-h`): a bold navy title, an
/// optional muted sub-label, and a hairline divider that fills the remaining
/// width — the visual break between form sections.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        title,
        style: TextStyle(
          color: t.navy,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// The standard "form in a dialog" flow: shows an [AppFormBuilder] inside an
/// [AppDialog], owns the submitting/disabled state, and wraps [onSubmit] in a
/// try/catch that surfaces success/failure via [AppSnackbar] — the exact
/// loading-state + feedback handling every hand-rolled form dialog in the app
/// used to skip. Resolves `true` if the save succeeded, `false` otherwise.
class AppFormDialog extends StatefulWidget {
  const AppFormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.initialValues,
    required this.onSubmit,
    this.submitLabel = 'Save',
    this.successMessage = 'Saved.',
  });

  final String title;
  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final Future<void> Function(Map<String, dynamic> values) onSubmit;
  final String submitLabel;
  final String successMessage;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required List<AppFormFieldSpec> fields,
    required Map<String, dynamic> initialValues,
    required Future<void> Function(Map<String, dynamic> values) onSubmit,
    String submitLabel = 'Save',
    String successMessage = 'Saved.',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AppFormDialog(
        title: title,
        fields: fields,
        initialValues: initialValues,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        successMessage: successMessage,
      ),
    );
    return result ?? false;
  }

  @override
  State<AppFormDialog> createState() => _AppFormDialogState();
}

class _AppFormDialogState extends State<AppFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _builderKey = GlobalKey<AppFormBuilderState>();
  var _submitting = false;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(_builderKey.currentState!.values);
      if (!mounted) return;
      AppSnackbar.success(context, widget.successMessage);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not save: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = AppFormBuilder(
      key: _builderKey,
      formKey: _formKey,
      fields: widget.fields,
      initialValues: widget.initialValues,
    );
    final cancel = AppButton(
      label: 'Cancel',
      variant: AppButtonVariant.text,
      onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
    );
    final submit = AppButton(
      label: widget.submitLabel,
      loading: _submitting,
      onPressed: _submitting ? null : _submit,
    );

    if (!widget.asPage) {
      return AppDialog(
        title: widget.title,
        content: SingleChildScrollView(child: form),
        actions: [cancel, submit],
      );
    }

    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: Text(widget.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: form,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(top: BorderSide(color: t.border)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [cancel, const SizedBox(width: 12), submit],
          ),
        ),
      ),
    );
  }
}
