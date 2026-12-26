class MapRecord {
  const MapRecord({
    this.stars = 0,
    this.bestScore = 0,
    this.bestWave = 0,
    this.completed = false,
  });

  final int stars; // 0..3
  final int bestScore;
  final int bestWave;
  final bool completed;

  MapRecord copyWith({
    int? stars,
    int? bestScore,
    int? bestWave,
    bool? completed,
  }) {
    return MapRecord(
      stars: stars ?? this.stars,
      bestScore: bestScore ?? this.bestScore,
      bestWave: bestWave ?? this.bestWave,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'stars': stars,
        'bestScore': bestScore,
        'bestWave': bestWave,
        'completed': completed,
      };

  factory MapRecord.fromJson(Map<String, dynamic> json) {
    return MapRecord(
      stars: (json['stars'] as num?)?.toInt() ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      bestWave: (json['bestWave'] as num?)?.toInt() ?? 0,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class GameProgress {
  const GameProgress({
    this.mapRecords = const {},
    this.totalEnemiesDefeated = 0,
    this.totalGoldEarned = 0,
    this.totalGamesPlayed = 0,
    this.totalVictories = 0,
    this.hapticsEnabled = true,
    this.showDamageNumbers = true,
    this.autoStartWaves = false,
  });

  final Map<String, MapRecord> mapRecords;
  final int totalEnemiesDefeated;
  final int totalGoldEarned;
  final int totalGamesPlayed;
  final int totalVictories;
  final bool hapticsEnabled;
  final bool showDamageNumbers;
  final bool autoStartWaves;

  int get totalStars =>
      mapRecords.values.fold(0, (sum, record) => sum + record.stars);

  bool isMapUnlocked(int mapIndex, List<String> mapIds) {
    if (mapIndex <= 0) return true;
    final prevId = mapIds[mapIndex - 1];
    return mapRecords[prevId]?.completed ?? false;
  }

  MapRecord recordFor(String mapId) => mapRecords[mapId] ?? const MapRecord();

  GameProgress copyWith({
    Map<String, MapRecord>? mapRecords,
    int? totalEnemiesDefeated,
    int? totalGoldEarned,
    int? totalGamesPlayed,
    int? totalVictories,
    bool? hapticsEnabled,
    bool? showDamageNumbers,
    bool? autoStartWaves,
  }) {
    return GameProgress(
      mapRecords: mapRecords ?? this.mapRecords,
      totalEnemiesDefeated: totalEnemiesDefeated ?? this.totalEnemiesDefeated,
      totalGoldEarned: totalGoldEarned ?? this.totalGoldEarned,
      totalGamesPlayed: totalGamesPlayed ?? this.totalGamesPlayed,
      totalVictories: totalVictories ?? this.totalVictories,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      showDamageNumbers: showDamageNumbers ?? this.showDamageNumbers,
      autoStartWaves: autoStartWaves ?? this.autoStartWaves,
    );
  }

  Map<String, dynamic> toJson() => {
        'mapRecords': mapRecords.map((k, v) => MapEntry(k, v.toJson())),
        'totalEnemiesDefeated': totalEnemiesDefeated,
        'totalGoldEarned': totalGoldEarned,
        'totalGamesPlayed': totalGamesPlayed,
        'totalVictories': totalVictories,
        'hapticsEnabled': hapticsEnabled,
        'showDamageNumbers': showDamageNumbers,
        'autoStartWaves': autoStartWaves,
      };

  factory GameProgress.fromJson(Map<String, dynamic> json) {
    final rawRecords = json['mapRecords'];
    final parsedRecords = <String, MapRecord>{};
    if (rawRecords is Map) {
      for (final entry in rawRecords.entries) {
        if (entry.key is String && entry.value is Map) {
          parsedRecords[entry.key as String] = MapRecord.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
    return GameProgress(
      mapRecords: parsedRecords,
      totalEnemiesDefeated:
          (json['totalEnemiesDefeated'] as num?)?.toInt() ?? 0,
      totalGoldEarned: (json['totalGoldEarned'] as num?)?.toInt() ?? 0,
      totalGamesPlayed: (json['totalGamesPlayed'] as num?)?.toInt() ?? 0,
      totalVictories: (json['totalVictories'] as num?)?.toInt() ?? 0,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      showDamageNumbers: json['showDamageNumbers'] as bool? ?? true,
      autoStartWaves: json['autoStartWaves'] as bool? ?? false,
    );
  }
}
