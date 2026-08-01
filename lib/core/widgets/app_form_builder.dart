import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_dialog.dart';
import 'app_page_route.dart';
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

/// A single-choice row rendered as inline radios — for short option sets
/// (Gender, Marital Status) where a dropdown would hide the choices behind a
/// tap. Value type is `String?`.
class RadioSpec extends AppFormFieldSpec {
  const RadioSpec(
    super.id,
    super.label, {
    required this.options,
    super.required,
  });

  final List<String> options;
}

/// A single boolean with an optional explanatory sub-label. Value type is
/// `bool`. Set [mustBeTrue] for consent-style gates that block submission.
class CheckboxSpec extends AppFormFieldSpec {
  const CheckboxSpec(
    super.id,
    super.label, {
    this.subtitle,
    this.mustBeTrue = false,
    this.requiredMessage = 'This must be confirmed',
  });

  final String? subtitle;
  final bool mustBeTrue;
  final String requiredMessage;
}

/// A file chooser. The stored value is the picked file's name — actual upload
/// happens when the backing API exists.
class FileSpec extends AppFormFieldSpec {
  const FileSpec(
    super.id,
    super.label, {
    super.required,
    this.emptyText = 'No file selected',
  });

  final String emptyText;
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
    this.maxColumns = 1,
    this.sectionKeys,
  });

  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final GlobalKey<FormState> formKey;
  final ValueChanged<Map<String, dynamic>>? onChanged;

  /// Upper bound on how many fields sit side by side. `1` keeps the classic
  /// one-field-per-row column; higher values let a wide form flow into a grid
  /// so a 50-field record doesn't become an eight-screen scroll. The actual
  /// count is reduced on narrow viewports.
  final int maxColumns;

  /// Optional keys attached to each [SectionHeader], in order, so an owner can
  /// scroll a section into view (see [AppFormView]'s section jump bar).
  final List<GlobalKey>? sectionKeys;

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
    if (v is num) {
      return v == 0 ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    }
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
      child: widget.maxColumns <= 1 ? _stacked() : _grid(),
    );
  }

  /// Classic one-field-per-row column — right for short forms.
  Widget _stacked() {
    var section = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final spec in widget.fields) ...[
          KeyedSubtree(
            key: spec is SectionHeader ? _sectionKey(section++) : null,
            child: _buildSpec(spec),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  /// Flows fields into as many columns as the width allows, so a long record
  /// form fills the screen instead of running down a narrow 820px ribbon.
  ///
  /// A [SectionHeader] always takes a full row (which is what starts a new
  /// visual band), multi-line text spans two cells, and a [FieldRow]'s children
  /// are flattened into individual cells — the grid already handles pairing, so
  /// keeping the explicit row would waste the rest of the line.
  Widget _grid() {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        // ~250px is the narrowest a labelled input stays readable at — kept
        // tight so fields pack in and no field is wider than it needs to be.
        final columns = (constraints.maxWidth / 250).floor().clamp(
          1,
          widget.maxColumns,
        );
        if (columns <= 1) return _stacked();

        final cell = (constraints.maxWidth - gap * (columns - 1)) / columns;
        double widthFor(int span) => cell * span + gap * (span - 1);

        // Section keys are assigned in source order, headers only.
        var section = 0;
        final children = <Widget>[];
        for (final spec in widget.fields) {
          final key = spec is SectionHeader ? _sectionKey(section++) : null;
          for (final (child, span) in _cellsFor(spec, columns)) {
            children.add(
              SizedBox(key: key, width: widthFor(span), child: child),
            );
          }
        }

        return Wrap(spacing: gap, runSpacing: 12, children: children);
      },
    );
  }

  /// One spec → the grid cells it occupies, as `(widget, columnSpan)`.
  List<(Widget, int)> _cellsFor(AppFormFieldSpec spec, int columns) {
    switch (spec) {
      case SectionHeader():
        return [(_buildSpec(spec), columns)];
      case FieldRow(:final fields):
        return [for (final f in fields) ..._cellsFor(f, columns)];
      // Textareas get double width so the extra lines are actually usable.
      case TextSpec(maxLines: final lines) when lines > 1:
        return [(_buildSpec(spec), columns < 2 ? 1 : 2)];
      default:
        return [(_buildSpec(spec), 1)];
    }
  }

  /// The nth section header's key, when the owner supplied a list.
  Key? _sectionKey(int index) {
    final keys = widget.sectionKeys;
    return (keys != null && index < keys.length) ? keys[index] : null;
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
      RadioSpec s => AppRadioField(
        label: s.label,
        options: s.options,
        value: _pickerValues[s.id] as String?,
        required: s.required,
        onChanged: (v) => _setPicker(s.id, v),
      ),
      CheckboxSpec s => AppCheckboxField(
        label: s.label,
        subtitle: s.subtitle,
        value: _pickerValues[s.id] as bool? ?? false,
        mustBeTrue: s.mustBeTrue,
        requiredMessage: s.requiredMessage,
        onChanged: (v) => _setPicker(s.id, v),
      ),
      FileSpec s => AppFileField(
        label: s.label,
        value: _pickerValues[s.id] as String?,
        required: s.required,
        emptyText: s.emptyText,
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
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Brand accent tab — matches the page section headers so form
              // bands and page bands read as one system.
              Container(
                width: 3,
                height: 14,
                margin: const EdgeInsets.only(right: 9),
                decoration: BoxDecoration(
                  color: t.royal,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  color: t.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 12),
              // Hairline that fills the rest of the row — the visual break
              // between form sections.
              Expanded(child: Divider(height: 1, color: t.border)),
            ],
          ),
          if (subtitle case final s?) ...[
            const SizedBox(height: 4),
            Text(s, style: TextStyle(color: t.gray, fontSize: 12.5)),
          ],
        ],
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

    return AppDialog(
      title: widget.title,
      content: SingleChildScrollView(child: form),
      actions: [cancel, submit],
    );
  }
}

