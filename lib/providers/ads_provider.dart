import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/services/ads_service.dart';

/// Where ads come from. main() overrides this with AdMob; everywhere else
/// there are none and the ads plugin is never touched.
final adsServiceProvider = Provider<AdsService>((ref) => const NoAdsService());

/// True once ads may be shown: never for Momentum Pro, and otherwise only
/// after consent has been sorted out and the SDK has started.
final adsReadyProvider = FutureProvider<bool>((ref) async {
  await ref.watch(proProvider.notifier).ready;
  if (ref.watch(proProvider)) return false;
  return ref.watch(adsServiceProvider).start();
});

/// Whether Settings must offer a way to change ad consent.
final adPrivacyOptionsProvider = FutureProvider<bool>((ref) async {
  if (!await ref.watch(adsReadyProvider.future)) return false;
  return ref.watch(adsServiceProvider).privacyOptionsRequired();
});
