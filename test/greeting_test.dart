import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/utils/greeting.dart';

void main() {
  DateTime at(int hour, int minute) => DateTime(2026, 11, 28, hour, minute);

  test('morning from midnight until just before noon', () {
    expect(greetingFor(at(0, 0)), 'Good morning');
    expect(greetingFor(at(6, 30)), 'Good morning');
    expect(greetingFor(at(11, 59)), 'Good morning');
  });

  test('afternoon from noon until just before 17:00', () {
    expect(greetingFor(at(12, 0)), 'Good afternoon');
    expect(greetingFor(at(14, 15)), 'Good afternoon');
    expect(greetingFor(at(16, 59)), 'Good afternoon');
  });

  test('evening from 17:00 until midnight', () {
    expect(greetingFor(at(17, 0)), 'Good evening');
    expect(greetingFor(at(21, 0)), 'Good evening');
    expect(greetingFor(at(23, 59)), 'Good evening');
  });

  test('never addresses anyone by name', () {
    for (var hour = 0; hour < 24; hour++) {
      expect(greetingFor(at(hour, 30)), isNot(contains(',')));
    }
  });
}
