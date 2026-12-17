import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';

import 'config.dart';
import 'rate_limiter.dart';
import 'upstream.dart';
import 'validation.dart';

/// Writes one log line. Lines hold method, path, status and latency only:
/// never message contents, client addresses or the API key.
///
/// The one exception is a coach reply that a person chose to report from the
/// app (POST /v1/report). The log is where the developer reads reports, so
/// that line holds the reported reply. It still holds nothing the person
/// typed and no address.
typedef LogSink = void Function(String line);

/// The HTTP surface of the coach server.
class CoachApp {
  CoachApp({
    required this.config,
    required http.Client client,
    Clock? clock,
    LogSink? log,
    Uri? upstreamEndpoint,
    Duration upstreamTimeout = const Duration(seconds: 20),
  })  : _clock = clock ?? DateTime.now,
        _log = log ?? ((line) => stdout.writeln(line)),
        limiter = RateLimiter(
          perMinute: config.ratePerMinute,
          dailyPerClient: config.dailyPerClient,
          dailyTotal: config.dailyTotal,
          clock: clock,
        ),
        reportLimiter = RateLimiter(
          perMinute: ReportLimits.perMinute,
          dailyPerClient: ReportLimits.dailyPerClient,
          dailyTotal: ReportLimits.dailyTotal,
          clock: clock,
        ),
        upstream = XaiChat(
          client: client,
          apiKey: config.apiKey,
          model: config.model,
          reasoningEffort: config.reasoningEffort,
          endpoint: upstreamEndpoint,
          timeout: upstreamTimeout,
        );

  final CoachConfig config;
  final RateLimiter limiter;

  /// Reports have limits of their own, so reporting a reply never uses up
  /// the person's chat allowance, and a flood of reports cannot fill the log.
  final RateLimiter reportLimiter;
  final XaiChat upstream;
  final Clock _clock;
  final LogSink _log;

  static const _jsonHeaders = {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
    'x-content-type-options': 'nosniff',
  };

  /// The request handler, wrapped in access logging.
  Handler get handler => _logRequests(_route);

  Future<Response> _route(Request request) async {
    final path = '/${request.url.path}';
    switch (path) {
      case '/healthz':
        if (request.method != 'GET' && request.method != 'HEAD') {
          return _methodNotAllowed('GET, HEAD');
        }
        return Response.ok(request.method == 'HEAD' ? null : 'ok',
            headers: {'content-type': 'text/plain; charset=utf-8'});
      case '/v1/coach':
        if (request.method != 'POST') return _methodNotAllowed('POST');
        return _coach(request);
      case '/v1/report':
        if (request.method != 'POST') return _methodNotAllowed('POST');
        return _report(request);
      default:
        return _error(404, 'not found');
    }
  }

  /// Checks the app token and the content type, and reads a body of at most
  /// 16 KB. Gives the body, or the response that turns the request away.
  Future<(List<int>?, Response?)> _jsonBody(Request request) async {
    final expected = config.appToken;
    if (expected != null &&
        !constantTimeEquals(request.headers['x-app-token'] ?? '', expected)) {
      return (null, _error(401, 'missing or invalid app token'));
    }

    // Requiring JSON also means browsers must send a CORS preflight, which
    // this server never answers, so other websites cannot use the coach.
    String? mediaType;
    try {
      mediaType = request.mimeType;
    } on FormatException {
      mediaType = null;
    }
    if (mediaType != 'application/json') {
      return (null, _error(415, 'content type must be application/json'));
    }

    final declared =
        int.tryParse(request.headers['content-length']?.trim() ?? '');
    if (declared != null && declared > CoachLimits.maxBodyBytes) {
      return (null, _error(413, 'request body is too large'));
    }
    final body = await readLimited(request.read(), CoachLimits.maxBodyBytes);
    if (body == null) return (null, _error(413, 'request body is too large'));
    return (body, null);
  }

  Future<Response> _coach(Request request) async {
    final (body, refused) = await _jsonBody(request);
    if (body == null) return refused!;

    final List<ChatMessage> messages;
    try {
      messages = parseCoachRequest(body);
    } on ValidationException catch (e) {
      return _error(400, e.message);
    }

    final decision = limiter.tryAcquire(clientId(request));
    if (!decision.allowed) return _limited(decision);

    try {
      final reply = await upstream.reply(messages);
      return Response.ok(jsonEncode({'reply': reply}), headers: _jsonHeaders);
    } on UpstreamException catch (e) {
      return _error(502, 'coach unavailable',
          context: {'coach.upstream': e.kind});
    }
  }

