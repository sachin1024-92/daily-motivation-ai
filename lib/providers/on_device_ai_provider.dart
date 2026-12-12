import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/services/on_device_ai.dart';

/// The phone's own language model. main() overrides this on Android;
/// everywhere else there is none.
final onDeviceAiProvider = Provider<OnDeviceAi>((ref) => const NoOnDeviceAi());

/// Whether the on-device model can be used, and downloading it.
final onDeviceAiStatusProvider =
    StateNotifierProvider<OnDeviceAiStatusNotifier, OnDeviceAiStatus>((ref) {
  return OnDeviceAiStatusNotifier(ref.watch(onDeviceAiProvider));
});

class OnDeviceAiStatusNotifier extends StateNotifier<OnDeviceAiStatus> {
  OnDeviceAiStatusNotifier(this._ai) : super(OnDeviceAiStatus.unavailable) {
    refresh();
  }

  final OnDeviceAi _ai;

  Future<void> refresh() async {
    final status = await _ai.status();
    if (mounted) state = status;
  }

  /// Downloads the model. False if it did not finish.
  Future<bool> download() async {
    if (state != OnDeviceAiStatus.downloadable) return false;
    state = OnDeviceAiStatus.downloading;
    final ok = await _ai.download();
    await refresh();
    return ok;
  }
}
