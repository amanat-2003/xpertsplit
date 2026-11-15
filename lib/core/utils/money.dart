import 'package:flutter/services.dart';

/// Money helpers. All amounts are integer paise (Rs 100 = 10000), never double.
/// The same "hundredths" parser is reused for percentages (12.5% = 1250).
class Money {
  const Money._();

  /// Largest amount the form accepts: Rs 99,99,999.99 (well inside bigint).
  static const int maxPaise = 999999999;

  /// Parses user text like "223", "223.5", "223.56", ".5" into hundredths
  /// (223.5 -> 22350). Returns null for empty text, more than 2 decimals,
  /// anything non-numeric, or a value above [maxHundredths].
  static int? parseHundredths(String text, {int maxHundredths = maxPaise}) {
    final input = text.trim();
    if (input.isEmpty) return null;
    final match = RegExp(r'^(\d*)\.?(\d{0,2})$').firstMatch(input);
    if (match == null) return null;
    final whole = match.group(1)!;
    final fraction = match.group(2)!;
    if (whole.isEmpty && fraction.isEmpty) return null;
    // Pad "5" to "50" so ".5" is 50 hundredths, not 5.
    final value =
        (whole.isEmpty ? 0 : int.parse(whole)) * 100 +
        (fraction.isEmpty ? 0 : int.parse(fraction.padRight(2, '0')));
    return value > maxHundredths ? null : value;
  }

  /// "223.56" style text (no symbol, no grouping), used to fill input fields.
  static String plain(int paise) {
    final sign = paise < 0 ? '-' : '';
    final abs = paise.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// Display text with the rupee sign and Indian grouping: Rs 1,23,456.78.
  static String format(int paise) {
    final sign = paise < 0 ? '-' : '';
    final abs = paise.abs();
    return '$sign₹${_indianGroup(abs ~/ 100)}.'
        '${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// Last three digits stay together, the rest group in twos (12,34,567).
  static String _indianGroup(int rupees) {
    final digits = rupees.toString();
    if (digits.length <= 3) return digits;
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final groups = <String>[];
    for (var i = head.length; i > 0; i -= 2) {
      groups.insert(0, head.substring(i - 2 < 0 ? 0 : i - 2, i));
    }
    return '${groups.join(',')},$tail';
  }
}

/// Keeps a text field to digits with at most one dot and [decimals] decimals.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter({this.decimals = 2, this.maxIntegerDigits = 7});

  final int decimals;
  final int maxIntegerDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final pattern = RegExp('^\\d{0,$maxIntegerDigits}(\\.\\d{0,$decimals})?\$');
    return pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}
