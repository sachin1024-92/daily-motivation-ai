import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether the phone's built-in language model can be used.
enum OnDeviceAiStatus {
  /// This phone has no on-device model (most phones today).
  unavailable,

  /// Supported, but the model has to be downloaded first.
  downloadable,

  /// The model is being downloaded.
  downloading,

  /// Ready to write replies.
  available,
}

/// A language model that runs on the phone itself, so chat text never leaves
/// the device and each reply costs nothing to serve.
abstract class OnDeviceAi {
  Future<OnDeviceAiStatus> status();

  /// Downloads the model. True once it is ready to use.
  Future<bool> download();

  /// A reply to [prompt] following [system], or null if the model could not
  /// produce one.
  Future<String?> generate({required String system, required String prompt});
}

/// Used in tests and on platforms without an on-device model.
class NoOnDeviceAi implements OnDeviceAi {
  const NoOnDeviceAi();

  @override
  Future<OnDeviceAiStatus> status() async => OnDeviceAiStatus.unavailable;

  @override
  Future<bool> download() async => false;

  @override
  Future<String?> generate(
          {required String system, required String prompt}) async =>
      null;
}

/// Gemini Nano through ML Kit's Prompt API, reached over a method channel
/// (see android/.../OnDeviceAiChannel.kt). Never throws: any failure reads
/// as "unavailable" or no reply, and the caller falls back.
class ChannelOnDeviceAi implements OnDeviceAi {
  const ChannelOnDeviceAi();

  static const _channel = MethodChannel('momentum/on_device_ai');

  @override
  Future<OnDeviceAiStatus> status() async {
    try {
      final name = await _channel.invokeMethod<String>('status');
      return OnDeviceAiStatus.values.firstWhere((s) => s.name == name,
          orElse: () => OnDeviceAiStatus.unavailable);
    } catch (e) {
      debugPrint('On-device AI status failed: $e');
      return OnDeviceAiStatus.unavailable;
    }
  }

  @override
  Future<bool> download() async {
    try {
      return await _channel.invokeMethod<bool>('download') ?? false;
    } catch (e) {
      debugPrint('On-device AI download failed: $e');
      return false;
    }
  }

  @override
  Future<String?> generate(
      {required String system, required String prompt}) async {
    try {
      final text = await _channel.invokeMethod<String>(
          'generate', {'system': system, 'prompt': prompt});
      final trimmed = text?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    } catch (e) {
      debugPrint('On-device AI reply failed: $e');
      return null;
    }
  }
}
