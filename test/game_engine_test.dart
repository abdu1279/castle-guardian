import 'package:castle_guardian/game/game_controller.dart';
import 'package:castle_guardian/models/enemy_model.dart';
import 'package:castle_guardian/models/map_data.dart';
import 'package:castle_guardian/models/tower_model.dart';
import 'package:castle_guardian/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GameController core mechanics', () {
    test('builds, upgrades, and sells a tower with exact gold math', () {
      final map = MapCatalog.maps.first;
      final controller = GameController(mapData: map);
      final initialGold = controller.gold;

      // Cell (0,0) is empty and buildable on oak_valley
      expect(controller.canBuildAt(0, 0), isTrue);
      // Cell (1,0) is the spawn path cell and must not be buildable
      expect(controller.canBuildAt(1, 0), isFalse);

      final archerCost = TowerCatalog.of(TowerType.archer).buildCost;
      expect(controller.buildTower(TowerType.archer, col: 0, row: 0), isTrue);
      expect(controller.gold, initialGold - archerCost);
      expect(controller.towers.length, 1);

      final tower = controller.selectedTower!;
      final upgradeCost = tower.upgradeCost;
      expect(controller.upgradeSelectedTower(), isTrue);
      expect(tower.level, 2);
      expect(controller.gold, initialGold - archerCost - upgradeCost);

      final expectedRefund = ((archerCost + upgradeCost) * 0.70).round();
      final refund = controller.sellSelectedTower();
      expect(refund, expectedRefund);
      expect(controller.towers, isEmpty);
      expect(controller.gold, initialGold - archerCost - upgradeCost + refund);
    });

    test('spawns enemies, shoots them, and awards gold on defeat', () {
      final map = MapCatalog.maps.first;
      final controller = GameController(mapData: map);

      // Build two archer towers next to the start of the path (path is col=1, row=0..2)
      expect(controller.buildTower(TowerType.archer, col: 0, row: 1), isTrue);
      expect(controller.buildTower(TowerType.archer, col: 2, row: 1), isTrue);

      expect(controller.startNextWave(), isTrue);
      expect(controller.currentWave, 1);
      expect(controller.isWaveActive, isTrue);

      // Simulate 18 seconds in 0.05s steps
      for (int i = 0; i < 360; i++) {
        controller.tick(0.05);
      }

      expect(controller.enemiesDefeated, greaterThan(0));
      expect(controller.totalGoldEarned, greaterThan(0));
    });

    test('meteor strike damages and stuns enemies in radius', () {
      final map = MapCatalog.maps.first;
      final controller = GameController(mapData: map);

      final start = map.waypoints.first;
      final enemyPos = Offset(start.col + 0.5, start.row + 0.5);
      final boss = ActiveEnemy(
        id: 'test_boss',
        type: EnemyType.boss,
        maxHp: 500,
        position: enemyPos,
      );
      controller.enemies.add(boss);

      expect(controller.isMeteorReady, isTrue);
      expect(controller.castMeteorAt(enemyPos), isTrue);
      expect(controller.isMeteorReady, isFalse);
      expect(boss.hp, lessThan(500));
      expect(boss.stunTimer, greaterThan(0));
    });
  });

  group('StorageService persistence', () {
    test('saves and loads battle results and settings', () async {
      SharedPreferences.setMockInitialValues({});
      await StorageService.load();

      await StorageService.recordBattleResult(
        mapId: 'oak_valley',
        victory: true,
        starsEarned: 3,
        score: 2500,
        waveReached: 10,
        enemiesDefeated: 85,
        goldEarned: 1200,
      );

      await StorageService.updateSettings(
        hapticsEnabled: false,
        autoStartWaves: true,
      );

      final reloaded = await StorageService.load();
      expect(reloaded.totalVictories, 1);
      expect(reloaded.totalStars, 3);
      expect(reloaded.recordFor('oak_valley').bestScore, 2500);
      expect(reloaded.hapticsEnabled, isFalse);
      expect(reloaded.autoStartWaves, isTrue);

      final mapIds = MapCatalog.maps.map((m) => m.id).toList();
      expect(reloaded.isMapUnlocked(1, mapIds), isTrue);
    });
  });
}
