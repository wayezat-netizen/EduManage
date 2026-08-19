import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'guarded_action.dart';

/// The single text-input shape for the whole app. Handles the "Required"
/// validator automatically so callers don't repeat
/// `(v) => v == null || v.isEmpty ? 'Required' : null` per field.
class AppTextField extends StatefulWidget {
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

  /// Masks the input and adds a reveal (eye) button — every password field in
  /// the app gets the same show/hide affordance from this one place.
  final bool obscureText;
  final String? Function(String)? validator;
  final ValueChanged<String>? onChanged;
  final String? initialValue;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final obscure = widget.obscureText && !_revealed;
    return TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      keyboardType: widget.keyboardType,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      obscureText: obscure,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixText: widget.prefixText,
        suffixText: widget.suffixText,
        hintText: widget.hintText,
        isDense: true,
        suffixIcon: widget.obscureText
            ? IconButton(
                onPressed: () => setState(() => _revealed = !_revealed),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                ),
                tooltip: obscure ? 'Show password' : 'Hide password',
                // Keeps the field the same height as every other one.
                visualDensity: VisualDensity.compact,
              )
            : null,
      ),
      validator: (v) {
        final text = (v ?? '').trim();
        if (widget.required && text.isEmpty) return 'Required';
        return widget.validator?.call(text);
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
      // A value the options don't offer asserts inside DropdownButton and
      // takes the whole screen down with it, so stored data this list doesn't
      // know about (a deleted class, a status written by another system)
      // renders as unselected instead.
      initialValue: list.any((it) => it.$1 == value) ? value : null,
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

/// A file chooser presented as a form field. Stores the picked file's *name*
/// (uploads land with the School Setup API), and matches the height and
/// decoration of every other field so a form row stays aligned.
class AppFileField extends FormField<String> {
  AppFileField({
    super.key,
    required String label,
    String? value,
    required ValueChanged<String> onChanged,

    /// Receives the picked file's bytes as well as its name. Supplying it also
    /// makes the picker read the file, which is what an upload needs.
    void Function(String name, Uint8List? bytes)? onPicked,
    FileType type = FileType.image,
    List<String>? allowedExtensions,
    String emptyText = 'No file selected',
    bool required = false,
  }) : super(
         initialValue: value,
         validator: required
             ? (v) => (v == null || v.isEmpty) ? 'Required' : null
             : null,
         builder: (state) => Builder(
           builder: (context) {
             final t = Theme.of(context).extension<AppTokens>()!;
             final chosen = state.value != null && state.value!.isNotEmpty;
             return InputDecorator(
               decoration: InputDecoration(
                 labelText: label,
                 errorText: state.errorText,
                 isDense: true,
               ),
               child: Row(
                 children: [
                   Icon(
                     chosen
                         ? Icons.insert_drive_file_outlined
                         : Icons.upload_file_outlined,
                     size: 17,
                     color: chosen ? t.royal : t.grayLt,
                   ),
                   const SizedBox(width: 9),
                   Expanded(
                     child: Text(
                       chosen ? state.value! : emptyText,
                       maxLines: 1,
                       overflow: TextOverflow.ellipsis,
                       style: TextStyle(color: chosen ? t.text : t.grayLt),
                     ),
                   ),
                   TextButton(
                     // Wrapped: a file-picker platform failure used to escape
                     // as an uncaught async error, so the button read as dead.
                     onPressed: () => guardedAction(
                       context,
                       () async {
                         final result = await FilePicker.platform.pickFiles(
                           type: type,
                           allowedExtensions: allowedExtensions,
                           // Web hands bytes back only when asked for them.
                           withData: onPicked != null,
                         );
                         final file = result?.files.single;
                         if (file != null) {
                           state.didChange(file.name);
                           onChanged(file.name);
                           onPicked?.call(file.name, file.bytes);
                         }
                       },
                       failureMessage: 'Could not open the file picker',
                     ),
                     child: Text(chosen ? 'Change' : 'Choose file'),
                   ),
                 ],
               ),
             );
           },
         ),
       );
}

/// A single-choice radio row presented as a form field, so short option sets
/// (Gender, Marital Status) stay visible instead of hiding behind a dropdown.
/// Wraps onto multiple lines rather than overflowing on a phone.
class AppRadioField extends FormField<String> {
  AppRadioField({
    super.key,
    required String label,
    required List<String> options,
    String? value,
    required ValueChanged<String?> onChanged,
    bool required = false,
  }) : super(
         initialValue: value,
         validator: required ? (v) => v == null ? 'Required' : null : null,
         builder: (state) => Builder(
           builder: (context) {
             final t = Theme.of(context).extension<AppTokens>()!;
             return Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Text(
                   required ? '$label *' : label,
                   style: TextStyle(fontSize: 13.5, color: t.gray),
                 ),
                 const SizedBox(height: 6),
                 RadioGroup<String>(
                   groupValue: state.value,
                   onChanged: (v) {
                     state.didChange(v);
                     onChanged(v);
                   },
                   child: Wrap(
                     spacing: 4,
                     runSpacing: 4,
                     children: [
                       for (final o in options)
                         InkWell(
                           borderRadius: BorderRadius.circular(t.radiusSm),
                           onTap: () {
                             state.didChange(o);
                             onChanged(o);
                           },
                           child: Padding(
                             padding: const EdgeInsets.only(right: 10),
                             child: Row(
                               mainAxisSize: MainAxisSize.min,
                               children: [
                                 Radio<String>(value: o),
                                 Text(
                                   o,
                                   style: TextStyle(
                                     fontSize: 13.5,
                                     color: t.text,
                                   ),
                                 ),
                               ],
                             ),
                           ),
                         ),
                     ],
                   ),
                 ),
                 if (state.hasError)
                   Padding(
                     padding: const EdgeInsets.only(top: 4),
                     child: Text(
                       state.errorText!,
                       style: TextStyle(color: t.red, fontSize: 12),
                     ),
                   ),
               ],
             );
           },
         ),
       );
}

