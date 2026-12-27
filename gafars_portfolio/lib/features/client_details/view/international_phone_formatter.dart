import 'package:flutter/services.dart';

/// Presentation-only spacing for an explicitly international phone number.
/// It never invents a country code or removes a digit. User-supplied formatting
/// in a pasted number is retained; validation and storage remain separate.
class InternationalPhoneFormatter extends TextInputFormatter {
  const InternationalPhoneFormatter();

  // E.164 one- and two-digit calling codes; other dialing prefixes can use
  // three digits. This is not a country/number validity or carrier lookup.
  static const _twoDigitCodes = {
    '20',
    '27',
    '30',
    '31',
    '32',
    '33',
    '34',
    '36',
    '39',
    '40',
    '41',
    '43',
    '44',
    '45',
    '46',
    '47',
    '48',
    '49',
    '51',
    '52',
    '53',
    '54',
    '55',
    '56',
    '57',
    '58',
    '60',
    '61',
    '62',
    '63',
    '64',
    '65',
    '66',
    '81',
    '82',
    '84',
    '86',
    '90',
    '91',
    '92',
    '93',
    '94',
    '95',
    '98',
  };
  static final _allowed = RegExp(r'^\+[0-9\s().-]*$');
  static final _separator = RegExp(r'[\s().-]');
  static final _significant = RegExp(r'[+0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty ||
        (newValue.composing.isValid && !newValue.composing.isCollapsed) ||
        !_allowed.hasMatch(text)) {
      // Keep invalid text visible so the ordinary validator can explain it.
      // Never silently normalize away alphabetic characters or an extra '+'.
      return newValue;
    }
    if (text.length - oldValue.text.length > 1 && _separator.hasMatch(text)) {
      // Preserve deliberate spacing/punctuation from a multi-character paste.
      return newValue;
    }
    final digits = text.substring(1).replaceAll(_separator, '');
    if (digits.isEmpty) return newValue;
    final codeLength = _codeLength(digits);
    final code = digits.substring(0, codeLength);
    final local = digits.substring(codeLength);
    final groups = <String>[];
    if (local.isNotEmpty) {
      // Common international mobile/NANP patterns; all other prefixes use
      // neutral readability groups only, with every digit unchanged.
      final first = code == '44' && local.startsWith('7') ? 4 : 3;
      var start = 0;
      if (local.length > first) {
        groups.add(local.substring(0, first));
        start = first;
      }
      while (local.length - start > 4 &&
          !(code == '44' &&
              local.startsWith('7') &&
              local.length - start <= 6)) {
        groups.add(local.substring(start, start + 3));
        start += 3;
      }
      if (start < local.length) groups.add(local.substring(start));
    }
    final formatted = '+$code${groups.isEmpty ? '' : ' ${groups.join(' ')}'}';
    if (formatted == text) return newValue;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: _mapOffset(text, formatted, newValue.selection.baseOffset),
        extentOffset: _mapOffset(
          text,
          formatted,
          newValue.selection.extentOffset,
        ),
      ),
    );
  }

  static int _codeLength(String digits) {
    if (digits.startsWith('1') || digits.startsWith('7')) return 1;
    if (digits.length == 1) return 1;
    if (_twoDigitCodes.contains(digits.substring(0, 2))) return 2;
    return digits.length < 3 ? digits.length : 3;
  }

  static int _mapOffset(String input, String output, int offset) {
    if (offset < 0) return output.length;
    final count = _significant
        .allMatches(input.substring(0, offset.clamp(0, input.length)))
        .length;
    if (count == 0) return 0;
    var seen = 0;
    for (var i = 0; i < output.length; i++) {
      if (_significant.hasMatch(output[i]) && ++seen == count) return i + 1;
    }
    return output.length;
  }
}
