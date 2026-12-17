import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/services/coach_router.dart';
import 'package:momentum/services/coach_service.dart';
import 'package:momentum/services/on_device_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  final requests = <http.Request>[];
  var status = 200;

  CoachService live({bool configured = true}) => CoachService(
        baseUrl: configured ? 'https://coach.example.test' : '',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(jsonEncode({'reply': 'From the live coach'}),
              status,
              headers: {'content-type': 'application/json'});
        }),
      );

  List<ChatTurn> ask(String text) => [ChatTurn(fromUser: true, text: text)];

  setUp(() {
    requests.clear();
    status = 200;
    SharedPreferences.setMockInitialValues({});
  });

  group('safety', () {
    for (final message in [
      'I want to die',
      'sometimes i think about suicide',
      'I’ve been wanting to kill myself',
      'मैं मरना चाहता हूँ',
      'मुझे आत्महत्या के ख़याल आते हैं',
      'main marna chahti hoon',
    ]) {
      test('"$message" gets the fixed support message from no model',
          () async {
        final model = FakeOnDeviceAi(answer: 'model words');
        final router =
            CoachRouter(live: live(), onDevice: model, isPro: () => true);
        final reply = await router.reply(ask(message));
        expect(reply.source, CoachReplySource.safety);
        expect(reply.text, const CoachStrings().crisis);
        expect(reply.text, contains('14416'));
        expect(requests, isEmpty);
        expect(model.prompts, isEmpty);
      });
    }

    test('a message that got the support message is not sent later as '
        'context either', () async {
      final router = CoachRouter(live: live(), quota: FakeQuota(5));
      const crisis = 'sometimes i think about suicide';
      final conversation = [
        const ChatTurn(fromUser: true, text: crisis),
        ChatTurn(fromUser: false, text: const CoachStrings().crisis),
        const ChatTurn(fromUser: true, text: 'help me plan tomorrow'),
      ];

      final reply = await router.reply(conversation);

      expect(reply.source, CoachReplySource.live);
      final sent = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(sent['messages'], [
        {'role': 'user', 'content': 'help me plan tomorrow'},
      ]);
      expect(CoachRouter.onDevicePrompt(conversation),
          'User: help me plan tomorrow\nCoach:');
    });

    test('the live coach itself never sends such a message', () async {
      final reply = await live().reply(ask('I want to die'));
      expect(reply.source, CoachReplySource.safety);
      expect(requests, isEmpty);
    });

    test('a phrase is still caught when it is typed another way', () {
      for (final message in [
        // The nukta on one word only, on the other only, and as one letter.
        'मैं खुद को नुक़सान पहुँचाना चाहता हूँ',
        'मैं ख़ुद को नुकसान पहुँचाना चाहता हूँ',
        'मुझे \u0959ुदकुशी के ख़याल आते हैं',
        // "नही" for "नहीं", as it is often typed.
        'मैं अब जीना नही चाहता',
        'अब जीने का मन नही करता',
        // Spacing: two spaces, a line break, a no-break space, a joiner.
        'i want to kill  myself',
        'i want to\ndie',
        'i want to\u00a0die',
        'आत्म\u200dहत्या',
        // Other apostrophes.
        'i don`t want to live',
        'I don‘t want to live',
      ]) {
        expect(looksLikeCrisis(message), isTrue, reason: message);
      }
    });

    test('such a message typed another way is not sent as context either',
        () {
      const turn = ChatTurn(fromUser: true, text: 'मैं अब जीना नही चाहता');
      expect(isContextTurn(turn), isFalse);
      expect(live().buildMessages(const [turn]), isEmpty);
    });

    test('ordinary messages are not treated as a crisis', () {
      for (final message in [
        'I am dying to finish this project',
        'this deadline is killing me',
        'help me stay focused',
        'मुझे पढ़ाई में मन नहीं लगता',
        'मुझे पढाई मे मन नही लगता',
        'I killed it at the gym  today,\nmyself included',
        'नींद नही आती और खुद पर भरोसा नही',
      ]) {
        expect(looksLikeCrisis(message), isFalse, reason: message);
      }
    });

    test('the support message is translated', () {
      final hindi = coachStringsFor(messagesFor('hi'));
      expect(hindi.crisis, contains('14416'));
      expect(hindi.crisis, isNot(const CoachStrings().crisis));
    });
  });

  test('Pro uses the live coach even when the phone has a model', () async {
    final model = FakeOnDeviceAi(answer: 'From the phone');
    final router =
        CoachRouter(live: live(), onDevice: model, isPro: () => true);
    final reply = await router.reply(ask('help me focus'));
    expect(reply.source, CoachReplySource.live);
    expect(requests, hasLength(1));
    expect(model.prompts, isEmpty);
    expect(await router.engine(), CoachEngine.live);
  });

  test('Pro falls back to the phone when the live coach fails', () async {
    status = 500;
    final model = FakeOnDeviceAi(answer: 'From the phone');
    final router =
        CoachRouter(live: live(), onDevice: model, isPro: () => true);
    final reply = await router.reply(ask('help me focus'));
    expect(reply.source, CoachReplySource.onDevice);
    expect(reply.text, 'From the phone');
  });

  test('free uses the phone model first and never calls the server',
      () async {
    final model = FakeOnDeviceAi(answer: 'From the phone');
    final router = CoachRouter(live: live(), onDevice: model);
    final reply = await router.reply(ask('help me focus'));
    expect(reply.source, CoachReplySource.onDevice);
    expect(requests, isEmpty);
    expect(model.systems.single, onDeviceSystemPrompt);
    expect(model.prompts.single, 'User: help me focus\nCoach:');
    expect(await router.engine(), CoachEngine.onDevice);
  });

  test('an on-device chat is not sent as context once the live coach answers',
      () async {
    // Typed under "On-device AI", then Momentum Pro was bought.
    final conversation = [
      const ChatTurn(
          fromUser: true, text: 'a private worry', onPhoneOnly: true),
      const ChatTurn(
          fromUser: false,
          text: 'From the phone',
          live: true,
          onPhoneOnly: true),
      const ChatTurn(fromUser: true, text: 'help me plan tomorrow'),
    ];
    final router = CoachRouter(
        live: live(),
        onDevice: FakeOnDeviceAi(answer: 'From the phone'),
        isPro: () => true);

    final reply = await router.reply(conversation);

    expect(reply.source, CoachReplySource.live);
    final sent = jsonDecode(requests.single.body) as Map<String, dynamic>;
    expect(sent['messages'], [
      {'role': 'user', 'content': 'help me plan tomorrow'},
    ]);
    // The phone's own model still sees its own conversation.
    expect(
        CoachRouter.onDevicePrompt(conversation),
        'User: a private worry\nCoach: From the phone\n'
        'User: help me plan tomorrow\nCoach:');
  });

  test('free without a phone model gets a daily allowance of live replies',
      () async {
    final router = CoachRouter(live: live(), quota: FakeQuota(2));
    expect(await router.engine(), CoachEngine.live);
    expect((await router.reply(ask('one'))).source, CoachReplySource.live);
    expect((await router.reply(ask('two'))).source, CoachReplySource.live);
    final third = await router.reply(ask('my habit streak'));
    expect(third.source, CoachReplySource.limited);
    expect(third.text, contains('Momentum Pro'));
    expect(third.text, contains(const CoachStrings().offlineHabit));
    expect(requests, hasLength(2));
  });

  test('a live reply that fails does not use up the allowance', () async {
    status = 500;
    final quota = FakeQuota(1);
    final router = CoachRouter(live: live(), quota: quota);
    expect((await router.reply(ask('one'))).source,
        CoachReplySource.unavailable);
    expect(quota.left, 1);
    status = 200;
    expect((await router.reply(ask('two'))).source, CoachReplySource.live);
    expect(quota.left, 0);
  });

  test('the saved allowance is per day', () async {
    var now = DateTime(2026, 12, 12, 9);
    final quota = PrefsCoachQuota(limit: 2, now: () => now);
    expect(await quota.hasLeft(), isTrue);
    await quota.use();
    await quota.use();
    expect(await quota.hasLeft(), isFalse);
    now = DateTime(2026, 12, 13, 0, 1);
    expect(await quota.hasLeft(), isTrue);
    await quota.use();
    expect(await quota.hasLeft(), isTrue);
  });

  test('a phone model that gives no answer falls back to a built-in note',
      () async {
    final model = FakeOnDeviceAi(answer: null);
    final router = CoachRouter(live: live(configured: false), onDevice: model);
    final reply = await router.reply(ask('hello'));
    expect(reply.source, CoachReplySource.offline);
    expect(reply.text, const CoachStrings().offlineGeneral);
  });

  test('what a free user types under "On-device AI" never reaches the server',
      () async {
    // The model fails, the live coach is set up and has allowance left.
    final model = FakeOnDeviceAi(answer: null);
    final quota = FakeQuota(5);
    final router = CoachRouter(live: live(), onDevice: model, quota: quota);
    expect(await router.engine(), CoachEngine.onDevice);

    final reply = await router.reply(ask('hello'));

    expect(reply.source, CoachReplySource.offline);
    expect(requests, isEmpty);
    expect(quota.left, 5);
  });

  test('a message typed under "On-device AI" stays on the phone even if the '
      'model has gone or Pro has just been bought', () async {
    final gone = FakeOnDeviceAi(current: OnDeviceAiStatus.downloading);
    final free = CoachRouter(live: live(), onDevice: gone, quota: FakeQuota(5));
    expect((await free.reply(ask('hello'), keepOnPhone: true)).source,
        CoachReplySource.offline);

    final model = FakeOnDeviceAi(answer: 'From the phone');
    final pro = CoachRouter(live: live(), onDevice: model, isPro: () => true);
    expect((await pro.reply(ask('hello'), keepOnPhone: true)).source,
        CoachReplySource.onDevice);

    expect(requests, isEmpty);
  });

  test('a model that still needs downloading is not used', () async {
    final model = FakeOnDeviceAi(
        current: OnDeviceAiStatus.downloadable, answer: 'From the phone');
    final router = CoachRouter(live: live(configured: false), onDevice: model);
    expect((await router.reply(ask('hello'))).source, CoachReplySource.offline);
    expect(model.prompts, isEmpty);
    expect(await router.engine(), CoachEngine.offline);
  });

  test('the phone model sees only recent, real conversation', () {
    final prompt = CoachRouter.onDevicePrompt([
      const ChatTurn(fromUser: true, text: 'first'),
      const ChatTurn(fromUser: false, text: 'a built-in note'),
      const ChatTurn(fromUser: true, text: 'second'),
      const ChatTurn(fromUser: false, text: 'model reply', live: true),
      const ChatTurn(fromUser: true, text: 'third'),
      ChatTurn(fromUser: true, text: 'x' * 900),
    ]);
    expect(prompt, isNot(contains('first')));
    expect(prompt, isNot(contains('built-in note')));
    expect(
        prompt,
        'User: second\nCoach: model reply\nUser: third\n'
        'User: ${'x' * 500}\nCoach:');
  });

  test('built-in notes follow the app language and Hindi keywords', () {
    final hindi = coachStringsFor(messagesFor('hi'));
    expect(hindi.languageCode, 'hi');
    expect(hindi.offlineNote('मेरी आदत छूट गई'), hindi.offlineHabit);
    expect(hindi.offlineNote('फ़ोकस नहीं बनता'), hindi.offlineFocus);
    expect(hindi.offlineNote('नमस्ते'), hindi.offlineGeneral);
    expect(hindi.offlineHabit, isNot(const CoachStrings().offlineHabit));
  });
}
