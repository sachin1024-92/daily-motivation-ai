import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:daily_motivation_ai/services/coach_service.dart';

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

  test('429 gives a friendly limit message with an offline note', () async {
    final s = service((_) async => json(
        {'error': 'daily limit reached for this device, try again tomorrow'},
        429,
        headers: {'retry-after': '36000'}));
    final reply = await s.reply([user('keep my streak going')]);
    expect(reply.source, CoachReplySource.limited);
    expect(reply.text, contains("today's live coaching limit"));
    expect(reply.text, contains('habits'));
  });

  test('429 with a short Retry-After asks for a short pause instead', () async {
    final s = service((_) async =>
        json({'error': 'too many requests'}, 429, headers: {'retry-after': '20'}));
    final reply = await s.reply([user('hi')]);
    expect(reply.source, CoachReplySource.limited);
    expect(reply.text, contains('Try again in a minute'));
  });

  test('500 falls back to the offline reply', () async {
    final s = service((_) async => json({'error': 'internal error'}, 500));
    final reply = await s.reply([user('need focus')]);
    expect(reply.source, CoachReplySource.offline);
    expect(reply.text, contains('focus'));
  });

  test('502 and odd 200 bodies fall back to the offline reply', () async {
    for (final response in [
      json({'error': 'coach unavailable'}, 502),
      http.Response('not json', 200),
      json({'reply': ''}, 200),
      json(['reply'], 200),
    ]) {
      final s = service((_) async => response);
      expect((await s.reply([user('hi')])).source, CoachReplySource.offline);
    }
  });

  test('a network exception falls back to the offline reply', () async {
    final s = service((_) async => throw http.ClientException('no network'));
    final reply = await s.reply([user('hi')]);
    expect(reply.source, CoachReplySource.offline);
    expect(reply.text, contains('new opportunity'));
  });

  test('a timeout falls back to the offline reply', () async {
    final s = service((_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 50));
    final reply = await s.reply([user('hi')]);
    expect(reply.source, CoachReplySource.offline);
  });

  test('uses a 20 second timeout by default', () {
    expect(CoachService(baseUrl: coachUrl).timeout, const Duration(seconds: 20));
  });

  test('a malformed URL falls back to the offline reply', () async {
    final s = service((_) async => json({'reply': 'ok'}, 200),
        baseUrl: 'http://[not a url');
    expect((await s.reply([user('hi')])).source, CoachReplySource.offline);
  });
}
