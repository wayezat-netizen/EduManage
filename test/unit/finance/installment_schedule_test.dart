// The billing shape a school actually uses: the first challan carries the
// joining fees plus one month's tuition, later challans carry tuition alone,
// and a scholarship discounts tuition only.

import 'package:edumanage/features/finance/domain/entities/fee_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Admission 15000 + annual 8000 + security 5000 = 28000 one-time,
  // tuition 12000 for the year.
  FeePlan planWith({int installments = 3, double tuition = 12000}) => FeePlan(
    id: 'p1',
    schoolId: 's',
    scope: PlanScope.studentPlan,
    className: 'Class 1',
    studentId: 'stu1',
    studentName: 'Ayesha',
    admission: 15000,
    annual: 8000,
    security: 5000,
    tuition: tuition,
    installments: installments,
  );

  test('first challan is joining fees + one tuition share', () {
    final s = planWith().schedule();

    expect(s.oneTime, 28000);
    expect(s.count, 3);
    // 28000 + (12000 / 3)
    expect(s.amounts.first, 32000);
  });

  test('later challans are tuition only', () {
    final s = planWith().schedule();

    expect(s.amounts.sublist(1), [4000, 4000]);
    expect(s.perMonthTuition, 4000);
  });

  test('challans sum to the plan total', () {
    final s = planWith().schedule();

    expect(s.amounts.reduce((a, b) => a + b), 40000);
    expect(s.total, 40000);
  });

  group('scholarship', () {
    test('discounts tuition only — joining fees are untouched', () {
      final s = planWith().schedule(tuitionDiscountPercent: 25);

      expect(s.tuitionGross, 12000);
      expect(s.tuitionDiscount, 3000);
      expect(s.tuitionPayable, 9000);
      // Joining fees still charged in full.
      expect(s.oneTime, 28000);
      // 28000 + (9000 / 3)
      expect(s.amounts.first, 31000);
      expect(s.amounts.sublist(1), [3000, 3000]);
      expect(s.total, 37000);
    });

    test('a 100% scholarship still charges the joining fees', () {
      final s = planWith().schedule(tuitionDiscountPercent: 100);

      expect(s.tuitionPayable, 0);
      expect(s.amounts.first, 28000);
      expect(s.amounts.sublist(1), [0, 0]);
      expect(s.total, 28000);
    });

    test('is clamped to 0..100', () {
      expect(planWith().schedule(tuitionDiscountPercent: -10).tuitionDiscount,
          0);
      expect(planWith().schedule(tuitionDiscountPercent: 500).tuitionPayable,
          0);
    });
  });

  test('rounding remainder lands on the final challan, never the family', () {
    // 10000 / 3 = 3333.333… — the shares must still sum exactly.
    final s = planWith(tuition: 10000).schedule();

    expect(s.amounts[1], 3333.33);
    expect(s.amounts[2], closeTo(3333.34, 0.001));
    expect(s.amounts.reduce((a, b) => a + b), closeTo(38000, 0.001));
  });

  test('a single instalment bills everything at once', () {
    final s = planWith(installments: 1).schedule();

    expect(s.count, 1);
    expect(s.amounts, [40000]);
    expect(s.perMonthTuition, 0);
  });

  test('a plan with no instalment count behaves as one challan', () {
    final plan = planWith().copyWith(installments: null);

    expect(plan.schedule().amounts, [40000]);
  });

  test('oneTimeTotal excludes tuition', () {
    expect(planWith().oneTimeTotal, 28000);
    expect(planWith().baseTotal, 40000);
  });
}
