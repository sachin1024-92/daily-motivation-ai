@Timeout(Duration(seconds: 90))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';

import 'helpers.dart';

/// Tests over a real socket, and of the server binary itself.
void main() {
  group('over a real socket', () {
    late HttpServer server;
    late UpstreamRecorder upstream;
    late Uri base;

    setUp(() async {
      upstream = UpstreamRecorder();
      final app = CoachApp(
        config: testConfig(ratePerMinute: 2),
        client: upstream.client,
        log: (_) {},
      );
      server = await shelf_io.serve(
          app.handler, InternetAddress.loopbackIPv4, 0,
          poweredByHeader: null);
      base = Uri.parse('http://127.0.0.1:${server.port}');
    });

    tearDown(() => server.close(force: true));

    test('posts a chat and limits by socket address, ignoring X-Forwarded-For',
        () async {
      Future<http.Response> post(String forwardedFor) => http.post(
            base.resolve('/v1/coach'),
            headers: {
              'content-type': 'application/json',
              'x-forwarded-for': forwardedFor,
            },
            body: jsonEncode(userSays('hello')),
          );

      final ok = await post('1.1.1.1');
      expect(ok.statusCode, 200);
      expect(jsonDecode(ok.body), {'reply': 'Keep going, you are doing great.'});
      expect((await post('2.2.2.2')).statusCode, 200);
      final limited = await post('3.3.3.3');
      expect(limited.statusCode, 429);
      expect(limited.headers['retry-after'], isNotNull);
    });

    test('refuses an oversized body', () async {
      final res = await http.post(
        base.resolve('/v1/coach'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(userSays('x' * 40000)),
      );
      expect(res.statusCode, 413);
      expect(upstream.requests, isEmpty);
    });

    test('healthz', () async {
      final res = await http.get(base.resolve('/healthz'));
      expect(res.statusCode, 200);
      expect(res.body, 'ok');
      expect(res.headers.containsKey('x-powered-by'), isFalse);
    });
  });

  group('server binary', () {
    Future<int> freePort() async {
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      return port;
    }

    Map<String, String> env(Map<String, String> values) => {
          'XAI_API_KEY': '',
          'APP_TOKEN': '',
          'TRUST_PROXY': '',
          'PORT': '',
          ...values,
        };

    test('exits with a clear message when XAI_API_KEY is missing', () async {
      final result = await Process.run(
        Platform.resolvedExecutable,
        ['run', 'bin/server.dart'],
        environment: env({}),
      );
      expect(result.exitCode, 78);
      expect(result.stderr, contains('XAI_API_KEY is not set'));
    });

    /// Starts the server binary on a free port and waits until it listens.
    Future<({Process process, int port, StringBuffer output, Stream<String> lines})>
        startServer() async {
      final port = await freePort();
      final process = await Process.start(
        Platform.resolvedExecutable,
        ['run', 'bin/server.dart'],
        environment: env({'XAI_API_KEY': testApiKey, 'PORT': '$port'}),
      );
      // Harmless once the process has exited; stops it if a test failed early.
      addTearDown(() => process.kill(ProcessSignal.sigkill));
      final output = StringBuffer();
      final lines = StreamController<String>.broadcast();
      final listening = Completer<void>();
      process.stdout.transform(utf8.decoder).listen((text) {
        output.write(text);
        lines.add(text);
        if (!listening.isCompleted && output.toString().contains('listening')) {
          listening.complete();
        }
      });
      process.stderr.transform(utf8.decoder).listen(output.write);
      await listening.future.timeout(const Duration(seconds: 60));
      return (process: process, port: port, output: output, lines: lines.stream);
    }

    test('starts, serves /healthz, never prints the key, stops on SIGTERM',
        () async {
      final server = await startServer();
      final process = server.process;
      final port = server.port;
      try {
        final base = Uri.parse('http://127.0.0.1:$port');
        final health = await http.get(base.resolve('/healthz'));
        expect(health.statusCode, 200);
        expect(health.body, 'ok');

        // Invalid input is answered locally, without calling xAI.
        final bad = await http.post(base.resolve('/v1/coach'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'messages': <Object>[]}));
        expect(bad.statusCode, 400);
      } finally {
        process.kill(ProcessSignal.sigterm);
      }
      expect(await process.exitCode.timeout(const Duration(seconds: 20)), 0);
      final text = server.output.toString();
      expect(text, contains('Coach server listening on port $port'));
      expect(text, contains('GET /healthz 200'));
      expect(text, contains('POST /v1/coach 400'));
      expect(text, isNot(contains(testApiKey)));
    }, testOn: '!windows');

    test('on SIGTERM, answers a request already in progress before exiting',
        () async {
      final server = await startServer();
      final process = server.process;
      final socket =
          await Socket.connect(InternetAddress.loopbackIPv4, server.port);
      try {
        // A request whose body arrives slowly, so it is still being handled
        // when the signal comes. Its content is invalid, so the server answers
        // it locally (400) without calling xAI.
        final body = utf8.encode(jsonEncode({'messages': <Object>[]}));
        final reply = StringBuffer();
        final closed = Completer<void>();
        socket.listen((data) => reply.write(latin1.decode(data)),
            onDone: closed.complete, onError: (_) => closed.complete());
        socket.add(latin1.encode('POST /v1/coach HTTP/1.1\r\n'
            'Host: 127.0.0.1\r\n'
            'Content-Type: application/json\r\n'
            'Content-Length: ${body.length}\r\n'
            '\r\n'));
        socket.add(body.sublist(0, 4));
        await socket.flush();
        // Give the server a moment to read the headers and start handling.
        await Future<void>.delayed(const Duration(milliseconds: 500));

        final draining = server.lines
            .firstWhere((text) => text.contains('Received SIGTERM'));
        process.kill(ProcessSignal.sigterm);
        await draining.timeout(const Duration(seconds: 10));
        await Future<void>.delayed(const Duration(milliseconds: 300));

        // The listening socket is closed, so new callers are turned away...
        await expectLater(
            http.get(Uri.parse('http://127.0.0.1:${server.port}/healthz')),
            throwsA(isA<http.ClientException>()));

        // ...but the request in progress still gets its full answer.
        socket.add(body.sublist(4));
        await socket.flush();
        await closed.future.timeout(const Duration(seconds: 10));
        expect(reply.toString(), startsWith('HTTP/1.1 400'));
        expect(reply.toString(), contains('"error"'));
      } finally {
        socket.destroy();
      }
      expect(await process.exitCode.timeout(const Duration(seconds: 20)), 0);
      expect(server.output.toString(), contains('POST /v1/coach 400'));
    }, testOn: '!windows');
  });
}
