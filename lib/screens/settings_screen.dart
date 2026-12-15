import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/providers/ads_provider.dart';
import 'package:momentum/providers/app_info_provider.dart';
import 'package:momentum/providers/locale_provider.dart';
import 'package:momentum/providers/on_device_ai_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/providers/reminder_settings_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/providers/theme_provider.dart';
import 'package:momentum/screens/pro_screen.dart';
import 'package:momentum/services/home_widget_bridge.dart';
import 'package:momentum/services/on_device_ai.dart';
import 'package:momentum/services/reminder_planner.dart';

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
  String? _warning(ReminderSettings settings, AppLocalizations l10n) {
    if (!settings.anyEnabled) return null;
    if (!ref.read(reminderSchedulerProvider).isAvailable) {
      return l10n.remindersUnavailable;
    }
    if (_notificationsEnabled == false) {
      return l10n.permissionDenied(Brand.appName);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(reminderSettingsProvider);
    final themeMode = ref.watch(themeProvider);
    final version = ref.watch(appVersionProvider).valueOrNull;
    final l10n = AppLocalizations.of(context);
    final warning = _warning(settings, l10n);
    final isPro = ref.watch(proProvider);
    final language = ref.watch(localeProvider)?.languageCode;
    final aiStatus = ref.watch(onDeviceAiStatusProvider);
    final widgetBridge = ref.watch(homeWidgetBridgeProvider);
    final adChoices =
        ref.watch(adPrivacyOptionsProvider).valueOrNull ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(Icons.workspace_premium_rounded,
                color: Theme.of(context).colorScheme.primary),
            title: const Text(Brand.proName),
            subtitle: Text(isPro ? l10n.proActive : l10n.proUpsell),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProScreen()),
            ),
          ),
          const Divider(),
          _SectionHeader(l10n.settingsReminders),
          SwitchListTile(
            secondary: const Icon(Icons.format_quote),
            title: Text(l10n.settingsDailyQuote),
            subtitle: Text(l10n.settingsDailyQuoteSubtitle),
            value: settings.quoteEnabled,
            onChanged: _askingPermission
                ? null
                : (on) => _setEnabled(ReminderKind.quote, on),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(l10n.settingsQuoteTime),
            trailing: Text(
                _formatTime(context, settings.quoteHour, settings.quoteMinute)),
            onTap: () => _pickTime(
                ReminderKind.quote, settings.quoteHour, settings.quoteMinute),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.checklist_rounded),
            title: Text(l10n.settingsHabitCheckIn),
            subtitle: Text(l10n.settingsHabitCheckInSubtitle),
            value: settings.habitEnabled,
            onChanged: _askingPermission
                ? null
                : (on) => _setEnabled(ReminderKind.habit, on),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(l10n.settingsCheckInTime),
            trailing: Text(
                _formatTime(context, settings.habitHour, settings.habitMinute)),
            onTap: () => _pickTime(
                ReminderKind.habit, settings.habitHour, settings.habitMinute),
          ),
          if (warning != null) _Warning(warning),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              l10n.settingsRemindersNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const Divider(),
          _SectionHeader(l10n.settingsAppearance),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: Text(l10n.settingsDarkMode),
            // On when the screen is dark, whether by choice or because
            // the phone is.
            value: showsDark(
                themeMode, MediaQuery.platformBrightnessOf(context)),
            onChanged: (dark) =>
                ref.read(themeProvider.notifier).setDarkMode(dark),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.settingsLanguage),
            trailing: Text(_languageName(language, l10n)),
            onTap: () => _pickLanguage(language),
          ),
          // Only on phones that have, or can download, an on-device model.
          if (aiStatus != OnDeviceAiStatus.unavailable)
            ListTile(
              leading: const Icon(Icons.smartphone_rounded),
              title: Text(l10n.settingsAi),
              subtitle: Text(switch (aiStatus) {
                OnDeviceAiStatus.available => l10n.aiStatusAvailable,
                OnDeviceAiStatus.downloadable => l10n.aiStatusDownloadable,
                OnDeviceAiStatus.downloading => l10n.aiStatusDownloading,
                OnDeviceAiStatus.unavailable => l10n.aiStatusUnavailable,
              }),
              trailing: aiStatus == OnDeviceAiStatus.downloading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: aiStatus == OnDeviceAiStatus.downloadable
                  ? _downloadAiModel
                  : null,
            ),
          if (widgetBridge.isSupported)
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: Text(l10n.settingsWidget),
              subtitle: Text(l10n.settingsWidgetSubtitle),
              onTap: _addWidget,
            ),
          const Divider(),
          _SectionHeader(l10n.settingsAbout),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text(Brand.appName),
            // Left out until known, and where the platform cannot tell.
            subtitle:
                version == null ? null : Text(l10n.settingsVersion(version)),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.settingsPrivacy),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _openLink(Brand.privacyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l10n.settingsTerms),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _openLink(Brand.termsUrl),
          ),
          // Where the law gives people a say over ad personalisation.
          if (adChoices)
            ListTile(
              leading: const Icon(Icons.ads_click),
              title: Text(l10n.settingsPrivacyChoices),
              onTap: () => ref.read(adsServiceProvider).showPrivacyOptions(),
            ),
        ],
      ),
    );
  }

  String _languageName(String? code, AppLocalizations l10n) => switch (code) {
        'en' => 'English',
        'hi' => 'हिन्दी',
        _ => l10n.languageSystem,
      };

  Future<void> _pickLanguage(String? current) async {
    final l10n = AppLocalizations.of(context);
    // '' stands for "follow the phone"; null means the dialog was dismissed.
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsLanguage),
        children: [
          for (final code in [null, ...supportedLanguageCodes])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, code ?? ''),
              child: Row(
                children: [
                  Icon(code == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked),
                  const SizedBox(width: 16),
                  Text(_languageName(code, l10n)),
                ],
              ),
            ),
        ],
      ),
    );
    if (choice == null) return;
    await ref
        .read(localeProvider.notifier)
        .setLanguage(choice.isEmpty ? null : choice);
  }

  Future<void> _downloadAiModel() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(onDeviceAiStatusProvider.notifier).download();
    if (!ok) _showMessage(messenger, l10n.aiDownloadFailed);
  }

  Future<void> _addWidget() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final asked = await ref.read(homeWidgetBridgeProvider).requestPin();
    if (!asked) _showMessage(messenger, l10n.widgetPinUnsupported);
  }

  Future<void> _openLink(String url) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    bool opened;
    try {
      opened = await ref.read(linkOpenerProvider)(Uri.parse(url));
    } catch (_) {
      opened = false;
    }
    if (!opened) _showMessage(messenger, l10n.linkFailed(url));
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
      final l10n = AppLocalizations.of(context);
      final scheduler = ref.read(reminderSchedulerProvider);
      final messenger = ScaffoldMessenger.of(context);
      if (!scheduler.isAvailable) {
        _showMessage(messenger, l10n.remindersUnavailable);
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
        _showMessage(messenger, l10n.permissionDenied(Brand.appName));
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
    final l10n = AppLocalizations.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
      helpText: kind == ReminderKind.quote
          ? l10n.settingsQuoteTimePicker
          : l10n.settingsCheckInTimePicker,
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
