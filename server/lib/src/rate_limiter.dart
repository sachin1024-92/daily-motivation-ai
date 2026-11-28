import 'dart:collection';

/// Returns the current time. Injected so tests can move time forward.
typedef Clock = DateTime Function();

/// Why a request was turned away.
enum LimitReason {
  perMinute('minute'),
  clientDaily('client_daily'),
  globalDaily('global_daily');

  const LimitReason(this.code);

  /// Sent to clients as `reason` in a 429 body, so the app can tell the user
  /// which limit was hit.
  final String code;
}

/// Outcome of [RateLimiter.tryAcquire].
class RateDecision {
  const RateDecision.allowed()
      : allowed = true,
        reason = null,
        retryAfter = Duration.zero;

  const RateDecision.denied(LimitReason this.reason, this.retryAfter)
      : allowed = false;

  final bool allowed;
  final LimitReason? reason;

  /// How long the client should wait before trying again.
  final Duration retryAfter;

  /// Whole seconds for the Retry-After header, never less than 1.
  int get retryAfterSeconds {
    final seconds = (retryAfter.inMilliseconds / 1000).ceil();
    return seconds < 1 ? 1 : seconds;
  }
}

/// In-memory limits: per client per rolling minute, per client per UTC day,
/// and a global per UTC day ceiling on calls to the paid upstream API.
///
/// State lives in this process only: it resets on restart and is not shared
/// between instances.
class RateLimiter {
  RateLimiter({
    required this.perMinute,
    required this.dailyPerClient,
    required this.dailyTotal,
    Clock? clock,
  }) : _clock = clock ?? DateTime.now;

  final int perMinute;
  final int dailyPerClient;
  final int dailyTotal;
  final Clock _clock;

  static const _window = Duration(minutes: 1);

  /// Request times inside the last minute, per client, oldest first.
  final Map<String, Queue<DateTime>> _recent = {};
  final Map<String, int> _dailyByClient = {};
  int _dailyTotalUsed = 0;
  String? _day;
  DateTime? _lastSweep;

  /// Clients currently tracked; exposed for tests.
  int get trackedClients => {..._recent.keys, ..._dailyByClient.keys}.length;

  /// Records one request for [clientId] if every limit allows it.
  RateDecision tryAcquire(String clientId) {
    final now = _clock().toUtc();
    _rollDay(now);
    _sweep(now);

    final recent = _recent[clientId];
    if (recent != null) {
      _dropOld(recent, now);
      if (recent.length >= perMinute) {
        return RateDecision.denied(
            LimitReason.perMinute, recent.first.add(_window).difference(now));
      }
    }
    if ((_dailyByClient[clientId] ?? 0) >= dailyPerClient) {
      return RateDecision.denied(LimitReason.clientDaily, _untilMidnight(now));
    }
    if (_dailyTotalUsed >= dailyTotal) {
      return RateDecision.denied(LimitReason.globalDaily, _untilMidnight(now));
    }

    _recent.putIfAbsent(clientId, Queue.new).addLast(now);
    _dailyByClient[clientId] = (_dailyByClient[clientId] ?? 0) + 1;
    _dailyTotalUsed++;
    return const RateDecision.allowed();
  }

  void _rollDay(DateTime now) {
    final day = '${now.year}-${now.month}-${now.day}';
    if (day != _day) {
      _day = day;
      _dailyByClient.clear();
      _dailyTotalUsed = 0;
    }
  }

  /// Forgets per-minute history of idle clients so memory stays bounded.
  void _sweep(DateTime now) {
    final last = _lastSweep;
    if (last != null && now.difference(last) < _window) return;
    _lastSweep = now;
    _recent.removeWhere((_, times) {
      _dropOld(times, now);
      return times.isEmpty;
    });
  }

  static void _dropOld(Queue<DateTime> times, DateTime now) {
    while (times.isNotEmpty && now.difference(times.first) >= _window) {
      times.removeFirst();
    }
  }

  static Duration _untilMidnight(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day + 1).difference(now);
}
