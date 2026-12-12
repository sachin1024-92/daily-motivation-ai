import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/providers/locale_provider.dart';

final habitsProvider = StateNotifierProvider<HabitsNotifier, List<Habit>>((ref) {
  return HabitsNotifier();
});

class HabitsNotifier extends StateNotifier<List<Habit>> {
  HabitsNotifier() : super([]) {
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final habitsJson = prefs.getString('habits');
    List<Habit>? saved;
    if (habitsJson != null) {
      // Saved data that cannot be read must not crash the app on every launch.
      try {
        final List decoded = jsonDecode(habitsJson);
        final today = DateTime.now();
        saved = decoded
            .map((e) => rolloverHabit(
                Habit.fromJson(Map<String, dynamic>.from(e as Map)), today))
            .toList();
      } catch (_) {
        saved = null;
      }
    }
    if (saved != null) {
      state = saved;
      await _saveHabits();
    } else {
      // Starter habits, in the language the app opens in.
      final l10n = messagesFor(languageFor(languageSettingFrom(prefs)));
      state = [
        Habit(
            id: '1',
            title: l10n.defaultHabit1Title,
            description: l10n.defaultHabit1Description),
        Habit(
            id: '2',
            title: l10n.defaultHabit2Title,
            description: l10n.defaultHabit2Description),
        Habit(
            id: '3',
            title: l10n.defaultHabit3Title,
            description: l10n.defaultHabit3Description),
      ];
      await _saveHabits();
    }
  }

  Future<void> _saveHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = state.map((h) => h.toJson()).toList();
    await prefs.setString('habits', jsonEncode(jsonList));
  }

  Future<void> toggleHabit(String id) async {
    final today = DateTime.now();
    state = [
      for (final habit in state)
        if (habit.id == id) toggleHabitFor(habit, today) else habit,
    ];
    await _saveHabits();
  }

  Future<void> removeHabit(String id) async {
    state = state.where((habit) => habit.id != id).toList();
    await _saveHabits();
  }

  Future<void> addHabit(String title, String description) async {
    final newHabit = Habit(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
    );
    state = [...state, newHabit];
    await _saveHabits();
  }
}
