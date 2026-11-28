import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One message in the chat.
class ChatTurn {
  const ChatTurn({required this.fromUser, required this.text, this.live = false});

  final bool fromUser;
  final String text;

  /// True for a coach reply that came from the live coach, so offline notes
  /// are not sent back to the server as if the coach had said them.
  final bool live;
}

enum CoachReplySource {
  /// From the live coach.
  live,

  /// A built-in reply because no coach server is configured.
  offline,

  /// A built-in reply because the coach server could not be reached or did
  /// not answer properly. The text says so.
  unavailable,

  /// A built-in reply because a rate limit was hit. The text says which.
  limited,
}

class CoachReply {
  const CoachReply(this.text, this.source);

  final String text;
  final CoachReplySource source;

  bool get isLive => source == CoachReplySource.live;
}

/// Talks to the coach server (see server/README.md). The app never holds an
/// xAI key: only the server does.
class CoachService {
  CoachService({
    http.Client? client,
    String baseUrl = configuredUrl,
    String appToken = configuredAppToken,
    this.timeout = const Duration(seconds: 20),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        baseUrl = baseUrl.trim().replaceFirst(RegExp(r'/+$'), ''),
        _appToken = appToken.trim();

  // Supplied at build time, for example:
  //   flutter run --dart-define=COACH_API_URL=https://coach-xyz.a.run.app
  // Without it the app answers from built-in offline responses.
  static const String configuredUrl = String.fromEnvironment('COACH_API_URL');

  // Optional; must match APP_TOKEN on the server. It ships inside the APK, so
  // it only deters casual misuse; the server's rate limits do the real work.
  static const String configuredAppToken =
      String.fromEnvironment('COACH_APP_TOKEN');

  /// Most recent chat turns sent for context.
  static const int maxTurns = 6;

  /// Longest single message sent; the server refuses longer ones.
  static const int maxTurnChars = 1000;

  /// The server refuses bodies over 16 KB.
  static const int maxBodyBytes = 16 * 1024;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final String _appToken;
  final Duration timeout;

  /// True when a coach server URL was provided.
  bool get isLive => baseUrl.isNotEmpty;

  /// Replies to the last user turn in [conversation], using the turns before
  /// it as context. Never throws: on any problem it answers offline, and
  /// says so when the live coach was meant to answer.
  Future<CoachReply> reply(List<ChatTurn> conversation) async {
    final prompt = conversation.lastWhere((t) => t.fromUser,
        orElse: () => const ChatTurn(fromUser: true, text: '')).text;
    final note = _getSimulatedResponse(prompt);
    if (!isLive) return CoachReply(note, CoachReplySource.offline);

    final messages = buildMessages(conversation);
    if (messages.isEmpty || messages.last['role'] != 'user') {
      return CoachReply(note, CoachReplySource.offline);
    }
    final unavailable = CoachReply(
        'Couldn\'t reach the live coach just now, so here\'s an offline '
        'note instead: $note',
        CoachReplySource.unavailable);

    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/v1/coach'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (_appToken.isNotEmpty) 'X-App-Token': _appToken,
            },
            body: jsonEncode({'messages': messages}),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final text = data is Map ? data['reply'] : null;
        if (text is String && text.trim().isNotEmpty) {
          return CoachReply(text.trim(), CoachReplySource.live);
        }
        return unavailable;
      }
      if (response.statusCode == 429) {
        return CoachReply(_limitReply(_limitReason(response), note),
            CoachReplySource.limited);
      }
      return unavailable;
    } catch (_) {
      return unavailable;
    }
  }

  /// The request messages: the last [maxTurns] turns, each cut to
  /// [maxTurnChars], dropping the oldest until the body fits [maxBodyBytes].
  List<Map<String, String>> buildMessages(List<ChatTurn> conversation) {
    final usable = conversation
        .where((t) => (t.fromUser || t.live) && t.text.trim().isNotEmpty)
        .toList();
    final recent = usable.length > maxTurns
        ? usable.sublist(usable.length - maxTurns)
        : usable;
    final messages = [
      for (final t in recent)
        {
          'role': t.fromUser ? 'user' : 'assistant',
          'content': _truncate(t.text.trim()),
        }
    ];
    while (messages.length > 1 &&
        utf8.encode(jsonEncode({'messages': messages})).length >
            maxBodyBytes) {
      messages.removeAt(0);
    }
    return messages;
  }

  /// Frees the HTTP client if this service created it.
  void close() {
    if (_ownsClient) _client.close();
  }

  /// Cuts on whole code points so an emoji is never split in half.
  static String _truncate(String text) {
    final runes = text.runes;
    if (runes.length <= maxTurnChars) return text;
    return String.fromCharCodes(runes.take(maxTurnChars));
  }

  /// The `reason` the coach server puts in a 429 body, or null when there is
  /// none, for example when the hosting platform itself answered 429.
  static String? _limitReason(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final reason = data is Map ? data['reason'] : null;
      return reason is String ? reason : null;
    } catch (_) {
      return null;
    }
  }

  /// Says which limit was hit. The daily client limit is per network address,
  /// which people behind the same mobile carrier or Wi-Fi can share, so it is
  /// not worded as something this user did.
  static String _limitReply(String? reason, String note) {
    switch (reason) {
      case 'minute':
        return 'The live coach needs a short breather. Try again in a minute. '
            'Meanwhile, here\'s an offline note: $note';
      case 'client_daily':
        return 'Today\'s live coaching limit for your connection has been '
            'reached, so here\'s an offline note instead: $note';
      case 'global_daily':
        return 'The live coach has reached its limit for today, so here\'s '
            'an offline note instead: $note';
      default:
        return 'The live coach is busy right now. Try again in a little '
            'while. Meanwhile, here\'s an offline note: $note';
    }
  }

  String _getSimulatedResponse(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('habit') || lower.contains('streak')) {
      return 'Amazing work on your habits! Small daily actions compound into massive results. Keep showing up — you\'re building something great.';
    } else if (lower.contains('focus') || lower.contains('timer')) {
      return 'Deep focus is your superpower. One focused session at a time. You\'re making progress even when it feels slow.';
    } else {
      return 'Today is a new opportunity to move closer to your goals. You are capable, resilient, and worthy of success. Let\'s make it count!';
    }
  }
}
