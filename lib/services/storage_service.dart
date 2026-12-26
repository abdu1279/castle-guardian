import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_progress.dart';

class StorageService {
  StorageService._();

  static const String _progressKey = 'castle_guardian_progress_v1';

  static final ValueNotifier<GameProgress> progressNotifier =
      ValueNotifier<GameProgress>(const GameProgress());

  static GameProgress get current => progressNotifier.value;

  static Future<GameProgress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_progressKey);
      if (raw == null || raw.isEmpty) {
        progressNotifier.value = const GameProgress();
        return progressNotifier.value;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final loaded = GameProgress.fromJson(decoded);
        progressNotifier.value = loaded;
        return loaded;
      }
    } catch (_) {
      // Fallback safely to default progress if storage is corrupted.
    }
    progressNotifier.value = const GameProgress();
    return progressNotifier.value;
  }

  static Future<bool> save(GameProgress progress) async {
    progressNotifier.value = progress;
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_progressKey, jsonEncode(progress.toJson()));
    } catch (_) {
      return false;
    }
  }

  static Future<GameProgress> recordBattleResult({
    required String mapId,
    required bool victory,
    required int starsEarned,
    required int score,
    required int waveReached,
    required int enemiesDefeated,
    required int goldEarned,
  }) async {
    final prev = current;
    final oldRecord = prev.recordFor(mapId);
    final updatedRecord = MapRecord(
      stars: victory
          ? (starsEarned > oldRecord.stars ? starsEarned : oldRecord.stars)
          : oldRecord.stars,
      bestScore: score > oldRecord.bestScore ? score : oldRecord.bestScore,
      bestWave: waveReached > oldRecord.bestWave
          ? waveReached
          : oldRecord.bestWave,
      completed: oldRecord.completed || victory,
    );

    final updatedRecords = Map<String, MapRecord>.from(prev.mapRecords)
      ..[mapId] = updatedRecord;

    final next = prev.copyWith(
      mapRecords: updatedRecords,
      totalEnemiesDefeated: prev.totalEnemiesDefeated + enemiesDefeated,
      totalGoldEarned: prev.totalGoldEarned + goldEarned,
      totalGamesPlayed: prev.totalGamesPlayed + 1,
      totalVictories: prev.totalVictories + (victory ? 1 : 0),
    );
    await save(next);
    return next;
  }

  static Future<void> updateSettings({
    bool? hapticsEnabled,
    bool? showDamageNumbers,
    bool? autoStartWaves,
  }) async {
    final next = current.copyWith(
      hapticsEnabled: hapticsEnabled,
      showDamageNumbers: showDamageNumbers,
      autoStartWaves: autoStartWaves,
    );
    await save(next);
  }

  static Future<void> resetAll() async {
    const fresh = GameProgress();
    progressNotifier.value = fresh;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_progressKey);
    } catch (_) {
      // Ignore storage errors on reset.
    }
  }
}
