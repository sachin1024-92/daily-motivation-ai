import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/kinds.dart';

void main() {
  const metric = UnitSystem.metric;
  const imperial = UnitSystem.imperial;

  group('numbers', () {
    test('count groups thousands', () {
      expect(Fmt.count(0), '0');
      expect(Fmt.count(999), '999');
      expect(Fmt.count(1248), '1,248');
      expect(Fmt.count(1234567), '1,234,567');
      expect(Fmt.count(-4200), '-4,200');
      expect(Fmt.count(1647.6), '1,648');
    });

    test('compact shortens big numbers', () {
      expect(Fmt.compact(950), '950');
      expect(Fmt.compact(1000), '1k');
      expect(Fmt.compact(1240), '1.2k');
      expect(Fmt.compact(12400), '12k');
      expect(Fmt.compact(1500000), '1.5M');
    });

    test('plural picks the right noun', () {
      expect(Fmt.plural(1, 'hike'), '1 hike');
      expect(Fmt.plural(3, 'hike'), '3 hikes');
      expect(Fmt.plural(2, 'person', 'people'), '2 people');
    });
  });

  group('distance and elevation', () {
    test('metric distance keeps one decimal under 100', () {
      expect(Fmt.distance(6.63, metric), '6.6 km');
      expect(Fmt.distance(42.195, metric), '42.2 km');
      expect(Fmt.distance(1248.2, metric), '1,248 km');
    });

    test('imperial distance converts to miles', () {
      expect(Fmt.distance(10, imperial), '6.2 mi');
      expect(Fmt.distanceUnit(imperial), 'mi');
    });

    test('elevation in metres and feet', () {
      expect(Fmt.elevation(1646, metric), '1,646 m');
      expect(Fmt.elevation(1000, imperial), '3,281 ft');
    });

    test('speed and pace', () {
      expect(Fmt.speed(18.24, metric), '18.2 km/h');
      expect(Fmt.speed(16.09344, imperial), '10.0 mph');
      expect(Fmt.pace(6.25, metric), '6:15 /km');
      expect(Fmt.paceNumber(5.999, metric), '6:00');
      expect(Fmt.paceNumber(0, metric), '0:00');
    });
  });

  group('time', () {
    test('durations', () {
      expect(Fmt.duration(45), '45 min');
      expect(Fmt.duration(120), '2 h');
      expect(Fmt.duration(165), '2 h 45 min');
      expect(Fmt.duration(-5), '0 min');
      expect(Fmt.durationCompact(165), '2:45');
      expect(Fmt.durationCompact(65), '1:05');
      expect(Fmt.hoursNumber(12720), '212');
    });

    test('clock', () {
      expect(Fmt.clock(const Duration(minutes: 7, seconds: 32)), '07:32');
      expect(
        Fmt.clock(const Duration(hours: 1, minutes: 7, seconds: 32)),
        '1:07:32',
      );
      expect(Fmt.clock(Duration.zero), '00:00');
    });

    test('dates', () {
      final d = DateTime(2026, 12, 5, 5, 40);
      expect(Fmt.date(d), '5 Dec 2026');
      expect(Fmt.dayMonth(d), '5 Dec');
      expect(Fmt.weekdayDate(d), 'Sat 5 Dec');
      expect(Fmt.monthYear(d), 'December 2026');
      expect(Fmt.timeOfDay(d), '5:40 am');
      expect(Fmt.timeOfDay(DateTime(2026, 1, 1, 0, 5)), '12:05 am');
      expect(Fmt.timeOfDay(DateTime(2026, 1, 1, 12, 0)), '12:00 pm');
      expect(Fmt.timeOfDay(DateTime(2026, 1, 1, 17, 9)), '5:09 pm');
      expect(Fmt.monthLetter(1), 'J');
      expect(Fmt.monthShort(9), 'Sep');
    });

    test('ago counts calendar days from the frozen now', () {
      final now = DateTime(2026, 12, 12, 9, 30);
      expect(Fmt.ago(DateTime(2026, 12, 12, 9, 29, 40), now), 'just now');
      expect(Fmt.ago(DateTime(2026, 12, 12, 9, 5), now), '25 min ago');
      expect(Fmt.ago(DateTime(2026, 12, 12, 6, 0), now), '3 h ago');
      expect(Fmt.ago(DateTime(2026, 12, 11, 22, 0), now), 'yesterday');
      expect(Fmt.ago(DateTime(2026, 12, 9, 18, 0), now), '3 days ago');
      expect(Fmt.ago(DateTime(2026, 12, 4, 7, 0), now), '1 week ago');
      expect(Fmt.ago(DateTime(2026, 11, 25, 7, 0), now), '2 weeks ago');
      expect(Fmt.ago(DateTime(2026, 10, 2, 7, 0), now), '2 Oct');
      expect(Fmt.ago(DateTime(2025, 10, 2, 7, 0), now), '2 Oct 2025');
    });
  });
}
