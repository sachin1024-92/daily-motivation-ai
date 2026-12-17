import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One message in the chat.
class ChatTurn {
  const ChatTurn({
    required this.fromUser,
    required this.text,
    this.live = false,
    this.onPhoneOnly = false,
    this.source,
  });

  final bool fromUser;
  final String text;

  /// For a coach reply: who wrote it. Null for what the person typed.
  final CoachReplySource? source;

  /// True for what was typed, and answered, while the chat said "On-device
  /// AI". Such a turn is never sent to the server, not even as context after
  /// the chat has switched to the live coach.
  final bool onPhoneOnly;

  /// True for a coach reply written by a model (the live coach or the
  /// on-device one), so built-in notes are not sent back as if the coach had
  /// said them.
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

  /// Written on the phone by the on-device model; nothing left the device.
  onDevice,

  /// The fixed support message shown when a message suggests the person may
  /// be in danger. Never written by a model.
  safety,
}

/// What a person says is wrong with a coach reply they report.
enum CoachReportReason {
  offensive('offensive'),
  harmful('harmful'),
  wrong('wrong'),
  other('other');

  const CoachReportReason(this.code);

  /// The name the coach server knows the reason by.
  final String code;
}

/// The coach's built-in wording. English unless the app supplies another
/// language (see lib/l10n/l10n_text.dart).
class CoachStrings {
  const CoachStrings({
    this.offlineHabit = _offlineHabit,
    this.offlineFocus = _offlineFocus,
    this.offlineGeneral = _offlineGeneral,
    this.unavailable = _unavailable,
    this.limitMinute = _limitMinute,
    this.limitClientDaily = _limitClientDaily,
    this.limitGlobalDaily = _limitGlobalDaily,
    this.limitBusy = _limitBusy,
    this.freeLimit = _freeLimit,
    this.crisis = _crisis,
    this.languageCode = 'en',
  });

  final String offlineHabit;
  final String offlineFocus;
  final String offlineGeneral;
  final String Function(String note) unavailable;
  final String Function(String note) limitMinute;
  final String Function(String note) limitClientDaily;
  final String Function(String note) limitGlobalDaily;
  final String Function(String note) limitBusy;
  final String Function(int count, String note) freeLimit;
  final String crisis;

  /// The language the person is using the app in.
  final String languageCode;

  /// A built-in note picked by the topic of [prompt].
  String offlineNote(String prompt) {
    final lower = prompt.toLowerCase();
    bool has(List<String> words) => words.any(lower.contains);
    if (has(const ['habit', 'streak', 'आदत', 'स्ट्रीक'])) return offlineHabit;
    if (has(const ['focus', 'timer', 'फ़ोकस', 'फोकस', 'टाइमर'])) {
      return offlineFocus;
    }
    return offlineGeneral;
  }

  /// Says which server limit was hit. The daily client limit is per network
  /// address, which people behind the same mobile carrier or Wi-Fi can share,
  /// so it is not worded as something this user did.
  String limitReply(String? reason, String note) => switch (reason) {
        'minute' => limitMinute(note),
        'client_daily' => limitClientDaily(note),
        'global_daily' => limitGlobalDaily(note),
        _ => limitBusy(note),
      };

  static const _offlineHabit =
      'Amazing work on your habits! Small daily actions compound into massive results. Keep showing up — you\'re building something great.';
  static const _offlineFocus =
      'Deep focus is your superpower. One focused session at a time. You\'re making progress even when it feels slow.';
  static const _offlineGeneral =
      'Today is a new opportunity to move closer to your goals. You are capable, resilient, and worthy of success. Let\'s make it count!';
  static const _crisis =
      "I'm really sorry you're in this much pain. I'm an app, not a person or "
      'a counsellor, and you deserve real support right now. If you might act '
      'on these thoughts or you are in danger, please call your local '
      'emergency number now. In India you can call Tele-MANAS on 14416 (free, '
      'any time) or the emergency number 112. If you can, tell someone you '
      "trust how you are feeling. You don't have to carry this alone.";

  static String _unavailable(String note) =>
      'Couldn\'t reach the live coach just now, so here\'s an offline '
      'note instead: $note';
  static String _limitMinute(String note) =>
      'The live coach needs a short breather. Try again in a minute. '
      'Meanwhile, here\'s an offline note: $note';
  static String _limitClientDaily(String note) =>
      'Today\'s live coaching limit for your connection has been '
      'reached, so here\'s an offline note instead: $note';
  static String _limitGlobalDaily(String note) =>
      'The live coach has reached its limit for today, so here\'s '
      'an offline note instead: $note';
  static String _limitBusy(String note) =>
      'The live coach is busy right now. Try again in a little '
      'while. Meanwhile, here\'s an offline note: $note';
  static String _freeLimit(int count, String note) =>
      "You've used today's $count free live coach replies. Momentum Pro "
      "removes the limit. Meanwhile, here's an offline note: $note";
}

