import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands text, and optionally a picture, to the phone's share sheet.
abstract class ShareService {
  /// True if the share sheet opened.
  Future<bool> share({required String text, Uint8List? png});
}

/// The share sheet; overridable in tests.
final shareServiceProvider =
    Provider<ShareService>((ref) => const SystemShareService());

class SystemShareService implements ShareService {
  const SystemShareService({this.settle = const Duration(seconds: 3)});

  /// How long a request the plugin has not answered yet holds back another:
  /// long enough for the sheet to have covered the app.
  final Duration settle;

  /// Running since the share sheet was last asked for, until the plugin
  /// answers that request.
  static Stopwatch? _asked;

  @override
  Future<bool> share({required String text, Uint8List? png}) async {
    // A second tap before the sheet has covered the app would put a second
    // sheet on top of the first, and the plugin would then report the first
    // one as not opened. Only for a moment, though: should the plugin never
    // answer a request, sharing must not stay switched off.
    final earlier = _asked;
    if (earlier != null && earlier.elapsed < settle) return true;
    final asked = _asked = Stopwatch()..start();
    try {
      XFile? image;
      if (png != null) {
        // One file, overwritten on each share, in the cache the system may
        // clear whenever it likes.
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/momentum-quote.png');
        await file.writeAsBytes(png, flush: true);
        image = XFile(file.path, mimeType: 'image/png');
      }
      final result = await SharePlus.instance.share(ShareParams(
        text: text,
        files: image == null ? null : [image],
      ));
      return result.status != ShareResultStatus.unavailable;
    } catch (e) {
      debugPrint('Sharing failed: $e');
      return false;
    } finally {
      if (identical(_asked, asked)) _asked = null;
    }
  }
}
