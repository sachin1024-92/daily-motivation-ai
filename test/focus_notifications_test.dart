import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/services/focus_notifications.dart';

/// What the app says to android/.../FocusTimerChannel.kt, which reads these
/// method names and argument keys.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('momentum/focus_timer');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const notifications = ChannelFocusNotifications();
  const text = FocusNotificationText(
    title: 'Focus session',
    text: 'Time left in this session',
    doneTitle: 'Session complete',
    doneText: 'Well done. Take a short break.',
  );
  final endsAt = DateTime.fromMillisecondsSinceEpoch(1797314400000);

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('the countdown is started with the end time and all the wording',
      () async {
    await notifications.showRunning(endsAt, text);

    expect(calls.single.method, 'start');
    expect(calls.single.arguments, {
      'endsAtMillis': 1797314400000,
      'title': 'Focus session',
      'text': 'Time left in this session',
      'doneTitle': 'Session complete',
      'doneText': 'Well done. Take a short break.',
    });
  });

  test('the end is announced for the session that ended, with its wording',
      () async {
    await notifications.showDone(endsAt, text);

    expect(calls.single.method, 'done');
    expect(calls.single.arguments, {
      'endsAtMillis': 1797314400000,
      'doneTitle': 'Session complete',
      'doneText': 'Well done. Take a short break.',
    });
  });

  test('cancel is sent on its own', () async {
    await notifications.cancel();

    expect(calls.single.method, 'cancel');
    expect(calls.single.arguments, isNull);
  });

  test('a phone that refuses a call does not stop the timer', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      throw PlatformException(code: 'bad_args');
    });

    await notifications.showRunning(endsAt, text);
    await notifications.showDone(endsAt, text);
    await notifications.cancel();

    expect(calls.map((c) => c.method), ['start', 'done', 'cancel']);
  });

  test('nothing listening on the other side does not stop the timer',
      () async {
    messenger.setMockMethodCallHandler(channel, null);

    await notifications.showRunning(endsAt, text);
    await notifications.showDone(endsAt, text);
    await notifications.cancel();
  });
}
