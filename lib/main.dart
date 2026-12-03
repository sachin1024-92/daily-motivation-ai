import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/screens/home_screen.dart';
import 'package:momentum/screens/habits_screen.dart';
import 'package:momentum/screens/focus_screen.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/providers/theme_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/services/notification_reminder_scheduler.dart';
import 'package:momentum/services/reminder_scheduler.dart';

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

  runApp(
    ProviderScope(
      overrides: [reminderSchedulerProvider.overrideWithValue(scheduler)],
      child: const MomentumApp(),
    ),
  );
}

class MomentumApp extends ConsumerWidget {
  const MomentumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    // Keeps scheduled reminders in step with settings and habits.
    ref.watch(reminderSyncProvider);
    return MaterialApp(
      title: Brand.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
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

  final List<Widget> _screens = const [
    HomeScreen(),
    HabitsScreen(),
    FocusScreen(),
    AIChatScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = const [
    BottomNavigationBarItem(
      icon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.checklist_rounded),
      label: 'Habits',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.timer_rounded),
      label: 'Focus',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.chat_rounded),
      label: 'AI Chat',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: _navItems,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
