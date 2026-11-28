import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daily_motivation_ai/providers/reminder_settings_provider.dart';
import 'package:daily_motivation_ai/providers/reminders_provider.dart';
import 'package:daily_motivation_ai/providers/theme_provider.dart';
import 'package:daily_motivation_ai/services/reminder_planner.dart';

const permissionDeniedMessage =
    'Notifications are blocked for Daily Motivation. To get reminders, allow '
    "them in your phone's Settings > Apps > Daily Motivation > Notifications.";
const remindersUnavailableMessage =
    "Reminders aren't available on this device.";

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // While the permission prompt is up, the switches ignore further taps.
  bool _askingPermission = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(reminderSettingsProvider);
    final themeMode = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Reminders'),
          SwitchListTile(
            secondary: const Icon(Icons.format_quote),
            title: const Text('Daily quote'),
            subtitle: const Text('A new quote to start each day'),
            value: settings.quoteEnabled,
            onChanged: _askingPermission
                ? null
                : (on) => _setEnabled(ReminderKind.quote, on),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Quote time'),
            trailing: Text(
                _formatTime(context, settings.quoteHour, settings.quoteMinute)),
            onTap: () => _pickTime(
                ReminderKind.quote, settings.quoteHour, settings.quoteMinute),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.checklist_rounded),
            title: const Text('Habit check-in'),
            subtitle: const Text('Only if some habits are still unticked'),
            value: settings.habitEnabled,
            onChanged: _askingPermission
                ? null
                : (on) => _setEnabled(ReminderKind.habit, on),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Check-in time'),
            trailing: Text(
                _formatTime(context, settings.habitHour, settings.habitMinute)),
            onTap: () => _pickTime(
                ReminderKind.habit, settings.habitHour, settings.habitMinute),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              'Reminders are set on this phone and may arrive a few minutes '
              'late to save battery.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(),
          const _SectionHeader('Appearance'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('Dark mode'),
            value: themeMode == ThemeMode.dark,
            onChanged: (_) => ref.read(themeProvider.notifier).toggleTheme(),
          ),
        ],
      ),
    );
  }

  String _formatTime(BuildContext context, int hour, int minute) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: hour, minute: minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  Future<void> _setEnabled(ReminderKind kind, bool enabled) async {
    final notifier = ref.read(reminderSettingsProvider.notifier);
    if (enabled) {
      final scheduler = ref.read(reminderSchedulerProvider);
      final messenger = ScaffoldMessenger.of(context);
      if (!scheduler.isAvailable) {
        _showMessage(messenger, remindersUnavailableMessage);
        return;
      }
      setState(() => _askingPermission = true);
      bool granted;
      try {
        granted = await scheduler.requestPermission();
      } catch (_) {
        granted = false;
      } finally {
        if (mounted) setState(() => _askingPermission = false);
      }
      if (!granted) {
        // Stay off, and say where the setting lives.
        _showMessage(messenger, permissionDeniedMessage);
        return;
      }
    }
    switch (kind) {
      case ReminderKind.quote:
        await notifier.setQuoteEnabled(enabled);
      case ReminderKind.habit:
        await notifier.setHabitEnabled(enabled);
    }
  }

  Future<void> _pickTime(ReminderKind kind, int hour, int minute) async {
    final notifier = ref.read(reminderSettingsProvider.notifier);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
      helpText: kind == ReminderKind.quote
          ? 'Daily quote time'
          : 'Habit check-in time',
    );
    if (picked == null) return;
    switch (kind) {
      case ReminderKind.quote:
        await notifier.setQuoteTime(picked.hour, picked.minute);
      case ReminderKind.habit:
        await notifier.setHabitTime(picked.hour, picked.minute);
    }
  }

  void _showMessage(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
      ));
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall
            ?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }
}
