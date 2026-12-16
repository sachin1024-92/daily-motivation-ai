// PlayProStore on the real Dart half of the billing plugin
// (in_app_purchase_android), with only Google Play's side scripted.
//
// The script speaks the plugin's own generated message classes, which are
// not public. If a plugin update renames them this file stops compiling;
// that is also the moment to check whether PlayProStore still has to read
// Google Play's answer the way it does (see PlayProStore._askPlay).
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/src/messages.g.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/services/pro_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlatformBillingResult _result(PlatformBillingResponse code) =>
    PlatformBillingResult(responseCode: code, debugMessage: '');

/// The Momentum Pro subscription as Google Play reports it.
PlatformPurchase _purchase({
  PlatformPurchaseState state = PlatformPurchaseState.purchased,
  bool acknowledged = false,
  String product = 'momentum_pro',
}) =>
    PlatformPurchase(
      orderId: 'GPA.1',
      packageName: 'app.momentumcoach',
      purchaseTime: 0,
      purchaseToken: 'token-1',
      signature: '',
      products: [product],
      isAutoRenewing: true,
      originalJson: '{}',
      developerPayload: '',
      isAcknowledged: acknowledged,
      quantity: 1,
      purchaseState: state,
    );

/// Google Play's side of the plugin, scripted.
class _Play extends InAppPurchaseApi {
  /// Whether the billing service is connected.
  bool ready = true;

  /// How Play answers "which subscriptions does this account own". On
  /// anything but OK the Play Billing Library hands back an empty list, and
  /// the plugin passes both on as they are.
  PlatformBillingResponse subsAnswer = PlatformBillingResponse.ok;
  List<PlatformPurchase> subs = [];

  /// The same for one-time products. Momentum sells none.
  PlatformBillingResponse oneTimeAnswer = PlatformBillingResponse.ok;

  /// While set, Play does not answer those questions.
  Completer<void>? askGate;
  int asked = 0;

  PlatformBillingResponse acknowledgeAnswer = PlatformBillingResponse.ok;

  /// While set, Play does not answer an acknowledgement.
  Completer<void>? acknowledgeGate;
  int acknowledgeCalls = 0;
  final acknowledged = <String>[];

  @override
  Future<bool> isReady() async => ready;

  @override
  Future<PlatformBillingResult> startConnection(
          int callbackHandle,
          PlatformBillingChoiceMode billingMode,
          PlatformPendingPurchasesParams pendingPurchasesParams) async =>
      _result(PlatformBillingResponse.ok);

  @override
  Future<void> endConnection() async {}

  @override
  Future<PlatformPurchasesResponse> queryPurchasesAsync(
      PlatformProductType productType) async {
    asked++;
    await askGate?.future;
    final subscriptions = productType == PlatformProductType.subs;
    final answer = subscriptions ? subsAnswer : oneTimeAnswer;
    return PlatformPurchasesResponse(
      billingResult: _result(answer),
      purchases: subscriptions && answer == PlatformBillingResponse.ok
          ? subs
          : [],
    );
  }

  @override
  Future<PlatformBillingResult> acknowledgePurchase(
      String purchaseToken) async {
    acknowledgeCalls++;
    await acknowledgeGate?.future;
    if (acknowledgeAnswer == PlatformBillingResponse.ok) {
      acknowledged.add(purchaseToken);
    }
    return _result(acknowledgeAnswer);
  }
}

/// What InAppPurchase.instance is in the app, on the platform object of the
/// test. (The real one would set up a billing client of its own.)
class _Billing implements InAppPurchase {
  _Billing(this.platform);

  final InAppPurchaseAndroidPlatform platform;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => platform.purchaseStream;

  @override
  Future<bool> isAvailable() => platform.isAvailable();

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) =>
      platform.queryProductDetails(identifiers);

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) =>
      platform.buyNonConsumable(purchaseParam: purchaseParam);

  @override
  Future<bool> buyConsumable(
          {required PurchaseParam purchaseParam, bool autoConsume = true}) =>
      platform.buyConsumable(
          purchaseParam: purchaseParam, autoConsume: autoConsume);

  @override
  Future<void> completePurchase(PurchaseDetails purchase) =>
      platform.completePurchase(purchase);

  @override
  Future<void> restorePurchases({String? applicationUserName}) =>
      platform.restorePurchases(applicationUserName: applicationUserName);

  @override
  Future<String> countryCode() => platform.countryCode();

  @override
  T getPlatformAddition<T extends InAppPurchasePlatformAddition?>() =>
      InAppPurchasePlatformAddition.instance as T;
}

