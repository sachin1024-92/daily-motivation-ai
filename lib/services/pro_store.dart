import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// One way to pay for Momentum Pro, for example the monthly or yearly plan.
class ProOffer {
  const ProOffer({
    required this.id,
    required this.price,
    required this.billingPeriod,
  });

  /// Identifies the offer for [ProStore.buy].
  final String id;

  /// The price as the store formats it for the buyer, for example "₹99.00".
  final String price;

  /// ISO 8601 period the price is charged for: `P1M`, `P1Y`, `P1W`; empty
  /// when the store did not say.
  final String billingPeriod;
}

/// The store that sells Momentum Pro. The app only ever talks to this, so
/// tests and platforms without a store never touch the billing plugin.
abstract class ProStore {
  /// Emits whether this account owns Momentum Pro, each time the store says.
  Stream<bool> get entitlement;

  /// The plans on sale; empty when the store or the product is unavailable.
  Future<List<ProOffer>> offers();

  /// Opens the store's purchase screen. True if it opened; the result of
  /// the purchase arrives on [entitlement].
  Future<bool> buy(String offerId);

  /// Asks the store what this account owns: true or false, or null when it
  /// could not be checked (offline, no store).
  Future<bool?> restore();

  void dispose();
}

/// Sells nothing. Used in tests and where there is no store.
class NoProStore implements ProStore {
  const NoProStore();

  @override
  Stream<bool> get entitlement => const Stream.empty();

  @override
  Future<List<ProOffer>> offers() async => const [];

  @override
  Future<bool> buy(String offerId) async => false;

  @override
  Future<bool?> restore() async => null;

  @override
  void dispose() {}
}

/// Whether [purchase] has been paid for.
///
/// A restore labels everything it finds as restored, including a purchase
/// that is still waiting for payment (some payment methods take a while), so
/// for Google Play its own purchase state decides.
bool purchaseIsPaid(PurchaseDetails purchase) {
  if (purchase is GooglePlayPurchaseDetails) {
    return purchase.billingClientPurchase.purchaseState ==
        PurchaseStateWrapper.purchased;
  }
  return purchase.status == PurchaseStatus.purchased ||
      purchase.status == PurchaseStatus.restored;
}

/// The plan [product] stands for, or null if it is not one this app sells.
///
/// Google Play lists a subscription once per base plan and once more per
/// offer on it. An offer with a free trial or an introductory price has more
/// than one pricing phase, and the price the plugin reports for it is the
/// first phase's (for a trial, "Free"), which would be shown as if it were
/// charged every period. Only plain plans are sold here, so the price shown
/// is the price charged each period.
ProOffer? proOfferFor(ProductDetails product) {
  if (product is GooglePlayProductDetails) {
    final index = product.subscriptionIndex;
    final plans = product.productDetails.subscriptionOfferDetails;
    if (index != null && plans != null && index < plans.length) {
      final phases = plans[index].pricingPhases;
      if (phases.length != 1) return null;
      return ProOffer(
        id: '${product.id}#$index',
        price: phases.single.formattedPrice,
        billingPeriod: phases.single.billingPeriod,
      );
    }
  }
  // Not a subscription: a single payment with nothing recurring.
  return ProOffer(id: product.id, price: product.price, billingPeriod: '');
}

/// Momentum Pro as a Google Play subscription.
///
/// Ownership is decided on the phone from what Google Play reports. There is
/// no server-side receipt check, so a modified phone could fake it; add one
/// (Google Play Developer API) before Pro unlocks anything costly.
class PlayProStore implements ProStore {
  PlayProStore({InAppPurchase? billing, this.productId = defaultProductId})
      : _billing = billing ?? InAppPurchase.instance {
    _updates = _billing.purchaseStream.listen(_onPurchases, onError: (Object e) {
      debugPrint('Purchase updates failed: $e');
    });
  }

  /// The subscription's product ID in Play Console.
  static const defaultProductId = 'momentum_pro';

  final InAppPurchase _billing;
  final String productId;
  late final StreamSubscription<List<PurchaseDetails>> _updates;
  final _entitlement = StreamController<bool>.broadcast();
  final _products = <String, ProductDetails>{};
  Completer<bool>? _restoring;

  @override
  Stream<bool> get entitlement => _entitlement.stream;

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    var owned = false;
    for (final purchase in purchases) {
      if (purchase.productID != productId) continue;
      final paid = purchaseIsPaid(purchase);
      if (paid) owned = true;
      // Google refunds a purchase that is not acknowledged within 3 days.
      // One still waiting for payment cannot be acknowledged yet.
      if (paid && purchase.pendingCompletePurchase) {
        try {
          await _billing.completePurchase(purchase);
        } catch (e) {
          debugPrint('Could not acknowledge the purchase: $e');
        }
      }
    }
    final restoring = _restoring;
    final isRestoreBatch =
        purchases.every((p) => p.status == PurchaseStatus.restored);
    if (restoring != null && !restoring.isCompleted && isRestoreBatch) {
      // A restore reports everything the account owns, even when that is
      // nothing, so this batch is the full answer.
      restoring.complete(owned);
      _entitlement.add(owned);
    } else if (owned) {
      _entitlement.add(true);
    }
  }

  @override
  Future<List<ProOffer>> offers() async {
    try {
      if (!await _billing.isAvailable()) return const [];
      final response = await _billing.queryProductDetails({productId});
      _products.clear();
      final offers = <ProOffer>[];
      for (final product in response.productDetails) {
        final offer = proOfferFor(product);
        if (offer == null) continue;
        _products[offer.id] = product;
        offers.add(offer);
      }
      return offers;
    } catch (e) {
      debugPrint('Could not load Momentum Pro plans: $e');
      return const [];
    }
  }

  @override
  Future<bool> buy(String offerId) async {
    final product = _products[offerId];
    if (product == null) return false;
    try {
      final PurchaseParam param;
      if (product is GooglePlayProductDetails) {
        param = GooglePlayPurchaseParam(
            productDetails: product, offerToken: product.offerToken);
      } else {
        param = PurchaseParam(productDetails: product);
      }
      return await _billing.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      debugPrint('Could not start the purchase: $e');
      return false;
    }
  }

  @override
  Future<bool?> restore() async {
    final waiting = _restoring = Completer<bool>();
    try {
      if (!await _billing.isAvailable()) return null;
      await _billing.restorePurchases();
      return await waiting.future.timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Could not check purchases: $e');
      return null;
    } finally {
      if (identical(_restoring, waiting)) _restoring = null;
    }
  }

  @override
  void dispose() {
    _updates.cancel();
    _entitlement.close();
  }
}
