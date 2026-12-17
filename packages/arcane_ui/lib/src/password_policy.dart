/// Local form feedback. The authentication service also validates the secret.
///
/// Length uses Dart string code units and the character classes follow the
/// Arcane Jaspr policy, so migration preserves which inputs pass each rule.
class PasswordPolicy {
  final int minLength, maxLength;
  final bool requireUppercase,
      requireLowercase,
      requireNumber,
      requireSpecialChar;

  const PasswordPolicy({
    this.minLength = 6,
    this.maxLength = 128,
    this.requireUppercase = false,
    this.requireLowercase = false,
    this.requireNumber = false,
    this.requireSpecialChar = false,
  });

  static const weak = PasswordPolicy();
  static const medium = PasswordPolicy(
    minLength: 8,
    requireUppercase: true,
    requireNumber: true,
  );
  static const strong = PasswordPolicy(
    minLength: 8,
    requireUppercase: true,
    requireLowercase: true,
    requireNumber: true,
    requireSpecialChar: true,
  );

  static final _uppercase = RegExp(r'[A-Z]');
  static final _lowercase = RegExp(r'[a-z]');
  static final _number = RegExp(r'[0-9]');
  static final _special = RegExp(r'[!@#$%^&*(),.?":{}|<>]');

  Iterable<(RegExp, String)> get _requirements sync* {
    if (requireUppercase) yield (_uppercase, 'one uppercase letter');
    if (requireLowercase) yield (_lowercase, 'one lowercase letter');
    if (requireNumber) yield (_number, 'one number');
    if (requireSpecialChar) yield (_special, 'one special character');
  }

  String? validate(String password) {
    if (password.length < minLength) {
      return 'Password must be at least $minLength characters long.';
    }
    if (password.length > maxLength) {
      return 'Password must be no more than $maxLength characters long.';
    }
    for (final (pattern, label) in _requirements) {
      if (!pattern.hasMatch(password)) {
        return 'Password must contain at least $label.';
      }
    }
    return null;
  }

  bool isValid(String password) => validate(password) == null;

  String get description => [
    'At least $minLength characters',
    for (final (_, label) in _requirements) label,
  ].join(', ');
}
