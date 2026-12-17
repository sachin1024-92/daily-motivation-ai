import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:momentum/services/pro_store.dart';

/// Where Momentum Pro is sold. main() overrides this with Google Play;
/// everywhere else nothing is sold and the billing plugin is never touched.
final proStoreProvider = Provider<ProStore>((ref) => const NoProStore());

/// Whether this person has Momentum Pro.
final proProvider = StateNotifierProvider<ProNotifier, bool>((ref) {
  return ProNotifier(ref.watch(proStoreProvider));
});

/// Asks the store again whenever the app comes back to the front, as
/// Google's billing guide asks. A subscription can end, be refunded or be
/// bought on another phone while the app waits in the background, and a
/// purchase that could not be acknowledged is acknowledged on the next check.
/// MomentumApp watches this for as long as the app runs.
final proSyncProvider = Provider<void>((ref) {
  final notifier = ref.watch(proProvider.notifier);
  final lifecycle =
      AppLifecycleListener(onResume: () => unawaited(notifier.refresh()));
  ref.onDispose(lifecycle.dispose);
});

/// The plans on sale, for the Momentum Pro screen. Asked for again each
/// time the screen is opened: plans that could not be loaded once (no
/// network, Google Play busy) must not stay missing until the app restarts.
final proOffersProvider = FutureProvider.autoDispose<List<ProOffer>>((ref) {
  return ref.watch(proStoreProvider).offers();
});

class ProNotifier extends StateNotifier<bool> {
  ProNotifier(this._store) : super(false) {
    _updates = _store.entitlement.listen(_set);
    ready = _load();
  }

  static const _key = 'proEntitled';

  final ProStore _store;
  late final StreamSubscription<bool> _updates;
  Future<bool?>? _refreshing;

  /// Completes once the saved state has been read and the store asked.
  late final Future<void> ready;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // The last known answer, so Pro works offline and ads never flash.
      if (mounted) state = prefs.getBool(_key) ?? false;
    } catch (_) {
      // Not Pro until the store says otherwise.
    }
    await refresh();
  }

  /// Asks the store again. Returns what it said, or null if it could not be
  /// reached, in which case the last known answer stands. A call made while
  /// the store is being asked shares that answer.
  Future<bool?> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool?> _refresh() async {
    final owned = await _store.restore();
    if (owned != null) await _set(owned);
    return owned;
  }

  Future<void> _set(bool owned) async {
    if (!mounted) return;
    state = owned;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, owned);
    } catch (_) {
      // Asked again on the next start.
    }
  }

  @override
  void dispose() {
    _updates.cancel();
    super.dispose();
  }
}
