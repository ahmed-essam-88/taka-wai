/// Input parsing and validation. Returns an error key (see l10n) or null.
class Validators {
  static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  /// Parses user input that may contain Arabic digits or a decimal comma.
  /// Returns null when the text is not a finite number.
  static double? parseNumber(String? input) {
    if (input == null) return null;
    var s = input.trim();
    if (s.isEmpty) return null;
    final sb = StringBuffer();
    for (final ch in s.split('')) {
      final i = _arabicDigits.indexOf(ch);
      if (i >= 0) {
        sb.write(i);
      } else if (ch == '٫' || ch == ',') {
        sb.write('.');
      } else {
        sb.write(ch);
      }
    }
    s = sb.toString();
    if (!RegExp(r'^[0-9]*\.?[0-9]+$|^[0-9]+\.$').hasMatch(s)) return null;
    final v = double.tryParse(s);
    if (v == null || v.isNaN || v.isInfinite) return null;
    return v;
  }

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'err_name_required';
    if (s.length > 50) return 'err_name_long';
    return null;
  }

  static String? watts(String? v) =>
      _range(v, min: 0, max: 100000, minInclusive: false);
  static String? hours(String? v) =>
      _range(v, min: 0, max: 24, minInclusive: false);

  static String? days(String? v) {
    final e = _range(v, min: 1, max: 31);
    if (e != null) return e;
    return parseNumber(v)! == parseNumber(v)!.roundToDouble()
        ? null
        : 'err_integer';
  }

  static String? quantity(String? v) {
    final e = _range(v, min: 1, max: 1000);
    if (e != null) return e;
    return parseNumber(v)! == parseNumber(v)!.roundToDouble()
        ? null
        : 'err_integer';
  }

  static String? optionalTariff(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return tariff(v);
  }

  static String? tariff(String? v) => _range(v, min: 0, max: 1000);

  static String? target(String? v) =>
      _range(v, min: 0, max: 1000000, minInclusive: true);

  static String? _range(String? v,
      {required double min, required double max, bool minInclusive = true}) {
    if (v == null || v.trim().isEmpty) return 'err_required';
    final n = parseNumber(v);
    if (n == null) {
      return v.trim().startsWith('-') ? 'err_negative' : 'err_number';
    }
    if (minInclusive ? n < min : n <= min) {
      return min == 0 && minInclusive ? 'err_negative' : 'err_too_small';
    }
    if (n > max) return 'err_too_large';
    return null;
  }
}
