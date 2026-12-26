import 'package:flutter/material.dart';
import 'enemy_model.dart';

class WaveGroup {
  const WaveGroup({
    required this.type,
    required this.count,
    required this.interval,
    this.delayBefore = 0.0,
  });

  final EnemyType type;
  final int count;
  final double interval;
  final double delayBefore;
}

class WaveDefinition {
  const WaveDefinition({
    required this.groups,
    required this.hpMultiplier,
    this.isBossWave = false,
  });

  final List<WaveGroup> groups;
  final double hpMultiplier;
  final bool isBossWave;
}

class MapVisualTheme {
  const MapVisualTheme({
    required this.groundPrimary,
    required this.groundSecondary,
    required this.pathColor,
    required this.pathBorder,
    required this.decorColor,
    required this.badgeColor,
  });

  final Color groundPrimary;
  final Color groundSecondary;
  final Color pathColor;
  final Color pathBorder;
  final Color decorColor;
  final Color badgeColor;
}

class GameMapData {
  const GameMapData({
    required this.id,
    required this.index,
    required this.name,
    required this.subtitle,
    required this.difficultyLabel,
    required this.cols,
    required this.rows,
    required this.startingGold,
    required this.castleHp,
    required this.waypoints, // grid cell coordinates (col, row)
    required this.blockedCells, // decorative rocks/trees that cannot be built on
    required this.waves,
    required this.theme,
  });

  final String id;
  final int index;
  final String name;
  final String subtitle;
  final String difficultyLabel;
  final int cols;
  final int rows;
  final int startingGold;
  final int castleHp;
  final List<({int col, int row})> waypoints;
  final List<({int col, int row})> blockedCells;
  final List<WaveDefinition> waves;
  final MapVisualTheme theme;

  int get totalWaves => waves.length;

  /// Computes every grid cell covered by the polyline path.
  Set<String> computePathCells() {
    final cells = <String>{};
    for (int i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final b = waypoints[i + 1];
      int c = a.col;
      int r = a.row;
      cells.add('$c,$r');
      while (c != b.col || r != b.row) {
        if (c < b.col) {
          c++;
        } else if (c > b.col) {
          c--;
        }
        if (r < b.row) {
          r++;
        } else if (r > b.row) {
          r--;
        }
        cells.add('$c,$r');
      }
    }
    return cells;
  }

  Set<String> computeBlockedSet() {
    return blockedCells.map((e) => '${e.col},${e.row}').toSet();
  }
}

class MapCatalog {
  MapCatalog._();

  static List<WaveDefinition> _generateWaves({
    required int count,
    required double baseScale,
  }) {
    final waves = <WaveDefinition>[];
    for (int w = 1; w <= count; w++) {
      final hpMult = baseScale * (1.0 + (w - 1) * 0.22);
      final isBoss = (w % 5 == 0) || (w == count);
      final groups = <WaveGroup>[];

      if (w == 1) {
        groups.add(const WaveGroup(
          type: EnemyType.infantry,
          count: 7,
          interval: 0.95,
        ));
      } else if (w == 2) {
        groups.add(const WaveGroup(
          type: EnemyType.infantry,
          count: 8,
          interval: 0.85,
        ));
        groups.add(const WaveGroup(
          type: EnemyType.raider,
          count: 4,
          interval: 0.65,
          delayBefore: 1.5,
        ));
      } else if (w == 3) {
        groups.add(const WaveGroup(
          type: EnemyType.raider,
          count: 8,
          interval: 0.55,
        ));
        groups.add(const WaveGroup(
          type: EnemyType.knight,
          count: 3,
          interval: 1.2,
          delayBefore: 1.2,
        ));
      } else if (w == 4) {
        groups.add(const WaveGroup(
          type: EnemyType.infantry,
          count: 10,
          interval: 0.65,
        ));
        groups.add(const WaveGroup(
          type: EnemyType.healer,
          count: 2,
          interval: 1.4,
          delayBefore: 1.0,
        ));
        groups.add(const WaveGroup(
          type: EnemyType.knight,
          count: 4,
          interval: 1.0,
          delayBefore: 0.8,
        ));
      } else {
        // Scaling mid & late waves
        groups.add(WaveGroup(
          type: EnemyType.infantry,
          count: 6 + (w ~/ 2),
          interval: (0.7 - w * 0.02).clamp(0.35, 0.7),
        ));
        groups.add(WaveGroup(
          type: EnemyType.raider,
          count: 5 + (w ~/ 2),
          interval: (0.55 - w * 0.015).clamp(0.28, 0.55),
          delayBefore: 1.0,
        ));
        if (w >= 4) {
          groups.add(WaveGroup(
            type: EnemyType.knight,
            count: 2 + (w ~/ 3),
            interval: 0.95,
            delayBefore: 0.9,
          ));
        }
        if (w >= 6) {
          groups.add(WaveGroup(
            type: EnemyType.healer,
            count: 1 + (w ~/ 4),
            interval: 1.2,
            delayBefore: 0.6,
          ));
        }
        if (w >= 7) {
          groups.add(WaveGroup(
            type: EnemyType.siegeRam,
            count: 1 + (w ~/ 5),
            interval: 1.8,
            delayBefore: 1.0,
          ));
        }
        if (isBoss) {
          groups.add(WaveGroup(
            type: EnemyType.boss,
            count: w == count && count >= 15 ? 2 : 1,
            interval: 2.8,
            delayBefore: 1.4,
          ));
        }
      }

      waves.add(WaveDefinition(
        groups: groups,
        hpMultiplier: hpMult,
        isBossWave: isBoss,
      ));
    }
    return waves;
  }

