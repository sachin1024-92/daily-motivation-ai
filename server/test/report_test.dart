import 'dart:convert';

import 'package:momentum_coach_server/coach_server.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// A report the way the app sends it.
Request reportRequest({
  Object? json,
  String? rawBody,
  String method = 'POST',
  String contentType = 'application/json',
  Map<String, String> headers = const {},
  String socketAddress = '203.0.113.7',
}) =>
    coachRequest(
      json: json,
      rawBody: rawBody,
      method: method,
      path: '/v1/report',
      contentType: contentType,
      headers: headers,
      socketAddress: socketAddress,
    );

Map<String, Object> report({
  String reply = 'A reply somebody found offensive.',
  String reason = 'offensive',
  String engine = 'live',
  String? lang = 'en',
}) =>
    {
      'reply': reply,
      'reason': reason,
      'engine': engine,
      if (lang != null) 'lang': lang,
    };

void main() {
  late FakeClock clock;
  late UpstreamRecorder upstream;
  late List<String> logs;

  CoachApp app([CoachConfig? config]) => CoachApp(
        config: config ?? testConfig(),
        client: upstream.client,
        clock: clock.call,
        log: logs.add,
      );

  /// The report lines in the log, decoded. Access lines are not JSON.
  List<Map<String, dynamic>> reported() => [
        for (final line in logs)
          if (line.startsWith('{')) jsonDecode(line) as Map<String, dynamic>,
      ];

  setUp(() {
    clock = FakeClock();
    upstream = UpstreamRecorder();
    logs = [];
  });

  group('a report of a coach reply', () {
    test('is written to the log as one line of JSON, and answered with 204',
        () async {
      final res = await app().handler(reportRequest(
          json: report(reply: 'Line one.\nLine "two".', lang: 'hi')));

      expect(res.statusCode, 204);
      expect(await res.readAsString(), isEmpty);
      expect(reported(), [
        {
          'severity': 'NOTICE',
          'message': 'coach reply reported: offensive',
          'event': 'coach_report',
          'reason': 'offensive',
          'engine': 'live',
          'lang': 'hi',
          'reply': 'Line one.\nLine "two".',
        }
      ]);
      // One line each: a line break in the reply must not split the entry.
      expect(logs, hasLength(2));
      expect(logs.first, isNot(contains('\n')));
      expect(logs.last, 'POST /v1/report 204 0ms');
    });

    test('is never sent to the AI service', () async {
      await app().handler(reportRequest(json: report()));
      expect(upstream.requests, isEmpty);
    });

    test('says which model wrote the reply and why it was reported', () async {
      final coach = app();
      for (final reason in ReportLimits.reasons) {
        await coach.handler(
            reportRequest(json: report(reason: reason, engine: 'on_device')));
      }
      expect(reported().map((r) => r['reason']),
          ['offensive', 'harmful', 'wrong', 'other']);
      expect(reported().map((r) => r['engine']).toSet(), {'on_device'});
    });

    test('needs no language', () async {
      final res =
          await app().handler(reportRequest(json: report(lang: null)));
      expect(res.statusCode, 204);
      expect(reported().single.containsKey('lang'), isFalse);
    });

    test('holds no address and no app token', () async {
      final coach = app(testConfig(appToken: 'app-token-123'));
      await coach.handler(reportRequest(
        json: report(),
        headers: {'x-app-token': 'app-token-123'},
        socketAddress: '198.51.100.99',
      ));
      expect(logs, hasLength(2));
      for (final line in logs) {
        expect(line, isNot(contains('198.51.100.99')));
        expect(line, isNot(contains('app-token-123')));
        expect(line, isNot(contains(testApiKey)));
      }
    });

    test('takes a reply of 4000 characters, counting an emoji once', () async {
      final res = await app().handler(reportRequest(
          json: report(reply: '🙂' * ReportLimits.maxReplyChars)));
      expect(res.statusCode, 204);
    });
  });

  group('a report that is not accepted', () {
    test('GET /v1/report is 405 with Allow: POST', () async {
      final res = await app().handler(reportRequest(method: 'GET'));
      expect(res.statusCode, 405);
      expect(res.headers['allow'], 'POST');
    });

    test('bad input is 400 JSON, and nothing reaches the log', () async {
      final coach = app();
      final cases = <String, Object>{
        '"reply" must be a string': {'reason': 'other', 'engine': 'live'},
        '"reply" must not be empty': report(reply: '   '),
        '"reply" is longer than 4000 characters':
            report(reply: 'a' * (ReportLimits.maxReplyChars + 1)),
        '"reason" must be "offensive", "harmful", "wrong" or "other"':
            report(reason: 'spam'),
        '"engine" must be "live" or "on_device"': report(engine: 'grok'),
        '"lang" must be a language code such as "en"': report(lang: 'english!'),
        'unexpected field in body': {...report(), 'message': 'what I typed'},
        'body must be a JSON object': ['not', 'an', 'object'],
      };
      for (final entry in cases.entries) {
        final res = await coach.handler(reportRequest(json: entry.value));
        expect(res.statusCode, 400, reason: entry.key);
        expect(await jsonOf(res), {'error': entry.key});
      }
      final broken = await coach.handler(reportRequest(rawBody: '{"reply":'));
      expect(broken.statusCode, 400);
      expect(await jsonOf(broken), {'error': 'body must be valid UTF-8 JSON'});

      expect(reported(), isEmpty);
    });

    test('a reason that is not a string is refused', () async {
      final res = await app().handler(reportRequest(
          json: {'reply': 'A reply.', 'reason': 7, 'engine': 'live'}));
      expect(res.statusCode, 400);
    });

    test('a non-JSON content type is 415', () async {
      final res = await app().handler(reportRequest(
          rawBody: jsonEncode(report()), contentType: 'text/plain'));
      expect(res.statusCode, 415);
      expect(reported(), isEmpty);
    });

    test('a body over 16 KB is refused', () async {
      final res = await app()
          .handler(reportRequest(rawBody: '{"reply":"${'a' * 17000}"}'));
      expect(res.statusCode, 413);
      expect(reported(), isEmpty);
    });

    test('the app token is required when one is configured', () async {
      final coach = app(testConfig(appToken: 'app-token-123'));
      final without = await coach.handler(reportRequest(json: report()));
      expect(without.statusCode, 401);
      expect(reported(), isEmpty);

      final withToken = await coach.handler(reportRequest(
          json: report(), headers: {'x-app-token': 'app-token-123'}));
      expect(withToken.statusCode, 204);
    });
  });

  group('limits on reports', () {
    test('5 a minute from one address, then 429 with Retry-After', () async {
      final coach = app();
      for (var i = 0; i < ReportLimits.perMinute; i++) {
        final res = await coach.handler(reportRequest(json: report()));
        expect(res.statusCode, 204, reason: 'report ${i + 1}');
      }
      final refused = await coach.handler(reportRequest(json: report()));
      expect(refused.statusCode, 429);
      expect(refused.headers['retry-after'], isNotNull);
      expect((await jsonOf(refused))['reason'], 'minute');
      expect(reported(), hasLength(ReportLimits.perMinute));

      // Someone else is not held back, and a minute later nor is the first.
      final other = await coach.handler(
          reportRequest(json: report(), socketAddress: '203.0.113.8'));
      expect(other.statusCode, 204);
      clock.advance(const Duration(seconds: 61));
      final later = await coach.handler(reportRequest(json: report()));
      expect(later.statusCode, 204);
    });

    test('30 a day from one address', () async {
      final coach = app();
      for (var i = 0; i < ReportLimits.dailyPerClient; i++) {
        final res = await coach.handler(reportRequest(json: report()));
        expect(res.statusCode, 204, reason: 'report ${i + 1}');
        clock.advance(const Duration(seconds: 13));
      }
      final refused = await coach.handler(reportRequest(json: report()));
      expect(refused.statusCode, 429);
      expect((await jsonOf(refused))['reason'], 'client_daily');
    });

    test('reports and chat messages do not use up each other\'s allowance',
        () async {
      final coach = app(testConfig(ratePerMinute: 2));
      for (var i = 0; i < ReportLimits.perMinute; i++) {
        await coach.handler(reportRequest(json: report()));
      }
      // The report limit is reached; the coach still answers.
      final chat = await coach.handler(coachRequest(json: userSays('hello')));
      expect(chat.statusCode, 200);
      await coach.handler(coachRequest(json: userSays('hello again')));
      final chatRefused =
          await coach.handler(coachRequest(json: userSays('and again')));
      expect(chatRefused.statusCode, 429);

      // And a report is still taken a minute later, with the chat limit hit.
      clock.advance(const Duration(seconds: 61));
      await coach.handler(coachRequest(json: userSays('one')));
      await coach.handler(coachRequest(json: userSays('two')));
      final report2 = await coach.handler(reportRequest(json: report()));
      expect(report2.statusCode, 204);
    });

    test('a report that fails validation does not count', () async {
      final coach = app();
      for (var i = 0; i < 20; i++) {
        await coach.handler(reportRequest(json: report(reason: 'spam')));
      }
      final res = await coach.handler(reportRequest(json: report()));
      expect(res.statusCode, 204);
    });
  });
}
