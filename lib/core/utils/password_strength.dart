/// Shared password policy for user-managed password changes.
library;

class PasswordStrength {
  const PasswordStrength._();

  /// Strong passwords have 10+ characters and include lowercase, uppercase,
  /// a digit, and a symbol. This is deliberately stricter than login rules.
  static String? validate(String password) {
    if (password.length < 10) return 'Use at least 10 characters.';
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Add a lowercase letter.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Add an uppercase letter.';
    }
    if (!RegExp(r'\d').hasMatch(password)) return 'Add a number.';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      return 'Add a symbol.';
    }
    return null;
  }

  static String label(String password) {
    if (password.isEmpty) return 'Enter a new password';
    return validate(password) == null ? 'Strong password' : 'Needs strengthening';
  }
}
