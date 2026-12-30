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

/// "30 Dec 2026, 17:28" in Tanzania time, as on the receipt on teenti.com.
String fmtReceiptDate(DateTime t) {
  final d = toTz(t);
  return '${d.day} ${_monthsEn[d.month - 1]} ${d.year}, '
      '${_two(d.hour)}:${_two(d.minute)}';
}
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

/// Receipt money, always with cents: "3,200.00".
String moneyExact(num v) {
  final cents = (v.abs() * 100).round();
  return '${v < 0 && cents > 0 ? '-' : ''}${groupedInt(cents ~/ 100)}'
      '.${_two(cents % 100)}';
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

/// Detects the mobile money network from the number prefix, or null when the
/// prefix has none (TTCL's 73, or a number that is too short). The cashier can
/// still change it, because customers can move numbers between networks.
///
/// Prefixes: Google's libphonenumber, resources/carrier/en/255.txt (Dec 2026).
String? guessNetwork(String phone) {
  var d = digitsOnly(phone);
  if (d.startsWith('255')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length < 2) return null;
  return switch (d.substring(0, 2)) {
    '72' || '74' || '75' || '76' || '79' => 'mpesa', // Vodacom
    '65' || '67' || '70' || '71' || '77' => 'mixx', // Yas (was Tigo, Zantel)
    '60' || '66' || '68' || '69' || '78' => 'airtel',
    '61' || '62' || '63' => 'halopesa', // Halotel (Viettel)
    _ => null,
  };
}

/// A shop or business name with a capital on every word: "main shop" and "MAIN SHOP" are
/// both shown as "Main Shop". Capitals inside a mixed name are kept ("ABC Duka").
String titleCase(String name) {
  final text = name.trim();
  final shouting = text == text.toUpperCase();
  return text.split(RegExp(r'\s+')).map((w) {
    if (w.isEmpty) return w;
    final rest = w.substring(1);
    return w[0].toUpperCase() + (shouting ? rest.toLowerCase() : rest);
  }).join(' ');
}
