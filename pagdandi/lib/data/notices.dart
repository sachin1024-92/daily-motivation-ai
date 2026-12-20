import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/core/nav.dart';

/// The user's notifications, newest first. The list on screen puts the
/// person's name in front of [Notice.text], so texts with a person start
/// with a verb. In the interface a like is a cheer.
final List<Notice> kNotices = List<Notice>.unmodifiable(<Notice>[
  Notice(
    id: 'n-recap-2026',
    kind: NoticeKind.recap,
    text: 'Your Safarnama 2026 is ready. Your year outdoors, told as a story.',
    at: DateTime(2026, 12, 12, 8, 0),
    route: Routes.recap,
  ),
  Notice(
    id: 'n-follow-sana',
    kind: NoticeKind.follow,
    text: 'started following you.',
    at: DateTime(2026, 12, 11, 21, 40),
    personId: 'sana',
    route: Routes.person('sana'),
  ),
  Notice(
    id: 'n-cheer-058-meenal',
    kind: NoticeKind.kudos,
    text: 'cheered your ride on the Khadakwasla lakeside spin.',
    at: DateTime(2026, 12, 9, 19, 20),
    personId: 'meenal',
    route: Routes.activity('a-tara-058'),
  ),
  Notice(
    id: 'n-comment-058-kabir',
    kind: NoticeKind.comment,
    text:
        'commented on your ride: “Same time Saturday? I will bring the good '
        'coffee this time.”',
    at: DateTime(2026, 12, 9, 8, 5),
    personId: 'kabir',
    route: Routes.activity('a-tara-058'),
  ),
  Notice(
    id: 'n-suggest-kedarkantha',
    kind: NoticeKind.suggestion,
    text:
        'is back from Kedarkantha. The winter trail is open, if you fancy it.',
    at: DateTime(2026, 12, 7, 18, 0),
    personId: 'arjun',
    route: Routes.tour('kedarkantha'),
  ),
  Notice(
    id: 'n-milestone-months',
    kind: NoticeKind.milestone,
    text: 'You have been out in every month of the year so far. Keep it going.',
    at: DateTime(2026, 12, 6, 18, 0),
    route: Routes.stats,
  ),
  Notice(
    id: 'n-comment-056-gauri',
    kind: NoticeKind.comment,
    text:
        'commented on your hike: “It does get steeper. I have measured it '
        'with my lungs.”',
    at: DateTime(2026, 12, 6, 13, 40),
    personId: 'gauri',
    route: Routes.activity('a-tara-056'),
  ),
  Notice(
    id: 'n-cheer-055-ananya',
    kind: NoticeKind.kudos,
    text: 'cheered your trail ride at Panshet.',
    at: DateTime(2026, 11, 29, 18, 30),
    personId: 'ananya',
    route: Routes.activity('a-tara-055'),
  ),
  Notice(
    id: 'n-follow-omkar',
    kind: NoticeKind.follow,
    text: 'started following you.',
    at: DateTime(2026, 11, 22, 20, 15),
    personId: 'omkar',
    route: Routes.person('omkar'),
  ),
  Notice(
    id: 'n-suggest-vikram',
    kind: NoticeKind.suggestion,
    text:
        'rides the Aravalli and the high passes. You might enjoy his '
        'outings.',
    at: DateTime(2026, 11, 20, 10, 0),
    personId: 'vikram',
    route: Routes.person('vikram'),
  ),
  Notice(
    id: 'n-cheer-054-lakshmi',
    kind: NoticeKind.kudos,
    text: 'cheered your ride on the tea road to Kotagiri.',
    at: DateTime(2026, 11, 15, 19, 0),
    personId: 'lakshmi',
    route: Routes.activity('a-tara-054'),
  ),
]);
