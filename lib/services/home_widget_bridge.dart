import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/locale_provider.dart';
import 'package:momentum/services/reminder_planner.dart';

/// What the home screen widget shows, already worded in the app's language.
/// The widget itself (android/.../MomentumWidgetProvider.kt) only draws it.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.day,
    required this.habitsLine,
    required this.habitsLineNewDay,
    required this.streakLine,
    required this.quotes,
  });

  /// The day [habitsLine] is true for, as `yyyy-MM-dd`.
  final String day;

  /// For example "2/3 habits today".
  final String habitsLine;

  /// What to show once [day] is over and nothing is ticked yet.
  final String habitsLineNewDay;
  final String streakLine;

  /// The quote for each of the coming days, by `yyyy-MM-dd`, so the widget
  /// moves on at midnight without the app being opened.
  final Map<String, String> quotes;
}

/// How many days of quotes the widget is given in advance.
const widgetQuoteDays = 14;

WidgetSnapshot buildWidgetSnapshot({
  required List<Habit> habits,
  required DateTime now,
  required String languageCode,
  List<Quote> quotes = defaultQuotes,
}) {
  final l10n = messagesFor(languageCode);
  final current = [for (final habit in habits) rolloverHabit(habit, now)];
  final done = current.where((h) => h.completedToday).length;
  final best = current.fold(0, (m, h) => h.streak > m ? h.streak : m);
  return WidgetSnapshot(
    day: dayKey(now),
    habitsLine: l10n.widgetHabits(done, current.length),
    habitsLineNewDay: l10n.widgetHabits(0, current.length),
    streakLine: l10n.widgetStreak(best),
    quotes: {
      for (var offset = 0; offset < widgetQuoteDays; offset++)
        dayKey(DateTime(now.year, now.month, now.day + offset)): () {
          final quote = quoteForDay(
              quotes, DateTime(now.year, now.month, now.day + offset));
          return '“${quote.textFor(languageCode)}” — '
              '${quote.authorFor(languageCode)}';
        }(),
    },
  );
}

/// Sends snapshots to the home screen widget.
abstract class HomeWidgetBridge {
  /// False where there is no home screen widget to talk to.
  bool get isSupported;

  Future<void> update(WidgetSnapshot snapshot);

  /// Asks the launcher to add the widget. False if it cannot be asked.
  Future<bool> requestPin();
}

class NoHomeWidgetBridge implements HomeWidgetBridge {
  const NoHomeWidgetBridge();

  @override
  bool get isSupported => false;

  @override
  Future<void> update(WidgetSnapshot snapshot) async {}

  @override
  Future<bool> requestPin() async => false;
}

class AndroidHomeWidgetBridge implements HomeWidgetBridge {
  const AndroidHomeWidgetBridge();

  static const _provider =
      '${Brand.applicationId}.MomentumWidgetProvider';

  @override
  bool get isSupported => true;

  @override
  Future<void> update(WidgetSnapshot snapshot) async {
    try {
      await HomeWidget.saveWidgetData<String>('day', snapshot.day);
      await HomeWidget.saveWidgetData<String>(
          'habits_line', snapshot.habitsLine);
      await HomeWidget.saveWidgetData<String>(
          'habits_line_new_day', snapshot.habitsLineNewDay);
      await HomeWidget.saveWidgetData<String>(
          'streak_line', snapshot.streakLine);
      for (final entry in snapshot.quotes.entries) {
        await HomeWidget.saveWidgetData<String>(
            'quote_${entry.key}', entry.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
    } catch (e) {
      debugPrint('Home screen widget update failed: $e');
    }
  }

  @override
  Future<bool> requestPin() async {
    try {
      if (await HomeWidget.isRequestPinWidgetSupported() != true) return false;
      await HomeWidget.requestPinWidget(qualifiedAndroidName: _provider);
      return true;
    } catch (e) {
      debugPrint('Could not ask to add the widget: $e');
      return false;
    }
  }
}

/// The widget on the home screen. main() overrides this on Android.
final homeWidgetBridgeProvider =
    Provider<HomeWidgetBridge>((ref) => const NoHomeWidgetBridge());

/// Keeps the home screen widget in step with habits and the app language,
/// and brings it up to date on return to the app: the day may have changed
/// while the app was away, or the phone's language, with no habit touched.
/// The widget is given two weeks of quotes at a time, so someone who opens
/// the app without ticking anything must not run out of them either.
final homeWidgetSyncProvider = Provider<void>((ref) {
  final bridge = ref.watch(homeWidgetBridgeProvider);
  final clock = ref.watch(habitsClockProvider);
  void push() {
    bridge.update(buildWidgetSnapshot(
      habits: ref.read(habitsProvider),
      now: clock(),
      languageCode: languageFor(ref.read(localeProvider)),
    ));
  }

  ref.listen(habitsProvider, (_, _) => push());
  ref.listen(localeProvider, (_, _) => push());
  var disposed = false;
  final lifecycle = AppLifecycleListener(onResume: () {
    // Not from a list that is still being read.
    ref.read(habitsProvider.notifier).ready.then((_) {
      if (!disposed) push();
    });
  });
  ref.onDispose(() {
    disposed = true;
    lifecycle.dispose();
  });
});
