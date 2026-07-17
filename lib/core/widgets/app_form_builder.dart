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
  const DropdownSpec(super.id, super.label, {super.required, this.items, this.itemsAsync})
      : assert(items != null || itemsAsync != null,
            'DropdownSpec needs either items or itemsAsync');

  final List<(Object, String)>? items;
  final AsyncValue<List<(Object, String)>>? itemsAsync;
}

class DateSpec extends AppFormFieldSpec {
  const DateSpec(super.id, super.label, {super.required, this.firstDate, this.lastDate});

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
    if (v is num) return v == 0 ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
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
      // Fields flow into two equal columns when there's room (a page), and fall
      // back to one column when narrow (a dialog) — so every form fills the
      // width with little scroll, consistently, without per-form layout code.
      child: LayoutBuilder(
        builder: (context, constraints) =>
            _buildLayout(twoColumn: constraints.maxWidth >= 620),
      ),
    );
  }

  /// Lays the schema out as a grid: [SectionHeader] and [FieldRow] span the full
  /// width (a row break); every other field is a half-width cell that pairs with
  /// its neighbour. Keeps all inputs the same width for a tidy, dense form.
  Widget _buildLayout({required bool twoColumn}) {
    const gapV = 14.0;
    const gapH = 14.0;
    final rows = <Widget>[];
    final pending = <Widget>[];

    void push(Widget w) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: gapV));
      rows.add(w);
    }

    void flush() {
      if (pending.isEmpty) return;
      if (!twoColumn) {
        for (final cell in pending) {
          push(cell);
        }
      } else {
        push(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: pending[0]),
            const SizedBox(width: gapH),
            Expanded(
              child: pending.length > 1 ? pending[1] : const SizedBox(),
            ),
          ],
        ));
      }
      pending.clear();
    }

    for (final spec in widget.fields) {
      if (spec is SectionHeader || spec is FieldRow) {
        flush();
        push(_buildSpec(spec));
      } else {
        pending.add(_buildSpec(spec));
        if (!twoColumn || pending.length == 2) flush();
      }
    }
    flush();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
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
      // Extra top space so each section breathes away from the one above it.
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(color: t.navy, fontWeight: FontWeight.w700, fontSize: 15),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: 10),
            Text(
              subtitle!,
              style: TextStyle(color: t.gray, fontSize: 12),
            ),
          ],
          const SizedBox(width: 12),
          Expanded(child: Container(height: 1, color: t.border)),
        ],
      ),
    );
  }
}

/// The standard schema-driven "form" flow — an [AppFormBuilder] with owned
/// submitting/disabled state and success/failure [AppSnackbar] feedback (the
/// handling every hand-rolled form used to skip). Present it two ways:
///  * [AppFormDialog] / [AppFormDialog.show] — as a modal dialog (quick edits);
///  * [AppFormPage]   / [AppFormPage.push]   — as a full page (add/edit records,
///    so admin CRUD forms are pages, never pop-ups).
/// Both resolve `true` if the save succeeded, `false` otherwise, and share the
/// one [_FormFlow] engine — the only difference is the surrounding chrome.
class AppFormDialog extends StatelessWidget {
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
  Widget build(BuildContext context) => _FormFlow(
        title: title,
        fields: fields,
        initialValues: initialValues,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        successMessage: successMessage,
        asPage: false,
      );
}

/// Full-page presentation of the shared form flow (see [AppFormDialog]). Use
/// [AppFormPage.push] as a drop-in replacement for [AppFormDialog.show] to
/// render an add/edit form as a page instead of a pop-up.
class AppFormPage extends StatelessWidget {
  const AppFormPage({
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

  static Future<bool> push(
    BuildContext context, {
    required String title,
    required List<AppFormFieldSpec> fields,
    required Map<String, dynamic> initialValues,
    required Future<void> Function(Map<String, dynamic> values) onSubmit,
    String submitLabel = 'Save',
    String successMessage = 'Saved.',
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AppFormPage(
          title: title,
          fields: fields,
          initialValues: initialValues,
          onSubmit: onSubmit,
          submitLabel: submitLabel,
          successMessage: successMessage,
        ),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) => _FormFlow(
        title: title,
        fields: fields,
        initialValues: initialValues,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        successMessage: successMessage,
        asPage: true,
      );
}

/// Shared engine for [AppFormDialog] and [AppFormPage]: renders the
/// [AppFormBuilder], owns submitting state, wraps [onSubmit] with success /
/// failure feedback, and pops with the result. [asPage] switches the chrome
/// between an [AppDialog] and a full [Scaffold] with a footer action bar.
class _FormFlow extends StatefulWidget {
  const _FormFlow({
    required this.title,
    required this.fields,
    required this.initialValues,
    required this.onSubmit,
    required this.submitLabel,
    required this.successMessage,
    required this.asPage,
  });

  final String title;
  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final Future<void> Function(Map<String, dynamic> values) onSubmit;
  final String submitLabel;
  final String successMessage;
  final bool asPage;

  @override
  State<_FormFlow> createState() => _FormFlowState();
}

class _FormFlowState extends State<_FormFlow> {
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
    // Design spec `.card.form-wrap`: the whole form sits in one bordered white
    // card, sections divided by their header rules, footer pinned to the bottom.
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: Text(widget.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              decoration: BoxDecoration(
                color: t.surface,
                border: Border.all(color: t.border),
                borderRadius: BorderRadius.circular(t.radiusLg),
                boxShadow: t.shadow,
              ),
              child: form,
            ),
          ),
        ),
      ),
      // `.form-foot`: surface-2 band, hairline top border, actions right-aligned.
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.bg2,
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
