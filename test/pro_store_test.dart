import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:momentum/services/pro_store.dart';

PricingPhaseWrapper _phase(String price, int micros, String period,
        {int cycles = 0,
        RecurrenceMode mode = RecurrenceMode.infiniteRecurring}) =>
    PricingPhaseWrapper(
      billingCycleCount: cycles,
      billingPeriod: period,
      formattedPrice: price,
      priceAmountMicros: micros,
      priceCurrencyCode: 'INR',
      recurrenceMode: mode,
    );

/// The subscription as Google Play describes it: one entry per base plan
/// and one more per offer on a plan.
List<GooglePlayProductDetails> _subscription() =>
    GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: 'No ads and the live coach',
      name: 'Momentum Pro',
      productId: 'momentum_pro',
      productType: ProductType.subs,
      title: 'Momentum Pro',
      subscriptionOfferDetails: [
        // A 7-day free trial on the monthly plan.
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'monthly',
          offerId: 'trial',
          offerTags: const [],
          offerIdToken: 'token-trial',
          pricingPhases: [
            _phase('Free', 0, 'P1W',
                cycles: 1, mode: RecurrenceMode.finiteRecurring),
            _phase('₹99.00', 99000000, 'P1M'),
          ],
        ),
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'monthly',
          offerTags: const [],
          offerIdToken: 'token-monthly',
          pricingPhases: [_phase('₹99.00', 99000000, 'P1M')],
        ),
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'yearly',
          offerTags: const [],
          offerIdToken: 'token-yearly',
          pricingPhases: [_phase('₹799.00', 799000000, 'P1Y')],
        ),
      ],
    ));

GooglePlayPurchaseDetails _purchase(PurchaseStateWrapper state,
        {bool acknowledged = false}) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
      orderId: 'order-1',
      packageName: 'app.momentumcoach',
      purchaseTime: 0,
      purchaseToken: 'purchase-token',
      signature: '',
      products: const ['momentum_pro'],
      isAutoRenewing: true,
      originalJson: '{}',
      isAcknowledged: acknowledged,
      purchaseState: state,
    )).single;

void main() {
  group('proOfferFor', () {
    test('a plain plan is sold at the price charged each period', () {
      final offers = _subscription().map(proOfferFor).nonNulls.toList();

      expect(offers.map((o) => o.id), ['momentum_pro#1', 'momentum_pro#2']);
      expect(offers.map((o) => o.price), ['₹99.00', '₹799.00']);
      expect(offers.map((o) => o.billingPeriod), ['P1M', 'P1Y']);
    });

    test('an offer with a free trial is not shown as "Free per month"', () {
      final trial = _subscription().first;

      // What the plugin reports for it is the first phase.
      expect(trial.price, 'Free');
      expect(proOfferFor(trial), isNull);
    });

    test('a product from another store keeps its own price', () {
      final offer = proOfferFor(ProductDetails(
        id: 'momentum_pro',
        title: 'Momentum Pro',
        description: '',
        price: '\$1.99',
        rawPrice: 1.99,
        currencyCode: 'USD',
      ));

      expect(offer?.id, 'momentum_pro');
      expect(offer?.price, '\$1.99');
      expect(offer?.billingPeriod, '');
    });
  });

  group('purchaseIsPaid', () {
    test('a completed purchase is paid', () {
      expect(purchaseIsPaid(_purchase(PurchaseStateWrapper.purchased)), isTrue);
    });

    test('a purchase waiting for payment is not, even after a restore', () {
      final waiting = _purchase(PurchaseStateWrapper.pending);
      expect(waiting.status, PurchaseStatus.pending);
      expect(purchaseIsPaid(waiting), isFalse);

      // A restore relabels everything it finds.
      waiting.status = PurchaseStatus.restored;
      expect(purchaseIsPaid(waiting), isFalse);
    });

    test('a restored, paid purchase is paid', () {
      final restored = _purchase(PurchaseStateWrapper.purchased,
          acknowledged: true)
        ..status = PurchaseStatus.restored;
      expect(purchaseIsPaid(restored), isTrue);
    });
  });
}
