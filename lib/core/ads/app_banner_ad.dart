import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pfe_test/core/ads/ad_service.dart';
import 'package:pfe_test/core/ads/ad_unit_ids.dart';
import 'package:pfe_test/injection_container.dart';

/// Anchored adaptive banner sized to the screen width.
///
/// Takes no space until an ad has loaded, so layouts don't jump around
/// when ads are unavailable (no consent, no fill, offline).
class AppBannerAd extends StatefulWidget {
  const AppBannerAd({super.key});

  @override
  State<AppBannerAd> createState() => _AppBannerAdState();
}

class _AppBannerAdState extends State<AppBannerAd> {
  final _ads = sl<AdService>();
  BannerAd? _banner;
  bool _loaded = false;
  int? _requestedWidth;

  @override
  void initState() {
    super.initState();
    _ads.ready.addListener(_onReady);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  void _onReady() => _load();

  Future<void> _load() async {
    if (!_ads.ready.value) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (width == _requestedWidth) return;
    _requestedWidth = width;

    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width) ??
        AdSize.banner;
    if (!mounted || width != _requestedWidth) return;

    _banner?.dispose();
    setState(() {
      _loaded = false;
      _banner = BannerAd(
        adUnitId: AdUnitIds.banner,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('AppBannerAd - load failed: ${error.message}');
            ad.dispose();
            if (!mounted) return;
            setState(() {
              _banner = null;
              _loaded = false;
            });
          },
        ),
      )..load();
    });
  }

  @override
  void dispose() {
    _ads.ready.removeListener(_onReady);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    if (banner == null || !_loaded) return const SizedBox.shrink();
    return SizedBox(
      width: banner.size.width.toDouble(),
      height: banner.size.height.toDouble(),
      child: AdWidget(ad: banner),
    );
  }
}
