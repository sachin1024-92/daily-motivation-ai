// AdMobAdsService on the ads plugin's real Dart code, with the phone's side
// scripted over the plugin's channels. The channels' message formats are not
// public, hence the imports from the plugin's src folder.
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';
import 'package:momentum/services/ads_service.dart';

final _ads = MethodChannel('plugins.flutter.io/google_mobile_ads',
    StandardMethodCodec(AdMessageCodec()));
final _consent = MethodChannel('plugins.flutter.io/google_mobile_ads/ump',
    StandardMethodCodec(UserMessagingCodec()));

void main() {
  group('consent before ads', () {
    /// A phone where Google's consent form is due (in Europe, for example).
    /// [update] is how long Google's servers take to say so, or null if they
    /// never answer; [reading] is how long the person takes over the form.
    List<String> phone(
      WidgetTester tester, {
      Duration? update = Duration.zero,
      bool offline = false,
      Duration reading = Duration.zero,
      bool mayRequestAds = true,
    }) {
      final calls = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_consent, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'ConsentInformation#requestConsentInfoUpdate':
            await (update == null
                ? Completer<void>().future
                : Future<void>.delayed(update));
            if (offline) {
              throw PlatformException(code: '2', message: 'No network.');
            }
          case 'UserMessagingPlatform#loadAndShowConsentFormIfRequired':
            await Future<void>.delayed(reading);
          case 'ConsentInformation#canRequestAds':
            return mayRequestAds;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(_ads, (call) async {
        calls.add(call.method);
        return call.method == 'MobileAds#initialize'
            ? InitializationStatus(const {})
            : null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(_consent, null);
        messenger.setMockMethodCallHandler(_ads, null);
      });
      return calls;
    }

    testWidgets('ads start once the form has been answered', (tester) async {
      final calls = phone(tester, reading: const Duration(seconds: 10));
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));

      await tester.pump(const Duration(seconds: 9));
      expect(started, isNull);
      expect(calls, isNot(contains('MobileAds#initialize')));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(started, isTrue);
      expect(calls, contains('MobileAds#initialize'));
    });

    testWidgets('the form can be read for as long as it takes', (tester) async {
      final calls = phone(tester, reading: const Duration(seconds: 45));
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));

      // Well past half a minute, with the form still on screen.
      await tester.pump(const Duration(seconds: 40));
      await tester.pump();
      expect(started, isNull);

      await tester.pump(const Duration(seconds: 6));
      await tester.pump();
      expect(started, isTrue);
      expect(calls, contains('MobileAds#initialize'));
    });

    testWidgets('no ads when the answer does not allow them', (tester) async {
      final calls = phone(tester, mayRequestAds: false);
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(started, isFalse);
      expect(calls, isNot(contains('MobileAds#initialize')));
    });

    testWidgets('offline, consent from an earlier run decides',
        (tester) async {
      final calls = phone(tester, offline: true);
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(started, isTrue);
      expect(
          calls,
          isNot(contains(
              'UserMessagingPlatform#loadAndShowConsentFormIfRequired')));
      expect(calls, contains('MobileAds#initialize'));
    });

    testWidgets('a late word from Google still brings up the form it asks for',
        (tester) async {
      final calls = phone(tester, update: const Duration(seconds: 40));
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));

      await tester.pump(const Duration(seconds: 31));
      await tester.pump();
      expect(started, isTrue);
      expect(
          calls,
          isNot(contains(
              'UserMessagingPlatform#loadAndShowConsentFormIfRequired')));

      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(calls,
          contains('UserMessagingPlatform#loadAndShowConsentFormIfRequired'));
    });

    testWidgets('consent is sorted out once, however often ads are started',
        (tester) async {
      final calls = phone(tester);
      final ads = AdMobAdsService(bannerUnitId: 'unit');
      final answers = <bool>[];
      unawaited(ads.start().then(answers.add));
      unawaited(ads.start().then(answers.add));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      unawaited(ads.start().then(answers.add));
      await tester.pump();

      expect(answers, [true, true, true]);
      expect(
          calls.where((c) => c == 'ConsentInformation#requestConsentInfoUpdate'),
          hasLength(1));
      expect(calls.where((c) => c == 'MobileAds#initialize'), hasLength(1));
    });

    testWidgets(
        'with no word from Google in 30 seconds, consent from an earlier run '
        'decides', (tester) async {
      final calls = phone(tester, update: null);
      bool? started;
      unawaited(
          AdMobAdsService(bannerUnitId: 'unit').start().then((v) => started = v));

      await tester.pump(const Duration(seconds: 29));
      expect(started, isNull);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(started, isTrue);
      expect(calls, contains('MobileAds#initialize'));
    });
  });
}
