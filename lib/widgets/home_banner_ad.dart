import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A quiet, anchored adaptive banner shown only on the Home dashboard.
/// The default unit is Google's official test unit. Replace it with the
/// production AdMob banner unit using --dart-define=BELLORA_BANNER_AD_UNIT_ID=...
class BelloraHomeBannerAd extends StatefulWidget {
  const BelloraHomeBannerAd({super.key});

  @override
  State<BelloraHomeBannerAd> createState() => _BelloraHomeBannerAdState();
}

class _BelloraHomeBannerAdState extends State<BelloraHomeBannerAd> {
  static const String _androidTestUnit = 'ca-app-pub-3940256099942544/9214589741';
  static const String _iosTestUnit = 'ca-app-pub-3940256099942544/2435281174';
  static const String _configuredUnit = String.fromEnvironment(
    'BELLORA_BANNER_AD_UNIT_ID',
    defaultValue: '',
  );

  BannerAd? _banner;
  bool _loaded = false;
  bool _failed = false;

  String get _unitId {
    if (_configuredUnit.trim().isNotEmpty) return _configuredUnit.trim();
    return Platform.isIOS ? _iosTestUnit : _androidTestUnit;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_banner == null && !_failed) _load();
  }

  Future<void> _load() async {
    final width = MediaQuery.sizeOf(context).width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) {
      if (mounted) setState(() => _failed = true);
      return;
    }

    final ad = BannerAd(
      adUnitId: _unitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _banner = ad as BannerAd;
            _loaded = true;
            _failed = false;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _banner = null;
              _loaded = false;
              _failed = true;
            });
          }
        },
      ),
    );
    _banner = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid && !Platform.isIOS) return const SizedBox.shrink();
    final ad = _banner;
    if (!_loaded || ad == null || _failed) return const SizedBox.shrink();

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1, thickness: 0.5),
          SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: Center(child: AdWidget(ad: ad)),
          ),
        ],
      ),
    );
  }
}
