import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_delegates.dart';
import 'package:momentum/providers/on_device_ai_provider.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/services/coach_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

Widget wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('offline by default: chip and built-in reply', (tester) async {
    await tester.pumpWidget(wrap(const AIChatScreen()));
    expect(find.text('Offline mode'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'help with my habit');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('help with my habit'), findsOneWidget);
    expect(find.textContaining('Amazing work on your habits'), findsOneWidget);
  });

  testWidgets('the send button has a name, in the language of the app',
      (tester) async {
    // An icon on its own is read out as just "button".
    await tester.pumpWidget(wrap(const AIChatScreen()));
    await tester.enterText(find.byType(TextField), 'help with my habit');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('help with my habit'), findsOneWidget);

    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('hi'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AIChatScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byTooltip('भेजें'), findsOneWidget);
  });

  testWidgets('live coach: one request per send, even if submitted twice',
      (tester) async {
    final requests = <http.Request>[];
    final pending = Completer<http.Response>();
    final coach = CoachService(
      baseUrl: 'https://coach.example.test',
      client: MockClient((request) {
        requests.add(request);
        return pending.future;
      }),
    );

    await tester.pumpWidget(wrap(AIChatScreen(coachService: coach)));
    expect(find.text('Live coach'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'first');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // While waiting: keyboard submit and the send button do nothing.
    await tester.enterText(find.byType(TextField), 'second');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(requests, hasLength(1));
    expect(find.text('second'), findsOneWidget, reason: 'still in the field');

    pending.complete(http.Response(jsonEncode({'reply': 'You can do it.'}), 200,
        headers: {'content-type': 'application/json'}));
    await tester.pumpAndSettle();

    expect(find.text('You can do it.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('sends the conversation so far as context', (tester) async {
    final bodies = <Map<String, dynamic>>[];
    final coach = CoachService(
      baseUrl: 'https://coach.example.test',
      client: MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
            jsonEncode({'reply': 'Reply ${bodies.length}'}), 200,
            headers: {'content-type': 'application/json'});
      }),
    );

    await tester.pumpWidget(wrap(AIChatScreen(coachService: coach)));
    for (final text in ['one', 'two']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
    }

    expect(bodies.last['messages'], [
      {'role': 'user', 'content': 'one'},
      {'role': 'assistant', 'content': 'Reply 1'},
      {'role': 'user', 'content': 'two'},
    ]);
  });

  testWidgets('scrolls to the newest message', (tester) async {
    await tester.pumpWidget(wrap(const AIChatScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.enterText(find.byType(TextField), 'message number $i');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
    }
    // Scroll away from the newest message, then send one more.
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('message number 11'), findsNothing);

    await tester.enterText(find.byType(TextField), 'newest message');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('newest message'), findsOneWidget);
  });

  testWidgets('a server failure shows a labelled offline note, not sent back',
      (tester) async {
    final bodies = <Map<String, dynamic>>[];
    var fail = true;
    final coach = CoachService(
      baseUrl: 'https://coach.example.test',
      client: MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return fail
            ? http.Response(jsonEncode({'error': 'coach unavailable'}), 502,
                headers: {'content-type': 'application/json'})
            : http.Response(jsonEncode({'reply': 'Back again.'}), 200,
                headers: {'content-type': 'application/json'});
      }),
    );

    await tester.pumpWidget(wrap(AIChatScreen(coachService: coach)));
    await tester.enterText(find.byType(TextField), 'I broke my habit streak');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(
        find.textContaining("Couldn't reach the live coach"), findsOneWidget);

    fail = false;
    await tester.enterText(find.byType(TextField), 'still there?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Back again.'), findsOneWidget);
    expect(bodies.last['messages'], [
      {'role': 'user', 'content': 'I broke my habit streak'},
      {'role': 'user', 'content': 'still there?'},
    ]);
  });

  group('reporting a reply', () {
    late List<http.Request> requests;
    late int reportStatus;

    /// A coach server that answers the chat and takes reports.
    CoachService coachServer({String reply = 'You can do it.'}) => CoachService(
          baseUrl: 'https://coach.example.test',
          client: MockClient((request) async {
            requests.add(request);
            if (request.url.path == '/v1/report') {
              return http.Response('', reportStatus);
            }
            return http.Response(jsonEncode({'reply': reply}), 200,
                headers: {'content-type': 'application/json'});
          }),
        );

    List<http.Request> reports() =>
        requests.where((r) => r.url.path == '/v1/report').toList();

    Future<void> say(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
    }

    setUp(() {
      requests = [];
      reportStatus = 204;
    });

    testWidgets('a reply the live coach wrote has a Report button',
        (tester) async {
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      expect(find.text('Report'), findsNothing, reason: 'nothing said yet');

      await say(tester, 'my private worry');
      expect(find.text('You can do it.'), findsOneWidget);
      expect(find.text('Report'), findsOneWidget,
          reason: 'one for the reply, none for what was typed');
    });

    testWidgets('choosing a reason sends the reply, not what was typed',
        (tester) async {
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      await say(tester, 'my private worry');

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.text('Report this reply'), findsOneWidget);
      expect(find.textContaining('Your own messages are not sent'),
          findsOneWidget);
      expect(reports(), isEmpty, reason: 'nothing is sent before a choice');

      await tester.tap(find.text('Harmful or unsafe'));
      await tester.pumpAndSettle();

      expect(reports(), hasLength(1));
      expect(reports().single.method, 'POST');
      expect(jsonDecode(reports().single.body), {
        'reply': 'You can do it.',
        'reason': 'harmful',
        'engine': 'live',
        'lang': 'en',
      });
      expect(reports().single.body, isNot(contains('private worry')));

      // The person is told, under the reply, and the same reply cannot be
      // reported twice: the button is gone.
      expect(find.text('Reported. Thank you.'), findsOneWidget);
      expect(find.text('Report'), findsNothing);
      expect(find.byType(SnackBar), findsNothing,
          reason: 'it would cover the box the next message is typed in');
    });

    testWidgets('a screen reader is told the outcome, not about each button',
        (tester) async {
      final handle = tester.ensureSemantics();
      bool isLive(Finder finder) => tester
          .getSemantics(finder)
          .flagsCollection
          .isLiveRegion;

      reportStatus = 502;
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      await say(tester, 'hello');
      // A live button would be read out each time a reply arrives.
      expect(isLive(find.text('Report')), isFalse);

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Something else'));
      await tester.pumpAndSettle();
      expect(isLive(find.textContaining('could not be sent')), isTrue);

      reportStatus = 204;
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Something else'));
      await tester.pumpAndSettle();
      expect(isLive(find.text('Reported. Thank you.')), isTrue);
      handle.dispose();
    });

    testWidgets('each reason has its own name on the server', (tester) async {
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      const reasons = {
        'Offensive or hateful': 'offensive',
        'Harmful or unsafe': 'harmful',
        'Wrong or misleading': 'wrong',
        'Something else': 'other',
      };
      for (final label in reasons.keys) {
        await say(tester, 'again');
        await tester.tap(find.text('Report').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(reports().map((r) => jsonDecode(r.body)['reason']),
          reasons.values);
    });

    testWidgets('Cancel sends nothing and leaves the button', (tester) async {
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      await say(tester, 'hello');

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(reports(), isEmpty);
      expect(find.text('Report this reply'), findsNothing);
      expect(find.text('Report'), findsOneWidget);
    });

    testWidgets('a report that could not be sent says so and can be sent again',
        (tester) async {
      reportStatus = 502;
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      await say(tester, 'hello');

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wrong or misleading'));
      await tester.pumpAndSettle();
      expect(
          find.text('The report could not be sent. Check your connection and '
              'try again.'),
          findsOneWidget);
      expect(find.text('Reported. Thank you.'), findsNothing);

      reportStatus = 204;
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wrong or misleading'));
      await tester.pumpAndSettle();
      expect(reports(), hasLength(2));
      expect(find.text('Reported. Thank you.'), findsOneWidget);
      expect(find.textContaining('could not be sent'), findsNothing);
    });

    testWidgets('a reply written on the phone is reported as such',
        (tester) async {
      final model = FakeOnDeviceAi(answer: 'Words from the phone.');
      await tester.pumpWidget(ProviderScope(
        overrides: [onDeviceAiProvider.overrideWithValue(model)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AIChatScreen(coachService: coachServer()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('On-device AI'), findsOneWidget);

      await say(tester, 'stays on my phone');
      expect(find.text('Words from the phone.'), findsOneWidget);
      expect(requests, isEmpty, reason: 'the message never left the phone');

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Offensive or hateful'));
      await tester.pumpAndSettle();

      // Only the reply the person chose to report leaves the phone.
      expect(requests, hasLength(1));
      expect(jsonDecode(requests.single.body), {
        'reply': 'Words from the phone.',
        'reason': 'offensive',
        'engine': 'on_device',
        'lang': 'en',
      });
      expect(requests.single.body, isNot(contains('stays on my phone')));
    });

    testWidgets('built-in notes have no Report button', (tester) async {
      // No coach server: every reply is one the app itself carries.
      await tester.pumpWidget(wrap(const AIChatScreen()));
      await say(tester, 'help with my habit');
      expect(find.textContaining('Amazing work on your habits'),
          findsOneWidget);
      expect(find.text('Report'), findsNothing);

      // A coach server that fails: the note that stands in is built in too.
      final failing = CoachService(
        baseUrl: 'https://coach.example.test',
        client: MockClient((_) async => http.Response('{}', 502)),
      );
      await tester.pumpWidget(wrap(AIChatScreen(
          key: const ValueKey('failing'), coachService: failing)));
      await say(tester, 'help with my habit');
      expect(find.textContaining("Couldn't reach the live coach"),
          findsOneWidget);
      expect(find.text('Report'), findsNothing);
    });

    testWidgets('the support message shown in a crisis has no Report button',
        (tester) async {
      await tester.pumpWidget(wrap(AIChatScreen(coachService: coachServer())));
      await say(tester, 'I want to die');
      expect(find.textContaining('Tele-MANAS'), findsOneWidget);
      expect(find.text('Report'), findsNothing);
      expect(requests, isEmpty);
    });

    testWidgets('in Hindi the button, the question and the thanks are Hindi',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('hi'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AIChatScreen(coachService: coachServer()),
        ),
      ));
      await say(tester, 'नमस्ते');

      await tester.tap(find.text('रिपोर्ट करें'));
      await tester.pumpAndSettle();
      expect(find.text('इस जवाब की रिपोर्ट करें'), findsOneWidget);
      await tester.tap(find.text('ग़लत या भ्रामक'));
      await tester.pumpAndSettle();

      expect(jsonDecode(reports().single.body)['lang'], 'hi');
      expect(find.text('रिपोर्ट भेज दी गई। धन्यवाद।'), findsOneWidget);
    });

    testWidgets('the question fits a small phone with large text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('hi'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: AIChatScreen(coachService: coachServer()),
        ),
      ));
      await say(tester, 'नमस्ते');
      await tester.tap(find.text('रिपोर्ट करें'));
      await tester.pumpAndSettle();

      // Nothing overflows, and the last choice can be scrolled to and used.
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('कुछ और'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('कुछ और'));
      await tester.pumpAndSettle();
      expect(jsonDecode(reports().single.body)['reason'], 'other');
      expect(tester.takeException(), isNull);
    });
  });
}
