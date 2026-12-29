/// Tanzania is UTC+3 all year (no daylight saving time).
const Duration tzOffset = Duration(hours: 3);

String _two(int n) => n.toString().padLeft(2, '0');

/// Current time, with Tanzania clock values in its fields (use the fields only).
DateTime tzNow() => DateTime.now().toUtc().add(tzOffset);

/// A UTC time from the API -> Tanzania clock values.
DateTime toTz(DateTime t) => t.toUtc().add(tzOffset);

/// "04/12/2026 12:07" in Tanzania time.
String fmtDateTime(DateTime t) {
  final d = toTz(t);
  return '${_two(d.day)}/${_two(d.month)}/${d.year} ${_two(d.hour)}:${_two(d.minute)}';
}

/// "04/12/2026" in Tanzania time.
String fmtDate(DateTime t) {
  final d = toTz(t);
  return '${_two(d.day)}/${_two(d.month)}/${d.year}';
}

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsSw = [
  'Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Ago', 'Sep', 'Okt', 'Nov', 'Des',
];

/// "28 Jan 2027" in Tanzania time.
String fmtDateWords(DateTime t, {String lang = 'en'}) {
  final d = toTz(t);
  final months = lang == 'sw' ? _monthsSw : _monthsEn;
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// "2026-12-04" from the date fields of [d] (no time-zone conversion).
/// This is the format the API wants for `from`, `to` and `date`.
String apiDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// "2026-12-04" -> "04/12/2026"
String fmtApiDate(String ymd) => ymd.length >= 10
    ? '${ymd.substring(8, 10)}/${ymd.substring(5, 7)}/${ymd.substring(0, 4)}'
    : ymd;

/// 1234567 -> "1,234,567" (whole shillings)
String groupedInt(num v) {
  final neg = v < 0;
  final s = v.abs().round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}$b';
}

/// On-screen money: "TZS 3,200", rounded to whole shillings.
String money(num v) => 'TZS ${groupedInt(v)}';

/// Receipt money: "3,200" for whole numbers, "2,711.86" when there are cents.
String moneyExact(num v) {
  final r = (v * 100).round() / 100;
  if (r == r.roundToDouble()) return groupedInt(r);
  final neg = r < 0;
  final a = r.abs();
  final whole = a.floor();
  final cents = ((a - whole) * 100).round().toString().padLeft(2, '0');
  return '${neg ? '-' : ''}${groupedInt(whole)}.$cents';
}

/// Quantities can have decimals: 2 -> "2", 0.5 -> "0.5"
String qtyText(num q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  var s = q.toStringAsFixed(3);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  return s;
}

/// Digits only, e.g. "+255 712-345 678" -> "255712345678"
String digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Any Tanzanian format -> international without "+": 255712345678
/// (the form wa.me links need).
String toInternational(String phone) {
  final d = digitsOnly(phone);
  if (d.startsWith('255')) return d;
  if (d.startsWith('0')) return '255${d.substring(1)}';
  if (d.length == 9) return '255$d';
  return d;
}

/// Suggests the mobile money network from the number prefix. The cashier must
/// still confirm it, because customers can move numbers between networks.
String? guessNetwork(String phone) {
  var d = digitsOnly(phone);
  if (d.startsWith('255')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length < 2) return null;
  switch (d.substring(0, 2)) {
    case '74':
    case '75':
    case '76':
      return 'mpesa';
    case '71':
    case '65':
    case '67':
      return 'mixx';
    case '68':
    case '69':
    case '78':
      return 'airtel';
    case '62':
      return 'halopesa';
  }
  return null;
}
