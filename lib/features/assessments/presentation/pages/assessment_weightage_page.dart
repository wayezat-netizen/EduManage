library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/assessment_weightage.dart';
import '../controllers/assessment_providers.dart';

class AssessmentWeightagePage extends ConsumerStatefulWidget {
  const AssessmentWeightagePage({super.key});

  @override
  ConsumerState<AssessmentWeightagePage> createState() =>
      _AssessmentWeightagePageState();
}

class _AssessmentWeightagePageState
    extends ConsumerState<AssessmentWeightagePage> {
  final _formKey = GlobalKey<FormState>();
  final _quiz = TextEditingController();
  final _assignment = TextEditingController();
  final _term = TextEditingController();
  bool _seeded = false;
  bool _saving = false;

  @override
  void dispose() {
    _quiz.dispose();
    _assignment.dispose();
    _term.dispose();
    super.dispose();
  }

  void _seed(AssessmentWeightage value) {
    if (_seeded) return;
    _seeded = true;
    _quiz.text = _format(value.quizzes);
    _assignment.text = _format(value.assignments);
    _term.text = _format(value.terms);
  }

  String _format(double value) => value.truncateToDouble() == value
      ? value.toStringAsFixed(0)
      : value.toString();
  double _number(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;
  double get _total => _number(_quiz) + _number(_assignment) + _number(_term);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final state = ref.watch(assessmentWeightageControllerProvider);
    return PageScaffold(
      title: 'Assessment Weightages',
      subtitle:
          'Set how quizzes, assignments, and term exams contribute to final results.',
      icon: Icons.percent_rounded,
      child: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load weightages',
          message: '$error',
        ),
        data: (value) {
          _seed(value);
          final valid = (_total - 100).abs() < 0.001;
          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Final-result formula',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'These percentages apply school-wide. Teachers can add any number of quizzes and assignments; this only controls their combined contribution.',
                      ),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final fields = [
                            _field(
                              _quiz,
                              'Quizzes',
                              'Combined contribution of all quizzes',
                            ),
                            _field(
                              _assignment,
                              'Assignments',
                              'Combined contribution of all assignments',
                            ),
                            _field(
                              _term,
                              'Terms',
                              'Term examinations contribution',
                            ),
                          ];
                          return constraints.maxWidth >= 720
                              ? Row(
                                  children: [
                                    for (final field in fields)
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 12,
                                          ),
                                          child: field,
                                        ),
                                      ),
                                  ],
                                )
                              : Column(
                                  children: [
                                    for (final field in fields)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: field,
                                      ),
                                  ],
                                );
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            valid
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            color: valid ? t.green : t.red,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Total: ${_format(_total)}% ${valid ? '— ready to save' : '— must equal 100%'}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: valid ? t.green : t.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('Save weightages'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String helper,
  ) => TextFormField(
    controller: controller,
    onChanged: (_) => setState(() {}),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: '$label (%)',
      helperText: helper,
      suffixText: '%',
    ),
    validator: (value) {
      final parsed = double.tryParse(value?.trim() ?? '');
      if (parsed == null || parsed < 0 || parsed > 100) return 'Enter 0–100';
      return null;
    },
  );

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if ((_total - 100).abs() >= 0.001) {
      AppSnackbar.warning(
        context,
        'The three weightages must total exactly 100%.',
      );
      return;
    }
    setState(() => _saving = true);
    final error = await ref
        .read(assessmentWeightageControllerProvider.notifier)
        .save(
          AssessmentWeightage(
            quizzes: _number(_quiz),
            assignments: _number(_assignment),
            terms: _number(_term),
            updatedAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    error == null
        ? AppSnackbar.success(context, 'Assessment weightages saved.')
        : AppSnackbar.error(context, error);
  }
}
