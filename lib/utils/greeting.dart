/// The Home screen greeting for the local time [now]: "Good morning" before
/// noon, "Good afternoon" before 17:00, and "Good evening" after that.
String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}
