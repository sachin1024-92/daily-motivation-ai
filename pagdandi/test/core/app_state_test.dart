import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/models.dart';

void main() {
  test('toggles notify and flip membership', () {
    final state = AppState(saved: <String>['t1'], following: <String>['p1']);
    var notified = 0;
    state.addListener(() => notified++);

    expect(state.isSaved('t1'), isTrue);
    state.toggleSaved('t1');
    expect(state.isSaved('t1'), isFalse);
    state.toggleSaved('t2');
    expect(state.savedTourIds, <String>{'t2'});

    state.toggleLike('a1');
    expect(state.isLiked('a1'), isTrue);
    state.toggleFollow('p1');
    expect(state.isFollowing('p1'), isFalse);
    expect(notified, 4);
  });

  test('setting a preference to its current value does not notify', () {
    final state = AppState();
    var notified = 0;
    state.addListener(() => notified++);
    state.themeMode = ThemeMode.system;
    state.units = UnitSystem.metric;
    state.tab = AppTab.home;
    expect(notified, 0);
    state.themeMode = ThemeMode.dark;
    state.units = UnitSystem.imperial;
    state.tab = AppTab.plan;
    state.sport = Sport.ride;
    expect(notified, 4);
  });

  test('comments are trimmed, ordered and ignore blanks', () {
    final state = AppState();
    final now = DateTime(2026, 12, 12, 9, 30);
    state.addComment('a1', 'me', '   ', now);
    expect(state.commentsOn('a1'), isEmpty);
    state.addComment('a1', 'me', '  Lovely light up there ', now);
    state.addComment('a1', 'me', 'Next time I am coming along', now);
    final comments = state.commentsOn('a1');
    expect(comments.map((Comment c) => c.text), <String>[
      'Lovely light up there',
      'Next time I am coming along',
    ]);
    expect(comments.first.id, isNot(comments.last.id));
    expect(state.commentsOn('other'), isEmpty);
  });

  test('notifications can be read one by one or all at once', () {
    final state = AppState(unreadNotices: <String>['n1', 'n2', 'n3']);
    expect(state.unreadCount, 3);
    state.markRead('n2');
    expect(state.isUnread('n2'), isFalse);
    expect(state.unreadCount, 2);
    state.markAllRead();
    expect(state.unreadCount, 0);
  });

  test('ids for planned routes and recorded outings never repeat', () {
    final state = AppState();
    expect(state.nextPlannedId(), isNot(state.nextPlannedId()));
    expect(state.nextRecordedId(), isNot(state.nextRecordedId()));
  });

  test('offline maps and recap flags', () {
    final state = AppState(downloaded: <String>['sahyadri']);
    expect(state.isDownloaded('sahyadri'), isTrue);
    state.setDownloaded('sahyadri', false);
    state.setDownloaded('satpura', true);
    expect(state.isDownloaded('sahyadri'), isFalse);
    expect(state.isDownloaded('satpura'), isTrue);

    expect(state.recapSeen, isFalse);
    state.markRecapSeen();
    expect(state.recapSeen, isTrue);
  });

  test('weekly goal is clamped and notifies only on change', () {
    final state = AppState();
    var notified = 0;
    state.addListener(() => notified++);
    expect(state.weeklyGoalMinutes, 300);
    state.weeklyGoalMinutes = 300;
    expect(notified, 0);
    state.weeklyGoalMinutes = 420;
    expect(state.weeklyGoalMinutes, 420);
    state.weeklyGoalMinutes = 5;
    expect(state.weeklyGoalMinutes, 60);
    state.weeklyGoalMinutes = 99999;
    expect(state.weeklyGoalMinutes, 1200);
    expect(notified, 3);
  });

  test('flags fall back until set', () {
    final state = AppState();
    expect(state.flag('voice'), isTrue);
    expect(state.flag('voice', fallback: false), isFalse);
    state.setFlag('voice', false);
    expect(state.flag('voice'), isFalse);
  });

  test('highlights can be saved and unsaved', () {
    final state = AppState(savedHighlights: <String>['h1']);
    expect(state.isHighlightSaved('h1'), isTrue);
    state.toggleHighlightSaved('h1');
    state.toggleHighlightSaved('h2');
    expect(state.savedHighlightIds, <String>{'h2'});
  });

  test('recent searches are deduplicated, newest first and capped', () {
    final state = AppState(recentSearches: <String>['Triund']);
    state.addRecentSearch('  ');
    state.addRecentSearch('Sinhagad');
    state.addRecentSearch('triund');
    expect(state.recentSearches, <String>['triund', 'Sinhagad']);
    for (var i = 0; i < 10; i++) {
      state.addRecentSearch('query $i');
    }
    expect(state.recentSearches.length, 6);
    expect(state.recentSearches.first, 'query 9');
    state.clearRecentSearches();
    expect(state.recentSearches, isEmpty);
  });

  test('restoreFrom puts the session back to a seed but keeps the theme', () {
    AppState seed() => AppState(
      liked: <String>['a1'],
      saved: <String>['t1'],
      following: <String>['kabir'],
      downloaded: <String>['sahyadri'],
      unreadNotices: <String>['n1'],
    );
    final state = seed()
      ..themeMode = ThemeMode.dark
      ..units = UnitSystem.imperial
      ..sport = Sport.ride
      ..weeklyGoalMinutes = 600
      ..tab = AppTab.plan
      ..toggleLike('a2')
      ..toggleSaved('t1')
      ..toggleFollow('meenal')
      ..setDownloaded('satpura', true)
      ..markAllRead()
      ..markRecapSeen()
      ..setFlag('voice', false)
      ..addRecentSearch('Triund')
      ..toggleHighlightSaved('h1')
      ..addComment('a1', 'tara', 'Nice one', DateTime(2026, 12, 12));
    state.nextPlannedId();
    state.nextRecordedId();

    var notified = 0;
    state.addListener(() => notified++);
    state.restoreFrom(seed());

    expect(notified, 1);
    expect(state.themeMode, ThemeMode.dark);
    expect(state.units, UnitSystem.metric);
    expect(state.sport, Sport.hike);
    expect(state.weeklyGoalMinutes, 300);
    expect(state.tab, AppTab.home);
    expect(state.isLiked('a1'), isTrue);
    expect(state.isLiked('a2'), isFalse);
    expect(state.isSaved('t1'), isTrue);
    expect(state.followingIds, <String>{'kabir'});
    expect(state.isDownloaded('satpura'), isFalse);
    expect(state.isDownloaded('sahyadri'), isTrue);
    expect(state.unreadCount, 1);
    expect(state.recapSeen, isFalse);
    expect(state.flag('voice'), isTrue);
    expect(state.recentSearches, isEmpty);
    expect(state.savedHighlightIds, isEmpty);
    expect(state.commentsOn('a1'), isEmpty);
    expect(state.nextPlannedId(), 'plan-1');
    expect(state.nextRecordedId(), 'rec-1');
  });
}