/// The full-page counterpart to [AppFormDialog]: same schema, same
/// submitting/disabled state and [AppSnackbar] success/failure handling, but
/// rendered as a routed [Scaffold] instead of a modal. CLAUDE.md / the
/// "forms as pages" convention requires admin add/edit forms to be full pages
/// rather than pop-ups — use [AppFormPage.push] for that flow. Resolves `true`
/// if the save succeeded, `false` otherwise.
class AppFormPage extends StatefulWidget {
  const AppFormPage({
    super.key,
    required this.title,
    required this.fields,
    required this.initialValues,
    required this.onSubmit,
    this.submitLabel = 'Save',
    this.successMessage = 'Saved.',
    this.subtitle,
    this.icon,
    this.breadcrumbs,
  });

  final String title;
  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final Future<void> Function(Map<String, dynamic> values) onSubmit;
  final String submitLabel;
  final String successMessage;

  /// One-line explanation of what the form creates/changes.
  final String? subtitle;

  /// Glyph for the form card header — usually the module's nav icon.
  final IconData? icon;
  final List<String>? breadcrumbs;

  static Future<bool> push(
    BuildContext context, {
    required String title,
    required List<AppFormFieldSpec> fields,
    required Map<String, dynamic> initialValues,
    required Future<void> Function(Map<String, dynamic> values) onSubmit,
    String submitLabel = 'Save',
    String successMessage = 'Saved.',
    String? subtitle,
    IconData? icon,
    List<String>? breadcrumbs,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      appPageRoute(
        (_) => AppFormPage(
          title: title,
          fields: fields,
          initialValues: initialValues,
          onSubmit: onSubmit,
          submitLabel: submitLabel,
          successMessage: successMessage,
          subtitle: subtitle,
          icon: icon,
          breadcrumbs: breadcrumbs,
        ),
      ),
    );
    return result ?? false;
  }

  @override
  State<AppFormPage> createState() => _AppFormPageState();
}

class _AppFormPageState extends State<AppFormPage> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: AppFormView(
          title: widget.title,
          subtitle: widget.subtitle,
          icon: widget.icon,
          breadcrumbs: widget.breadcrumbs,
          fields: widget.fields,
          initialValues: widget.initialValues,
          onSubmit: widget.onSubmit,
          submitLabel: widget.submitLabel,
          successMessage: widget.successMessage,
          onCancel: () => Navigator.of(context).pop(false),
          onSaved: () => Navigator.of(context).pop(true),
        ),
      ),
    );
  }
}

/// The form body itself — header, card, schema and footer actions — with no
/// `Scaffold` of its own.
///
/// [AppFormPage] wraps this for forms pushed as their own route; screens that
/// are already routed *inside* the app shell (so they keep the sidebar) use it
/// directly. Both therefore share one layout and one submit/validation path,
/// instead of an in-shell form having to re-implement the whole thing.
class AppFormView extends StatefulWidget {
  const AppFormView({
    super.key,
    required this.title,
    required this.fields,
    required this.initialValues,
    required this.onSubmit,
    this.onSaved,
    this.onCancel,
    this.submitLabel = 'Save',
    this.successMessage = 'Saved.',
    this.subtitle,
    this.icon,
    this.breadcrumbs,
    this.sectionLabel = 'Details',
    this.loading = false,
    this.dense = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<String>? breadcrumbs;
  final List<AppFormFieldSpec> fields;
  final Map<String, dynamic> initialValues;
  final Future<void> Function(Map<String, dynamic> values) onSubmit;

  /// The default form layout: the card fills the available width (up to
  /// 1400px) and fields flow into a compact multi-column grid, so a form stays
  /// as short as possible instead of running down a narrow single column. The
  /// heading and action bar scroll with the fields. Set `dense: false` for the
  /// classic narrow one-field-per-row column where that reads better.
  final bool dense;

  /// Runs after a successful save — usually navigation away from the form.
  final VoidCallback? onSaved;

  /// Back/Cancel handler. Both the header arrow and the Cancel button use it.
  final VoidCallback? onCancel;

  final String submitLabel;
  final String successMessage;

  /// Heading shown beside [icon] at the top of the form card.
  final String sectionLabel;

  /// Renders a spinner in place of the form — for screens still fetching the
  /// dropdown options the schema depends on.
  final bool loading;

  @override
  State<AppFormView> createState() => _AppFormViewState();
}

class _AppFormViewState extends State<AppFormView> {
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
      widget.onSaved?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnackbar.error(context, 'Could not save: $e');
    }
  }