/// The store, the plugin under it and the scripted Google Play under that.
class _Rig {
  _Rig() {
    _manager = BillingClientManager(
      billingClientFactory: (onPurchasesUpdated, alternativeBilling) =>
          BillingClient(onPurchasesUpdated, alternativeBilling, api: play),
    );
    final platform = InAppPurchaseAndroidPlatform(manager: _manager);
    InAppPurchasePlatform.instance = platform;
    store = PlayProStore(billing: _Billing(platform));
  }

  final play = _Play();
  late final BillingClientManager _manager;
  late final PlayProStore store;

  /// Google Play reporting on its own, as it does when a purchase is made or
  /// paid for while the app is running.
  void playReports(
          PlatformBillingResponse code, List<PlatformPurchase> purchases) =>
      _manager.client.hostCallbackHandler.onPurchasesUpdated(
          PlatformPurchasesResponse(
              billingResult: _result(code), purchases: purchases));
}

Future<bool?> _savedPro() async =>
    (await SharedPreferences.getInstance()).getBool('proEntitled');

void main() {
  // The plugin's message channels and AppLifecycleListener need a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('asking Google Play what the account owns', () {
    test('an active subscription is Pro', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      rig.play.subs = [_purchase(acknowledged: true)];
      final pro = ProNotifier(rig.store);
      await pro.ready;
      expect(pro.state, isTrue);
      expect(await _savedPro(), isTrue);
      pro.dispose();
    });

    test('a subscription that has ended turns Pro off', () async {
      SharedPreferences.setMockInitialValues({'proEntitled': true});
      final rig = _Rig();
      // Google Play answers, and the answer is "nothing".
      final pro = ProNotifier(rig.store);
      await pro.ready;
      expect(pro.state, isFalse);
      expect(await _savedPro(), isFalse);
      expect(await rig.store.restore(), isFalse);
      pro.dispose();
    });

    for (final failure in [
      PlatformBillingResponse.serviceUnavailable,
      PlatformBillingResponse.serviceDisconnected,
      PlatformBillingResponse.networkError,
      PlatformBillingResponse.error,
    ]) {
      test(
          'a subscriber keeps Pro when Google Play fails the check '
          '(${failure.name})', () async {
        // Pro was confirmed on an earlier start.
        SharedPreferences.setMockInitialValues({'proEntitled': true});
        final rig = _Rig();
        rig.play.subs = [_purchase(acknowledged: true)];
        // This time Play fails the question. The plugin reports that as
        // success with an empty list.
        rig.play.subsAnswer = failure;

        final pro = ProNotifier(rig.store);
        await pro.ready;

        expect(pro.state, isTrue);
        expect(await _savedPro(), isTrue);
        // Restore says "could not check", not "nothing to restore".
        expect(await rig.store.restore(), isNull);
        pro.dispose();
      });
    }

    test('a failed check does not unlock Pro either', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      rig.play.subsAnswer = PlatformBillingResponse.serviceUnavailable;
      final pro = ProNotifier(rig.store);
      await pro.ready;
      expect(pro.state, isFalse);
      expect(await _savedPro(), isNull);
      pro.dispose();
    });

    test('"nothing" is believed only when every question was answered',
        () async {
      final rig = _Rig();
      rig.play.oneTimeAnswer = PlatformBillingResponse.serviceUnavailable;
      expect(await rig.store.restore(), isNull);

      // What Play did answer still counts when it shows the subscription.
      rig.play.subs = [_purchase(acknowledged: true)];
      expect(await rig.store.restore(), isTrue);
    });

    test('billing not connected: could not check', () async {
      final rig = _Rig();
      rig.play.subs = [_purchase(acknowledged: true)];
      rig.play.ready = false;
      expect(await rig.store.restore(), isNull);
      expect(rig.play.asked, 0);
    });

    test('no answer within 10 seconds: could not check', () {
      fakeAsync((async) {
        final rig = _Rig();
        rig.play.askGate = Completer<void>();
        var done = false;
        bool? answer;
        rig.store.restore().then((value) {
          done = true;
          answer = value;
        });
        async.elapse(const Duration(seconds: 9));
        expect(done, isFalse);
        async.elapse(const Duration(seconds: 2));
        expect(done, isTrue);
        expect(answer, isNull);
      });
    });

    test('a purchase still waiting for payment is not Pro', () async {
      final rig = _Rig();
      rig.play.subs = [_purchase(state: PlatformPurchaseState.pending)];
      expect(await rig.store.restore(), isFalse);
      await pumpEventQueue();
      // It cannot be acknowledged before it is paid.
      expect(rig.play.acknowledgeCalls, 0);
    });

    test('another product on the account is not Pro', () async {
      final rig = _Rig();
      rig.play.subs = [_purchase(product: 'something_else')];
      expect(await rig.store.restore(), isFalse);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 0);
    });
  });

  group('a purchase made while the app is running', () {
    test('is Pro at once, and is acknowledged', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final pro = ProNotifier(rig.store);
      await pro.ready;
      expect(pro.state, isFalse);

      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(pro.state, isTrue);
      expect(await _savedPro(), isTrue);
      expect(rig.play.acknowledged, ['token-1']);
      pro.dispose();
    });

    test('Pro does not wait for the acknowledgement', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final pro = ProNotifier(rig.store);
      await pro.ready;

      // Google Play is slow to answer the acknowledgement.
      rig.play.acknowledgeGate = Completer<void>();
      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 1);
      expect(rig.play.acknowledged, isEmpty);
      expect(pro.state, isTrue);

      rig.play.acknowledgeGate!.complete();
      await pumpEventQueue();
      expect(rig.play.acknowledged, ['token-1']);
      pro.dispose();
    });

    test('waiting for payment is not Pro; Pro once it is paid', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final pro = ProNotifier(rig.store);
      await pro.ready;

      rig.playReports(PlatformBillingResponse.ok,
          [_purchase(state: PlatformPurchaseState.pending)]);
      await pumpEventQueue();
      expect(pro.state, isFalse);
      expect(rig.play.acknowledgeCalls, 0);

      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(pro.state, isTrue);
      expect(rig.play.acknowledged, ['token-1']);
      pro.dispose();
    });

    test('a cancelled or failed purchase changes nothing', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final pro = ProNotifier(rig.store);
      await pro.ready;
      final said = <bool>[];
      final listening = rig.store.entitlement.listen(said.add);

      rig.playReports(PlatformBillingResponse.userCanceled, []);
      rig.playReports(PlatformBillingResponse.error, []);
      rig.playReports(PlatformBillingResponse.itemAlreadyOwned, []);
      await pumpEventQueue();
      expect(said, isEmpty);
      expect(pro.state, isFalse);
      await listening.cancel();
      pro.dispose();
    });

    test('is not lost when it arrives while Google Play is being asked',
        () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final pro = ProNotifier(rig.store);
      await pro.ready;

      // The app is asking again, as it does on return from the purchase
      // screen, when the purchase comes in.
      rig.play.askGate = Completer<void>();
      final asking = pro.refresh();
      await pumpEventQueue();
      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(pro.state, isTrue);

      // The answer to the earlier question still says "nothing".
      rig.play.askGate!.complete();
      expect(await asking, isTrue);
      expect(pro.state, isTrue);
      expect(await _savedPro(), isTrue);
      pro.dispose();
    });
  });

  group('acknowledging a purchase', () {
    test('one already acknowledged is left alone', () async {
      final rig = _Rig();
      rig.play.subs = [_purchase(acknowledged: true)];
      expect(await rig.store.restore(), isTrue);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 0);
    });

    test('one that failed is tried again on the next check', () async {
      final rig = _Rig();
      // The purchase goes through, the acknowledgement does not.
      rig.play.acknowledgeAnswer = PlatformBillingResponse.serviceUnavailable;
      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 1);
      expect(rig.play.acknowledged, isEmpty);

      // Google Play goes on reporting it as unacknowledged.
      rig.play.acknowledgeAnswer = PlatformBillingResponse.ok;
      rig.play.subs = [_purchase()];
      expect(await rig.store.restore(), isTrue);
      await pumpEventQueue();
      expect(rig.play.acknowledged, ['token-1']);
    });

    test('one that failed is tried again on return to the app', () async {
      SharedPreferences.setMockInitialValues({});
      final rig = _Rig();
      final container = ProviderContainer(
          overrides: [proStoreProvider.overrideWithValue(rig.store)]);
      container.read(proSyncProvider);
      await container.read(proProvider.notifier).ready;

      rig.play.acknowledgeAnswer = PlatformBillingResponse.serviceUnavailable;
      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(container.read(proProvider), isTrue);
      expect(rig.play.acknowledged, isEmpty);

      // Later the person comes back to the app. Google refunds a purchase
      // that stays unacknowledged for 3 days.
      rig.play.acknowledgeAnswer = PlatformBillingResponse.ok;
      rig.play.subs = [_purchase()];
      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(rig.play.acknowledged, ['token-1']);
      expect(container.read(proProvider), isTrue);
      container.dispose();
    });

    test('is asked for once while Google Play has not answered', () async {
      final rig = _Rig();
      rig.play.acknowledgeGate = Completer<void>();
      rig.playReports(PlatformBillingResponse.ok, [_purchase()]);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 1);

      // A check finds the same purchase, still unacknowledged.
      rig.play.subs = [_purchase()];
      expect(await rig.store.restore(), isTrue);
      await pumpEventQueue();
      expect(rig.play.acknowledgeCalls, 1);

      rig.play.acknowledgeGate!.complete();
      await pumpEventQueue();
      expect(rig.play.acknowledged, ['token-1']);
    });
  });
}
