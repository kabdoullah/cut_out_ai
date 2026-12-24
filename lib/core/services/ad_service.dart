import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/app_config.dart';

// ID de l'appareil de dev — enregistré comme "test device" pour recevoir des
// pubs test garanties pendant le développement (un compte AdMob neuf a 0 fill
// réel les premiers jours). Google logue cet ID au premier lancement.
const _devTestDeviceId = '0B333FCAF0E527DEF77864FF681146AF';

/// Gère le SDK Google Mobile Ads: init, et cycle de vie des interstitiels.
/// Les banners se créent directement via [AdService.createBannerAd] et vivent
/// dans le widget qui les affiche (elles doivent être disposées par ce widget).
class AdService {
  AdService._();

  static InterstitialAd? _interstitialAd;
  static bool _isLoadingInterstitial = false;
  static DateTime? _lastInterstitialAt;

  /// The interstitial shows at most once in this interval.
  static const interstitialInterval = Duration(minutes: 3);

  static Future<void>? _ready;

  /// Completes once the SDK is initialized. Started by [initialize]; ads are
  /// only requested after it, never before the first frame.
  static Future<void> get ready => _ready ?? initialize();

  /// Starts the SDK in the background. Not awaited at launch: it waits on the
  /// network (up to ~10 s), and the app must not wait with it.
  static Future<void> initialize() => _ready ??= _initialize();

  static Future<void> _initialize() async {
    await _requestTrackingAuthorization();
    await MobileAds.instance.initialize();

    if (kDebugMode) {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(testDeviceIds: [_devTestDeviceId]),
      );
    }
  }

  // Sur iOS 14+, le SDK Ads attend le statut ATT avant de pouvoir servir des
  // pubs personnalisées. Sans ça il retombe sur des pubs non personnalisées.
  static Future<void> _requestTrackingAuthorization() async {
    if (!Platform.isIOS) return;

    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status == TrackingStatus.notDetermined) {
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  static BannerAd createBannerAd({required void Function() onLoaded}) {
    final banner = BannerAd(
      adUnitId: AppConfig.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    );
    banner.load();
    return banner;
  }

  /// Précharge un interstitiel pour un affichage ultérieur via [showInterstitialIfDue].
  static void preloadInterstitialAd() {
    if (_interstitialAd != null || _isLoadingInterstitial) return;
    _isLoadingInterstitial = true;
    ready.then(
      (_) => _loadInterstitial(),
      onError: (_) {
        _isLoadingInterstitial = false;
      },
    );
  }

  static void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingInterstitial = false;
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          _isLoadingInterstitial = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Interstitiel à la sortie du Résultat, au plus une fois toutes les
  /// [interstitialInterval]. Jamais au moment de l'enregistrement, pendant
  /// un détourage, dans une feuille ou dans le module Photo d'identité.
  static void showInterstitialIfDue() {
    final last = _lastInterstitialAt;
    if (last != null &&
        DateTime.now().difference(last) < interstitialInterval) {
      return;
    }
    if (_interstitialAd == null) {
      preloadInterstitialAd();
      return;
    }
    _lastInterstitialAt = DateTime.now();
    _showInterstitialAd();
  }

  /// Affiche l'interstitiel préchargé s'il est prêt, puis en précharge un nouveau.
  static void _showInterstitialAd() {
    final ad = _interstitialAd;
    if (ad == null) {
      preloadInterstitialAd();
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        preloadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
        preloadInterstitialAd();
      },
    );
    ad.show();
  }
}