  static final List<GameMapData> maps = [
    GameMapData(
      id: 'oak_valley',
      index: 0,
      name: 'وادي السنديان',
      subtitle: 'ممر أخضر واسع مثالي لبناء خط دفاعك الأول.',
      difficultyLabel: 'سهل',
      cols: 9,
      rows: 12,
      startingGold: 190,
      castleHp: 20,
      waypoints: const [
        (col: 1, row: 0),
        (col: 1, row: 2),
        (col: 7, row: 2),
        (col: 7, row: 5),
        (col: 1, row: 5),
        (col: 1, row: 8),
        (col: 7, row: 8),
        (col: 7, row: 11),
      ],
      blockedCells: const [
        (col: 4, row: 0),
        (col: 8, row: 1),
        (col: 0, row: 4),
        (col: 4, row: 6),
        (col: 0, row: 10),
        (col: 3, row: 10),
      ],
      waves: _generateWaves(count: 10, baseScale: 1.0),
      theme: const MapVisualTheme(
        groundPrimary: Color(0xFF1A3327),
        groundSecondary: Color(0xFF1F3D2F),
        pathColor: Color(0xFF5A4E3C),
        pathBorder: Color(0xFF3E3528),
        decorColor: Color(0xFF2D6A4F),
        badgeColor: Color(0xFF22C55E),
      ),
    ),
    GameMapData(
      id: 'mirage_dunes',
      index: 1,
      name: 'كثبان السراب',
      subtitle: 'صحراء ذهبية بمسارات متعرجة تختبر توزيع أبراجك.',
      difficultyLabel: 'متوسط',
      cols: 9,
      rows: 12,
      startingGold: 210,
      castleHp: 20,
      waypoints: const [
        (col: 4, row: 0),
        (col: 4, row: 2),
        (col: 1, row: 2),
        (col: 1, row: 6),
        (col: 4, row: 6),
        (col: 4, row: 4),
        (col: 7, row: 4),
        (col: 7, row: 9),
        (col: 2, row: 9),
        (col: 2, row: 11),
      ],
      blockedCells: const [
        (col: 0, row: 0),
        (col: 8, row: 1),
        (col: 8, row: 6),
        (col: 0, row: 8),
        (col: 6, row: 11),
      ],
      waves: _generateWaves(count: 12, baseScale: 1.22),
      theme: const MapVisualTheme(
        groundPrimary: Color(0xFF3A2D1C),
        groundSecondary: Color(0xFF453521),
        pathColor: Color(0xFF8C6D46),
        pathBorder: Color(0xFF5E472B),
        decorColor: Color(0xFFB08952),
        badgeColor: Color(0xFFF59E0B),
      ),
    ),
    GameMapData(
      id: 'frost_peaks',
      index: 2,
      name: 'جبال الصقيع',
      subtitle: 'مضيق جليدي ضيق حيث تشتد هجمات الفرسان وعربات الدكّ.',
      difficultyLabel: 'صعب',
      cols: 9,
      rows: 12,
      startingGold: 230,
      castleHp: 18,
      waypoints: const [
        (col: 7, row: 0),
        (col: 7, row: 3),
        (col: 2, row: 3),
        (col: 2, row: 1),
        (col: 0, row: 1),
        (col: 0, row: 6),
        (col: 6, row: 6),
        (col: 6, row: 9),
        (col: 1, row: 9),
        (col: 1, row: 11),
      ],
      blockedCells: const [
        (col: 4, row: 0),
        (col: 8, row: 5),
        (col: 3, row: 7),
        (col: 8, row: 10),
        (col: 5, row: 11),
      ],
      waves: _generateWaves(count: 15, baseScale: 1.45),
      theme: const MapVisualTheme(
        groundPrimary: Color(0xFF15283B),
        groundSecondary: Color(0xFF1B334A),
        pathColor: Color(0xFF476B8A),
        pathBorder: Color(0xFF2B465E),
        decorColor: Color(0xFF7DD3FC),
        badgeColor: Color(0xFF38BDF8),
      ),
    ),
    GameMapData(
      id: 'volcano_gate',
      index: 3,
      name: 'بوابة البركان',
      subtitle: 'المعركة الأخيرة أمام قلعة الحمم؛ 18 موجة وزعيمان في الختام!',
      difficultyLabel: 'أسطوري',
      cols: 9,
      rows: 12,
      startingGold: 260,
      castleHp: 18,
      waypoints: const [
        (col: 0, row: 1),
        (col: 3, row: 1),
        (col: 3, row: 4),
        (col: 7, row: 4),
        (col: 7, row: 1),
        (col: 5, row: 1),
        (col: 5, row: 7),
        (col: 1, row: 7),
        (col: 1, row: 10),
        (col: 7, row: 10),
        (col: 7, row: 11),
      ],
      blockedCells: const [
        (col: 0, row: 4),
        (col: 8, row: 6),
        (col: 3, row: 8),
        (col: 0, row: 11),
      ],
      waves: _generateWaves(count: 18, baseScale: 1.65),
      theme: const MapVisualTheme(
        groundPrimary: Color(0xFF261419),
        groundSecondary: Color(0xFF321A21),
        pathColor: Color(0xFF5C2B29),
        pathBorder: Color(0xFF991B1B),
        decorColor: Color(0xFFEF4444),
        badgeColor: Color(0xFFEF4444),
      ),
    ),
  ];

  static GameMapData byId(String id) {
    return maps.firstWhere((m) => m.id == id, orElse: () => maps.first);
  }
}
