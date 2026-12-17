import 'dart:convert';

class Habit {
  final String id;
  final String title;
  final String description;
  final int streak;
  final bool completedToday;

  /// Day the habit was last completed, as `yyyy-MM-dd`. Null if never.
  final String? lastCompleted;

  const Habit({
    required this.id,
    required this.title,
    required this.description,
    this.streak = 0,
    this.completedToday = false,
    this.lastCompleted,
  });

  Habit copyWith({
    String? id,
    String? title,
    String? description,
    int? streak,
    bool? completedToday,
    String? lastCompleted,
    bool clearLastCompleted = false,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      streak: streak ?? this.streak,
      completedToday: completedToday ?? this.completedToday,
      lastCompleted:
          clearLastCompleted ? null : (lastCompleted ?? this.lastCompleted),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'streak': streak,
        'completedToday': completedToday,
        'lastCompleted': lastCompleted,
      };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'],
        title: json['title'],
        description: json['description'] ?? '',
        streak: json['streak'] ?? 0,
        completedToday: json['completedToday'] ?? false,
        lastCompleted: json['lastCompleted'],
      );

  /// Reads one saved habit, putting up with what can be repaired: an id
  /// saved as a number, a missing or wrongly typed detail. Null if [json]
  /// has no usable id and title, so the caller can leave it out.
  static Habit? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final title = json['title'];
    if ((id is! String && id is! num) || title is! String) return null;
    final description = json['description'];
    final streak = json['streak'];
    final lastCompleted = json['lastCompleted'];
    return Habit(
      id: '$id',
      title: title,
      description: description is String ? description : '',
      streak: streak is num && streak > 0 ? streak.toInt() : 0,
      completedToday: json['completedToday'] == true,
      lastCompleted: lastCompleted is String ? lastCompleted : null,
    );
  }
}

/// The habits in a saved list, and how many of its entries could not be
/// read. One damaged entry does not take the others with it. Null if [json]
/// is not a list at all.
({List<Habit> habits, int unreadable})? decodeSavedHabits(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (decoded is! List) return null;
  final habits = <Habit>[];
  for (final entry in decoded) {
    final habit = Habit.tryFromJson(entry);
    if (habit != null) habits.add(habit);
  }
  return (habits: habits, unreadable: decoded.length - habits.length);
}

/// `yyyy-MM-dd` key for a calendar day.
String dayKey(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

String _previousDayKey(DateTime date) =>
    dayKey(DateTime(date.year, date.month, date.day - 1));

String _nextDayKey(DateTime date) =>
    dayKey(DateTime(date.year, date.month, date.day + 1));

/// Brings a stored habit up to date for [today]:
/// yesterday's tick is cleared, and the streak resets if a day was missed.
/// Returns [habit] itself when nothing changes.
Habit rolloverHabit(Habit habit, DateTime today) {
  final last = habit.lastCompleted;
  if (last == null) {
    // Data saved before dates were tracked: keep the streak, start a new day.
    return habit.completedToday ? habit.copyWith(completedToday: false) : habit;
  }
  // Ticked today, or "tomorrow": the phone's date went back a day, as it
  // does after a flight west. No day was missed, so nothing changes.
  if (last == dayKey(today) || last == _nextDayKey(today)) return habit;
  if (last == _previousDayKey(today)) {
    return habit.completedToday ? habit.copyWith(completedToday: false) : habit;
  }
  if (!habit.completedToday && habit.streak == 0) return habit;
  return habit.copyWith(completedToday: false, streak: 0);
}

/// Ticks or unticks a habit for [today], keeping the streak consistent.
Habit toggleHabitFor(Habit habit, DateTime today) {
  if (!habit.completedToday) {
    return habit.copyWith(
      completedToday: true,
      streak: habit.streak + 1,
      lastCompleted: dayKey(today),
    );
  }
  final streak = habit.streak > 0 ? habit.streak - 1 : 0;
  if (streak == 0) {
    return habit.copyWith(
      completedToday: false,
      streak: 0,
      clearLastCompleted: true,
    );
  }
  return habit.copyWith(
    completedToday: false,
    streak: streak,
    lastCompleted: _previousDayKey(today),
  );
}