  /// Takes a report of a coach reply and writes it to the log as one line of
  /// JSON, which is where the developer reads reports (see README, "Reports
  /// of coach replies"). Nothing is sent upstream.
  Future<Response> _report(Request request) async {
    final (body, refused) = await _jsonBody(request);
    if (body == null) return refused!;

    final CoachReport report;
    try {
      report = parseReportRequest(body);
    } on ValidationException catch (e) {
      return _error(400, e.message);
    }

    final decision = reportLimiter.tryAcquire(clientId(request));
    if (!decision.allowed) return _limited(decision);

    // `severity` and `message` are the names Google Cloud's log viewer reads.
    _log(jsonEncode({
      'severity': 'NOTICE',
      'message': 'coach reply reported: ${report.reason}',
      'event': 'coach_report',
      'reason': report.reason,
      'engine': report.engine,
      if (report.language != null) 'lang': report.language,
      'reply': report.reply,
    }));
    return Response(204, headers: {'cache-control': 'no-store'});
  }

  static Response _limited(RateDecision decision) => Response(
        429,
        body: jsonEncode({
          'error': _limitMessage(decision.reason!),
          'reason': decision.reason!.code,
        }),
        headers: {
          ..._jsonHeaders,
          'retry-after': '${decision.retryAfterSeconds}',
        },
      );

  /// Identifies the caller for rate limiting.
  ///
  /// Without a trusted proxy this is the socket address. Behind one (Cloud
  /// Run, Fly.io) the socket address is the proxy's, so the address the
  /// nearest trusted proxy appended to X-Forwarded-For is used instead. The
  /// left-hand entries are whatever the caller sent and cannot be trusted.
  String clientId(Request request) {
    final hops = config.trustedProxyHops;
    if (hops > 0) {
      final forwarded = (request.headers['x-forwarded-for'] ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (forwarded.isNotEmpty) {
        final index = forwarded.length - hops;
        return clientBucket(forwarded[index < 0 ? 0 : index]);
      }
    }
    final info = request.context['shelf.io.connection_info'];
    if (info is HttpConnectionInfo) {
      return clientBucket(info.remoteAddress.address);
    }
    return 'unknown';
  }

  static String _limitMessage(LimitReason reason) => switch (reason) {
        LimitReason.perMinute =>
          'too many requests, please wait a moment and try again',
        LimitReason.clientDaily =>
          'daily limit reached for this device, try again tomorrow',
        LimitReason.globalDaily =>
          'the coach has reached its daily limit, try again tomorrow',
      };

  static Response _error(int status, String message,
          {Map<String, Object>? context}) =>
      Response(status,
          body: jsonEncode({'error': message}),
          headers: _jsonHeaders,
          context: context);

  static Response _methodNotAllowed(String allow) => Response(405,
      body: jsonEncode({'error': 'method not allowed'}),
      headers: {..._jsonHeaders, 'allow': allow});

  Handler _logRequests(Handler inner) => (request) async {
        final started = _clock();
        Response response;
        try {
          response = await inner(request);
        } catch (e) {
          _log('error while handling ${request.method} '
              '/${request.url.path}: ${e.runtimeType}');
          response = _error(500, 'internal error');
        }
        final ms = _clock().difference(started).inMilliseconds;
        final upstreamKind = response.context['coach.upstream'];
        _log('${request.method} /${request.url.path} ${response.statusCode} '
            '${ms}ms${upstreamKind == null ? '' : ' upstream=$upstreamKind'}');
        return response;
      };
}

/// Maps an address to its rate-limit bucket. One IPv6 subscriber usually
/// holds a whole /64, so IPv6 addresses share a bucket per /64 prefix.
String clientBucket(String address) {
  final parsed = InternetAddress.tryParse(address);
  if (parsed == null) return address;
  if (parsed.type != InternetAddressType.IPv6) return parsed.address;
  final bytes = parsed.rawAddress;
  final isV4Mapped = bytes.take(10).every((b) => b == 0) &&
      bytes[10] == 0xff &&
      bytes[11] == 0xff;
  if (isV4Mapped) return bytes.skip(12).join('.');
  final groups = [
    for (var i = 0; i < 8; i += 2)
      ((bytes[i] << 8) | bytes[i + 1]).toRadixString(16),
  ];
  return '${groups.join(':')}::/64';
}

/// Reads [stream] fully, or returns null as soon as it exceeds [maxBytes].
Future<List<int>?> readLimited(Stream<List<int>> stream, int maxBytes) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (builder.length + chunk.length > maxBytes) return null;
    builder.add(chunk);
  }
  return builder.takeBytes();
}

/// Compares two strings in time that depends only on the length of
/// [expected], so response timing does not reveal how much of a guess matched.
bool constantTimeEquals(String provided, String expected) {
  final a = utf8.encode(provided);
  final b = utf8.encode(expected);
  var diff = a.length ^ b.length;
  for (var i = 0; i < b.length; i++) {
    diff |= (i < a.length ? a[i] : 0) ^ b[i];
  }
  return diff == 0;
}
