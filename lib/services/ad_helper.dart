import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdHelper class for managing Google Mobile Ads integration
/// 
/// iOS Ad Unit IDs:
/// - App ID: ca-app-pub-7326763160413413~5053686285
/// - Banner Ad: ca-app-pub-7326763160413413/5537396859
/// - Native Ad: ca-app-pub-7326763160413413/1633316028
/// - Reward Ad: ca-app-pub-7326763160413413/6757650199
/// 
/// Android Ad Unit IDs:
/// - App ID: ca-app-pub-7326763160413413~3746389763
/// - Banner Ad: ca-app-pub-7326763160413413/5141918833
/// - Native Ad: ca-app-pub-7326763160413413/1255957794
/// - Reward Ad: ca-app-pub-7326763160413413/8739642245
/// 
/// To switch to production ads:
/// 1. Set _useTestAds to false
/// 2. Ensure all ad unit IDs are properly configured in AdMob console
/// 3. Test thoroughly before releasing
class AdHelper {
  // Your real Ad Unit IDs (commented for now)
  // static const String _appId = 'ca-app-pub-7326763160413413~3746389763';
  // static const String _nativeAdvancedAdUnitId = 'ca-app-pub-7326763160413413/1255957794'; // Native Advanced Ad
  // static const String _rewardAdUnitId = 'ca-app-pub-7326763160413413/8739642245'; // Reward Ad
  
  // Test Ad Unit IDs for development (currently active)
  static const String _testAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String _testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testNativeAdUnitId = 'ca-app-pub-3940256099942544/2247696110'; // Test Native Ad
  static const String _testRewardAdUnitId = 'ca-app-pub-3940256099942544/5224354917'; // Test Reward Ad
  
  // Flag to determine if we're using test ads or real ads
  // Set to false for production with real ads
  static const bool _useTestAds = false; 
  
  /// Helper method to switch between test and production ads
  /// Call this method to enable/disable test ads
  static bool get useTestAds => _useTestAds;
  
