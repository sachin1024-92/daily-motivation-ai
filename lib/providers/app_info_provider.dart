import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The installed version as "1.0.0 (1)": version name and build number,
/// both from pubspec.yaml's `version`.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Opens [url] outside the app. True if something opened it.
typedef LinkOpener = Future<bool> Function(Uri url);

/// Opens links in the browser; overridable in tests.
final linkOpenerProvider = Provider<LinkOpener>((ref) {
  return (url) => launchUrl(url, mode: LaunchMode.externalApplication);
});
