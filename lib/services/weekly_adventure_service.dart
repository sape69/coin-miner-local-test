
import 'package:cloud_functions/cloud_functions.dart';

// ============================================================
// STELLURIINI - WEEKLY ADVENTURE DATA
// ============================================================

class WeeklyAdventureDiscovery {
  final String id;
  final int day;
  final String title;
  final String description;
  final String itemName;
  final bool unlocked;
  final bool activityRecordedForDay;

  const WeeklyAdventureDiscovery({
    required this.id,
    required this.day,
    required this.title,
    required this.description,
    required this.itemName,
    required this.unlocked,
    required this.activityRecordedForDay,
  });

  factory WeeklyAdventureDiscovery.fromMap(
    Map<String, dynamic> map,
  ) {
    return WeeklyAdventureDiscovery(
      id: map['id']?.toString() ?? '',
      day: _toInt(map['day']),
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      itemName: map['itemName']?.toString() ?? '',
      unlocked: map['unlocked'] == true,
      activityRecordedForDay:
          map['activityRecordedForDay'] == true,
    );
  }
}

// ============================================================
// WEEKLY ADVENTURE RESPONSE
// ============================================================

class WeeklyAdventureData {
  final bool success;
  final String adventureId;
  final String title;
  final String weekId;
  final DateTime? weekStartsAt;
  final DateTime? weekEndsAt;
  final int currentDay;
  final List<String> unlockedDiscoveryIds;
  final List<int> unlockedDays;
  final bool completed;
  final List<WeeklyAdventureDiscovery> discoveries;
  final List<String> newlyUnlocked;
  final bool badgeEarned;
  final String rewardType;

  const WeeklyAdventureData({
    required this.success,
    required this.adventureId,
    required this.title,
    required this.weekId,
    required this.weekStartsAt,
    required this.weekEndsAt,
    required this.currentDay,
    required this.unlockedDiscoveryIds,
    required this.unlockedDays,
    required this.completed,
    required this.discoveries,
    required this.newlyUnlocked,
    required this.badgeEarned,
    required this.rewardType,
  });

  factory WeeklyAdventureData.fromMap(
    Map<String, dynamic> map,
  ) {
    final List<dynamic> rawDiscoveries =
        map['discoveries'] is List
            ? map['discoveries'] as List
            : <dynamic>[];

    final List<dynamic> rawUnlockedIds =
        map['unlockedDiscoveryIds'] is List
            ? map['unlockedDiscoveryIds'] as List
            : <dynamic>[];

    final List<dynamic> rawUnlockedDays =
        map['unlockedDays'] is List
            ? map['unlockedDays'] as List
            : <dynamic>[];

    final List<dynamic> rawNewlyUnlocked =
        map['newlyUnlocked'] is List
            ? map['newlyUnlocked'] as List
            : <dynamic>[];

    return WeeklyAdventureData(
      success: map['success'] == true,
      adventureId: map['adventureId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      weekId: map['weekId']?.toString() ?? '',
      weekStartsAt: _toDateTime(map['weekStartsAt']),
      weekEndsAt: _toDateTime(map['weekEndsAt']),
      currentDay: _toInt(map['currentDay']),
      unlockedDiscoveryIds: rawUnlockedIds
          .map((value) => value.toString())
          .toList(growable: false),
      unlockedDays: rawUnlockedDays
          .map(_toInt)
          .toList(growable: false),
      completed: map['completed'] == true,
      discoveries: rawDiscoveries
          .whereType<Map>()
          .map(
            (value) => WeeklyAdventureDiscovery.fromMap(
              Map<String, dynamic>.from(value),
            ),
          )
          .toList(growable: false),
      newlyUnlocked: rawNewlyUnlocked
          .map((value) => value.toString())
          .toList(growable: false),
      badgeEarned: map['badgeEarned'] == true,
      rewardType: map['rewardType']?.toString() ?? '',
    );
  }

  int get discoveredCount => unlockedDiscoveryIds.length;

  int get totalDiscoveries => discoveries.length;

  double get progress {
    if (totalDiscoveries == 0) {
      return 0;
    }

    return discoveredCount / totalDiscoveries;
  }

  WeeklyAdventureDiscovery? get currentDiscovery {
    for (final discovery in discoveries) {
      if (discovery.day == currentDay) {
        return discovery;
      }
    }

    return null;
  }
}

// ============================================================
// SAFE CONVERTERS
// ============================================================

int _toInt(dynamic value) {
  if (value is int) {
    return value;
  }

  if (value is num) {
    return value.toInt();
  }

  if (value is String) {
    return int.tryParse(value) ?? 0;
  }

  return 0;
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) {
    return value;
  }

  if (value is String) {
    return DateTime.tryParse(value);
  }

  return null;
}

// ============================================================
// WEEKLY ADVENTURE SERVICE
// ============================================================

class WeeklyAdventureService {
  WeeklyAdventureService({
    FirebaseFunctions? functions,
  }) : _functions = functions ??
            FirebaseFunctions.instanceFor(
              region: 'us-central1',
            );

  final FirebaseFunctions _functions;

  // ----------------------------------------------------------
  // LOAD CURRENT WEEK
  // ----------------------------------------------------------

  Future<WeeklyAdventureData> loadAdventure() async {
    final HttpsCallable callable =
        _functions.httpsCallable(
      'getWeeklyAdventure',
    );

    final HttpsCallableResult<dynamic> result =
        await callable.call();

    final dynamic response = result.data;

    if (response is! Map) {
      throw const FormatException(
        'Weekly Adventure returned an invalid response.',
      );
    }

    final Map<String, dynamic> responseMap =
        Map<String, dynamic>.from(response);

    final WeeklyAdventureData adventure =
        WeeklyAdventureData.fromMap(responseMap);

    if (!adventure.success) {
      throw const FormatException(
        'Weekly Adventure could not be loaded.',
      );
    }

    if (adventure.discoveries.length != 7) {
      throw const FormatException(
        'Weekly Adventure must contain seven discoveries.',
      );
    }

    return adventure;
  }
}
