import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The wording of the focus timer's notifications.
class FocusNotificationText {
  const FocusNotificationText({
    required this.title,
    required this.text,
    required this.doneTitle,
    required this.doneText,
  });

  final String title;
  final String text;
  final String doneTitle;
  final String doneText;
}

/// Shows a running focus session outside the app: an ongoing notification
/// counting down to the end (a Live Update on Android 16, so it also sits on
/// the lock screen and in the status bar), then a "session complete" one.
abstract class FocusNotifications {
  Future<void> showRunning(DateTime endsAt, FocusNotificationText text);

  /// Shows "session complete" now for the session that ended at [endsAt],
  /// in place of the countdown. Used when the app itself sees the end; the
  /// alarm set by [showRunning] covers the times it does not, and the two
  /// never both announce the same session.
  Future<void> showDone(DateTime endsAt, FocusNotificationText text);

  /// Removes the countdown and the pending "complete" notification.
  Future<void> cancel();
}

class NoFocusNotifications implements FocusNotifications {
  const NoFocusNotifications();

  @override
  Future<void> showRunning(DateTime endsAt, FocusNotificationText text) async {}

  @override
  Future<void> showDone(DateTime endsAt, FocusNotificationText text) async {}

  @override
  Future<void> cancel() async {}
}

/// Talks to android/.../FocusTimerChannel.kt. Never throws: the timer works
/// in the app whether or not the notification could be shown.
class ChannelFocusNotifications implements FocusNotifications {
  const ChannelFocusNotifications();

  static const _channel = MethodChannel('momentum/focus_timer');

  @override
  Future<void> showRunning(DateTime endsAt, FocusNotificationText text) async {
    try {
      await _channel.invokeMethod<void>('start', {
        'endsAtMillis': endsAt.millisecondsSinceEpoch,
        'title': text.title,
        'text': text.text,
        'doneTitle': text.doneTitle,
        'doneText': text.doneText,
      });
    } catch (e) {
      debugPrint('Focus notification failed: $e');
    }
  }

  @override
  Future<void> showDone(DateTime endsAt, FocusNotificationText text) async {
    try {
      await _channel.invokeMethod<void>('done', {
        'endsAtMillis': endsAt.millisecondsSinceEpoch,
        'doneTitle': text.doneTitle,
        'doneText': text.doneText,
      });
    } catch (e) {
      debugPrint('Focus completion notification failed: $e');
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (e) {
      debugPrint('Could not clear the focus notification: $e');
    }
  }
}
