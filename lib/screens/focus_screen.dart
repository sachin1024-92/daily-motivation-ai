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

class _FocusScreenState extends ConsumerState<FocusScreen>
    with WidgetsBindingObserver {
  Timer? _repaint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Timers may not fire in the background; catch up on return.
    if (state == AppLifecycleState.resumed) {
      ref.read(focusProvider.notifier).resync();
    }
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
    final l10n = AppLocalizations.of(context);
    // The countdown shows as a notification; ask once, and carry on in the
    // app whatever the answer.
    final scheduler = ref.read(reminderSchedulerProvider);
    if (scheduler.isAvailable && !await scheduler.notificationsEnabled()) {
      await scheduler.requestPermission();
    }
    await ref.read(focusProvider.notifier).start(FocusNotificationText(
          title: l10n.focusNotificationTitle,
          text: l10n.focusNotificationText,
          shortText: l10n.focusNotificationShort,
          doneTitle: l10n.focusDoneTitle,
          doneText: l10n.focusDoneText,
        ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _repaint?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
