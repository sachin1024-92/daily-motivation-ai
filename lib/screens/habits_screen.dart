import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/services/share_service.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final habits = ref.watch(habitsProvider);
    final habitsNotifier = ref.read(habitsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsTitle)),
      body: habits.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l10n.habitsEmpty, textAlign: TextAlign.center),
              ),
            )
          : ListView.builder(
              // Room for the add button below the last habit.
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: habits.length,
              itemBuilder: (context, index) {
                final habit = habits[index];
                return Dismissible(
                  key: ValueKey(habit.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    color: Colors.red.shade400,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) =>
                      _remove(context, habitsNotifier, habit, index),
                  child: Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: ListTile(
                      leading: Checkbox(
                        value: habit.completedToday,
                        // Says which habit the box is for; a screen reader
                        // would otherwise read out just "tick box".
                        semanticLabel: habit.title,
                        onChanged: (_) => habitsNotifier.toggleHabit(habit.id),
                      ),
                      title: Text(habit.title),
                      subtitle: habit.description.isEmpty
                          ? null
                          : Text(habit.description),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Chip(
                            label: Text('${habit.streak} 🔥'),
                            backgroundColor: habit.streak > 0
                                ? Colors.orange.shade100
                                : null,
                            labelStyle: habit.streak > 0
                                ? const TextStyle(color: Colors.black87)
                                : null,
                          ),
                          // A streak worth showing off.
                          if (habit.streak >= 2)
                            IconButton(
                              icon: const Icon(Icons.share_rounded, size: 20),
                              tooltip: l10n.shareStreak,
                              onPressed: () => _shareStreak(context, ref, habit),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddHabitDialog(context, habitsNotifier),
        tooltip: l10n.newHabit,
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Removes the habit and offers to bring it back: a swipe is easy to
  /// make by accident, and a streak cannot be earned again.
  void _remove(BuildContext context, HabitsNotifier notifier, Habit habit,
      int index) {
    final l10n = AppLocalizations.of(context);
    notifier.removeHabit(habit.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.habitDeleted(habit.title)),
        duration: const Duration(seconds: 6),
        // Goes away by itself; left up, it would sit over the add button.
        persist: false,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => notifier.restoreHabit(habit, index),
        ),
      ));
  }

  Future<void> _shareStreak(
      BuildContext context, WidgetRef ref, Habit habit) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final shared = await ref.read(shareServiceProvider).share(
        text: l10n.shareStreakText(
            habit.streak, habit.title, Brand.playStoreUrl));
    if (!shared) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    }
  }

  void _showAddHabitDialog(BuildContext context, HabitsNotifier notifier) {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.newHabit),
        // With the keyboard open, on a small phone or with large text, the
        // fields do not all fit; they scroll and the buttons stay in reach.
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.habitTitleHint),
            ),
            TextField(
              controller: descController,
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  InputDecoration(labelText: l10n.habitDescriptionHint),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isNotEmpty) {
                notifier.addHabit(title, descController.text.trim());
                Navigator.pop(context);
              }
            },
            child: Text(l10n.add),
          ),
        ],
      ),
    );
  }
}
