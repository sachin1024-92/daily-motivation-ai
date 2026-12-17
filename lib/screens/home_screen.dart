import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/config/brand_colors.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/theme_provider.dart';
import 'package:momentum/screens/settings_screen.dart';
import 'package:momentum/services/reminder_planner.dart';
import 'package:momentum/services/share_service.dart';
import 'package:momentum/utils/greeting.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _quoteCardKey = GlobalKey();
  bool _sharing = false;
  late final AppLifecycleListener _lifecycle;
  Timer? _nextDayPart;

  @override
  void initState() {
    super.initState();
    // The greeting, the quote and "today" follow the clock, and this screen
    // can stay open for days. Look at the clock again when the app comes
    // back, and when the next part of the day begins.
    _lifecycle = AppLifecycleListener(onResume: _clockMoved);
    _armNextDayPart();
  }

  void _clockMoved() {
    if (!mounted) return;
    setState(() {});
    _armNextDayPart();
  }

  void _armNextDayPart() {
    _nextDayPart?.cancel();
    final now = ref.read(habitsClockProvider)();
    // A second late rather than a moment early: a timer that fired just
    // before the hour would find the greeting unchanged.
    _nextDayPart = Timer(
        nextDayPartStart(now).difference(now) + const Duration(seconds: 1),
        _clockMoved);
  }

  @override
  void dispose() {
    _nextDayPart?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// The quote card as a PNG, or null if it could not be drawn.
  Future<Uint8List?> _captureQuoteCard() async {
    try {
      final boundary = _quoteCardKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) return null;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Could not draw the quote card: $e');
      return null;
    }
  }

  Future<void> _shareQuote(Quote quote) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final l10n = AppLocalizations.of(context);
    final language = l10n.localeName;
    final messenger = ScaffoldMessenger.of(context);
    final text = l10n.shareQuoteText(quote.textFor(language),
        quote.authorFor(language), Brand.playStoreUrl);
    final png = await _captureQuoteCard();
    final shared =
        await ref.read(shareServiceProvider).share(text: text, png: png);
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!shared) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = l10n.localeName;
    // The clock the habits are dated against, so that "today" means one
    // thing on this screen.
    final now = ref.watch(habitsClockProvider)();
    // Same quote as today's reminder notification.
    final quote = quoteForDay(defaultQuotes, now);
    final habits = ref.watch(habitsProvider);
    final focus = ref.watch(focusProvider);
    final dark = showsDark(
        ref.watch(themeProvider), MediaQuery.platformBrightnessOf(context));

    final done = habits.where((h) => h.completedToday).length;
    final bestStreak = habits.fold(0, (m, h) => h.streak > m ? h.streak : m);
    final next = habits.where((h) => !h.completedToday).firstOrNull;
    final focusLine = habits.isEmpty
        ? l10n.homeNoHabits
        : next == null
            ? l10n.homeAllDone
            : l10n.homeNextHabit(next.title);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizedGreeting(l10n, now)),
        actions: [
          IconButton(
            icon: const Icon(Icons.dark_mode),
            tooltip: l10n.settingsDarkMode,
            // To the opposite of what is on screen now.
            onPressed: () =>
                ref.read(themeProvider.notifier).setDarkMode(!dark),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: l10n.settingsTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drawn inside its own boundary so it can be shared as a picture.
            RepaintBoundary(
              key: _quoteCardKey,
              // The page's colour behind the card's round corners. Without
              // it the corners of the shared picture are see-through, and
              // many apps show that as black.
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: QuoteCard(
                  label: l10n.quoteOfTheDay,
                  text: quote.textFor(language),
                  author: quote.authorFor(language),
                  source: language == 'hi' ? quote.sourceHi : quote.source,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _sharing ? null : () => _shareQuote(quote),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(l10n.shareQuote),
              ),
            ),
            const SizedBox(height: 8),
            Text(l10n.todaysFocus,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(
                  next == null && habits.isNotEmpty
                      ? Icons.check_circle
                      : Icons.flag_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(focusLine),
                subtitle: Text(l10n.homeFocusHint(focus.minutes)),
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.yourProgress,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    value: '$bestStreak 🔥',
                    label: l10n.statBestStreak,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    value: '$done/${habits.length}',
                    label: l10n.statHabitsToday,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    value: '${focus.completedOn(now)}',
                    label: l10n.statFocusToday,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The quote of the day, styled to stand on its own when shared as an image.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.label,
    required this.text,
    required this.author,
    this.source,
  });

  final String label;
  final String text;
  final String author;
  final String? source;

  @override
  Widget build(BuildContext context) {
    const onCard = Colors.white;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: brandGradient,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Plain white, like the rest: small print in a faded white falls
          // below the contrast the gradient was chosen for.
          Text(label.toUpperCase(),
              style: textTheme.labelMedium?.copyWith(color: onCard)),
          const SizedBox(height: 12),
          Text(
            text,
            style: textTheme.titleLarge?.copyWith(
                color: onCard, height: 1.4, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Text('— $author',
              style: textTheme.titleMedium?.copyWith(color: onCard)),
          if (source != null)
            Text(source!,
                style: textTheme.bodySmall?.copyWith(color: onCard)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Text(Brand.appName,
                style: textTheme.labelLarge?.copyWith(
                    color: onCard.withValues(alpha: 0.9),
                    letterSpacing: 1.2)),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          children: [
            FittedBox(
              child: Text(value,
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
