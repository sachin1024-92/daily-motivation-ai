import 'dart:convert';
import 'dart:io';

import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shelf/shelf.dart';

/// Not a real key; long enough to look like one in logs if it ever leaked.
const testApiKey = 'test-api-key-0123456789-not-real';

/// A clock the test moves by hand.
class FakeClock {
  FakeClock([DateTime? start])
      : now = start ?? DateTime.utc(2026, 11, 28, 10, 0, 0);

  DateTime now;

  DateTime call() => now;

  void advance(Duration by) => now = now.add(by);
}

/// Stands in for the socket details shelf_io attaches to each request.
class FakeConnectionInfo implements HttpConnectionInfo {
  FakeConnectionInfo(String address)
      : remoteAddress = InternetAddress(address);

  @override
  final InternetAddress remoteAddress;

  @override
  int get remotePort => 54321;

  @override
  int get localPort => 8080;
}

/// Records what the server sent upstream and answers with [respond].
class UpstreamRecorder {
  UpstreamRecorder([this.respond]);

  Future<http.Response> Function(http.Request request)? respond;
  final List<http.Request> requests = [];

  late final MockClient client = MockClient((request) async {
    requests.add(request);
    final handler = respond;
    if (handler != null) return handler(request);
    return okReply('Keep going, you are doing great.');
  });

  Map<String, dynamic> get lastBody =>
      jsonDecode(requests.last.body) as Map<String, dynamic>;
}

http.Response okReply(String content) => http.Response(
      jsonEncode({
        'id': 'test',
        'object': 'chat.completion',
        'choices': [
          {
            'index': 0,
            'message': {'role': 'assistant', 'content': content},
            'finish_reason': 'stop',
          }
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

CoachConfig testConfig({
  String? appToken,
  int ratePerMinute = 10,
  int dailyPerClient = 100,
  int dailyTotal = 2000,
  int trustedProxyHops = 0,
  String? reasoningEffort = CoachConfig.defaultReasoningEffort,
}) =>
    CoachConfig(
      apiKey: testApiKey,
      appToken: appToken,
      ratePerMinute: ratePerMinute,
      dailyPerClient: dailyPerClient,
      dailyTotal: dailyTotal,
      trustedProxyHops: trustedProxyHops,
      reasoningEffort: reasoningEffort,
    );

/// Builds a request the way shelf_io would, including the socket address.
Request coachRequest({
  Object? json,
  String? rawBody,
  List<int>? bytes,
  String method = 'POST',
  String path = '/v1/coach',
  String contentType = 'application/json',
  Map<String, String> headers = const {},
  String socketAddress = '203.0.113.7',
}) {
  final Object? body = bytes ?? rawBody ?? (json == null ? null : jsonEncode(json));
  return Request(
    method,
    Uri.parse('http://localhost$path'),
    body: body,
    headers: {
      if (body != null) 'content-type': contentType,
      ...headers,
    },
    context: {'shelf.io.connection_info': FakeConnectionInfo(socketAddress)},
  );
}

Map<String, Object> userSays(String text) => {
      'messages': [
        {'role': 'user', 'content': text}
      ]
    };

Future<Map<String, dynamic>> jsonOf(Response response) async =>
    jsonDecode(await response.readAsString()) as Map<String, dynamic>;
