import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/services/focus_notifications.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  Timer? _repaint;
  Timer? _atMidnight;
  late final AppLifecycleListener _lifecycle;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    // "Sessions today" is worked out when the screen is drawn, so draw it
    // again when the day may have changed: on return to the app, and at
    // midnight while it stays open.
    _lifecycle = AppLifecycleListener(onResume: _dayMayHaveChanged);
    _armMidnight();
  }

  void _dayMayHaveChanged() {
    if (!mounted) return;
    setState(() {});
    _armMidnight();
  }

  void _armMidnight() {
    _atMidnight?.cancel();
    final now = ref.read(focusClockProvider)();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    // A second late, so the new day has certainly begun.
    _atMidnight = Timer(
        tomorrow.difference(now) + const Duration(seconds: 1),
        _dayMayHaveChanged);
  }

  /// Redraws once a second, only while a session is counting down.
  void _syncRepaint(bool running) {
    if (running && _repaint == null) {
      _repaint = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running) {
      _repaint?.cancel();
      _repaint = null;
    }
  }

  Future<void> _start() async {
    // A second tap while the permission question is still open would start
    // the session before the answer, and so without its notification.
    if (_starting) return;
    _starting = true;
    try {
      final l10n = AppLocalizations.of(context);
      final notifier = ref.read(focusProvider.notifier);
      // The countdown shows as a notification; ask once, and carry on in
      // the app whatever the answer.
      final scheduler = ref.read(reminderSchedulerProvider);
      if (scheduler.isAvailable && !await scheduler.notificationsEnabled()) {
        await scheduler.requestPermission();
      }
      await notifier.start(FocusNotificationText(
        title: l10n.focusNotificationTitle,
        text: l10n.focusNotificationText,
        doneTitle: l10n.focusDoneTitle,
        doneText: l10n.focusDoneText,
      ));
    } finally {
      _starting = false;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _atMidnight?.cancel();
    _repaint?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Catches the timer up when the app comes back to the front.
    ref.watch(focusSyncProvider);
    final focus = ref.watch(focusProvider);
    final notifier = ref.read(focusProvider.notifier);
    final now = ref.watch(focusClockProvider)();
    _syncRepaint(focus.isRunning);

    final remaining = focus.remainingAt(now);
    // Round up, so the display reaches 00:00 only when the session is over.
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    final clock = '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
    final total = Duration(minutes: focus.minutes).inSeconds;
    final progress = focus.isRunning || focus.isPaused
        ? 1 - (seconds / total).clamp(0.0, 1.0)
        : 0.0;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final status = focus.justCompleted
        ? l10n.focusCompleteTitle
        : focus.isRunning
            ? l10n.focusRunning
            : focus.isPaused
                ? l10n.focusPaused
                : l10n.focusReady;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.focusTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SegmentedButton<int>(
                segments: [
                  for (final minutes in focusLengths)
                    ButtonSegment(
                        value: minutes, label: Text(l10n.focusMinutes(minutes))),
                ],
                selected: {focus.minutes},
                showSelectedIcon: false,
                onSelectionChanged: focus.isRunning || focus.isPaused
                    ? null
                    : (choice) => notifier.setMinutes(choice.first),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                    Center(
                      child: Text(
                        clock,
                        style: textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(status, style: textTheme.titleLarge),
              if (focus.justCompleted) ...[
                const SizedBox(height: 8),
                Text(l10n.focusCompleteBody, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 32),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (focus.isRunning)
                    FilledButton.icon(
                      onPressed: notifier.pause,
                      icon: const Icon(Icons.pause_rounded),
                      label: Text(l10n.focusPause),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(focus.isPaused
                          ? l10n.focusResume
                          : l10n.focusStart(focus.minutes)),
                    ),
                  if (focus.isRunning || focus.isPaused)
                    OutlinedButton.icon(
                      onPressed: notifier.reset,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.focusReset),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              Text(l10n.focusTodayCount(focus.completedOn(now)),
                  style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                l10n.focusFootnote,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