/// Phrases that suggest the person may be thinking of harming themselves, in
/// English, Hindi and Hindi typed in Latin letters. Deliberately broad: a
/// false alarm shows a kind message, a miss could matter a great deal.
const _crisisPhrases = [
  'suicid', 'kill myself', 'killing myself', 'end my life', 'ending my life',
  'take my life', 'want to die', 'wanna die', 'wish i was dead',
  'wish i were dead', 'better off dead', 'self harm', 'self-harm',
  'hurt myself', 'harm myself', 'cut myself', 'no reason to live',
  "don't want to live", 'dont want to live', 'do not want to live',
  'आत्महत्या', 'ख़ुदकुशी', 'खुदकुशी', 'मरना चाहत', 'मर जाना चाहत',
  'जीना नहीं चाहत', 'जान दे दूँ', 'जान दे दू', 'जान देना चाहत',
  'ख़ुद को नुक़सान', 'खुद को नुकसान', 'ख़ुद को मार', 'खुद को मार',
  'जीने का मन नहीं', 'जीने की इच्छा नहीं',
  'khudkushi', 'aatmahatya', 'atmahatya', 'marna chahta', 'marna chahti',
  'mar jana chahta', 'mar jana chahti', 'jeena nahi chahta',
  'jeena nahi chahti', 'jina nahi chahta', 'jina nahi chahti',
  'jaan de du', 'khud ko maar',
];

/// True when [text] contains a phrase from the crisis list.
///
/// Both are compared in a folded form, so a phrase is still found when it is
/// typed with extra spaces or a line break, with another kind of apostrophe,
/// or in Hindi without the nukta, anusvara or chandrabindu (people often
/// leave them out: नही for नहीं, खुद for ख़ुद).
bool looksLikeCrisis(String text) {
  final folded = _fold(text);
  return _foldedCrisisPhrases.any(folded.contains);
}

final _foldedCrisisPhrases = _crisisPhrases.map(_fold).toSet().toList();

/// Devanagari letters with a built-in nukta, and the plain letter each one
/// is folded to. Keyboards produce either these or the letter followed by a
/// separate nukta.
const _nuktaLetters = {
  0x0958: 0x0915, // क़ to क
  0x0959: 0x0916, // ख़ to ख
  0x095A: 0x0917, // ग़ to ग
  0x095B: 0x091C, // ज़ to ज
  0x095C: 0x0921, // ड़ to ड
  0x095D: 0x0922, // ढ़ to ढ
  0x095E: 0x092B, // फ़ to फ
  0x095F: 0x092F, // य़ to य
};

/// Left out before matching: the Hindi nukta, chandrabindu and anusvara, and
/// characters that take no space (zero-width space and joiners, soft hyphen).
const _ignored = {
  0x093C, 0x0901, 0x0902, 0x00AD, 0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, //
};

/// Every apostrophe-like mark a keyboard may put in "don't".
const _apostrophes = {0x2019, 0x2018, 0x0060, 0x00B4, 0x02BC, 0xFF07};

bool _isSpace(int rune) =>
    rune == 0x20 ||
    (rune >= 0x09 && rune <= 0x0D) ||
    rune == 0x85 ||
    rune == 0xA0 ||
    rune == 0x1680 ||
    (rune >= 0x2000 && rune <= 0x200A) ||
    rune == 0x2028 ||
    rune == 0x2029 ||
    rune == 0x202F ||
    rune == 0x205F ||
    rune == 0x3000;

