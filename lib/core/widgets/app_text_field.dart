import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';

/// The single text-input shape for the whole app. Handles the "Required"
/// validator automatically so callers don't repeat
/// `(v) => v == null || v.isEmpty ? 'Required' : null` per field.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.required = false,
    this.keyboardType,
    this.prefixText,
    this.suffixText,
    this.hintText,
    this.maxLines = 1,
    this.obscureText = false,
    this.validator,
    this.onChanged,
    this.initialValue,
  });

  final String label;
  final TextEditingController? controller;
  final bool required;
  final TextInputType? keyboardType;
  final String? prefixText;
  final String? suffixText;
  final String? hintText;
  final int maxLines;
  final bool obscureText;
  final String? Function(String)? validator;
  final ValueChanged<String>? onChanged;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      keyboardType: keyboardType,
      maxLines: obscureText ? 1 : maxLines,
      obscureText: obscureText,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        suffixText: suffixText,
        hintText: hintText,
        isDense: true,
      ),
      validator: (v) {
        final text = (v ?? '').trim();
        if (required && text.isEmpty) return 'Required';
        return validator?.call(text);
      },
    );
  }
}

/// A required non-negative money input (e.g. fee amounts). Mirrors the
/// validator every fee field in the app already uses: blank = 0, allowed;
/// negative = rejected.
class AppMoneyField extends StatelessWidget {
  const AppMoneyField({
    super.key,
    required this.label,
    this.controller,
    this.allowNegative = false,
  });

  final String label;
  final TextEditingController? controller;
  final bool allowNegative;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'Rs ',
        isDense: true,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        final text = (value ?? '').trim();
        if (text.isEmpty) return null; // blank = 0, allowed
        final n = double.tryParse(text);
        if (n == null || (!allowNegative && n < 0)) return 'Invalid';
        return null;
      },
    );
  }
}

/// Dropdown with an optional required-check and an [itemsAsync] mode for the
/// class/section/student pickers that load their options from a provider —
/// renders a slim progress bar while loading and an inline error otherwise,
/// so every async picker in the app looks and behaves the same way.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.items,
    this.itemsAsync,
    this.required = false,
  }) : assert(
         items != null || itemsAsync != null,
         'AppDropdownField needs either items or itemsAsync',
       );

  final String label;
  final T? value;
  final List<(T, String)>? items;
  final AsyncValue<List<(T, String)>>? itemsAsync;
  final ValueChanged<T?> onChanged;
  final bool required;

  @override
  Widget build(BuildContext context) {
    if (itemsAsync == null) {
      return _buildDropdown(context, items!);
    }
    return itemsAsync!.when(
      loading: () => _loadingField(context),
      error: (e, _) => _errorField(context),
      data: (list) => _buildDropdown(context, list),
    );
  }

  Widget _buildDropdown(BuildContext context, List<(T, String)> list) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final (v, text) in list)
          DropdownMenuItem(value: v, child: Text(text)),
      ],
      onChanged: onChanged,
      validator: required ? (v) => v == null ? 'Required' : null : null,
    );
  }

  Widget _loadingField(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        enabled: false,
      ),
      child: SizedBox(
        height: 3,
        child: LinearProgressIndicator(color: t.royal, backgroundColor: t.bg2),
      ),
    );
  }

  Widget _errorField(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InputDecorator(
      decoration: InputDecoration(labelText: label, isDense: true),
      child: Text(
        'Could not load options',
        style: TextStyle(color: t.red, fontSize: 12),
      ),
    );
  }
}

/// A date picker presented as a form field, so it participates in the
/// surrounding [Form]'s validation like every other field.
class AppDateField extends FormField<DateTime> {
  AppDateField({
    super.key,
    required String label,
    DateTime? value,
    required ValueChanged<DateTime> onChanged,
    DateTime? firstDate,
    DateTime? lastDate,
    bool required = false,
  }) : super(
         initialValue: value,
         validator: required ? (v) => v == null ? 'Required' : null : null,
         builder: (state) => Builder(
           builder: (context) {
             final t = Theme.of(context).extension<AppTokens>()!;
             return InkWell(
               borderRadius: BorderRadius.circular(t.radiusSm),
               onTap: () async {
                 final picked = await showDatePicker(
                   context: context,
                   initialDate: state.value ?? DateTime.now(),
                   firstDate: firstDate ?? DateTime(1990),
                   lastDate:
                       lastDate ??
                       DateTime.now().add(const Duration(days: 365 * 5)),
                 );
                 if (picked != null) {
                   state.didChange(picked);
                   onChanged(picked);
                 }
               },
               child: InputDecorator(
                 decoration: InputDecoration(
                   labelText: label,
                   errorText: state.errorText,
                   suffixIcon: const Icon(
                     Icons.calendar_today_rounded,
                     size: 18,
                   ),
                   isDense: true,
                 ),
                 child: Text(
                   state.value != null ? _fmtDate(state.value!) : 'Select date',
                   style: TextStyle(
                     color: state.value != null ? t.text : t.grayLt,
                   ),
                 ),
               ),
             );
           },
         ),
       );
}

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
