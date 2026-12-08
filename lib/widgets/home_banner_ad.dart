import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kReleaseMode;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A quiet, anchored adaptive banner shown only on the Home dashboard.
/// Release builds receive the production AdMob banner unit through
/// --dart-define. Debug builds retain Google's official test unit.
class BelloraHomeBannerAd extends StatefulWidget {
  final String placement;
  const BelloraHomeBannerAd({super.key, this.placement = 'home'});

  @override
  State<BelloraHomeBannerAd> createState() => _BelloraHomeBannerAdState();
}

class _BelloraHomeBannerAdState extends State<BelloraHomeBannerAd> {
  static const String _androidTestUnit = 'ca-app-pub-3940256099942544/9214589741';
  static const String _iosTestUnit = 'ca-app-pub-3940256099942544/2435281174';
  static const String _homeUnit = 'ca-app-pub-5092722454826299/5903111986';

  static const Map<String, String> _productionUnits = {
    'home': _homeUnit,
    'timetable': 'ca-app-pub-5092722454826299/2692167276',
    'settings': 'ca-app-pub-5092722454826299/6354538124',
    'profiles': 'ca-app-pub-5092722454826299/9291692651',
    'holidays': 'ca-app-pub-5092722454826299/7561350574',
    'health': 'ca-app-pub-5092722454826299/6665529312',
    'score': 'ca-app-pub-5092722454826299/1870040199',
    'backup': 'ca-app-pub-5092722454826299/5426141825',
    'sounds': 'ca-app-pub-5092722454826299/2799978484',
  };

  BannerAd? _banner;
  bool _loaded = false;
  bool _failed = false;

  String get _unitId {
    if (!kReleaseMode) {
      return Platform.isIOS ? _iosTestUnit : _androidTestUnit;
    }
    return _productionUnits[widget.placement] ?? _homeUnit;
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
