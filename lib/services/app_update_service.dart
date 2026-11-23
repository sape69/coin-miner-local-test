import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// ============================================================
// 🐱 STELLURIINI - APP UPDATE SERVICE
// ============================================================
//
// Firestore:
//   Collection: app_config
//   Document:   latestVersion
//
// Fields:
//   version:       "1.0.5"
//   buildNumber:   6
//   minimumVersion:"1.0.0"
//   forceUpdate:   false
//   updateUrl:     Google Play URL
//
// minimumVersion = oldest supported app version.
// forceUpdate=true makes updating mandatory for users below it.
//
// ============================================================

class AppUpdateService {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String defaultUpdateUrl =
      'https://play.google.com/store/apps/details?id=com.stelluriini.app';

  static const String _collectionName = 'app_config';
  static const String _documentName = 'latestVersion';

  // ============================================================
  // CHECK FOR UPDATE
  // ============================================================

  Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();

      final String currentVersion = packageInfo.version.trim();
      final int currentBuild =
          int.tryParse(packageInfo.buildNumber.trim()) ?? 0;

      if (currentVersion.isEmpty) {
        return null;
      }

      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _firestore
              .collection(_collectionName)
              .doc(_documentName)
              .get(const GetOptions(source: Source.server));

      if (!snapshot.exists) {
        return null;
      }

      final Map<String, dynamic>? data = snapshot.data();
      if (data == null) {
        return null;
      }

      final String latestVersion = data['version']?.toString().trim() ?? '';
      if (latestVersion.isEmpty) {
        return null;
      }

      final int latestBuild = _parseInt(data['buildNumber']) ?? 0;

      final String minimumVersion =
          data['minimumVersion']?.toString().trim() ?? '';
      final bool forceUpdate = data['forceUpdate'] == true;

      final String firestoreUpdateUrl =
          data['updateUrl']?.toString().trim() ?? '';
      final String updateUrl = firestoreUpdateUrl.isNotEmpty
          ? firestoreUpdateUrl
          : defaultUpdateUrl;

      final bool belowMinimumVersion = minimumVersion.isNotEmpty &&
          compareVersions(currentVersion, minimumVersion) < 0;

      final bool isMandatoryUpdate = forceUpdate && belowMinimumVersion;

      final int versionComparison =
          compareVersions(currentVersion, latestVersion);

      final bool updateAvailable;
      if (versionComparison < 0) {
        updateAvailable = true;
      } else if (versionComparison > 0) {
        updateAvailable = false;
      } else {
        updateAvailable = latestBuild > 0 && latestBuild > currentBuild;
      }

      if (!updateAvailable && !isMandatoryUpdate) {
        return null;
      }

      return AppUpdateInfo(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        latestVersion: latestVersion,
        latestBuildNumber: latestBuild,
        minimumVersion: minimumVersion,
        isMandatory: isMandatoryUpdate,
        updateUrl: updateUrl,
      );
    } catch (_) {
      // Update check must never block app startup.
      return null;
    }
  }

  // ============================================================
  // OPEN GOOGLE PLAY
  // ============================================================

  Future<bool> openUpdateUrl(String updateUrl) async {
    final Uri? uri = Uri.tryParse(updateUrl.trim());

    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      return false;
    }

    if (!await canLaunchUrl(uri)) {
      return false;
    }

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ============================================================
  // VERSION COMPARISON
  // ============================================================

  // Returns:
  // -1 = first version is older
  //  0 = versions are equal
  //  1 = first version is newer

  static int compareVersions(String first, String second) {
    final List<int> firstParts = _versionParts(first);
    final List<int> secondParts = _versionParts(second);

    final int length =
        firstParts.length > secondParts.length
            ? firstParts.length
            : secondParts.length;

    for (int i = 0; i < length; i++) {
      final int firstValue = i < firstParts.length ? firstParts[i] : 0;
      final int secondValue = i < secondParts.length ? secondParts[i] : 0;

      if (firstValue < secondValue) {
        return -1;
      }
      if (firstValue > secondValue) {
        return 1;
      }
    }

    return 0;
  }

  // ============================================================
  // VERSION PARTS
  // ============================================================

  static List<int> _versionParts(String version) {
    final String cleaned = version.trim().split('+').first;

    if (cleaned.isEmpty) {
      return const <int>[0];
    }

    return cleaned
        .split('.')
        .map((String part) => int.tryParse(part.trim()) ?? 0)
        .toList();
  }

  // ============================================================
  // INTEGER PARSER
  // ============================================================

  static int? _parseInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value.trim());
    }

    return null;
  }
}

// ============================================================
// 🐱 UPDATE INFORMATION
// ============================================================

class AppUpdateInfo {
  final String currentVersion;
  final int currentBuildNumber;

  final String latestVersion;
  final int latestBuildNumber;

  final String minimumVersion;
  final bool isMandatory;

  final String updateUrl;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.currentBuildNumber,
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minimumVersion,
    required this.isMandatory,
    required this.updateUrl,
  });
}
