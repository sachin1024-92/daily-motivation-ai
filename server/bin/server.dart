import 'dart:async';
import 'dart:io';

import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final CoachConfig config;
  try {
    config = CoachConfig.fromEnvironment(Platform.environment);
  } on ConfigException catch (e) {
    stderr.writeln('Cannot start the coach server: ${e.message}');
    exit(78); // EX_CONFIG
  }

  final client = http.Client();
  final app = CoachApp(config: config, client: client);
  final server = await shelf_io.serve(
    app.handler,
    InternetAddress.anyIPv4,
    config.port,
    poweredByHeader: null,
  );
  server.autoCompress = false;

  stdout.writeln('Coach server listening on port ${server.port} '
      '(model ${config.model}, app token ${config.appToken == null ? 'off' : 'on'}, '
      'trusted proxy hops ${config.trustedProxyHops})');

  // Cloud Run and Docker stop containers with SIGTERM, then kill them about
  // 10 s later. Answer the requests already in progress before exiting.
  var stopping = false;
  Future<void> shutdown(ProcessSignal signal) async {
    if (stopping) return;
    stopping = true;
    stdout.writeln('Received $signal, finishing requests in progress');
    final cutOff = await closeGracefully(server, onGraceExpired: client.close);
    client.close();
    stdout.writeln(cutOff == 0
        ? 'Stopped'
        : 'Stopped; $cutOff request(s) did not finish in time');
    await stdout.flush();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(shutdown);
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(shutdown);
}