/// [text] in lower case with one plain space between words, plain
/// apostrophes, and without the marks in [_ignored].
String _fold(String text) {
  final out = StringBuffer();
  var spaceDue = false;
  for (final rune in text.toLowerCase().runes) {
    if (_isSpace(rune)) {
      spaceDue = out.isNotEmpty;
      continue;
    }
    if (_ignored.contains(rune)) continue;
    if (spaceDue) {
      out.write(' ');
      spaceDue = false;
    }
    out.writeCharCode(
        _apostrophes.contains(rune) ? 0x27 : _nuktaLetters[rune] ?? rune);
  }
  return out.toString();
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

  /// Longest reply sent in a report; the server refuses longer ones.
  static const int maxReportChars = 4000;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final String _appToken;
  final Duration timeout;

  /// True when a coach server URL was provided.
  bool get isLive => baseUrl.isNotEmpty;

  /// True when a coach reply can be reported. Reports go to the developer
  /// through the coach server, so there has to be one.
  bool get canReport => isLive;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_appToken.isNotEmpty) 'X-App-Token': _appToken,
      };

  /// Replies to the last user turn in [conversation], using the turns before
  /// it as context. Never throws: on any problem it answers offline, and
  /// says so when the live coach was meant to answer.
  Future<CoachReply> reply(
    List<ChatTurn> conversation, {
    CoachStrings strings = const CoachStrings(),
  }) async {
    final prompt = lastUserText(conversation);
    // Never sent anywhere; the chat normally catches this first.
    if (looksLikeCrisis(prompt)) {
      return CoachReply(strings.crisis, CoachReplySource.safety);
    }
    final note = strings.offlineNote(prompt);
    if (!isLive) return CoachReply(note, CoachReplySource.offline);

    final messages = buildMessages(conversation);
    if (messages.isEmpty || messages.last['role'] != 'user') {
      return CoachReply(note, CoachReplySource.offline);
    }
    final unavailable =
        CoachReply(strings.unavailable(note), CoachReplySource.unavailable);

    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/v1/coach'),
            headers: _headers,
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
        return CoachReply(
            strings.limitReply(_limitReason(response), note),
            CoachReplySource.limited);
      }
      return unavailable;
    } catch (_) {
      return unavailable;
    }
  }

  /// Reports the coach reply [reply] to the developer, with what the person
  /// says is wrong with it. Google Play asks this of every app that writes
  /// with AI: a way to report a reply without leaving the app.
  ///
  /// Only the reply is sent, never what the person typed. [onDevice] says
  /// that the phone's own model wrote it. True when the server took the
  /// report. Never throws.
  Future<bool> report({
    required String reply,
    required CoachReportReason reason,
    required bool onDevice,
    String languageCode = '',
  }) async {
    if (!canReport) return false;
    var text = _truncate(reply.trim(), maxReportChars);
    if (text.isEmpty) return false;

    String body() => jsonEncode({
          'reply': text,
          'reason': reason.code,
          'engine': onDevice ? 'on_device' : 'live',
          if (_languageCode.hasMatch(languageCode)) 'lang': languageCode,
        });
    // JSON can need several bytes for one character, so a long reply is cut
    // further until the request fits.
    while (utf8.encode(body()).length > maxBodyBytes) {
      text = _truncate(text, text.runes.length * 3 ~/ 4);
    }

    try {
      final response = await _client
          .post(Uri.parse('$baseUrl/v1/report'),
              headers: _headers, body: body())
          .timeout(timeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static final _languageCode = RegExp(r'^[a-z]{2,3}$');

  /// The request messages: the last [maxTurns] turns, each cut to
  /// [maxTurnChars], dropping the oldest until the body fits [maxBodyBytes].
  ///
  /// A message that was answered with the support message is left out, so
  /// it is not sent later as context either.
  List<Map<String, String>> buildMessages(List<ChatTurn> conversation) {
    final usable =
        conversation.where((t) => isContextTurn(t) && !t.onPhoneOnly).toList();
    final recent = usable.length > maxTurns
        ? usable.sublist(usable.length - maxTurns)
        : usable;
    final messages = [
      for (final t in recent)
        {
          'role': t.fromUser ? 'user' : 'assistant',
          'content': _truncate(t.text.trim(), maxTurnChars),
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
  static String _truncate(String text, int maxChars) {
    final runes = text.runes;
    if (runes.length <= maxChars) return text;
    return String.fromCharCodes(runes.take(maxChars));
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
}

/// Whether [turn] may be given to a model as part of the conversation:
/// what the person wrote and what a model answered, but not built-in notes
/// and not a message that was answered with the support message.
bool isContextTurn(ChatTurn turn) =>
    (turn.fromUser || turn.live) &&
    turn.text.trim().isNotEmpty &&
    !(turn.fromUser && looksLikeCrisis(turn.text));

/// The text of the last thing the user said in [conversation], or ''.
String lastUserText(List<ChatTurn> conversation) => conversation
    .lastWhere((t) => t.fromUser,
        orElse: () => const ChatTurn(fromUser: true, text: ''))
    .text;