  void _cancel() {
    if (_submitting) return;
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final dense = widget.dense;

    // How many input fields the schema has (section headers don't count, and a
    // FieldRow's children each count). This bounds the grid so a short form
    // never spreads into stretched, over-wide fields or empty trailing columns:
    // the card is only ever as wide as the fields need, up to 4 across.
    int countLeaves(List<AppFormFieldSpec> specs) {
      var n = 0;
      for (final s in specs) {
        if (s is SectionHeader) {
          continue;
        } else if (s is FieldRow) {
          n += countLeaves(s.fields);
        } else {
          n++;
        }
      }
      return n;
    }

    final leafCount = countLeaves(widget.fields);
    final columns = dense ? leafCount.clamp(1, 4) : 1;

    final cancel = AppButton(
      label: 'Cancel',
      variant: AppButtonVariant.text,
      onPressed: _submitting || widget.onCancel == null ? null : _cancel,
    );
    final submit = AppButton(
      label: widget.submitLabel,
      loading: _submitting,
      onPressed: _submitting ? null : _submit,
    );

    final header = Row(
      children: [
        // In dense mode the pinned footer already carries a Cancel action, so
        // the header's back arrow would be a redundant second "leave" control.
        if (widget.onCancel != null && !dense) ...[
          IconButton(
            onPressed: _submitting ? null : _cancel,
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            tooltip: 'Back',
            style: IconButton.styleFrom(
              foregroundColor: t.text,
              side: BorderSide(color: t.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.breadcrumbs case final crumbs? when crumbs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    crumbs.join('  ›  '),
                    style: TextStyle(
                      fontSize: 12,
                      color: t.gray,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: narrow ? 20 : 23,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: t.text,
                ),
              ),
              if (widget.subtitle case final s?) ...[
                const SizedBox(height: 3),
                Text(s, style: TextStyle(fontSize: 13.5, color: t.gray)),
              ],
            ],
          ),
        ),
      ],
    );

    // Wrap, not Row: Cancel + Save need ~354px side by side, so on a narrow
    // card (a phone at 420px leaves the card 350px) the pair overflowed by 4px
    // — in the SHARED form footer, i.e. on every add/edit page in the app.
    // A Wrap lays out identically while they fit and drops Save onto its own
    // right-aligned line when they don't.
    final footer = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [cancel, submit],
    );

    // The card's inner column: optional icon header, the form grid, and the
    // Save/Cancel bar at the end (it scrolls with the fields, so the layout
    // works the same for a 2-field form and a 50-field record).
    Widget cardBody() {
      if (widget.loading) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.icon case final icon?) ...[
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.royal.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: t.royal, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.sectionLabel,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Divider(height: 1, color: t.border),
            const SizedBox(height: 18),
          ],
          AppFormBuilder(
            key: _builderKey,
            formKey: _formKey,
            fields: widget.fields,
            initialValues: widget.initialValues,
            // Fields flow into a multi-column grid so a form fills the width and
            // stays compact instead of running down a narrow ribbon. Column
            // count is bounded by the field count above; `dense: false` opts
            // back into one-per-row.
            maxColumns: columns,
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 18),
          footer,
        ],
      );
    }

    final cardPadding = EdgeInsets.fromLTRB(
      narrow ? 18 : 26,
      narrow ? 20 : 24,
      narrow ? 18 : 26,
      narrow ? 20 : 26,
    );

    // One layout for every form: the heading scrolls with the fields (no pinned
    // top bar), the fields flow into a compact multi-column grid, and the action
    // bar sits at the end. The card is only ever as wide as its columns need —
    // ~320px per field — so fields never stretch and short forms stay small,
    // capped at 1400px. `dense: false` keeps the classic narrow single column.
    const cellTarget = 320.0;
    const gridGap = 12.0;
    final cardPadH = (narrow ? 18.0 : 26.0) * 2;
    final maxWidth = dense
        ? (columns * cellTarget + (columns - 1) * gridGap + cardPadH).clamp(
            360.0,
            1400.0,
          )
        : 820.0;
    final gutter = narrow ? 16.0 : (dense ? 28.0 : 24.0);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 18),
              // Caches the card (and its blurred shadow) as one raster layer so
              // scrolling just translates it instead of repainting the shadow
              // every frame — keeps big forms smooth.
              RepaintBoundary(
                child: AppCard(padding: cardPadding, child: cardBody()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