  /// Initialize Mobile Ads SDK
  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
  }
  
  /// Get Banner Ad Unit ID
  static String get bannerAdUnitId {
    if (_useTestAds) {
      return _testBannerAdUnitId;
    }
    
    // Real ad unit IDs (when _useTestAds is false)
    if (Platform.isAndroid) {
      return 'ca-app-pub-7326763160413413/5141918833'; // Android Banner Ad ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-7326763160413413/5537396859'; // iOS Banner Ad ID
    }
    throw UnsupportedError('Unsupported platform');
  }
  
  /// Get Native Advanced Ad Unit ID
  static String get nativeAdUnitId {
    if (_useTestAds) {
      return _testNativeAdUnitId;
    }
    
    // Real ad unit IDs (when _useTestAds is false)
    if (Platform.isAndroid) {
      return 'ca-app-pub-7326763160413413/1255957794'; // Android Native Advanced Ad ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-7326763160413413/1633316028'; // iOS Native Advanced Ad ID
    }
    throw UnsupportedError('Unsupported platform');
  }
  
  /// Get Reward Ad Unit ID
  static String get rewardAdUnitId {
    if (_useTestAds) {
      return _testRewardAdUnitId;
    }
    
    // Real ad unit IDs (when _useTestAds is false)
    if (Platform.isAndroid) {
      return 'ca-app-pub-7326763160413413/8739642245'; // Android Reward Ad ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-7326763160413413/6757650199'; // iOS Reward Ad ID
    }
    throw UnsupportedError('Unsupported platform');
  }
  
  /// Create a Banner Ad
  static BannerAd createBannerAd({
    required AdSize adSize,
    required BannerAdListener listener,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: listener,
    );
  }
  
  /// Create a Native Advanced Ad
  static NativeAd createNativeAd({
    required NativeAdListener listener,
    NativeTemplateStyle? templateStyle,
  }) {
    return NativeAd(
      adUnitId: nativeAdUnitId,
      request: const AdRequest(),
      listener: listener,
      nativeTemplateStyle: templateStyle ?? NativeTemplateStyle(
        templateType: TemplateType.medium,
        mainBackgroundColor: Colors.white,
        cornerRadius: 12.0,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: const Color(0xFF8B5CF6),
          style: NativeTemplateFontStyle.bold,
          size: 16.0,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: Colors.black87,
          style: NativeTemplateFontStyle.bold,
          size: 16.0,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: Colors.black54,
          style: NativeTemplateFontStyle.normal,
          size: 14.0,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: Colors.black38,
          style: NativeTemplateFontStyle.normal,
          size: 12.0,
        ),
      ),
    );
  }
  
  /// Load and show reward ad, then execute callback on completion
  static Future<void> showRewardAdForPdfSave({
    required VoidCallback onAdWatched,
    required VoidCallback onAdFailed,
  }) async {
    RewardedAd? rewardedAd;
    
    // Load the reward ad
    await RewardedAd.load(
      adUnitId: rewardAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          rewardedAd = ad;
          
          // Set up full screen content callback
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              print('Reward ad showed full screen content');
            },
            onAdDismissedFullScreenContent: (ad) {
              print('Reward ad dismissed');
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              print('Reward ad failed to show: $error');
              ad.dispose();
              onAdFailed();
            },
          );
          
          // Show the ad
          ad.show(
            onUserEarnedReward: (ad, reward) {
              print('User earned reward: ${reward.amount} ${reward.type}');
              // User watched the ad, proceed with PDF save
              onAdWatched();
            },
          );
        },
        onAdFailedToLoad: (error) {
          print('Reward ad failed to load: $error');
          onAdFailed();
        },
      ),
    );
  }
  
  /// Get optimal banner ad size for the screen
  static Future<AdSize> getOptimalBannerSize() async {
    return AdSize.banner; // Standard banner size (320x50)
  }
  
  /// Get adaptive banner ad size (requires context)
  static Future<AdSize?> getAdaptiveBannerSize(BuildContext context) async {
    return await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      MediaQuery.of(context).size.width.truncate(),
    );
  }
  
  // Navigator key for accessing context
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}

class BannerAdWidget extends StatefulWidget {
  final AdSize adSize;
  final EdgeInsets? padding;
  
  const BannerAdWidget({
    super.key,
    this.adSize = AdSize.banner,
    this.padding,
  });

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

/// Widget to display native advanced ads
class NativeAdWidget extends StatefulWidget {
  final EdgeInsets? padding;
  final NativeTemplateStyle? templateStyle;
  final double? height;
  
  const NativeAdWidget({
    super.key,
    this.padding,
    this.templateStyle,
    this.height = 320, // Default height for medium template
  });

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  void _loadBannerAd() {
    _bannerAd = AdHelper.createBannerAd(
      adSize: widget.adSize,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          print('Banner ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (ad) => print('Banner ad opened'),
        onAdClosed: (ad) => print('Banner ad closed'),
      ),
    );
    
    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdLoaded || _bannerAd == null) {
      return const SizedBox.shrink(); // Return empty space if ad not loaded
    }

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(8.0),
      child: SizedBox(
        width: widget.adSize.width.toDouble(),
        height: widget.adSize.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadNativeAd();
  }

  void _loadNativeAd() {
    _nativeAd = AdHelper.createNativeAd(
      templateStyle: widget.templateStyle,
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          print('Native ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (ad) => print('Native ad opened'),
        onAdClosed: (ad) => print('Native ad closed'),
      ),
    );
    
    _nativeAd?.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdLoaded || _nativeAd == null) {
      return const SizedBox.shrink(); // Return empty space if ad not loaded
    }

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(8.0),
      height: widget.height,
      child: AdWidget(ad: _nativeAd!),
    );
  }
}
