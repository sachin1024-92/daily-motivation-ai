import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:momentum/services/coach_service.dart';

const coachUrl = 'https://coach.example.test';

ChatTurn user(String text) => ChatTurn(fromUser: true, text: text);
ChatTurn coach(String text, {bool live = true}) =>
    ChatTurn(fromUser: false, text: text, live: live);

http.Response json(Object body, int status, {Map<String, String>? headers}) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json', ...?headers});

void main() {
  late List<http.Request> sent;

  CoachService service(
    Future<http.Response> Function(http.Request) respond, {
    String baseUrl = coachUrl,
    String appToken = '',
    Duration timeout = const Duration(seconds: 20),
  }) {
    return CoachService(
      client: MockClient((request) {
        sent.add(request);
        return respond(request);
      }),
      baseUrl: baseUrl,
      appToken: appToken,
      timeout: timeout,
    );
  }

  List<dynamic> sentMessages() =>
      (jsonDecode(sent.last.body) as Map<String, dynamic>)['messages']
          as List<dynamic>;

  setUp(() => sent = []);

  test('the default build has no coach URL and runs offline', () {
    expect(CoachService.configuredUrl, isEmpty);
    expect(CoachService().isLive, isFalse);
  });

  test('offline when no URL: built-in reply and no network call', () async {
    final s = service((_) async => json({'reply': 'live'}, 200), baseUrl: '');
    expect(s.isLive, isFalse);

    final reply = await s.reply([user('help me keep my reading habit')]);
    expect(reply.source, CoachReplySource.offline);
    expect(reply.text, contains('habits'));
    expect(sent, isEmpty);

    final focus = await s.reply([user('my focus timer keeps failing')]);
    expect(focus.text, contains('focus'));
  });

  test('success returns the live reply', () async {
    final s = service((_) async => json({'reply': '  Small steps add up.  '}, 200));
    expect(s.isLive, isTrue);
    final reply = await s.reply([user('I feel stuck')]);
    expect(reply.source, CoachReplySource.live);
    expect(reply.isLive, isTrue);
    expect(reply.text, 'Small steps add up.');
  });

  test('request shape: POST <base>/v1/coach with JSON and the app token',
      () async {
    final s = service((_) async => json({'reply': 'ok'}, 200),
        baseUrl: '$coachUrl/', appToken: 'app-token-123');
    await s.reply([user('hello'), coach('Hi! What is on your mind?'), user('exams')]);

    final request = sent.single;
    expect(request.method, 'POST');
    expect(request.url, Uri.parse('$coachUrl/v1/coach'));
    expect(request.headers['Content-Type'], startsWith('application/json'));
    expect(request.headers['X-App-Token'], 'app-token-123');
    expect(request.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')));
    expect(jsonDecode(request.body), {
      'messages': [
        {'role': 'user', 'content': 'hello'},
        {'role': 'assistant', 'content': 'Hi! What is on your mind?'},
        {'role': 'user', 'content': 'exams'},
      ]
    });
  });

  test('no X-App-Token header when no token is configured', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200));
    await s.reply([user('hello')]);
    expect(sent.single.headers.containsKey('X-App-Token'), isFalse);
  });

  test('sends at most the last 6 turns, each cut to 1000 characters',
      () async {
    final s = service((_) async => json({'reply': 'ok'}, 200));
    final conversation = <ChatTurn>[
      for (var i = 0; i < 10; i++) ...[user('question $i'), coach('answer $i')],
      user('x' * 1500),
    ];
    await s.reply(conversation);

    final messages = sentMessages();
    expect(messages, hasLength(6));
    expect(messages.first, {'role': 'assistant', 'content': 'answer 7'});
    expect(messages.last['role'], 'user');
    expect((messages.last['content'] as String).length, 1000);
  });

  test('truncation never splits an emoji', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200));
    final emoji = String.fromCharCode(0x1F525); // two UTF-16 units
    await s.reply([user(emoji * 1200)]);
    final content = sentMessages().single['content'] as String;
    expect(content.runes.length, 1000);
    expect(content, emoji * 1000);
  });

  test('offline notes are not sent back as coach messages', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200));
    await s.reply([
      user('first'),
      coach('offline note', live: false),
      user('second'),
    ]);
    expect(sentMessages(), [
      {'role': 'user', 'content': 'first'},
      {'role': 'user', 'content': 'second'},
    ]);
  });

  test('drops the oldest turns to keep the body under 16 KB', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200));
    // 1000 Devanagari letters are 3000 bytes of UTF-8: six would be ~18 KB.
    final hindi = 'क' * 1000;
    await s.reply([
      for (var i = 0; i < 3; i++) ...[user(hindi), coach(hindi)],
      user(hindi),
    ]);
    final body = sent.single.bodyBytes;
    expect(body.length, lessThanOrEqualTo(CoachService.maxBodyBytes));
    final messages = sentMessages();
    expect(messages.length, inInclusiveRange(1, 5));
    expect(messages.last['role'], 'user');
  });

  group('429 says which limit was hit, with an offline note', () {
    Future<CoachReply> limited(http.Response response) =>
        service((_) async => response).reply([user('keep my streak going')]);

    test('per-minute limit asks for a short pause', () async {
      final reply = await limited(json(
          {'error': 'too many requests', 'reason': 'minute'}, 429,
          headers: {'retry-after': '20'}));
      expect(reply.source, CoachReplySource.limited);
      expect(reply.isLive, isFalse);
      expect(reply.text, contains('Try again in a minute'));
      expect(reply.text, contains('habits'));
    });

    test('client daily limit is about the connection, not "you"', () async {
      final reply = await limited(json({
        'error': 'daily limit reached for this device, try again tomorrow',
        'reason': 'client_daily',
      }, 429, headers: {'retry-after': '36000'}));
      expect(reply.source, CoachReplySource.limited);
      expect(reply.text,
          startsWith("Today's live coaching limit for your connection"));
      expect(reply.text, isNot(contains("You've")));
      expect(reply.text, contains('habits'));
    });

    test('the global ceiling says the coach reached its limit', () async {
      final reply = await limited(json({
        'error': 'the coach has reached its daily limit, try again tomorrow',
        'reason': 'global_daily',
      }, 429, headers: {'retry-after': '36000'}));
      expect(reply.source, CoachReplySource.limited);
      expect(reply.text,
          startsWith('The live coach has reached its limit for today'));
      expect(reply.text, isNot(contains('your connection')));
    });

    test('a 429 without a known reason says the coach is busy', () async {
      // Cloud Run answers like this itself when no instance is free.
      final platform = await limited(http.Response(
          'Rate exceeded. The request was aborted because there was no '
          'available instance.',
          429));
      final noReason = await limited(json({'error': 'slow down'}, 429,
          headers: {'retry-after': '36000'}));
      final unknown =
          await limited(json({'error': 'x', 'reason': 'weekly'}, 429));
      for (final reply in [platform, noReason, unknown]) {
        expect(reply.source, CoachReplySource.limited);
        expect(reply.text, startsWith('The live coach is busy right now'));
        expect(reply.text, isNot(contains('today')));
        expect(reply.text, contains('habits'));
      }
    });
  });

  group('when the live coach fails, the offline note says so', () {
    const label = "Couldn't reach the live coach just now, so here's an "
        'offline note instead: ';

    test('500 falls back to a labelled offline reply', () async {
      final s = service((_) async => json({'error': 'internal error'}, 500));
      final reply = await s.reply([user('need focus')]);
      expect(reply.source, CoachReplySource.unavailable);
      expect(reply.isLive, isFalse);
      expect(reply.text, startsWith(label));
      expect(reply.text, contains('focus'));
    });

    test('401, 502 and odd 200 bodies are labelled too', () async {
      for (final response in [
        json({'error': 'missing or invalid app token'}, 401),
        json({'error': 'coach unavailable'}, 502),
        http.Response('not json', 200),
        json({'reply': ''}, 200),
        json(['reply'], 200),
      ]) {
        final s = service((_) async => response);
        final reply = await s.reply([user('hi')]);
        expect(reply.source, CoachReplySource.unavailable,
            reason: '${response.statusCode} ${response.body}');
        expect(reply.text, startsWith(label));
      }
    });

    test('a network exception falls back to a labelled offline reply',
        () async {
      final s = service((_) async => throw http.ClientException('no network'));
      final reply = await s.reply([user('hi')]);
      expect(reply.source, CoachReplySource.unavailable);
      expect(reply.text, startsWith(label));
      expect(reply.text, contains('new opportunity'));
    });

    test('a timeout falls back to a labelled offline reply', () async {
      final s = service((_) => Completer<http.Response>().future,
          timeout: const Duration(milliseconds: 50));
      final reply = await s.reply([user('hi')]);
      expect(reply.source, CoachReplySource.unavailable);
      expect(reply.text, startsWith(label));
    });

    test('offline mode (no URL) is not labelled as a failure', () async {
      final s = service((_) async => json({'reply': 'live'}, 200), baseUrl: '');
      final reply = await s.reply([user('hi')]);
      expect(reply.source, CoachReplySource.offline);
      expect(reply.text, isNot(contains('live coach')));
    });
  });

  test('uses a 20 second timeout by default', () {
    expect(CoachService(baseUrl: coachUrl).timeout, const Duration(seconds: 20));
  });

  test('a malformed URL falls back to a labelled offline reply', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200),
        baseUrl: 'http://[not a url');
    expect((await s.reply([user('hi')])).source, CoachReplySource.unavailable);
  });

  group('reporting a reply', () {
    Map<String, dynamic> sentBody() =>
        jsonDecode(sent.last.body) as Map<String, dynamic>;

    test('request shape: POST <base>/v1/report with JSON and the app token',
        () async {
      final s = service((_) async => http.Response('', 204),
          baseUrl: '$coachUrl/', appToken: 'app-token-123');
      expect(s.canReport, isTrue);

      final ok = await s.report(
        reply: '  Something a model wrote.  ',
        reason: CoachReportReason.offensive,
        onDevice: false,
        languageCode: 'hi',
      );

      expect(ok, isTrue);
      expect(sent.single.method, 'POST');
      expect(sent.single.url.toString(), '$coachUrl/v1/report');
      expect(sent.single.headers['Content-Type'], startsWith('application/json'));
      expect(sent.single.headers['X-App-Token'], 'app-token-123');
      // Exactly these fields: nothing the person typed can be in a report.
      expect(sentBody(), {
        'reply': 'Something a model wrote.',
        'reason': 'offensive',
        'engine': 'live',
        'lang': 'hi',
      });
    });

    test('says when the phone\'s own model wrote the reply', () async {
      final s = service((_) async => http.Response('', 204));
      await s.report(
          reply: 'From the phone.',
          reason: CoachReportReason.wrong,
          onDevice: true,
          languageCode: 'en');
      expect(sentBody()['engine'], 'on_device');
      expect(sentBody()['reason'], 'wrong');
    });

    test('each reason is sent under the name the server knows', () {
      expect(CoachReportReason.values.map((r) => r.code),
          ['offensive', 'harmful', 'wrong', 'other']);
    });

    test('a language the server would refuse is left out', () async {
      final s = service((_) async => http.Response('', 204));
      for (final language in ['', 'EN', 'english', 'e']) {
        await s.report(
            reply: 'A reply.',
            reason: CoachReportReason.other,
            onDevice: false,
            languageCode: language);
        expect(sentBody().containsKey('lang'), isFalse, reason: '"$language"');
      }
    });

    test('with no coach server there is nowhere to report to', () async {
      final s = service((_) async => http.Response('', 204), baseUrl: '');
      expect(s.canReport, isFalse);
      final ok = await s.report(
          reply: 'A reply.', reason: CoachReportReason.other, onDevice: true);
      expect(ok, isFalse);
      expect(sent, isEmpty);
    });

    test('an empty reply is not sent', () async {
      final s = service((_) async => http.Response('', 204));
      final ok = await s.report(
          reply: '   ', reason: CoachReportReason.other, onDevice: false);
      expect(ok, isFalse);
      expect(sent, isEmpty);
    });

    test('false when the server refuses the report or cannot be reached',
        () async {
      for (final status in [400, 401, 413, 429, 500, 502]) {
        final s = service((_) async => json({'error': 'no'}, status));
        expect(
            await s.report(
                reply: 'A reply.',
                reason: CoachReportReason.other,
                onDevice: false),
            isFalse,
            reason: 'status $status');
      }
      final offline = service((_) async => throw Exception('no network'));
      expect(
          await offline.report(
              reply: 'A reply.',
              reason: CoachReportReason.other,
              onDevice: false),
          isFalse);
    });

    test('false when the server does not answer in time', () async {
      final never = Completer<http.Response>();
      final s = service((_) => never.future,
          timeout: const Duration(milliseconds: 20));
      expect(
          await s.report(
              reply: 'A reply.',
              reason: CoachReportReason.other,
              onDevice: false),
          isFalse);
    });

    test('a very long reply is cut to 4000 characters, never inside an emoji',
        () async {
      final s = service((_) async => http.Response('', 204));
      await s.report(
          reply: '🙂' * 5000,
          reason: CoachReportReason.other,
          onDevice: false);
      final reply = sentBody()['reply'] as String;
      expect(reply.runes.length, CoachService.maxReportChars);
      expect(reply.runes.toSet(), {'🙂'.runes.single});
    });

    test('a reply that needs many bytes is cut until the request fits 16 KB',
        () async {
      final s = service((_) async => http.Response('', 204));
      // A control character takes six bytes in JSON.
      await s.report(
          reply: 'a${'\u0001' * 3998}z',
          reason: CoachReportReason.other,
          onDevice: false);
      expect(utf8.encode(sent.single.body).length,
          lessThanOrEqualTo(CoachService.maxBodyBytes));
      final reply = sentBody()['reply'] as String;
      expect(reply, startsWith('a\u0001'));
      expect(reply.runes.length, greaterThan(2000));
    });
  });
}
