import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'system_prompt.dart';
import 'validation.dart';

/// The upstream call failed. [kind] is a short code that is safe to log (an
/// HTTP status, `timeout`, `network` or `bad_response`); it never contains
/// the upstream body.
class UpstreamException implements Exception {
  UpstreamException(this.kind);

  final String kind;

  @override
  String toString() => 'UpstreamException: $kind';
}

/// Calls xAI's chat completions API with the server's own system prompt.
class XaiChat {
  XaiChat({
    required http.Client client,
    required String apiKey,
    required this.model,
    this.reasoningEffort,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 20),
  })  : _client = client,
        _apiKey = apiKey,
        endpoint = endpoint ?? defaultEndpoint;

  static final Uri defaultEndpoint =
      Uri.parse('https://api.x.ai/v1/chat/completions');

  /// Upper bound on the visible reply; the prompt asks for under 150 words.
  static const int maxCompletionTokens = 250;
  static const double temperature = 0.7;

  final http.Client _client;
  final String _apiKey;
  final String model;
  final String? reasoningEffort;
  final Uri endpoint;
  final Duration timeout;

  /// Builds the upstream request body. The system prompt always comes first.
  Map<String, Object> buildBody(List<ChatMessage> messages) => {
        'model': model,
        'messages': [
          {'role': 'system', 'content': coachSystemPrompt},
          for (final m in messages) m.toJson(),
        ],
        // max_tokens is deprecated upstream in favour of this name.
        'max_completion_tokens': maxCompletionTokens,
        'temperature': temperature,
        if (reasoningEffort != null) 'reasoning_effort': reasoningEffort!,
        'stream': false,
      };

  /// Returns the coach's reply, or throws [UpstreamException].
  Future<String> reply(List<ChatMessage> messages) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            endpoint,
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(buildBody(messages)),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw UpstreamException('timeout');
    } catch (_) {
      throw UpstreamException('network');
    }

    if (response.statusCode != 200) {
      throw UpstreamException('${response.statusCode}');
    }

    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['choices'][0]['message']['content'];
      if (content is String && content.trim().isNotEmpty) {
        return content.trim();
      }
    } catch (_) {
      // Fall through: the body was not the shape we expect.
    }
    throw UpstreamException('bad_response');
  }
}
