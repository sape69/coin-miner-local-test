
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class HomeAdManager extends ChangeNotifier {
  // ============================================================
  // 🐱 STELLURIINI - HOME AD MANAGER + UMP PRIVACY + SSV
  // ============================================================

  // TEMPORARY GOOGLE TEST REWARDED AD UNIT
  // Used for both Mining Start and Power Boost during suspension.
  //
  // IMPORTANT:
  // Replace with the production IDs after AdMob suspension ends.

  static const String miningRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String powerBoostRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String miningStartPurpose = 'mining_start';
  static const String powerBoostPurpose = 'power_boost';

  // ============================================================
  // CALLBACKS
  // ============================================================

  final void Function()? onMiningStartReward;
  final void Function()? onPowerBoostReward;
  final void Function(String message, LoadAdError error)? onAdLoadError;
  final void Function(String message, AdError error)? onAdShowError;
  final void Function(String purpose)? onAdDismissed;

  void Function(String purpose)? onRewarded;

  HomeAdManager({
    this.onMiningStartReward,
    this.onPowerBoostReward,
    this.onAdLoadError,
    this.onAdShowError,
    this.onAdDismissed,
  });

  // ============================================================
  // PER-PURPOSE AD STATE
  // ============================================================

  final Map<String, RewardedAd> _rewardedAds =
      <String, RewardedAd>{};

  final Map<String, Future<void>> _loadingFutures =
      <String, Future<void>>{};

  final Set<String> _loadingPurposes = <String>{};
  final Set<String> _showingPurposes = <String>{};

  bool _isShowing = false;
  bool _disposed = false;

  String? _lastError;
  String? _lastLoadedPurpose;

  bool _privacyOptionsRequired = false;

  bool get privacyOptionsRequired => _privacyOptionsRequired;

  bool get miningAdFlowActive =>
      _isShowing && _showingPurposes.contains(miningStartPurpose);

  bool get isLoading => _loadingPurposes.isNotEmpty;
  bool get isShowing => _isShowing;

  bool get isReady => _rewardedAds.isNotEmpty;

  String? get loadedPurpose => _lastLoadedPurpose;
  String? get lastError => _lastError;

  bool isReadyFor(String purpose) =>
      _rewardedAds.containsKey(purpose);

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ============================================================
  // INITIALIZATION STATE
  // ============================================================

  Future<void>? _initializationFuture;

  Future<void>? _mobileAdsInitializationFuture;

  bool _mobileAdsInitialized = false;

  bool _consentUpdateRequested = false;

  // ============================================================
  // INITIALIZATION + UMP CONSENT
  // ============================================================

  Future<void> initialize() {
    if (_disposed) {
      return Future<void>.value();
    }

    return _initializationFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    if (_disposed) return;

    debugPrint('🐱 Starting UMP consent initialization.');

    try {
      _consentUpdateRequested = true;

      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          debugPrint(
            '🐱 UMP consent information updated successfully.',
          );

          unawaited(
            _handleConsentInfoUpdateSuccess(),
          );
        },
        (FormError error) {
          debugPrint(
            '🐱 UMP consent information update failed: '
            '${error.errorCode}: ${error.message}',
          );

          unawaited(
            _handleConsentInfoUpdateFailure(),
          );
        },
      );

      await _requestAdsIfAllowed();
    } catch (error, stackTrace) {
      debugPrint(
        '🐱 UMP initialization error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      await _requestAdsIfAllowed();
    }
  }

  // ============================================================
  // CONSENT UPDATE SUCCESS
  // ============================================================

  Future<void> _handleConsentInfoUpdateSuccess() async {
    if (_disposed) return;

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired(
        (FormError? error) {
          if (error != null) {
            debugPrint(
              '🐱 UMP consent form error: '
              '${error.errorCode}: ${error.message}',
            );
          }
        },
      );

      if (_disposed) return;

      debugPrint(
        '🐱 UMP consent form process completed.',
      );

      await _updatePrivacyOptionsStatus();

      if (_disposed) return;

      await _requestAdsIfAllowed();
    } catch (error, stackTrace) {
      debugPrint(
        '🐱 UMP consent form processing error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      await _requestAdsIfAllowed();
    }
  }

  // ============================================================
  // CONSENT UPDATE FAILURE
  // ============================================================

  Future<void> _handleConsentInfoUpdateFailure() async {
    if (_disposed) return;

    debugPrint(
      '🐱 Checking previously stored UMP consent.',
    );

    await _updatePrivacyOptionsStatus();

    if (_disposed) return;

    await _requestAdsIfAllowed();
  }

  // ============================================================
  // PRIVACY OPTIONS STATUS
  // ============================================================

  Future<void> _updatePrivacyOptionsStatus() async {
    if (_disposed || !_consentUpdateRequested) return;

    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();

      if (_disposed) return;

      _privacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;

      debugPrint(
        '🐱 UMP privacy options required: '
        '$_privacyOptionsRequired',
      );

      _safeNotify();
    } catch (error, stackTrace) {
      debugPrint(
        '🐱 Privacy options status error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      _privacyOptionsRequired = false;

      _safeNotify();
    }
  }

  // ============================================================
  // SHOW PRIVACY OPTIONS
  // ============================================================

  Future<void> showPrivacyOptionsForm() async {
    if (_disposed) return;

    if (!_consentUpdateRequested) {
      debugPrint(
        '🐱 UMP consent information has not been requested yet.',
      );
      return;
    }

    try {
      await ConsentForm.showPrivacyOptionsForm(
        (FormError? error) {
          if (error != null) {
            debugPrint(
              '🐱 Privacy options form error: '
              '${error.errorCode}: ${error.message}',
            );
          }
        },
      );

      if (_disposed) return;

      await _updatePrivacyOptionsStatus();

      if (_disposed) return;

      await _requestAdsIfAllowed();
    } catch (error, stackTrace) {
      debugPrint(
        '🐱 Failed to show privacy options form: $error',
      );

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ============================================================
  // CHECK AD REQUEST PERMISSION
  // ============================================================

  Future<bool> _canRequestAds() async {
    if (_disposed || !_consentUpdateRequested) {
      return false;
    }

    try {
      return await ConsentInformation.instance.canRequestAds();
    } catch (error) {
      debugPrint(
        '🐱 UMP canRequestAds check failed: $error',
      );

      return false;
    }
  }

  // ============================================================
  // INITIALIZE ADMOB ONLY AFTER CONSENT CHECK
  // ============================================================

  Future<void> _ensureMobileAdsInitialized() async {
    if (_disposed || _mobileAdsInitialized) return;

    final existingFuture = _mobileAdsInitializationFuture;

    if (existingFuture != null) {
      await existingFuture;
      return;
    }

    final Future<void> initialization =
        MobileAds.instance.initialize().then((_) {
      _mobileAdsInitialized = true;

      debugPrint(
        '🐱 Google Mobile Ads initialized after UMP check.',
      );
    });

    _mobileAdsInitializationFuture = initialization;

    try {
      await initialization;
    } catch (error) {
      _mobileAdsInitializationFuture = null;
      _mobileAdsInitialized = false;

      rethrow;
    }
  }

  // ============================================================
  // REQUEST ADS ONLY WHEN ALLOWED
  // ============================================================

  Future<void> _requestAdsIfAllowed() async {
    if (_disposed) return;

    final bool allowed = await _canRequestAds();

    if (_disposed) return;

    if (!allowed) {
      debugPrint(
        '🐱 UMP: Ad requests are currently not allowed.',
      );

      if (_rewardedAds.isNotEmpty) {
        disposeRewardedAd();
      }

      return;
    }

    debugPrint(
      '🐱 UMP: Ad requests are allowed.',
    );

    try {
      await _ensureMobileAdsInitialized();

      if (_disposed) return;

      await preloadBoth();
    } catch (error, stackTrace) {
      debugPrint(
        '🐱 AdMob startup error: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      _lastError = error.toString();
      _safeNotify();
    }
  }

  // ============================================================
  // AD UNIT ID
  // ============================================================

  String _rewardedAdUnitIdForPurpose(String purpose) {
    switch (purpose) {
      case miningStartPurpose:
        return miningRewardedAdUnitId;

      case powerBoostPurpose:
        return powerBoostRewardedAdUnitId;

      default:
        return miningRewardedAdUnitId;
    }
  }

  // ============================================================
  // SSV OPTIONS
  // ============================================================

  ServerSideVerificationOptions _serverSideOptions(
    String uid,
    String purpose,
  ) {
    return ServerSideVerificationOptions(
      userId: uid,
      customData: '$uid:$purpose',
    );
  }

  // ============================================================
  // LOAD REWARDED AD
  // ============================================================

  Future<void> loadRewardedAd(String purpose) async {
    if (_disposed) return;

    final bool allowed = await _canRequestAds();

    if (_disposed) return;

    if (!allowed) {
      _lastError = 'Ad requests are not allowed by UMP consent.';
      _safeNotify();

      debugPrint(
        '🐱 Rewarded Ad blocked by UMP: $purpose',
      );

      return;
    }

    final uid = _uid;

    if (uid == null || uid.isEmpty) {
      _lastError = 'User is not authenticated.';
      _safeNotify();

      debugPrint(
        '🐱 Cannot load Rewarded Ad: user not authenticated.',
      );

      return;
    }

    if (purpose != miningStartPurpose &&
        purpose != powerBoostPurpose) {
      _lastError = 'Invalid Rewarded Ad purpose.';
      _safeNotify();

      debugPrint(
        '🐱 Invalid Rewarded Ad purpose: $purpose',
      );

      return;
    }

    if (_rewardedAds.containsKey(purpose)) {
      debugPrint(
        '🐱 Rewarded Ad already loaded: $purpose',
      );

      return;
    }

    final existingLoad = _loadingFutures[purpose];

    if (existingLoad != null) {
      await existingLoad;
      return;
    }

    final completer = Completer<void>();

    _loadingFutures[purpose] = completer.future;
    _loadingPurposes.add(purpose);

    _lastError = null;

    _safeNotify();

    final adUnitId = _rewardedAdUnitIdForPurpose(purpose);

    debugPrint(
      '🐱 Loading Rewarded TEST Ad for $purpose. '
      'Ad Unit ID: $adUnitId',
    );

    debugPrint(
      '🐱 SSV userId: $uid',
    );

    debugPrint(
      '🐱 SSV customData: $uid:$purpose',
    );

    try {
      await RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) async {
            if (_disposed) {
              ad.dispose();
              _finishLoading(purpose, completer);
              return;
            }

            try {
              await ad.setServerSideOptions(
                _serverSideOptions(uid, purpose),
              );

              if (_disposed) {
                ad.dispose();
                _finishLoading(purpose, completer);
                return;
              }

              final previous = _rewardedAds[purpose];

              previous?.dispose();

              _rewardedAds[purpose] = ad;
              _lastLoadedPurpose = purpose;
              _lastError = null;

              debugPrint(
                '🐱 Rewarded TEST Ad loaded: $purpose',
              );

              debugPrint(
                '🐱 SSV configuration applied successfully.',
              );

              _safeNotify();
            } catch (error, stackTrace) {
              ad.dispose();

              _lastError =
                  'Failed to configure AdMob SSV: $error';

              debugPrint(
                '❌ Failed to configure AdMob SSV ($purpose): $error',
              );

              debugPrintStack(stackTrace: stackTrace);

              _notifyAdLoadError(
                _lastError!,
                LoadAdError(
                  0,
                  'SSV_CONFIGURATION_FAILED',
                  _lastError!,
                  null,
                ),
              );
            }

            _finishLoading(purpose, completer);
          },
          onAdFailedToLoad: (LoadAdError error) {
            _rewardedAds.remove(purpose)?.dispose();

            _lastError = error.message;

            debugPrint(
              '🐱 Rewarded TEST Ad failed to load ($purpose): $error',
            );

            _notifyAdLoadError(error.message, error);

            _finishLoading(purpose, completer);
          },
        ),
      );
    } catch (error) {
      _rewardedAds.remove(purpose)?.dispose();

      _lastError = error.toString();

      debugPrint(
        '🐱 Rewarded TEST Ad load exception ($purpose): $error',
      );

      _finishLoading(purpose, completer);
    }

    await completer.future;
  }

  // ============================================================
  // FINISH LOADING
  // ============================================================

  void _finishLoading(
    String purpose,
    Completer<void> completer,
  ) {
    _loadingPurposes.remove(purpose);
    _loadingFutures.remove(purpose);

    if (!completer.isCompleted) {
      completer.complete();
    }

    _safeNotify();
  }

  // ============================================================
  // SHOW REWARDED AD
  // ============================================================

  Future<bool> showRewardedAd(String purpose) async {
    if (_disposed) return false;

    final bool allowed = await _canRequestAds();

    if (_disposed || !allowed) {
      debugPrint(
        '🐱 Cannot show Rewarded Ad: UMP permission unavailable.',
      );

      return false;
    }

    final uid = _uid;

    if (uid == null || uid.isEmpty) {
      debugPrint(
        '🐱 Cannot show Rewarded Ad: user not authenticated.',
      );

      return false;
    }

    if (purpose != miningStartPurpose &&
        purpose != powerBoostPurpose) {
      debugPrint(
        '🐱 Invalid Rewarded Ad purpose: $purpose',
      );

      return false;
    }

    if (_isShowing) {
      debugPrint(
        '🐱 Rewarded Ad is already showing.',
      );

      return false;
    }

    final ad = _rewardedAds[purpose];

    if (ad == null) {
      debugPrint(
        '🐱 Rewarded Ad is not ready for purpose: $purpose',
      );

      unawaited(loadRewardedAd(purpose));

      return false;
    }

    _rewardedAds.remove(purpose);

    _isShowing = true;
    _showingPurposes.add(purpose);

    _safeNotify();

    bool rewardEarned = false;

    final completer = Completer<bool>();

    debugPrint(
      '🐱 Rewarded Ad purpose: $purpose',
    );

    debugPrint(
      '🐱 Rewarded Ad UID: $uid',
    );

    ad.fullScreenContentCallback =
        FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {
        debugPrint(
          '🐱 Rewarded Ad shown: $purpose',
        );
      },
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        debugPrint(
          '🐱 Rewarded Ad dismissed: $purpose',
        );

        ad.dispose();

        _finishShowing(
          purpose,
          rewardEarned,
          completer,
        );

        _notifyAdDismissed(purpose);
      },
      onAdFailedToShowFullScreenContent: (
        RewardedAd ad,
        AdError error,
      ) {
        debugPrint(
          '🐱 Rewarded Ad failed to show ($purpose): $error',
        );

        ad.dispose();

        _notifyAdShowError(error.message, error);

        _finishShowing(
          purpose,
          false,
          completer,
        );
      },
      onAdImpression: (RewardedAd ad) {
        debugPrint(
          '🐱 Rewarded Ad impression: $purpose',
        );
      },
      onAdClicked: (RewardedAd ad) {
        debugPrint(
          '🐱 Rewarded Ad clicked: $purpose',
        );
      },
      onAdWillDismissFullScreenContent: (RewardedAd ad) {
        debugPrint(
          '🐱 Rewarded Ad will dismiss: $purpose',
        );
      },
    );

    try {
      ad.show(
        onUserEarnedReward: (
          AdWithoutView ad,
          RewardItem reward,
        ) {
          rewardEarned = true;

          debugPrint(
            '🐱 Reward earned for $purpose.',
          );

          debugPrint(
            '🐱 Reward amount: ${reward.amount}',
          );

          debugPrint(
            '🐱 Reward type: ${reward.type}',
          );

          _notifyReward(purpose);
        },
      );
    } catch (error) {
      debugPrint(
        '🐱 Rewarded Ad show exception ($purpose): $error',
      );

      try {
        ad.dispose();
      } catch (_) {}

      _finishShowing(
        purpose,
        false,
        completer,
      );
    }

    return completer.future;
  }

  // ============================================================
  // REWARD CALLBACKS
  // ============================================================

  void _notifyReward(String purpose) {
    try {
      if (purpose == miningStartPurpose) {
        onMiningStartReward?.call();
      } else if (purpose == powerBoostPurpose) {
        onPowerBoostReward?.call();
      }

      onRewarded?.call(purpose);
    } catch (error) {
      debugPrint(
        '🐱 Reward callback error: $error',
      );
    }
  }

  // ============================================================
  // AD LOAD ERROR CALLBACK
  // ============================================================

  void _notifyAdLoadError(
    String message,
    LoadAdError error,
  ) {
    try {
      onAdLoadError?.call(message, error);
    } catch (callbackError) {
      debugPrint(
        '🐱 onAdLoadError callback error: $callbackError',
      );
    }
  }

  // ============================================================
  // AD SHOW ERROR CALLBACK
  // ============================================================

  void _notifyAdShowError(
    String message,
    AdError error,
  ) {
    try {
      onAdShowError?.call(message, error);
    } catch (callbackError) {
      debugPrint(
        '🐱 onAdShowError callback error: $callbackError',
      );
    }
  }

  // ============================================================
  // AD DISMISSED CALLBACK
  // ============================================================

  void _notifyAdDismissed(String purpose) {
    try {
      onAdDismissed?.call(purpose);
    } catch (error) {
      debugPrint(
        '🐱 onAdDismissed callback error: $error',
      );
    }
  }

  // ============================================================
  // FINISH SHOWING / RELOAD
  // ============================================================

  void _finishShowing(
    String purpose,
    bool rewardEarned,
    Completer<bool> completer,
  ) {
    if (completer.isCompleted) return;

    _isShowing = false;
    _showingPurposes.remove(purpose);

    _safeNotify();

    unawaited(
      loadRewardedAd(purpose),
    );

    completer.complete(rewardEarned);
  }

  // ============================================================
  // PRELOAD
  // ============================================================

  Future<void> preload(String purpose) async {
    if (_disposed || _rewardedAds.containsKey(purpose)) {
      return;
    }

    await loadRewardedAd(purpose);
  }

  Future<void> preloadBoth() async {
    if (_disposed) return;

    final bool allowed = await _canRequestAds();

    if (_disposed || !allowed) {
      debugPrint(
        '🐱 UMP blocked rewarded ad preloading.',
      );

      return;
    }

    await Future.wait<void>(
      <Future<void>>[
        preload(miningStartPurpose),
        preload(powerBoostPurpose),
      ],
    );
  }

  // ============================================================
  // CONVENIENCE METHODS
  // ============================================================

  Future<bool> showMiningStartAd() =>
      showRewardedAd(miningStartPurpose);

  Future<bool> showPowerBoostAd() =>
      showRewardedAd(powerBoostPurpose);

  // ============================================================
  // DISPOSE ADS
  // ============================================================

  void disposeRewardedAd() {
    for (final ad in _rewardedAds.values) {
      try {
        ad.dispose();
      } catch (_) {}
    }

    _rewardedAds.clear();
    _lastLoadedPurpose = null;

    _safeNotify();
  }

  // ============================================================
  // SAFE NOTIFY
  // ============================================================

  void _safeNotify() {
    if (_disposed) return;

    try {
      notifyListeners();
    } catch (error) {
      debugPrint(
        '🐱 notifyListeners error: $error',
      );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _disposed = true;

    _loadingPurposes.clear();
    _loadingFutures.clear();
    _showingPurposes.clear();

    for (final ad in _rewardedAds.values) {
      try {
        ad.dispose();
      } catch (_) {}
    }

    _rewardedAds.clear();
    _isShowing = false;

    super.dispose();
  }
}
