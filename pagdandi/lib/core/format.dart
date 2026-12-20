import 'kinds.dart';

/// Turns numbers and dates into the strings the interface shows. Locale-free
/// on purpose: the app is English only and must render the same everywhere.
abstract final class Fmt {
  static const double _milesPerKm = 0.621371;
  static const double _feetPerMetre = 3.28084;

  static const List<String> _months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  // Numbers.

  /// 1248 -> "1,248".
  static String count(num value) {
    final rounded = value.round();
    final digits = rounded.abs().toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return rounded < 0 ? '-$out' : out.toString();
  }

  /// 1240 -> "1.2k", 950 -> "950", 1500000 -> "1.5M".
  static String compact(num value) {
    final v = value.abs();
    final sign = value < 0 ? '-' : '';
    if (v < 1000) return '$sign${v.round()}';
    if (v < 1000000) return '$sign${_trim(v / 1000, v < 10000 ? 1 : 0)}k';
    return '$sign${_trim(v / 1000000, 1)}M';
  }

  static String _trim(double value, int decimals) {
    final text = value.toStringAsFixed(decimals);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  // Distance.

  static double distanceValue(double km, UnitSystem units) =>
      units == UnitSystem.metric ? km : km * _milesPerKm;

  static String distanceUnit(UnitSystem units) =>
      units == UnitSystem.metric ? 'km' : 'mi';

  /// The number alone: one decimal under 100, none above. 6.63 -> "6.6",
  /// 1248.2 -> "1,248".
  static String distanceNumber(double km, UnitSystem units) {
    final v = distanceValue(km, units);
    if (v >= 100) return count(v);
    return v.toStringAsFixed(1);
  }

  /// "6.6 km" or "4.1 mi".
  static String distance(double km, UnitSystem units) =>
      '${distanceNumber(km, units)} ${distanceUnit(units)}';

  // Elevation.

  static double elevationValue(double metres, UnitSystem units) =>
      units == UnitSystem.metric ? metres : metres * _feetPerMetre;

  static String elevationUnit(UnitSystem units) =>
      units == UnitSystem.metric ? 'm' : 'ft';

  static String elevationNumber(double metres, UnitSystem units) =>
      count(elevationValue(metres, units));

  /// "1,646 m" or "5,400 ft".
  static String elevation(double metres, UnitSystem units) =>
      '${elevationNumber(metres, units)} ${elevationUnit(units)}';

  // Speed and pace.

  static String speedUnit(UnitSystem units) =>
      units == UnitSystem.metric ? 'km/h' : 'mph';

  static String speedNumber(double kmh, UnitSystem units) =>
      distanceValue(kmh, units).toStringAsFixed(1);

  /// "18.2 km/h" or "11.3 mph".
  static String speed(double kmh, UnitSystem units) =>
      '${speedNumber(kmh, units)} ${speedUnit(units)}';

  static String paceUnit(UnitSystem units) =>
      units == UnitSystem.metric ? '/km' : '/mi';

  /// Minutes per kilometre as "6:15" (converted to per mile for imperial).
  static String paceNumber(double minPerKm, UnitSystem units) {
    final perUnit = units == UnitSystem.metric
        ? minPerKm
        : minPerKm / _milesPerKm;
    if (perUnit <= 0 || perUnit.isNaN || perUnit.isInfinite) return '0:00';
    var minutes = perUnit.floor();
    var seconds = ((perUnit - minutes) * 60).round();
    if (seconds == 60) {
      minutes += 1;
      seconds = 0;
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// "6:15 /km".
  static String pace(double minPerKm, UnitSystem units) =>
      '${paceNumber(minPerKm, units)} ${paceUnit(units)}';

  // Durations.

  /// 45 -> "45 min", 120 -> "2 h", 165 -> "2 h 45 min".
  static String duration(int minutes) {
    final m = minutes < 0 ? 0 : minutes;
    final h = m ~/ 60;
    final rest = m % 60;
    if (h == 0) return '$rest min';
    if (rest == 0) return '$h h';
    return '$h h $rest min';
  }

  /// 165 -> "2:45". For tight spots.
  static String durationCompact(int minutes) {
    final m = minutes < 0 ? 0 : minutes;
    return '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}';
  }

  /// Whole hours for big totals: 12720 -> "212".
  static String hoursNumber(int minutes) => count(minutes / 60);

  /// A running clock: "07:32" under an hour, "1:07:32" after.
  static String clock(Duration elapsed) {
    final total = elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  // Dates.

  static String monthName(int month) => _months[(month - 1) % 12];

  static String monthShort(int month) => monthName(month).substring(0, 3);

  static String monthLetter(int month) => monthName(month).substring(0, 1);

  static String weekdayName(DateTime date) => _weekdays[date.weekday - 1];

  static String weekdayShort(DateTime date) =>
      weekdayName(date).substring(0, 3);

  /// "5 Dec 2026".
  static String date(DateTime date) =>
      '${date.day} ${monthShort(date.month)} ${date.year}';

  /// "5 Dec".
  static String dayMonth(DateTime date) =>
      '${date.day} ${monthShort(date.month)}';

  /// "Sat 5 Dec".
  static String weekdayDate(DateTime date) =>
      '${weekdayShort(date)} ${dayMonth(date)}';

  /// "December 2026".
  static String monthYear(DateTime date) =>
      '${monthName(date.month)} ${date.year}';

  /// "5:40 am".
  static String timeOfDay(DateTime date) {
    final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final suffix = date.hour < 12 ? 'am' : 'pm';
    return '$hour12:${date.minute.toString().padLeft(2, '0')} $suffix';
  }

  /// How long ago [at] was, seen from [now]: "just now", "5 min ago",
  /// "3 h ago", "yesterday", "3 days ago", "2 weeks ago", then the date.
  static String ago(DateTime at, DateTime now) {
    final diff = now.difference(at);
    if (diff.isNegative) return dayMonth(at);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    final today = DateTime(now.year, now.month, now.day);
    final thatDay = DateTime(at.year, at.month, at.day);
    final days = today.difference(thatDay).inDays;
    if (days == 0) return '${diff.inHours} h ago';
    if (days == 1) return 'yesterday';
    if (days < 7) return '$days days ago';
    if (days < 28) {
      final weeks = days ~/ 7;
      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    }
    return at.year == now.year ? dayMonth(at) : date(at);
  }

  /// "1 hike", "3 hikes": a count with the right singular or plural noun.
  static String plural(int n, String singular, [String? pluralForm]) =>
      '${count(n)} ${n == 1 ? singular : (pluralForm ?? '${singular}s')}';
}
