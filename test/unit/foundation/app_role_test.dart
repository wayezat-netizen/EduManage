import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppRole (4-role reconciliation, build_plan §1.1)', () {
    test('has exactly the four working roles', () {
      expect(
        AppRole.values.map((r) => r.value).toSet(),
        {'admin', 'teacher', 'student', 'finance'},
      );
    });

    test('fromValue maps known roles, falls back to student', () {
      expect(AppRole.fromValue('finance'), AppRole.finance);
      expect(AppRole.fromValue('teacher'), AppRole.teacher);
      // Retired/unknown values fall back to student.
      expect(AppRole.fromValue('vice_principal'), AppRole.student);
      expect(AppRole.fromValue('parent'), AppRole.student);
    });

    test('every role has a distinct shell base and a non-empty nav tree', () {
      final bases = <String>{};
      for (final role in AppRole.values) {
        final base = AppNav.shellBase(role);
        expect(base, startsWith('/'));
        bases.add(base);
        expect(AppNav.forRole(role), isNotEmpty);
        // Every role's nav starts with a 'dashboard' leaf (redirect target).
        expect(
          AppNav.leavesFor(role).any((i) => i.path == 'dashboard'),
          isTrue,
          reason: '${role.value} must have a dashboard route',
        );
      }
      expect(bases.length, AppRole.values.length);
    });
  });
}
