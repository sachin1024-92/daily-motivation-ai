import 'dart:convert';

/// Request limits for POST /v1/coach.
class CoachLimits {
  static const int maxBodyBytes = 16 * 1024;
  static const int maxMessages = 12;
  static const int maxMessageChars = 1000;
  static const int maxTotalChars = 6000;
  static const Set<String> roles = {'user', 'assistant'};
}

/// One chat turn sent by the app.
class ChatMessage {
  const ChatMessage(this.role, this.content);

  final String role;
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// A request body that failed validation. [message] is safe to return to the
/// client: it never echoes what the client sent.
class ValidationException implements Exception {
  ValidationException(this.message);

  final String message;

  @override
  String toString() => 'ValidationException: $message';
}

/// Parses and checks a coach request body.
///
/// Characters are counted as Unicode code points, so an emoji counts once.
List<ChatMessage> parseCoachRequest(List<int> bodyBytes) {
  if (bodyBytes.length > CoachLimits.maxBodyBytes) {
    throw ValidationException('request body is too large');
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(bodyBytes));
  } on FormatException {
    throw ValidationException('body must be valid UTF-8 JSON');
  }

  if (decoded is! Map<String, dynamic>) {
    throw ValidationException('body must be a JSON object');
  }
  for (final key in decoded.keys) {
    if (key != 'messages') {
      throw ValidationException('unexpected field in body');
    }
  }

  final raw = decoded['messages'];
  if (raw is! List) {
    throw ValidationException('"messages" must be an array');
  }
  if (raw.isEmpty || raw.length > CoachLimits.maxMessages) {
    throw ValidationException(
        '"messages" must hold 1 to ${CoachLimits.maxMessages} items');
  }

  final messages = <ChatMessage>[];
  var totalChars = 0;
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    if (item is! Map<String, dynamic>) {
      throw ValidationException('messages[$i] must be an object');
    }
    for (final key in item.keys) {
      if (key != 'role' && key != 'content') {
        throw ValidationException('messages[$i] has an unexpected field');
      }
    }

    final role = item['role'];
    if (role is! String || !CoachLimits.roles.contains(role)) {
      throw ValidationException(
          'messages[$i].role must be "user" or "assistant"');
    }

    final content = item['content'];
    if (content is! String) {
      throw ValidationException('messages[$i].content must be a string');
    }
    final text = content.trim();
    if (text.isEmpty) {
      throw ValidationException('messages[$i].content must not be empty');
    }
    final chars = text.runes.length;
    if (chars > CoachLimits.maxMessageChars) {
      throw ValidationException('messages[$i].content is longer than '
          '${CoachLimits.maxMessageChars} characters');
    }
    totalChars += chars;
    messages.add(ChatMessage(role, text));
  }

  if (totalChars > CoachLimits.maxTotalChars) {
    throw ValidationException('messages are longer than '
        '${CoachLimits.maxTotalChars} characters in total');
  }
  if (messages.last.role != 'user') {
    throw ValidationException('the last message must be from the user');
  }
  return messages;
}

/// Request limits for POST /v1/report.
class ReportLimits {
  /// A coach reply is asked to stay under 150 words. This leaves room for a
  /// model that did not keep to that.
  static const int maxReplyChars = 4000;
  static const Set<String> reasons = {'offensive', 'harmful', 'wrong', 'other'};
  static const Set<String> engines = {'live', 'on_device'};

  /// Reports are rare, so far fewer are taken than chat messages.
  static const int perMinute = 5;
  static const int dailyPerClient = 30;
  static const int dailyTotal = 1000;
}

/// A coach reply that a person reported from the app.
class CoachReport {
  const CoachReport({
    required this.reply,
    required this.reason,
    required this.engine,
    this.language,
  });

  /// The reply as the person saw it. Their own messages are never part of a
  /// report.
  final String reply;

  /// One of [ReportLimits.reasons].
  final String reason;

  /// Which model wrote the reply: one of [ReportLimits.engines].
  final String engine;

  /// The language the app was shown in, for example `en` or `hi`.
  final String? language;
}

final _languageCode = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$');

/// Parses and checks a report body.
///
/// Characters are counted as Unicode code points, so an emoji counts once.
CoachReport parseReportRequest(List<int> bodyBytes) {
  if (bodyBytes.length > CoachLimits.maxBodyBytes) {
    throw ValidationException('request body is too large');
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(bodyBytes));
  } on FormatException {
    throw ValidationException('body must be valid UTF-8 JSON');
  }

  if (decoded is! Map<String, dynamic>) {
    throw ValidationException('body must be a JSON object');
  }
  for (final key in decoded.keys) {
    if (key != 'reply' && key != 'reason' && key != 'engine' && key != 'lang') {
      throw ValidationException('unexpected field in body');
    }
  }

  final reply = decoded['reply'];
  if (reply is! String) {
    throw ValidationException('"reply" must be a string');
  }
  final text = reply.trim();
  if (text.isEmpty) {
    throw ValidationException('"reply" must not be empty');
  }
  if (text.runes.length > ReportLimits.maxReplyChars) {
    throw ValidationException(
        '"reply" is longer than ${ReportLimits.maxReplyChars} characters');
  }

  final reason = decoded['reason'];
  if (reason is! String || !ReportLimits.reasons.contains(reason)) {
    throw ValidationException(
        '"reason" must be "offensive", "harmful", "wrong" or "other"');
  }

  final engine = decoded['engine'];
  if (engine is! String || !ReportLimits.engines.contains(engine)) {
    throw ValidationException('"engine" must be "live" or "on_device"');
  }

  final language = decoded['lang'];
  if (language != null &&
      (language is! String || !_languageCode.hasMatch(language))) {
    throw ValidationException('"lang" must be a language code such as "en"');
  }

  return CoachReport(
    reply: text,
    reason: reason,
    engine: engine,
    language: language as String?,
  );
}
