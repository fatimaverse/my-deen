import 'package:hijri_core/hijri_core.dart';

String? formatHijriDate(DateTime date, {int adjustment = 0}) {
  final hijri = toHijri(
    DateTime.utc(date.year, date.month, date.day + adjustment),
  );
  if (hijri == null) return null;
  return '${hijri.hd} ${hmLong[hijri.hm - 1]} ${hijri.hy} AH';
}
