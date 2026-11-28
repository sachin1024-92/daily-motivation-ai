import 'dart:async';
import 'dart:io';

/// Stops [server] without dropping the requests it is already handling.
///
/// Cloud Run and Docker send SIGTERM and kill the container about 10 s later,
/// so the defaults stay under that:
///
/// 1. New connections are refused and idle keep-alive connections closed.
/// 2. Requests in progress get up to [grace] to be answered.
/// 3. If some are still open, [onGraceExpired] runs. The server closes its
///    upstream client there, so calls still waiting on xAI fail at once and
///    their callers get a 502 rather than a dropped connection. They get up
///    to [finalGrace] more to be written out.
/// 4. Whatever is left is cut off.
///
/// Returns how many requests were cut off: 0 when every one was answered.
Future<int> closeGracefully(
  HttpServer server, {
  Duration grace = const Duration(seconds: 8),
  Duration finalGrace = const Duration(seconds: 1),
  void Function()? onGraceExpired,
}) async {
  // Without force, close() leaves active connections alone, and the server
  // closes each one as soon as its response has been sent.
  await server.close();
  if (await _drained(server, grace)) return 0;
  onGraceExpired?.call();
  if (await _drained(server, finalGrace)) return 0;
  final left = server.connectionsInfo().active;
  await server.close(force: true);
  return left;
}

Future<bool> _drained(HttpServer server, Duration within) async {
  final waited = Stopwatch()..start();
  while (server.connectionsInfo().active > 0) {
    if (waited.elapsed >= within) return false;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  return true;
}