/// A single checkbox with an optional sub-label, as a form field so a required
/// consent gate ("NOC provided") validates with the rest of the form instead of
/// being checked ad hoc at submit time.
class AppCheckboxField extends FormField<bool> {
  AppCheckboxField({
    super.key,
    required String label,
    String? subtitle,
    bool value = false,
    required ValueChanged<bool> onChanged,
    bool mustBeTrue = false,
    String requiredMessage = 'This must be confirmed',
  }) : super(
         initialValue: value,
         validator: mustBeTrue
             ? (v) => (v ?? false) ? null : requiredMessage
             : null,
         builder: (state) => Builder(
           builder: (context) {
             final t = Theme.of(context).extension<AppTokens>()!;
             return Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 InkWell(
                   borderRadius: BorderRadius.circular(t.radiusSm),
                   onTap: () {
                     final next = !(state.value ?? false);
                     state.didChange(next);
                     onChanged(next);
                   },
                   child: Padding(
                     padding: const EdgeInsets.symmetric(vertical: 4),
                     child: Row(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Checkbox(
                           value: state.value ?? false,
                           onChanged: (v) {
                             state.didChange(v ?? false);
                             onChanged(v ?? false);
                           },
                         ),
                         const SizedBox(width: 4),
                         Expanded(
                           child: Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             mainAxisSize: MainAxisSize.min,
                             children: [
                               Padding(
                                 padding: const EdgeInsets.only(top: 10),
                                 child: Text(
                                   label,
                                   style: TextStyle(
                                     fontSize: 13.5,
                                     color: t.text,
                                     fontWeight: FontWeight.w500,
                                   ),
                                 ),
                               ),
                               if (subtitle != null) ...[
                                 const SizedBox(height: 2),
                                 Text(
                                   subtitle,
                                   style: TextStyle(
                                     fontSize: 12,
                                     color: t.gray,
                                   ),
                                 ),
                               ],
                             ],
                           ),
                         ),
                       ],
                     ),
                   ),
                 ),
                 if (state.hasError)
                   Padding(
                     padding: const EdgeInsets.only(left: 12, top: 2),
                     child: Text(
                       state.errorText!,
                       style: TextStyle(color: t.red, fontSize: 12),
                     ),
                   ),
               ],
             );
           },
         ),
       );
}
