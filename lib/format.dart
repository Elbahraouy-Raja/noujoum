import 'package:intl/intl.dart';

import 'config.dart';
import 'data/models.dart';

final _money = NumberFormat.decimalPattern('fr');
String money(int v) => '${_money.format(v)} ${Config.currency}';

String plural(int n, String one, [String? many]) => '$n ${n.abs() < 2 ? one : many ?? '${one}s'}';

String dayShort(DateTime d) => DateFormat('d MMM', 'fr').format(d);
String dayLong(DateTime d) => DateFormat('EEEE d MMMM', 'fr').format(d);
String dayFull(DateTime d) => DateFormat('d MMMM y', 'fr').format(d);
String weekday(DateTime d) => DateFormat('EEE', 'fr').format(d).replaceAll('.', '');
String monthName(DateTime d) => cap(DateFormat('MMMM y', 'fr').format(d));
String monthShort(DateTime d) => cap(DateFormat('MMM', 'fr').format(d).replaceAll('.', ''));
String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String greetingOf(DateTime d) => d.hour >= 18 || d.hour < 5 ? 'Bonsoir' : 'Bonjour';

/// « du 24 au 27 décembre »
String stay(DateTime a, DateTime b, {bool cap = false}) {
  final same = a.month == b.month && a.year == b.year;
  final s = '${same ? '${a.day}' : dayShort(a)} au ${same ? DateFormat('d MMMM', 'fr').format(b) : dayShort(b)}';
  return '${cap ? 'Du' : 'du'} $s';
}

String ago(DateTime d, DateTime now) {
  final m = now.difference(d).inMinutes;
  if (m < 1) return 'à l’instant';
  if (m < 60) return 'il y a $m min';
  final days = nightsBetween(d, now);
  if (days == 0) return 'il y a ${m ~/ 60} h';
  if (days == 1) return 'hier';
  if (days < 7) return 'il y a $days jours';
  return 'le ${dayShort(d)}';
}
