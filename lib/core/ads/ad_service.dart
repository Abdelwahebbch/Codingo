import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pfe_test/core/ads/ad_unit_ids.dart';

/// Owns AdMob startup (consent + SDK init) and the interstitial lifecycle.
///
/// Banners are self-contained widgets (see `AppBannerAd`); they only need
/// [ready] to know when they may request an ad.
class AdService {
  /// Show an interstitial after every [interstitialEvery] completed missions.
  static const interstitialEvery = 3;

  final ValueNotifier<bool> ready = ValueNotifier(false);

  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;
  int _completedSinceLastAd = 0;
  bool _started = false;

  /// Gathers consent (UMP, required in the EEA/UK), then starts the SDK.
  /// Safe to call more than once; only the first call does anything.
  Future<void> initialize() async {
    if (_started) return;
    _started = true;

    try {
      await _gatherConsent();
    } catch (e) {
      debugPrint('AdService - consent failed: $e');
    }

    // Ads may still be allowed from a consent decision in a previous session.
    if (!await ConsentInformation.instance.canRequestAds()) return;

    await MobileAds.instance.initialize();
    ready.value = true;
    _loadInterstitial();
  }

  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) {
            debugPrint('AdService - consent form: ${error.message}');
          }
        });
        if (!done.isCompleted) done.complete();
      },
      (error) {
        debugPrint('AdService - consent update: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  void _loadInterstitial() {
    if (!ready.value || _interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdUnitIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('AdService - interstitial load: ${error.message}');
        },
      ),
    );
  }

  /// Counts a completed mission and, every [interstitialEvery] of them,
  /// shows an interstitial. [onDone] always runs exactly once: right away
  /// when no ad is shown, or after the ad is dismissed or fails to show.
  void onMissionCompleted({required VoidCallback onDone}) {
    _completedSinceLastAd++;
    final ad = _interstitial;
    if (_completedSinceLastAd < interstitialEvery || ad == null) {
      _loadInterstitial();
      onDone();
      return;
    }

    _interstitial = null;
    var finished = false;
    void finish(InterstitialAd ad) {
      ad.dispose();
      _loadInterstitial();
      if (finished) return;
      finished = true;
      onDone();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _completedSinceLastAd = 0,
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdService - interstitial show: ${error.message}');
        finish(ad);
      },
    );
    ad.show();
  }
}
