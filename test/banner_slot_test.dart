import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/providers/ads_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/services/ads_service.dart';
import 'package:momentum/widgets/banner_slot.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

class _Ads implements AdsService {
  /// Completed by a test when consent is sorted out and the SDK has started.
  final started = Completer<bool>();
  int starts = 0;

  @override
  Future<bool> start() {
    starts++;
    return started.future;
  }

  @override
  Widget banner(double width) => const SizedBox(
      height: 50, child: Text('AD', textDirection: TextDirection.ltr));

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}
}

void main() {
  Future<void> show(WidgetTester tester, FakeProStore store, _Ads ads) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        proStoreProvider.overrideWithValue(store),
        adsServiceProvider.overrideWithValue(ads),
      ],
      child: const MediaQuery(
        data: MediaQueryData(size: Size(400, 800)),
        child: Align(alignment: Alignment.bottomCenter, child: BannerSlot()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('no banner and no room taken until ads have started',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final ads = _Ads();
    await show(tester, FakeProStore(owned: false), ads);
    expect(ads.starts, 1);
    expect(find.text('AD'), findsNothing);
    expect(tester.getSize(find.byType(BannerSlot)).height, 0);

    ads.started.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('AD'), findsOneWidget);
  });

  testWidgets('no banner when ads may not be shown', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final ads = _Ads()..started.complete(false);
    await show(tester, FakeProStore(owned: false), ads);
    expect(find.text('AD'), findsNothing);
  });

  testWidgets('a subscriber gets no banner and is not asked for ad consent',
      (tester) async {
    SharedPreferences.setMockInitialValues({'proEntitled': true});
    final ads = _Ads()..started.complete(true);
    await show(tester, FakeProStore(owned: true), ads);
    expect(find.text('AD'), findsNothing);
    expect(ads.starts, 0);
  });

  testWidgets(
      'a subscriber is not asked for ad consent when Google Play cannot be '
      'reached either', (tester) async {
    SharedPreferences.setMockInitialValues({'proEntitled': true});
    final ads = _Ads()..started.complete(true);
    await show(tester, FakeProStore(), ads);
    expect(find.text('AD'), findsNothing);
    expect(ads.starts, 0);
  });

  testWidgets('the banner goes as soon as Momentum Pro is bought',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FakeProStore(owned: false);
    final ads = _Ads()..started.complete(true);
    await show(tester, store, ads);
    expect(find.text('AD'), findsOneWidget);

    store.emit(true);
    await tester.pumpAndSettle();
    expect(find.text('AD'), findsNothing);
    expect(tester.getSize(find.byType(BannerSlot)).height, 0);
  });

  testWidgets('the banner is back when Momentum Pro has ended',
      (tester) async {
    SharedPreferences.setMockInitialValues({'proEntitled': true});
    final store = FakeProStore(owned: true);
    final ads = _Ads()..started.complete(true);
    await show(tester, store, ads);
    expect(find.text('AD'), findsNothing);

    // The subscription lapsed; Google Play says so on return to the app.
    store.emit(false);
    await tester.pumpAndSettle();
    expect(find.text('AD'), findsOneWidget);
  });
}
