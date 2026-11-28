import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late FakeClock clock;

  RateLimiter limiter({
    int perMinute = 10,
    int dailyPerClient = 100,
    int dailyTotal = 2000,
  }) =>
      RateLimiter(
        perMinute: perMinute,
        dailyPerClient: dailyPerClient,
        dailyTotal: dailyTotal,
        clock: clock.call,
      );

  setUp(() => clock = FakeClock(DateTime.utc(2026, 11, 28, 10, 0, 0)));

  group('per minute', () {
    test('allows the limit, then refuses until the oldest request ages out',
        () {
      final rl = limiter(perMinute: 3);
      expect(rl.tryAcquire('a').allowed, isTrue);
      clock.advance(const Duration(seconds: 10));
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').allowed, isTrue);

      final denied = rl.tryAcquire('a');
      expect(denied.allowed, isFalse);
      expect(denied.reason, LimitReason.perMinute);
      // The first request was 10 s ago, so it frees up in 50 s.
      expect(denied.retryAfter, const Duration(seconds: 50));
      expect(denied.retryAfterSeconds, 50);

      clock.advance(const Duration(seconds: 49));
      expect(rl.tryAcquire('a').allowed, isFalse);
      clock.advance(const Duration(seconds: 1));
      expect(rl.tryAcquire('a').allowed, isTrue);
      // The two later requests are still inside the window.
      expect(rl.tryAcquire('a').allowed, isFalse);
    });

    test('is counted per client', () {
      final rl = limiter(perMinute: 1);
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').allowed, isFalse);
      expect(rl.tryAcquire('b').allowed, isTrue);
    });

    test('refused requests do not use up the allowance', () {
      final rl = limiter(perMinute: 2, dailyPerClient: 3);
      rl.tryAcquire('a');
      rl.tryAcquire('a');
      for (var i = 0; i < 20; i++) {
        expect(rl.tryAcquire('a').allowed, isFalse);
      }
      clock.advance(const Duration(minutes: 1));
      // Only two counted toward the day, so one more is allowed.
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').reason, LimitReason.clientDaily);
    });
  });

  group('per client per day', () {
    test('refuses until the next UTC day, then resets', () {
      clock.now = DateTime.utc(2026, 11, 28, 23, 58, 30);
      final rl = limiter(dailyPerClient: 2);
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').allowed, isTrue);

      final denied = rl.tryAcquire('a');
      expect(denied.reason, LimitReason.clientDaily);
      expect(denied.retryAfter, const Duration(seconds: 90));
      expect(rl.tryAcquire('b').allowed, isTrue, reason: 'other clients ok');

      clock.advance(const Duration(seconds: 89));
      expect(rl.tryAcquire('a').allowed, isFalse);
      clock.advance(const Duration(seconds: 1)); // 00:00:00 the next day
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').allowed, isFalse);
    });

    test('rolls over across months and years', () {
      clock.now = DateTime.utc(2026, 12, 31, 23, 59, 59);
      final rl = limiter(dailyPerClient: 1);
      expect(rl.tryAcquire('a').allowed, isTrue);
      final denied = rl.tryAcquire('a');
      expect(denied.retryAfter, const Duration(seconds: 1));
      clock.advance(const Duration(seconds: 1));
      expect(clock.now, DateTime.utc(2027, 1, 1));
      expect(rl.tryAcquire('a').allowed, isTrue);
    });

    test('uses UTC days even when the clock reports local time', () {
      clock.now = DateTime.utc(2026, 11, 28, 23, 59, 0).toLocal();
      final rl = limiter(dailyPerClient: 1);
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('a').retryAfter, const Duration(minutes: 1));
    });
  });

  group('global per day', () {
    test('caps all clients together and resets the next day', () {
      final rl = limiter(dailyTotal: 3);
      expect(rl.tryAcquire('a').allowed, isTrue);
      expect(rl.tryAcquire('b').allowed, isTrue);
      expect(rl.tryAcquire('c').allowed, isTrue);

      final denied = rl.tryAcquire('d');
      expect(denied.allowed, isFalse);
      expect(denied.reason, LimitReason.globalDaily);
      expect(denied.retryAfter, const Duration(hours: 14));

      clock.now = DateTime.utc(2026, 11, 29, 0, 0, 1);
      expect(rl.tryAcquire('d').allowed, isTrue);
    });
  });

  test('forgets idle clients so memory stays bounded', () {
    final rl = limiter();
    for (var i = 0; i < 50; i++) {
      rl.tryAcquire('client-$i');
    }
    expect(rl.trackedClients, 50);

    clock.now = DateTime.utc(2026, 11, 29, 0, 5);
    rl.tryAcquire('new');
    expect(rl.trackedClients, 1);
  });

  test('Retry-After is never below one second', () {
    expect(
        const RateDecision.denied(
                LimitReason.perMinute, Duration(milliseconds: 10))
            .retryAfterSeconds,
        1);
    expect(
        const RateDecision.denied(
                LimitReason.perMinute, Duration(milliseconds: 1500))
            .retryAfterSeconds,
        2);
  });
}
