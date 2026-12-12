import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/providers/ads_provider.dart';

/// A banner ad along the bottom of a screen. Takes no space for Momentum
/// Pro, before consent, or when no ad is available.
class BannerSlot extends ConsumerWidget {
  const BannerSlot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(adsReadyProvider).valueOrNull ?? false;
    if (!ready) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ref
            .watch(adsServiceProvider)
            .banner(MediaQuery.sizeOf(context).width),
      ),
    );
  }
}
