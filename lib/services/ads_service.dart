import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Banner ads for people without Momentum Pro. The app only talks to this,
/// so tests and unsupported platforms never touch the ads plugin.
abstract class AdsService {
  /// Asks for consent where the law requires it and starts the ads SDK.
  /// True when ads may be requested.
  Future<bool> start();

  /// A banner sized for a screen [width] logical pixels wide.
  Widget banner(double width);

  /// True where the person must be able to change their consent later
  /// (for example in Europe), so Settings shows an entry for it.
  Future<bool> privacyOptionsRequired();

  Future<void> showPrivacyOptions();
}

/// Shows no ads.
class NoAdsService implements AdsService {
  const NoAdsService();

  @override
  Future<bool> start() async => false;

  @override
  Widget banner(double width) => const SizedBox.shrink();

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}
}

/// Google AdMob banners, with Google's consent form (UMP) shown first where
/// it is required.
class AdMobAdsService implements AdsService {
  AdMobAdsService({this.bannerUnitId = configuredBannerUnitId});

  // The AdMob banner unit, supplied at build time:
  //   flutter build appbundle --dart-define=ADMOB_BANNER_ID=ca-app-pub-…/…
  static const String configuredBannerUnitId =
      String.fromEnvironment('ADMOB_BANNER_ID');

  /// Google's public test banner: always fills, never earns, safe to tap.
  static const testBannerUnitId = 'ca-app-pub-3940256099942544/9214589741';

  final String bannerUnitId;

  /// The unit to request: the configured one, Google's test unit in debug
  /// builds, and none (no ads) in a release build without a unit.
  String get effectiveUnitId {
    if (bannerUnitId.isNotEmpty) return bannerUnitId;
    return kDebugMode ? testBannerUnitId : '';
  }

  Future<bool>? _started;

  @override
  Future<bool> start() => _started ??= _start();

  Future<bool> _start() async {
    if (effectiveUnitId.isEmpty) return false;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return false;
      await MobileAds.instance.initialize();
      return true;
    } catch (e) {
      debugPrint('Ads did not start: $e');
      return false;
    }
  }

  /// Updates the consent state and shows Google's form if one is due.
  /// Completes either way; whether ads may run is read afterwards.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    // Only the question to Google's servers is timed. Once the form is on
    // screen the person may take as long as they like over it: giving up
    // on them after half a minute left the app without ads for that run,
    // whatever they then answered.
    final noAnswer = Timer(const Duration(seconds: 30), finish);
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        noAnswer.cancel();
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) {
              debugPrint('Consent form: ${error.message}');
            }
            finish();
          });
        } catch (e) {
          debugPrint('Consent form failed: $e');
          finish();
        }
      },
      (error) {
        // Offline, for example. Consent from an earlier run still counts.
        debugPrint('Consent update failed: ${error.message}');
        noAnswer.cancel();
        finish();
      },
    );
    return done.future;
  }

  @override
  Widget banner(double width) =>
      _AdMobBanner(unitId: effectiveUnitId, width: width);

  @override
  Future<bool> privacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });
    } catch (e) {
      debugPrint('Privacy options failed: $e');
    }
  }
}

class _AdMobBanner extends StatefulWidget {
  const _AdMobBanner({required this.unitId, required this.width});

  final String unitId;
  final double width;

  @override
  State<_AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<_AdMobBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  Timer? _tryAgain;
  int _failures = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    BannerAd? ad;
    try {
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
          widget.width.truncate());
      if (!mounted) return;
      if (size != null) {
        ad = BannerAd(
          adUnitId: widget.unitId,
          size: size,
          request: const AdRequest(),
          listener: BannerAdListener(
            onAdLoaded: (_) {
              if (mounted) setState(() => _loaded = true);
            },
            onAdFailedToLoad: (ad, error) {
              debugPrint('Banner did not load: ${error.message}');
              // A banner on show refreshes itself. When a refresh finds no
              // ad, the SDK keeps the one it has and tries again later, so
              // that banner must stay.
              if (!_loaded) _failed(ad);
            },
          ),
        );
        _ad = ad;
        await ad.load();
        return;
      }
    } catch (e) {
      debugPrint('Banner did not load: $e');
      if (_loaded) return;
    }
    _failed(ad);
  }

  /// [ad] did not load: no network, or no ad to show. It is null when the
  /// phone could not even say how big a banner should be. Asks again after
  /// a minute, then two, four, eight, and from then on every sixteen: a
  /// screen left open does not stay without a banner, and a phone with no
  /// network is not asked all the time.
  void _failed(Ad? ad) {
    if (!identical(_ad, ad)) return;
    _ad = null;
    ad?.dispose();
    if (!mounted) return;
    final wait = Duration(minutes: 1 << _failures.clamp(0, 4));
    _failures++;
    _tryAgain?.cancel();
    _tryAgain = Timer(wait, _load);
  }

  @override
  void dispose() {
    _tryAgain?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    // No space is reserved until an ad has actually loaded.
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
