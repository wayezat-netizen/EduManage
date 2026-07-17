import 'package:flutter_test/flutter_test.dart';

import 'package:edumanage/core/utils/password_strength.dart';

void main() {
  group('PasswordStrength', () {
    test('accepts a strong password', () {
      expect(PasswordStrength.validate('School!2026'), isNull);
    });

    test('requires every strong-password component', () {
      expect(PasswordStrength.validate('school!2026'), isNotNull);
      expect(PasswordStrength.validate('SCHOOL!2026'), isNotNull);
      expect(PasswordStrength.validate('SchoolPassword!'), isNotNull);
      expect(PasswordStrength.validate('School2026Password'), isNotNull);
    });
  });
}
