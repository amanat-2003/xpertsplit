/// Form checks. They return an error text, or null when the value is valid.
class AuthValidators {
  const AuthValidators._();

  static const int minPasswordLength = 8;
  static const int codeLength = 6;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your name';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email';
    if (!_emailPattern.hasMatch(text)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Enter a password';
    if (value.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    return null;
  }

  static String? code(String? value) {
    final text = value?.trim() ?? '';
    if (text.length != codeLength || int.tryParse(text) == null) {
      return 'Enter the $codeLength-digit code';
    }
    return null;
  }
}
