import 'dart:async';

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

/// The plans on sale, for the Momentum Pro screen.
final proOffersProvider = FutureProvider<List<ProOffer>>((ref) {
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
  /// reached, in which case the last known answer stands.
  Future<bool?> refresh() async {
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
