import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ads_service.dart';
import '../theme/app_theme.dart';

/// Banner ad — sticky bottom banner by default, or an in-content
/// slot when [size] is given (e.g. AdSize.mediumRectangle).
/// Ad load na ho to khud chhup jata hai; quiz/button cover nahi
/// karta. Test IDs AdsService mein hain.
class BannerAdWidget extends StatefulWidget {
  final AdSize size;
  const BannerAdWidget({super.key, this.size = AdSize.banner});
  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  @override
  void initState() {
    super.initState();
    if (!AdsService.initialized) return; // tests / ads off: no slot
    _bannerAd = BannerAd(
      size: widget.size,
      adUnitId: AdsService.bannerAdUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          if (mounted) setState(() => _bannerAd = null);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _bannerAd;
    if (ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Container(
        alignment: Alignment.center,
        width: double.infinity,
        height: widget.size.height.toDouble(),
        color: Colors.white,
        child: AdWidget(ad: ad),
      ),
    );
  }
}

/// In-content ad place, website jaisa: 'Advertisement' label upar,
/// phir medium-rectangle slot. Ad na bhare to slot collapse.
class AdSlot extends StatelessWidget {
  const AdSlot({super.key});
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Text('Advertisement',
              style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
          SizedBox(height: 4),
          BannerAdWidget(size: AdSize.mediumRectangle),
        ],
      ),
    );
  }
}
