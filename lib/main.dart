import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/config/brand_colors.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_delegates.dart';
import 'package:momentum/providers/ads_provider.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/locale_provider.dart';
import 'package:momentum/providers/on_device_ai_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/screens/home_screen.dart';
import 'package:momentum/screens/habits_screen.dart';
import 'package:momentum/screens/focus_screen.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/providers/theme_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/services/ads_service.dart';
import 'package:momentum/services/focus_notifications.dart';
import 'package:momentum/services/home_widget_bridge.dart';
import 'package:momentum/services/notification_reminder_scheduler.dart';
import 'package:momentum/services/on_device_ai.dart';
import 'package:momentum/services/pro_store.dart';
import 'package:momentum/services/reminder_scheduler.dart';
import 'package:momentum/widgets/banner_slot.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Reminders are optional: if notifications cannot start here, the app
  // still runs and the reminder switches say they are unavailable.
  ReminderScheduler scheduler = const NoopReminderScheduler();
  try {
    scheduler = await NotificationReminderScheduler.create()
        .timeout(const Duration(seconds: 5));
  } catch (e) {
    debugPrint('Reminders unavailable: $e');
  }

  // Purchases, ads, the on-device model, the timer notification and the
  // home screen widget exist on Android only; elsewhere the app runs
  // without them.
  final onAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  runApp(
    ProviderScope(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        if (onAndroid) ...[
          proStoreProvider.overrideWith((ref) {
            final store = PlayProStore();
            ref.onDispose(store.dispose);
            return store;
          }),
          adsServiceProvider.overrideWithValue(AdMobAdsService()),
          onDeviceAiProvider.overrideWithValue(const ChannelOnDeviceAi()),
          focusNotificationsProvider
              .overrideWithValue(const ChannelFocusNotifications()),
          homeWidgetBridgeProvider
              .overrideWithValue(const AndroidHomeWidgetBridge()),
        ],
      ],
      child: const MomentumApp(),
    ),
  );
}

class MomentumApp extends ConsumerWidget {
  const MomentumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    // Starts a new day for the habits at midnight and on return to the app.
    ref.watch(habitsDaySyncProvider);
    // Catches the focus timer up on return to the app, on any tab.
    ref.watch(focusSyncProvider);
    // Asks Google Play about Momentum Pro again on return to the app.
    ref.watch(proSyncProvider);
    // Keeps scheduled reminders in step with settings and habits.
    ref.watch(reminderSyncProvider);
    // Keeps the home screen widget in step with habits.
    ref.watch(homeWidgetSyncProvider);
    return MaterialApp(
      title: Brand.appName,
      // Null follows the phone's language.
      locale: ref.watch(localeProvider),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: brandSeed),
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandSeed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: themeMode,
      home: const MainNavigation(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  /// The tabs opened so far. A tab is built when it is first opened and
  /// then kept, so going to another tab and back does not lose a chat, a
  /// half-typed message or a reply that was still on its way.
  final _opened = <int>{0};

  final List<Widget> _screens = const [
    HomeScreen(),
    HabitsScreen(),
    FocusScreen(),
    AIChatScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              sizing: StackFit.expand,
              children: [
                for (var i = 0; i < _screens.length; i++)
                  _opened.contains(i) ? _screens[i] : const SizedBox.shrink(),
              ],
            ),
          ),
          // Ads stay off the timer and the chat, where they would distract
          // or sit next to the send button.
          if (_currentIndex < 2) const BannerSlot(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() {
          _currentIndex = index;
          _opened.add(index);
        }),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_rounded),
            label: l10n.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.checklist_rounded),
            label: l10n.navHabits,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.timer_rounded),
            label: l10n.navFocus,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_rounded),
            label: l10n.navChat,
          ),
        ],
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
