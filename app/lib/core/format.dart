import 'package:intl/intl.dart';

final _naira = NumberFormat.decimalPattern('en');

/// ₦12,500
String naira(num? n) => '₦${_naira.format((n ?? 0).round())}';

String timeOf(DateTime d) => DateFormat('h:mm a').format(d.toLocal()).toLowerCase();
String dateTime(DateTime d) => '${DateFormat('d MMM').format(d.toLocal())}, ${timeOf(d)}';

DateTime startOfToday() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// Accepts 0803..., 803..., 234803..., +234803... and returns +234XXXXXXXXXX, or null.
String? toE164(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('234')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length != 10) return null;
  return '+234$d';
}

String prettyPhone(String? p) {
  final d = (p ?? '').replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^234'), '');
  if (d.isEmpty) return '';
  final m = RegExp(r'^(\d{3})(\d{3})(\d+)$').firstMatch(d);
  return m == null ? '+234 $d' : '+234 ${m[1]} ${m[2]} ${m[3]}';
}

/// Sample Band A tariff, same numbers as the database function buy_power.
const tariff = 209.5, serviceFee = 100.0, vat = 0.075;

({double energy, double vatAmount, double units}) powerQuote(num amount) {
  final e = ((amount - serviceFee) / (1 + vat)).clamp(0, double.infinity).toDouble();
  return (energy: e, vatAmount: e * vat, units: e / tariff);
}
