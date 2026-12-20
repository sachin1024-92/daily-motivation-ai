import 'package:flutter/material.dart';

import 'models.dart';

/// Everything the user can change while the app is open. It lives in memory
/// only: there is no account and nothing is written to disk, so a restart
/// puts the demo back to its starting point.
class AppState extends ChangeNotifier {
  AppState({
    Iterable<String> liked = const <String>[],
    Iterable<String> saved = const <String>[],
    Iterable<String> following = const <String>[],
    Iterable<String> downloaded = const <String>[],
    Iterable<String> unreadNotices = const <String>[],
    Iterable<String> savedHighlights = const <String>[],
    Iterable<String> recentSearches = const <String>[],
  }) : _liked = <String>{...liked},
       _saved = <String>{...saved},
       _following = <String>{...following},
       _downloaded = <String>{...downloaded},
       _unread = <String>{...unreadNotices},
       _savedHighlights = <String>{...savedHighlights},
       _recentSearches = <String>[...recentSearches];

  // Navigation.

  AppTab _tab = AppTab.home;

  /// The tab the shell is showing. Set it to switch tabs from anywhere.
  AppTab get tab => _tab;
  set tab(AppTab value) {
    if (value == _tab) return;
    _tab = value;
    notifyListeners();
  }

  // Preferences.

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode value) {
    if (value == _themeMode) return;
    _themeMode = value;
    notifyListeners();
  }

  UnitSystem _units = UnitSystem.metric;
  UnitSystem get units => _units;
  set units(UnitSystem value) {
    if (value == _units) return;
    _units = value;
    notifyListeners();
  }

  /// The sport preselected in Explore, Plan and Record.
  Sport _sport = Sport.hike;
  Sport get sport => _sport;
  set sport(Sport value) {
    if (value == _sport) return;
    _sport = value;
    notifyListeners();
  }

  /// Time the user wants to spend outdoors each week, in minutes.
  int _weeklyGoalMinutes = 300;
  int get weeklyGoalMinutes => _weeklyGoalMinutes;
  set weeklyGoalMinutes(int value) {
    final clamped = value.clamp(60, 1200);
    if (clamped == _weeklyGoalMinutes) return;
    _weeklyGoalMinutes = clamped;
    notifyListeners();
  }

  /// On/off preferences that nothing else depends on (notification
  /// switches, voice prompts and the like), by key. Unset keys read as
  /// [fallback].
  final Map<String, bool> _flags = <String, bool>{};
  bool flag(String key, {bool fallback = true}) => _flags[key] ?? fallback;

  void setFlag(String key, bool value) {
    if (_flags[key] == value) return;
    _flags[key] = value;
    notifyListeners();
  }

  // Kudos on activities.

  final Set<String> _liked;
  bool isLiked(String activityId) => _liked.contains(activityId);

  void toggleLike(String activityId) {
    if (!_liked.remove(activityId)) _liked.add(activityId);
    notifyListeners();
  }

  // Saved tours (bookmarks).

  final Set<String> _saved;
  Set<String> get savedTourIds => Set<String>.unmodifiable(_saved);
  bool isSaved(String tourId) => _saved.contains(tourId);

  void toggleSaved(String tourId) {
    if (!_saved.remove(tourId)) _saved.add(tourId);
    notifyListeners();
  }

  // Saved highlights.

  final Set<String> _savedHighlights;
  Set<String> get savedHighlightIds =>
      Set<String>.unmodifiable(_savedHighlights);
  bool isHighlightSaved(String highlightId) =>
      _savedHighlights.contains(highlightId);

  void toggleHighlightSaved(String highlightId) {
    if (!_savedHighlights.remove(highlightId)) {
      _savedHighlights.add(highlightId);
    }
    notifyListeners();
  }

  // People the user follows.

  final Set<String> _following;
  Set<String> get followingIds => Set<String>.unmodifiable(_following);
  bool isFollowing(String personId) => _following.contains(personId);

  void toggleFollow(String personId) {
    if (!_following.remove(personId)) _following.add(personId);
    notifyListeners();
  }

  // Routes built in the planner this session, newest first.

  final List<Tour> _planned = <Tour>[];
  List<Tour> get plannedTours => List<Tour>.unmodifiable(_planned);

  Tour? plannedTour(String id) {
    for (final tour in _planned) {
      if (tour.id == id) return tour;
    }
    return null;
  }

  /// An id no other planned route has used.
  String nextPlannedId() => 'plan-${++_plannedSerial}';
  int _plannedSerial = 0;

  void addPlanned(Tour tour) {
    _planned.insert(0, tour);
    notifyListeners();
  }

  void removePlanned(String tourId) {
    _planned.removeWhere((tour) => tour.id == tourId);
    _saved.remove(tourId);
    notifyListeners();
  }

  // Outings recorded this session, newest first.

  final List<Activity> _recorded = <Activity>[];
  List<Activity> get recordedActivities =>
      List<Activity>.unmodifiable(_recorded);

  Activity? recordedActivity(String id) {
    for (final activity in _recorded) {
      if (activity.id == id) return activity;
    }
    return null;
  }

  /// An id no other recorded outing has used.
  String nextRecordedId() => 'rec-${++_recordedSerial}';
  int _recordedSerial = 0;

  void addRecorded(Activity activity) {
    _recorded.insert(0, activity);
    notifyListeners();
  }

  void removeRecorded(String activityId) {
    _recorded.removeWhere((activity) => activity.id == activityId);
    notifyListeners();
  }

  // Comments the user wrote this session, per activity, oldest first.

  final Map<String, List<Comment>> _comments = <String, List<Comment>>{};
  List<Comment> commentsOn(String activityId) =>
      List<Comment>.unmodifiable(_comments[activityId] ?? const <Comment>[]);
  int _commentSerial = 0;

  /// Adds a comment by [personId] (the user) on an activity.
  void addComment(String activityId, String personId, String text, DateTime at) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _comments
        .putIfAbsent(activityId, () => <Comment>[])
        .add(
          Comment(
            id: 'my-comment-${++_commentSerial}',
            personId: personId,
            text: trimmed,
            at: at,
          ),
        );
    notifyListeners();
  }

  // Offline maps.

  final Set<String> _downloaded;
  bool isDownloaded(String regionId) => _downloaded.contains(regionId);

  void setDownloaded(String regionId, bool value) {
    final changed = value
        ? _downloaded.add(regionId)
        : _downloaded.remove(regionId);
    if (changed) notifyListeners();
  }

  // Notifications.

  final Set<String> _unread;
  int get unreadCount => _unread.length;
  bool isUnread(String noticeId) => _unread.contains(noticeId);

  void markRead(String noticeId) {
    if (_unread.remove(noticeId)) notifyListeners();
  }

  void markAllRead() {
    if (_unread.isEmpty) return;
    _unread.clear();
    notifyListeners();
  }

  // The year recap.

  bool _recapSeen = false;

  /// Whether the user has opened Safarnama at least once this session.
  bool get recapSeen => _recapSeen;

  void markRecapSeen() {
    if (_recapSeen) return;
    _recapSeen = true;
    notifyListeners();
  }

  // Search history, most recent first.

  static const int _maxRecentSearches = 6;
  final List<String> _recentSearches;
  List<String> get recentSearches => List<String>.unmodifiable(_recentSearches);

  void addRecentSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _recentSearches.removeWhere(
      (String entry) => entry.toLowerCase() == trimmed.toLowerCase(),
    );
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > _maxRecentSearches) {
      _recentSearches.removeRange(_maxRecentSearches, _recentSearches.length);
    }
    notifyListeners();
  }

  void clearRecentSearches() {
    if (_recentSearches.isEmpty) return;
    _recentSearches.clear();
    notifyListeners();
  }

  // Starting over.

  /// Puts everything back to the way [seed] has it, as if the app had just
  /// been restarted. The look of the app (theme) is kept, because switching
  /// it under the user's finger would be a surprise.
  void restoreFrom(AppState seed) {
    _tab = seed._tab;
    _units = seed._units;
    _sport = seed._sport;
    _weeklyGoalMinutes = seed._weeklyGoalMinutes;
    _flags
      ..clear()
      ..addAll(seed._flags);
    _replace(_liked, seed._liked);
    _replace(_saved, seed._saved);
    _replace(_savedHighlights, seed._savedHighlights);
    _replace(_following, seed._following);
    _replace(_downloaded, seed._downloaded);
    _replace(_unread, seed._unread);
    _planned
      ..clear()
      ..addAll(seed._planned);
    _plannedSerial = seed._plannedSerial;
    _recorded
      ..clear()
      ..addAll(seed._recorded);
    _recordedSerial = seed._recordedSerial;
    _comments.clear();
    seed._comments.forEach((String id, List<Comment> list) {
      _comments[id] = List<Comment>.of(list);
    });
    _commentSerial = seed._commentSerial;
    _recapSeen = seed._recapSeen;
    _recentSearches
      ..clear()
      ..addAll(seed._recentSearches);
    notifyListeners();
  }

  static void _replace(Set<String> target, Set<String> source) {
    target
      ..clear()
      ..addAll(source);
  }
}

/// Makes the [AppState] available to the widget tree and rebuilds dependants
/// when it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// The state, subscribing [context] to changes.
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!.notifier!;
  }

  /// The state without subscribing, for use in callbacks.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!.notifier!;
  }
}
