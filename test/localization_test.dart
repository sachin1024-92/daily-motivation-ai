import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_delegates.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/main.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/locale_provider.dart';
import 'package:momentum/services/home_widget_bridge.dart';
import 'package:momentum/services/reminder_planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _arb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _placeholders(String message) =>
    RegExp(r'\{(\w+)[,}]').allMatches(message).map((m) => m[1]!).toSet();

void main() {
  test('Hindi has every message English has, with the same placeholders', () {
    final en = _arb('app_en.arb');
    final hi = _arb('app_hi.arb');
    final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
    expect(hi.keys.where((k) => !k.startsWith('@')).toSet(), keys);
    for (final key in keys) {
      expect((hi[key] as String).trim(), isNotEmpty, reason: key);
      expect(_placeholders(hi[key] as String), _placeholders(en[key] as String),
          reason: key);
    }
  });

  test('the phone language is used when supported, otherwise English', () {
    expect(languageFor(const Locale('hi')), 'hi');
    expect(languageFor(const Locale('en')), 'en');
    expect(languageFor(const Locale('fr')), 'en');
  });

  test('with no choice made, the first of the phone\'s languages that the '
      'app speaks is used', () {
    const marathiThenHindi = [
      Locale('mr', 'IN'),
      Locale('hi', 'IN'),
      Locale('en', 'IN'),
    ];
    expect(languageFor(null, phoneLanguages: marathiThenHindi), 'hi');
    expect(
        languageFor(null,
            phoneLanguages: const [Locale('en', 'IN'), Locale('hi', 'IN')]),
        'en');
    expect(
        languageFor(null, phoneLanguages: const [Locale('fr'), Locale('de')]),
        'en');
    expect(languageFor(null, phoneLanguages: const []), 'en');
    // A choice made in Settings comes before the phone's list.
    expect(
        languageFor(const Locale('en'), phoneLanguages: marathiThenHindi), 'en');
  });

  testWidgets('reminders and the widget use the language the screens are in',
      (tester) async {
    // A phone set to Marathi, then Hindi, then English.
    const phone = [Locale('mr', 'IN'), Locale('hi', 'IN'), Locale('en', 'IN')];
    tester.platformDispatcher.localesTestValue = phone;
    tester.platformDispatcher.localeTestValue = phone.first;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    late String onScreen;
    await tester.pumpWidget(MaterialApp(
      // As in MomentumApp while the language follows the phone.
      locale: null,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(builder: (context) {
        onScreen = AppLocalizations.of(context).localeName;
        return const SizedBox();
      }),
    ));
    await tester.pump();

    expect(onScreen, 'hi');
    final language =
        languageFor(null, phoneLanguages: tester.platformDispatcher.locales);
    expect(language, onScreen);
    expect(reminderTextFor(language).quoteTitle,
        isNot(reminderTextFor('en').quoteTitle));
  });

  testWidgets('choosing Hindi translates the app and is remembered',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: MomentumApp()));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Language'), 200);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    expect(find.text('System default'), findsWidgets);
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();

    expect(find.text('सेटिंग्स'), findsOneWidget);
    expect(find.text('भाषा'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('appLanguage'), 'hi');

    // The back button's tooltip is translated too, so find it by type.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('होम'), findsOneWidget);
    expect(find.text('आदतें'), findsOneWidget);
    expect(find.text('AI चैट'), findsOneWidget);
  });

  testWidgets('a saved Hindi choice gives Hindi starter habits',
      (tester) async {
    SharedPreferences.setMockInitialValues({'appLanguage': 'hi'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(habitsProvider);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(container.read(habitsProvider).map((h) => h.title),
        ['सुबह का ध्यान', '20 पन्ने पढ़ना', 'व्यायाम या सैर']);
  });

  group('reminders in Hindi', () {
    final now = DateTime(2026, 12, 12, 7);
    const settings = ReminderSettings(quoteEnabled: true, habitEnabled: true);
    const habits = [
      Habit(id: '1', title: 'a', description: '', streak: 3,
          lastCompleted: '2026-12-11'),
      Habit(id: '2', title: 'b', description: ''),
    ];
    final plan = planReminders(
      settings: settings,
      now: now,
      habits: habits,
      quotes: defaultQuotes,
      days: 1,
      text: reminderTextFor('hi'),
    );

    test('the quote is sent in Hindi', () {
      final quote = quoteForDay(defaultQuotes, now);
      final reminder = plan.firstWhere((r) => r.kind == ReminderKind.quote);
      expect(reminder.title, 'आज की प्रेरणा');
      expect(reminder.body, '“${quote.textHi}” — ${quote.authorHi}');
    });

    test('the habit check-in is worded in Hindi', () {
      final reminder = plan.firstWhere((r) => r.kind == ReminderKind.habit);
      expect(reminder.title, 'आदतों की याद');
      expect(reminder.body,
          'आज 2 आदतें बाक़ी हैं — अपनी 3 दिन की स्ट्रीक बनाए रखिए');
    });

    test('English wording is unchanged', () {
      final english = reminderTextFor('en');
      expect(english.habitBody(2, 5), habitReminderBody(2, 5));
      expect(english.habitBody(1, 0), habitReminderBody(1, 0));
      expect(english.quoteTitle, quoteReminderTitle);
      expect(english.habitTitle, habitReminderTitle);
    });
  });

  group('home screen widget', () {
    final now = DateTime(2026, 12, 12, 9);
    const habits = [
      Habit(id: '1', title: 'a', description: '', streak: 4,
          completedToday: true, lastCompleted: '2026-12-12'),
      Habit(id: '2', title: 'b', description: '', streak: 9,
          completedToday: true, lastCompleted: '2026-12-10'),
      Habit(id: '3', title: 'c', description: ''),
    ];

    test('shows today, with stale ticks and broken streaks left out', () {
      final snapshot =
          buildWidgetSnapshot(habits: habits, now: now, languageCode: 'en');
      expect(snapshot.day, '2026-12-12');
      expect(snapshot.habitsLine, '1/3 habits today');
      expect(snapshot.habitsLineNewDay, '0/3 habits today');
      expect(snapshot.streakLine, 'Best streak: 4 days 🔥');
    });

    test('carries a quote for each of the coming days', () {
      final snapshot =
          buildWidgetSnapshot(habits: habits, now: now, languageCode: 'hi');
      expect(snapshot.quotes, hasLength(widgetQuoteDays));
      final today = quoteForDay(defaultQuotes, now);
      expect(snapshot.quotes['2026-12-12'],
          '“${today.textHi}” — ${today.authorHi}');
      expect(snapshot.quotes.keys.last, '2026-12-25');
      expect(snapshot.habitsLine, 'आज 1/3 आदतें');
    });
  });

  test('every message can be looked up in both languages', () {
    for (final code in supportedLanguageCodes) {
      expect(messagesFor(code).localeName, code);
    }
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode),
        supportedLanguageCodes);
  });
}
