/// (EN) Format a Riel amount with thousands separators, e.g. 25000 -> "25,000 ៛".
///      Riel has no cents, so the value is rounded to the nearest whole number.
/// (KH) បង្ហាញចំនួនទឹកប្រាក់ជារៀល ជាមួយសញ្ញាខណ្ឌពាន់ ឧ. 25000 -> "25,000 ៛"។
///      រៀលគ្មានលេខក្រោយក្បៀស ដូច្នេះតម្លៃត្រូវបានបង្គត់ជាចំនួនគត់។
String formatRiel(num amount) {
  final rounded = amount.round();
  final digits = rounded.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
    grouped.write(digits[i]);
  }
  return '${rounded < 0 ? '-' : ''}$grouped ៛';
}
