import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late HttpServer server;
  late Uri base;

  Future<void> serve(Handler handler) async {
    server = await shelf_io.serve(handler, InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
  }

  tearDown(() => server.close(force: true));

  test('answers a request in progress, and refuses new connections', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    await serve((_) async {
      started.complete();
      await release.future;
      return Response.ok('done');
    });

    final inProgress = http.get(base.resolve('/slow'));
    await started.future;

    var closed = false;
    final closing = closeGracefully(server).whenComplete(() => closed = true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(closed, isFalse, reason: 'waits for the request in progress');
    await expectLater(
        http.get(base.resolve('/new')), throwsA(isA<http.ClientException>()));

    release.complete();
    final res = await inProgress;
    expect(res.statusCode, 200);
    expect(res.body, 'done');
    expect(await closing, 0);
  });

  test('returns at once when nothing is in progress, idle keep-alive included',
      () async {
    await serve((_) => Response.ok('ok'));
    final client = http.Client();
    addTearDown(client.close);
    expect((await client.get(base.resolve('/'))).statusCode, 200);

    final watch = Stopwatch()..start();
    expect(await closeGracefully(server, grace: const Duration(seconds: 5)), 0);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('when the grace period runs out, a stuck upstream call becomes a 502',
      () async {
    // Stands in for xAI taking longer than the grace period. Closing the
    // real client makes pending calls fail the same way.
    final upstreamCall = Completer<http.Response>();
    final upstream = UpstreamRecorder((_) => upstreamCall.future);
    final app =
        CoachApp(config: testConfig(), client: upstream.client, log: (_) {});
    await serve(app.handler);

    final inProgress = http.post(base.resolve('/v1/coach'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(userSays('hi')));
    while (upstream.requests.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    var graceExpired = false;
    final cutOff = await closeGracefully(
      server,
      grace: const Duration(milliseconds: 200),
      onGraceExpired: () {
        graceExpired = true;
        upstreamCall.completeError(http.ClientException('client closed'));
      },
    );
    expect(graceExpired, isTrue);
    expect(cutOff, 0);

    final res = await inProgress;
    expect(res.statusCode, 502);
    expect(jsonDecode(res.body), {'error': 'coach unavailable'});
  });

  test('cuts off what is still open after the final grace period', () async {
    final started = Completer<void>();
    await serve((_) async {
      started.complete();
      await Completer<void>().future; // never answers
      return Response.ok('unreachable');
    });

    final inProgress = http.get(base.resolve('/stuck'));
    await started.future;

    final cutOff = await closeGracefully(
      server,
      grace: const Duration(milliseconds: 100),
      finalGrace: const Duration(milliseconds: 100),
    );
    expect(cutOff, 1);
    await expectLater(inProgress, throwsA(isA<http.ClientException>()));
  });
}
