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
