import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/providers/app_info_provider.dart';
import 'package:momentum/providers/reminder_settings_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/providers/theme_provider.dart';
import 'package:momentum/services/reminder_planner.dart';

const permissionDeniedMessage =
    'Notifications are blocked for ${Brand.appName}. To get reminders, allow '
    "them in your phone's Settings > Apps > ${Brand.appName} > "
    'Notifications.';
const remindersUnavailableMessage =
    "Reminders aren't available on this device.";

/// Shown when no app on the phone could open a policy page.
String linkFailedMessage(String url) =>
    "Couldn't open a browser. The page is at $url";

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // While the permission prompt is up, the switches ignore further taps.
  bool _askingPermission = false;

  // Null until checked. Notifications can be blocked in system settings
  // after they were allowed, so this is checked again on every resume.
  bool? _notificationsEnabled;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _checkNotifications);
    _checkNotifications();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkNotifications() async {
    final scheduler = ref.read(reminderSchedulerProvider);
    if (!scheduler.isAvailable) return;
    bool enabled;
    try {
      enabled = await scheduler.notificationsEnabled();
    } catch (_) {
      // Not knowing is no reason to warn.
      enabled = true;
    }
    if (mounted) setState(() => _notificationsEnabled = enabled);
  }

  /// Why reminders that are switched on will not arrive, if they will not.
  String? _warning(ReminderSettings settings) {
    if (!settings.anyEnabled) return null;
    if (!ref.read(reminderSchedulerProvider).isAvailable) {
      return remindersUnavailableMessage;
    }
    if (_notificationsEnabled == false) return permissionDeniedMessage;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(reminderSettingsProvider);
    final themeMode = ref.watch(themeProvider);
    final version = ref.watch(appVersionProvider).valueOrNull;
    final warning = _warning(settings);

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
          if (warning != null) _Warning(warning),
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
          const Divider(),
          const _SectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text(Brand.appName),
            // Left out until known, and where the platform cannot tell.
            subtitle: version == null ? null : Text('Version $version'),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _openLink(Brand.privacyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of use'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _openLink(Brand.termsUrl),
          ),
        ],
      ),
    );
  }

  Future<void> _openLink(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    bool opened;
    try {
      opened = await ref.read(linkOpenerProvider)(Uri.parse(url));
    } catch (_) {
      opened = false;
    }
    if (!opened) _showMessage(messenger, linkFailedMessage(url));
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
      if (mounted) setState(() => _notificationsEnabled = granted);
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

/// Shown under the reminder switches while reminders are on but cannot
/// arrive.
class _Warning extends StatelessWidget {
  const _Warning(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return ListTile(
      leading: Icon(Icons.notifications_off_outlined, color: color),
      title: Text(message, style: TextStyle(color: color)),
    );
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
