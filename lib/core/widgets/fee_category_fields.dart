import 'package:flutter/material.dart';

/// The nine standard fee-category money values that appear on every fee plan
/// (audit §B.4). Kept as a plain transport object so `core/` carries no
/// finance-domain knowledge — the Finance feature maps its `FeePlan` entity to
/// and from this. [lateFee] is the audit's Part-E decision-6 addition (the
/// reference site never had a fine field).
class FeeCategoryData {
  const FeeCategoryData({
    this.admission = 0,
    this.annual = 0,
    this.security = 0,
    this.tuition = 0,
    this.lab = 0,
    this.sport = 0,
    this.exam = 0,
    this.other = 0,
    this.lateFee = 0,
  });

  final double admission;
  final double annual;
  final double security;
  final double tuition;
  final double lab;
  final double sport;
  final double exam;
  final double other;
  final double lateFee;

  /// Sum of the eight recurring categories. The late fee is a conditional fine,
  /// not part of the standing fee, so it is deliberately excluded here.
  double get baseTotal =>
      admission + annual + security + tuition + lab + sport + exam + other;
}

/// Groups the nine [TextEditingController]s a [FeeCategoryFields] drives, so a
/// screen can construct/dispose them in one place and read/write a typed
/// [FeeCategoryData] without touching raw text.
class FeeCategoryControllers {
  FeeCategoryControllers([FeeCategoryData initial = const FeeCategoryData()]) {
    load(initial);
  }

  final admission = TextEditingController();
  final annual = TextEditingController();
  final security = TextEditingController();
  final tuition = TextEditingController();
  final lab = TextEditingController();
  final sport = TextEditingController();
  final exam = TextEditingController();
  final other = TextEditingController();
  final lateFee = TextEditingController();

  List<TextEditingController> get _all =>
      [admission, annual, security, tuition, lab, sport, exam, other, lateFee];

  static String _fmt(double v) => v == 0 ? '' : v.toStringAsFixed(0);
  static double _parse(String s) => double.tryParse(s.trim()) ?? 0;

  /// Overwrites every field from [data] (empties zeros for a clean form).
  void load(FeeCategoryData data) {
    admission.text = _fmt(data.admission);
    annual.text = _fmt(data.annual);
    security.text = _fmt(data.security);
    tuition.text = _fmt(data.tuition);
    lab.text = _fmt(data.lab);
    sport.text = _fmt(data.sport);
    exam.text = _fmt(data.exam);
    other.text = _fmt(data.other);
    lateFee.text = _fmt(data.lateFee);
  }

  /// Reads the current inputs as a typed [FeeCategoryData] (blank → 0).
  FeeCategoryData read() => FeeCategoryData(
        admission: _parse(admission.text),
        annual: _parse(annual.text),
        security: _parse(security.text),
        tuition: _parse(tuition.text),
        lab: _parse(lab.text),
        sport: _parse(sport.text),
        exam: _parse(exam.text),
        other: _parse(other.text),
        lateFee: _parse(lateFee.text),
      );

  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
  }
}

/// Schema-driven form section for the nine recurring fee inputs. Used by Class
/// Fee Plan and Student Fee Plan so the fee grid is defined exactly once
/// (CLAUDE.md: shared form building, never a bespoke form per screen). Wrap it
/// in a [Form] on the screen; each field validates as a non-negative number.
class FeeCategoryFields extends StatelessWidget {
  const FeeCategoryFields({super.key, required this.controllers});

  final FeeCategoryControllers controllers;

  @override
  Widget build(BuildContext context) {
    final fields = <(String, TextEditingController)>[
      ('Admission Fee', controllers.admission),
      ('Annual Fee', controllers.annual),
      ('Security Fee', controllers.security),
      ('Tuition Fee', controllers.tuition),
      ('Lab Fee', controllers.lab),
      ('Sport Fee', controllers.sport),
      ('Exam Fee', controllers.exam),
      ('Other Fee', controllers.other),
      ('Late Fee / Fine', controllers.lateFee),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (label, controller) in fields)
          SizedBox(
            width: 150,
            child: _MoneyField(label: label, controller: controller),
          ),
      ],
    );
  }
}

class _MoneyField extends StatelessWidget {
  const _MoneyField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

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
        if (n == null || n < 0) return 'Invalid';
        return null;
      },
    );
  }
}
