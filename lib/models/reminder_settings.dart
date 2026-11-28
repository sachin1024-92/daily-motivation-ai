/// The user's choices for the two daily reminders. Both start switched off.
class ReminderSettings {
  final bool quoteEnabled;
  final int quoteHour;
  final int quoteMinute;
  final bool habitEnabled;
  final int habitHour;
  final int habitMinute;

  static const defaultQuoteHour = 8;
  static const defaultHabitHour = 20;

  const ReminderSettings({
    this.quoteEnabled = false,
    this.quoteHour = defaultQuoteHour,
    this.quoteMinute = 0,
    this.habitEnabled = false,
    this.habitHour = defaultHabitHour,
    this.habitMinute = 0,
  });

  bool get anyEnabled => quoteEnabled || habitEnabled;

  ReminderSettings copyWith({
    bool? quoteEnabled,
    int? quoteHour,
    int? quoteMinute,
    bool? habitEnabled,
    int? habitHour,
    int? habitMinute,
  }) {
    return ReminderSettings(
      quoteEnabled: quoteEnabled ?? this.quoteEnabled,
      quoteHour: quoteHour ?? this.quoteHour,
      quoteMinute: quoteMinute ?? this.quoteMinute,
      habitEnabled: habitEnabled ?? this.habitEnabled,
      habitHour: habitHour ?? this.habitHour,
      habitMinute: habitMinute ?? this.habitMinute,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.quoteEnabled == quoteEnabled &&
      other.quoteHour == quoteHour &&
      other.quoteMinute == quoteMinute &&
      other.habitEnabled == habitEnabled &&
      other.habitHour == habitHour &&
      other.habitMinute == habitMinute;

  @override
  int get hashCode => Object.hash(quoteEnabled, quoteHour, quoteMinute,
      habitEnabled, habitHour, habitMinute);

  @override
  String toString() => 'ReminderSettings(quote: $quoteEnabled '
      '$quoteHour:$quoteMinute, habit: $habitEnabled $habitHour:$habitMinute)';
}
