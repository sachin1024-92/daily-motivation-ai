// AdMobAdsService on the ads plugin's real Dart code, with the phone's side
// scripted over the plugin's channels. The channels' message formats are not
// public, hence the imports from the plugin's src folder.
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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
  group('the banner', () {
    late List<MethodCall> calls;

    /// The banner height the phone answers with; null when it has none.
    int? height;

    /// Set to make the phone refuse the request for a banner outright.
    bool refusesToLoad = false;

    void phone(WidgetTester tester) {
      calls = [];
      height = 90;
      refusesToLoad = false;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_ads, (call) async {
        calls.add(call);
        if (call.method == 'loadBannerAd' && refusesToLoad) {
          throw PlatformException(code: 'no-activity');
        }
        return call.method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize'
            ? height
            : null;
      });
      // The Android view the ad is drawn in.
      messenger.setMockMethodCallHandler(
          SystemChannels.platform_views, (call) async => null);
      addTearDown(() {
        messenger.setMockMethodCallHandler(_ads, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      });
    }

    int sent(String method) => calls.where((c) => c.method == method).length;

    /// The id of the banner asked for last.
    int lastAsked() =>
        (calls.lastWhere((c) => c.method == 'loadBannerAd').arguments
            as Map)['adId'] as int;

    /// What the ads SDK reports about a banner.
    Future<void> sdkSays(WidgetTester tester, int adId, String event) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          _ads.name,
          _ads.codec.encodeMethodCall(MethodCall('onAdEvent', {
            'adId': adId,
            'eventName': event,
            if (event == 'onAdFailedToLoad')
              'loadAdError': LoadAdError(
                  3, 'com.google.android.gms.ads', 'No fill.', null),
          })),
          (_) {},
        );

    Future<void> show(WidgetTester tester) async {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
            child: AdMobAdsService(bannerUnitId: 'unit').banner(400)),
      ));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('takes no room until an ad has loaded', (tester) async {
      phone(tester);
      await show(tester);
      expect(sent('loadBannerAd'), 1);
      expect(find.byType(AdWidget), findsNothing);

      await sdkSays(tester, lastAsked(), 'onAdLoaded');
      await tester.pump();
      expect(tester.getSize(find.byType(AdWidget)), const Size(400, 90));
    });

    testWidgets('stays on show when a refresh finds no ad', (tester) async {
      phone(tester);
      await show(tester);
      final banner = lastAsked();
      await sdkSays(tester, banner, 'onAdLoaded');
      await tester.pump();

      // AdMob refreshes a banner by itself. This time there is nothing new;
      // the SDK keeps the ad it has and will try again.
      await sdkSays(tester, banner, 'onAdFailedToLoad');
      await tester.pump(const Duration(minutes: 30));

      expect(sent('disposeAd'), 0);
      expect(sent('loadBannerAd'), 1);
      expect(tester.getSize(find.byType(AdWidget)), const Size(400, 90));
    });

    testWidgets('is asked for again when it did not load, less and less often',
        (tester) async {
      phone(tester);
      await show(tester);

      // No network, or no ad to show.
      await sdkSays(tester, lastAsked(), 'onAdFailedToLoad');
      await tester.pump();
      expect(sent('disposeAd'), 1);
      expect(find.byType(AdWidget), findsNothing);

      await tester.pump(const Duration(seconds: 59));
      expect(sent('loadBannerAd'), 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(sent('loadBannerAd'), 2);

      // Still nothing: the next try comes after two minutes, not one.
      await sdkSays(tester, lastAsked(), 'onAdFailedToLoad');
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      expect(sent('loadBannerAd'), 2);
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();
      expect(sent('loadBannerAd'), 3);

      // This one loads and is shown.
      await sdkSays(tester, lastAsked(), 'onAdLoaded');
      await tester.pump();
      expect(tester.getSize(find.byType(AdWidget)), const Size(400, 90));
      expect(sent('disposeAd'), 2);
    });

    testWidgets('waits no longer than 16 minutes between tries',
        (tester) async {
      phone(tester);
      await show(tester);

      // 1, 2, 4, 8 and 16 minutes, and 16 from then on.
      for (final minutes in [1, 2, 4, 8, 16, 16, 16]) {
        final asked = sent('loadBannerAd');
        await sdkSays(tester, lastAsked(), 'onAdFailedToLoad');
        await tester.pump(Duration(minutes: minutes) - const Duration(seconds: 1));
        await tester.pump();
        expect(sent('loadBannerAd'), asked, reason: 'before $minutes min');
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(sent('loadBannerAd'), asked + 1, reason: 'after $minutes min');
      }
      // Each banner that did not load was let go of.
      expect(sent('disposeAd'), 7);
    });

    testWidgets('is asked for again when the phone had no size for it',
        (tester) async {
      phone(tester);
      height = null;
      await show(tester);
      expect(sent('loadBannerAd'), 0);

      height = 90;
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      expect(sent('loadBannerAd'), 1);
      await sdkSays(tester, lastAsked(), 'onAdLoaded');
      await tester.pump();
      expect(tester.getSize(find.byType(AdWidget)), const Size(400, 90));
    });

    testWidgets('is asked for again when the request itself was refused',
        (tester) async {
      phone(tester);
      refusesToLoad = true;
      await show(tester);
      expect(sent('loadBannerAd'), 1);
      expect(sent('disposeAd'), 1);
      expect(find.byType(AdWidget), findsNothing);

      refusesToLoad = false;
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      expect(sent('loadBannerAd'), 2);
      await sdkSays(tester, lastAsked(), 'onAdLoaded');
      await tester.pump();
      expect(tester.getSize(find.byType(AdWidget)), const Size(400, 90));
    });

    testWidgets('is not asked for once its screen has gone', (tester) async {
      phone(tester);
      await show(tester);
      await sdkSays(tester, lastAsked(), 'onAdFailedToLoad');
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 30));
      expect(sent('loadBannerAd'), 1);
    });
  });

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
