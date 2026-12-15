import 'package:intl/intl.dart';

String symbol(String? currency) => switch (currency) { 'EUR' => '€', 'CHF' => 'CHF ', 'INR' => '₹', _ => '${currency ?? ''} ' };

/// Money is a string from the API ("150.00"); the currency is always the API's.
String money(dynamic amount, String? currency) {
  final n = num.tryParse('$amount') ?? 0;
  final f = NumberFormat.decimalPattern()..minimumFractionDigits = n == n.truncate() ? 0 : 2..maximumFractionDigits = 2;
  return '${symbol(currency)}${f.format(n)}';
}

DateTime? parseDate(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();

String fmtDate(dynamic v) {
  final d = parseDate(v);
  return d == null ? '' : DateFormat('d MMM yyyy').format(d);
}

String relativeTime(dynamic v) {
  final d = parseDate(v);
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return fmtDate(d);
}

String firstWord(String? s) => (s ?? '').trim().split(RegExp(r'\s+')).first;

String initials(String? name) {
  final p = (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
}
