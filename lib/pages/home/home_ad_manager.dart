import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class HomeAdManager extends ChangeNotifier {
  // ============================================================
  // 🐱 STELLURIINI - HOME AD MANAGER
  // ============================================================

  static const String miningRewardedAdUnitId =
      'ca-app-pub-1131012057145658/6674097787';

  static const String powerBoostRewardedAdUnitId =
      'ca-app-pub-1131012057145658/7225738491';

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

  final Map<String, RewardedAd> _rewardedAds = <String, RewardedAd>{};
  final Map<String, Future<void>> _loadingFutures = <String, Future<void>>{};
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

  /// True if at least one rewarded ad is ready. Use [isReadyFor] when the
  /// caller needs to verify a specific ad purpose.
  bool get isReady => _rewardedAds.isNotEmpty;


  String? get loadedPurpose => _lastLoadedPurpose;
  String? get lastError => _lastError;


  bool isReadyFor(String purpose) => _rewardedAds.containsKey(purpose);

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  /// Initializes AdMob and waits for both home rewarded ads to finish loading
  /// (either successfully or with a load error) before returning.
  Future<void> initialize() async {
    if (_disposed) return;

    try {
      await MobileAds.instance.initialize();
      if (_disposed) return;

      await _updatePrivacyOptionsStatus();
      if (_disposed) return;

      debugPrint('🐱 AdMob initialized.');
      await preloadBoth();
    } catch (error) {
      debugPrint('🐱 AdMob initialization error: $error');
      _lastError = error.toString();
      _safeNotify();
    }
  }


  Future<void> _updatePrivacyOptionsStatus() async {
    if (_disposed) return;

    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      if (_disposed) return;

      _privacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;
      _safeNotify();
    } catch (error) {
      debugPrint('🐱 Privacy options status error: $error');
      _privacyOptionsRequired = false;
    }
  }


  Future<void> showPrivacyOptionsForm() async {
    if (_disposed) return;


    try {
      ConsentForm.showPrivacyOptionsForm((FormError? error) async {
        if (error != null) {
          debugPrint(
            '🐱 Privacy options error: ${error.errorCode}: ${error.message}',
          );
        }
        await _updatePrivacyOptionsStatus();
      });
    } catch (error) {
      debugPrint('🐱 Failed to show privacy options form: $error');
    }
  }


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
  // LOAD REWARDED AD
  // ============================================================

  Future<void> loadRewardedAd(String purpose) async {
    if (_disposed) return;

    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      _lastError = 'User is not authenticated.';
      _safeNotify();
      debugPrint('🐱 Cannot load Rewarded Ad: user not authenticated.');
      return;
    }

    if (purpose != miningStartPurpose && purpose != powerBoostPurpose) {
      _lastError = 'Invalid Rewarded Ad purpose.';
      _safeNotify();
      debugPrint('🐱 Invalid Rewarded Ad purpose: $purpose');
      return;
    }

    if (_rewardedAds.containsKey(purpose)) {
      debugPrint('🐱 Rewarded Ad already loaded: $purpose');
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
    debugPrint('🐱 Loading Rewarded Ad for $purpose. Ad Unit ID: $adUnitId');


    try {
      await RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            if (_disposed) {
              ad.dispose();
            } else {
              // Keep the two ad purposes separate. A simultaneous load must not
              // overwrite the other purpose's ad instance.
              final previous = _rewardedAds[purpose];
              previous?.dispose();
              _rewardedAds[purpose] = ad;
              _lastLoadedPurpose = purpose;
              _lastError = null;
              debugPrint('🐱 Rewarded Ad loaded successfully: $purpose');
              _safeNotify();
            }
            _finishLoading(purpose, completer);
          },
          onAdFailedToLoad: (LoadAdError error) {
            _rewardedAds.remove(purpose)?.dispose();
            _lastError = error.message;
            debugPrint('🐱 Rewarded Ad failed to load ($purpose): $error');
            _notifyAdLoadError(error.message, error);
            _finishLoading(purpose, completer);
          },
        ),
      );
    } catch (error) {
      _rewardedAds.remove(purpose)?.dispose();
      _lastError = error.toString();
      debugPrint('🐱 Rewarded Ad load exception ($purpose): $error');
      _finishLoading(purpose, completer);
    }


    await completer.future;
  }


  void _finishLoading(String purpose, Completer<void> completer) {
    _loadingPurposes.remove(purpose);
    _loadingFutures.remove(purpose);
    if (!completer.isCompleted) completer.complete();
    _safeNotify();
  }


  // ============================================================
  // SHOW REWARDED AD
  // ============================================================

  Future<bool> showRewardedAd(String purpose) async {
    if (_disposed) return false;


    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      debugPrint('🐱 Cannot show Rewarded Ad: user not authenticated.');
      return false;
    }

    if (purpose != miningStartPurpose && purpose != powerBoostPurpose) {
      debugPrint('🐱 Invalid Rewarded Ad purpose: $purpose');
      return false;
    }

    if (_isShowing) {
      debugPrint('🐱 Rewarded Ad is already showing.');
      return false;
    }

    final ad = _rewardedAds[purpose];
    if (ad == null) {
      debugPrint('🐱 Rewarded Ad is not ready for purpose: $purpose');
      unawaited(loadRewardedAd(purpose));
      return false;
    }

    _rewardedAds.remove(purpose);
    _isShowing = true;
    _showingPurposes.add(purpose);
    _safeNotify();


    bool rewardEarned = false;
    final completer = Completer<bool>();

    debugPrint('🐱 Rewarded Ad purpose: $purpose');
    debugPrint('🐱 Rewarded Ad UID: $uid');


    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {
        debugPrint('🐱 Rewarded Ad shown: $purpose');
      },
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        debugPrint('🐱 Rewarded Ad dismissed: $purpose');
        ad.dispose();
        _finishShowing(purpose, rewardEarned, completer);
        _notifyAdDismissed(purpose);
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        debugPrint('🐱 Rewarded Ad failed to show ($purpose): $error');
        ad.dispose();
        _notifyAdShowError(error.message, error);
        _finishShowing(purpose, false, completer);
      },
      onAdImpression: (RewardedAd ad) {
        debugPrint('🐱 Rewarded Ad impression: $purpose');
      },
      onAdClicked: (RewardedAd ad) {
        debugPrint('🐱 Rewarded Ad clicked: $purpose');
      },
      onAdWillDismissFullScreenContent: (RewardedAd ad) {
        debugPrint('🐱 Rewarded Ad will dismiss: $purpose');
      },
    );


    try {
      ad.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          rewardEarned = true;
          debugPrint('🐱 Reward earned for $purpose.');
          debugPrint('🐱 Reward amount: ${reward.amount}');
          debugPrint('🐱 Reward type: ${reward.type}');
          _notifyReward(purpose);
        },
      );
    } catch (error) {
      debugPrint('🐱 Rewarded Ad show exception ($purpose): $error');
      try {
        ad.dispose();
      } catch (_) {}
      _finishShowing(purpose, false, completer);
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
      debugPrint('🐱 Reward callback error: $error');
    }
  }


  void _notifyAdLoadError(String message, LoadAdError error) {
    try {
      onAdLoadError?.call(message, error);
    } catch (callbackError) {
      debugPrint('🐱 onAdLoadError callback error: $callbackError');
    }
  }


  void _notifyAdShowError(String message, AdError error) {
    try {
      onAdShowError?.call(message, error);
    } catch (callbackError) {
      debugPrint('🐱 onAdShowError callback error: $callbackError');
    }
  }


  void _notifyAdDismissed(String purpose) {
    try {
      onAdDismissed?.call(purpose);
    } catch (error) {
      debugPrint('🐱 onAdDismissed callback error: $error');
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

    // Reload only the ad that was just consumed. Other purpose ads remain ready.
    unawaited(loadRewardedAd(purpose));
    completer.complete(rewardEarned);
  }


  // ============================================================
  // PRELOAD
  // ============================================================

  Future<void> preload(String purpose) async {
    if (_disposed || _rewardedAds.containsKey(purpose)) return;
    await loadRewardedAd(purpose);
  }


  Future<void> preloadBoth() async {
    if (_disposed) return;
    await Future.wait<void>(<Future<void>>[
      preload(miningStartPurpose),
      preload(powerBoostPurpose),
    ]);
  }


  // ============================================================
  // CONVENIENCE METHODS
  // ============================================================

  Future<bool> showMiningStartAd() => showRewardedAd(miningStartPurpose);
  Future<bool> showPowerBoostAd() => showRewardedAd(powerBoostPurpose);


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
      debugPrint('🐱 notifyListeners error: $error');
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
