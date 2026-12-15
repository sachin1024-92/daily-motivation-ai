import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_delegates.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/services/coach_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}
