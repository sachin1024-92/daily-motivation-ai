import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/services/focus_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

const text = FocusNotificationText(
  title: 'Focus session',
  text: 'Stay with it',
  doneTitle: 'Done',
  doneText: 'Take a break',
);

void main() {
  final start = DateTime(2026, 12, 12, 10);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a session runs to its end time and is counted', () {
    fakeAsync((async) {
      final notifications = FakeFocusNotifications();
      final focus = FocusNotifier(
          clock: () => start.add(async.elapsed), notifications: notifications);
      async.flushMicrotasks();

      focus.start(text);
      async.flushMicrotasks();
      expect(focus.state.isRunning, isTrue);
      expect(focus.state.endsAt, start.add(const Duration(minutes: 25)));
      expect(notifications.shown.single, focus.state.endsAt);
      expect(notifications.texts.single.doneTitle, 'Done');

      async.elapse(const Duration(minutes: 24, seconds: 59));
      expect(focus.state.isRunning, isTrue);
      expect(focus.state.remainingAt(start.add(async.elapsed)),
          const Duration(seconds: 1));

      async.elapse(const Duration(seconds: 1));
      expect(focus.state.isRunning, isFalse);
      expect(focus.state.justCompleted, isTrue);
      expect(focus.state.completedOn(start), 1);
      focus.dispose();
    });
  });

  test('pausing keeps the time left and resuming carries on from it', () {
    fakeAsync((async) {
      final notifications = FakeFocusNotifications();
      final focus = FocusNotifier(
          clock: () => start.add(async.elapsed), notifications: notifications);
      async.flushMicrotasks();
      focus.start(text);
      async.elapse(const Duration(minutes: 10));

      focus.pause();
      async.flushMicrotasks();
      expect(focus.state.isPaused, isTrue);
      expect(focus.state.pausedRemaining, const Duration(minutes: 15));
      expect(notifications.cancels, 1);

      // Paused time does not count down.
      async.elapse(const Duration(hours: 1));
      expect(focus.state.completedOn(start), 0);

      focus.start(text);
      async.flushMicrotasks();
      expect(
          focus.state.endsAt,
          start.add(const Duration(hours: 1, minutes: 25)));
      async.elapse(const Duration(minutes: 15));
      expect(focus.state.completedOn(start), 1);
      focus.dispose();
    });
  });

  test('reset clears the session without counting it', () {
    fakeAsync((async) {
      final notifications = FakeFocusNotifications();
      final focus = FocusNotifier(
          clock: () => start.add(async.elapsed), notifications: notifications);
      async.flushMicrotasks();
      focus.start(text);
      async.elapse(const Duration(minutes: 5));
      focus.reset();
      async.elapse(const Duration(hours: 1));
      expect(focus.state.isRunning, isFalse);
      expect(focus.state.isPaused, isFalse);
      expect(focus.state.completedOn(start), 0);
      expect(notifications.cancels, 1);
      focus.dispose();
    });
  });

  test('the length can change only between sessions', () {
    fakeAsync((async) {
      final focus = FocusNotifier(clock: () => start.add(async.elapsed));
      async.flushMicrotasks();
      focus.setMinutes(50);
      async.flushMicrotasks();
      expect(focus.state.minutes, 50);
      focus.setMinutes(7);
      expect(focus.state.minutes, 50, reason: 'not an offered length');
      focus.start(text);
      async.flushMicrotasks();
      focus.setMinutes(15);
      expect(focus.state.minutes, 50);
      expect(focus.state.endsAt, start.add(const Duration(minutes: 50)));
      focus.dispose();
    });
  });

  test('a running session survives a restart', () async {
    final first = FocusNotifier(clock: () => start);
    await first.ready;
    await first.start(text);
    first.dispose();

    final later = start.add(const Duration(minutes: 10));
    final second = FocusNotifier(clock: () => later);
    await second.ready;
    expect(second.state.isRunning, isTrue);
    expect(second.state.remainingAt(later), const Duration(minutes: 15));
    second.dispose();
  });

  test('a session that ended while the app was closed is counted', () async {
    final first = FocusNotifier(clock: () => start);
    await first.ready;
    await first.start(text);
    first.dispose();

    final second =
        FocusNotifier(clock: () => start.add(const Duration(hours: 3)));
    await second.ready;
    expect(second.state.isRunning, isFalse);
    expect(second.state.completedOn(start), 1);
    second.dispose();
  });

  test('a session that ended while the phone slept is counted on return',
      () async {
    // The app is still running, but its timer does not while the phone
    // sleeps: only the clock has moved on.
    var now = start;
    final notifications = FakeFocusNotifications();
    final focus =
        FocusNotifier(clock: () => now, notifications: notifications);
    await focus.ready;
    await focus.start(text);

    now = start.add(const Duration(minutes: 40));
    focus.resync();

    expect(focus.state.isRunning, isFalse);
    expect(focus.state.justCompleted, isTrue);
    expect(focus.state.completedOn(now), 1);
    // The person is looking at the app: no announcement now, and none from
    // an alarm that has not rung yet.
    expect(notifications.done, isEmpty);
    expect(notifications.cancels, 1);
    focus.dispose();
  });

  test('the end is announced at once when the timer fires in the app', () {
    fakeAsync((async) {
      final notifications = FakeFocusNotifications();
      final focus = FocusNotifier(
          clock: () => start.add(async.elapsed), notifications: notifications);
      async.flushMicrotasks();
      focus.start(text);
      async.flushMicrotasks();

      async.elapse(const Duration(minutes: 25));

      expect(notifications.done.single,
          start.add(const Duration(minutes: 25)));
      expect(notifications.doneTexts.single.doneTitle, 'Done');
      expect(notifications.cancels, 0);
      focus.dispose();
    });
  });

  test('a session that was reset or paused is not announced', () {
    fakeAsync((async) {
      final notifications = FakeFocusNotifications();
      final focus = FocusNotifier(
          clock: () => start.add(async.elapsed), notifications: notifications);
      async.flushMicrotasks();
      focus.start(text);
      async.elapse(const Duration(minutes: 5));
      focus.pause();
      async.elapse(const Duration(hours: 1));
      focus.start(text);
      async.elapse(const Duration(minutes: 5));
      focus.reset();
      async.elapse(const Duration(hours: 1));

      expect(notifications.done, isEmpty);
      expect(focus.state.completedOn(start), 0);
      focus.dispose();
    });
  });

  test('reset after the end has passed still counts the session', () async {
    var now = start;
    final focus = FocusNotifier(clock: () => now);
    await focus.ready;
    await focus.start(text);

    // The full 25 minutes ran, but nothing has caught up yet.
    now = start.add(const Duration(minutes: 26));
    await focus.reset();

    expect(focus.state.isRunning, isFalse);
    expect(focus.state.justCompleted, isFalse, reason: 'reset asks for a fresh timer');
    expect(focus.state.completedOn(now), 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('focusDoneCount'), 1);
    expect(prefs.get('focusEndsAt'), isNull);
    focus.dispose();
  });

  test('the clock going back does not stretch a session', () async {
    SharedPreferences.setMockInitialValues({
      'focusMinutes': 25,
      'focusEndsAt':
          start.add(const Duration(minutes: 25)).millisecondsSinceEpoch,
    });
    // The clock was put back almost an hour while the app was closed.
    final now = DateTime(2026, 12, 12, 9, 5);
    final notifications = FakeFocusNotifications();
    final focus =
        FocusNotifier(clock: () => now, notifications: notifications);
    await focus.ready;

    expect(focus.state.isRunning, isTrue);
    expect(focus.state.remainingAt(now), const Duration(minutes: 25));
    // The corrected end is what gets saved and what the notification shows.
    await pumpEventQueue();
    final prefs = await SharedPreferences.getInstance();
    final corrected = now.add(const Duration(minutes: 25));
    expect(prefs.getInt('focusEndsAt'), corrected.millisecondsSinceEpoch);
    expect(notifications.shown, isEmpty,
        reason: 'no wording was saved with this session');
    focus.dispose();
  });

  test('the clock going back while a session runs is caught on return',
      () async {
    var now = start;
    final notifications = FakeFocusNotifications();
    final focus =
        FocusNotifier(clock: () => now, notifications: notifications);
    await focus.ready;
    focus.setMinutes(15);
    await focus.start(text);

    now = start.subtract(const Duration(hours: 2));
    focus.resync();

    expect(focus.state.remainingAt(now), const Duration(minutes: 15));
    // The countdown notification and the alarm move to the corrected end.
    expect(notifications.shown.last, now.add(const Duration(minutes: 15)));
    focus.dispose();
  });

  test('pausing after the clock went back keeps no more than a full session',
      () async {
    var now = start;
    final focus = FocusNotifier(clock: () => now);
    await focus.ready;
    await focus.start(text);

    // Put back two hours with the app in front, so nothing has caught up.
    now = start.subtract(const Duration(hours: 2));
    await focus.pause();

    expect(focus.state.pausedRemaining, const Duration(minutes: 25));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('focusPausedSeconds'), 25 * 60);
    focus.dispose();
  });

  test('a saved pause longer than the session is cut to its length', () async {
    SharedPreferences.setMockInitialValues(
        {'focusMinutes': 15, 'focusPausedSeconds': 3 * 60 * 60});
    final focus = FocusNotifier(clock: () => start);
    await focus.ready;

    expect(focus.state.pausedRemaining, const Duration(minutes: 15));
    focus.dispose();
  });

  test('pausing straight after Start leaves no countdown notification',
      () async {
    final notifications = FakeFocusNotifications();
    final focus =
        FocusNotifier(clock: () => start, notifications: notifications);
    await focus.ready;

    // Paused before Start has finished saving and showing.
    final started = focus.start(text);
    await focus.pause();
    await started;

    expect(focus.state.isPaused, isTrue);
    expect(notifications.shown, isEmpty,
        reason: 'it would count down, and ring, for a paused session');
    expect(notifications.cancels, 1);
    focus.dispose();
  });

  test('a restart mid-session puts the countdown notification back',
      () async {
    final first = FocusNotifier(clock: () => start);
    await first.ready;
    await first.start(text);
    first.dispose();

    // A reboot or a force stop removed the notification and its alarm.
    final notifications = FakeFocusNotifications();
    final later = start.add(const Duration(minutes: 10));
    final second =
        FocusNotifier(clock: () => later, notifications: notifications);
    await second.ready;

    expect(notifications.shown.single, start.add(const Duration(minutes: 25)));
    expect(notifications.texts.single.title, 'Focus session');
    expect(notifications.texts.single.text, 'Stay with it');
    expect(notifications.texts.single.doneTitle, 'Done');
    expect(notifications.texts.single.doneText, 'Take a break');
    second.dispose();
  });

  test('a restart with no session under way shows no notification', () async {
    final first = FocusNotifier(clock: () => start);
    await first.ready;
    await first.start(text);
    await first.pause();
    first.dispose();

    final notifications = FakeFocusNotifications();
    final second = FocusNotifier(
        clock: () => start.add(const Duration(minutes: 10)),
        notifications: notifications);
    await second.ready;

    expect(second.state.isPaused, isTrue);
    expect(notifications.shown, isEmpty);
    second.dispose();
  });

  test('the count starts again each day', () async {
    SharedPreferences.setMockInitialValues(
        {'focusDoneDay': '2026-12-11', 'focusDoneCount': 4});
    final focus = FocusNotifier(clock: () => start);
    await focus.ready;
    expect(focus.state.completedOn(DateTime(2026, 12, 11, 23)), 4);
    expect(focus.state.completedOn(start), 0);
    focus.dispose();
  });

  test('bad saved data falls back to a fresh timer', () async {
    SharedPreferences.setMockInitialValues({
      'focusMinutes': 999,
      'focusEndsAt': 'soon',
      'focusPausedSeconds': -4,
      'focusDoneCount': 'many',
    });
    final focus = FocusNotifier(clock: () => start);
    await focus.ready;
    expect(focus.state.minutes, defaultFocusMinutes);
    expect(focus.state.isRunning, isFalse);
    expect(focus.state.isPaused, isFalse);
    expect(focus.state.completedOn(start), 0);
    focus.dispose();
  });
}
