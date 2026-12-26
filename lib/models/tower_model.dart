import 'package:flutter/material.dart';

enum TowerType {
  archer,
  cannon,
  frost,
  lightning,
}

enum TargetPriority {
  first, // الأقرب للقلعة
  strongest, // الأقوى (أعلى صحة)
  weakest, // الأضعف (أقل صحة)
}

extension TargetPriorityX on TargetPriority {
  String get arabicLabel {
    switch (this) {
      case TargetPriority.first:
        return 'الأقرب للقلعة';
      case TargetPriority.strongest:
        return 'الأقوى';
      case TargetPriority.weakest:
        return 'الأضعف';
    }
  }

  TargetPriority get next {
    switch (this) {
      case TargetPriority.first:
        return TargetPriority.strongest;
      case TargetPriority.strongest:
        return TargetPriority.weakest;
      case TargetPriority.weakest:
        return TargetPriority.first;
    }
  }
}

class TowerLevelStats {
  const TowerLevelStats({
    required this.damage,
    required this.range, // in grid tiles
    required this.fireRate, // shots per second
    required this.upgradeCost,
    this.splashRadius = 0.0, // in grid tiles
    this.slowFactor = 0.0, // 0..1 reduction
    this.slowDuration = 0.0,
    this.chainCount = 0,
    this.critChance = 0.0,
  });

  final double damage;
  final double range;
  final double fireRate;
  final int upgradeCost;
  final double splashRadius;
  final double slowFactor;
  final double slowDuration;
  final int chainCount;
  final double critChance;
}

class TowerBlueprint {
  const TowerBlueprint({
    required this.type,
    required this.name,
    required this.shortName,
    required this.description,
    required this.tip,
    required this.buildCost,
    required this.primaryColor,
    required this.accentColor,
    required this.icon,
    required this.levels,
    this.ignoresArmor = false,
  });

  final TowerType type;
  final String name;
  final String shortName;
  final String description;
  final String tip;
  final int buildCost;
  final Color primaryColor;
  final Color accentColor;
  final IconData icon;
  final List<TowerLevelStats> levels; // index 0 = lvl 1, 1 = lvl 2, 2 = lvl 3
  final bool ignoresArmor;

  TowerLevelStats statsForLevel(int level) {
    final idx = (level - 1).clamp(0, levels.length - 1);
    return levels[idx];
  }
}

class TowerCatalog {
  TowerCatalog._();

  static const Map<TowerType, TowerBlueprint> blueprints = {
    TowerType.archer: TowerBlueprint(
      type: TowerType.archer,
      name: 'برج الرماة',
      shortName: 'رماة',
      description: 'إطلاق سهام سريع بمدى واسع وفرصة ضربات حرجة مع الترقية.',
      tip: 'ممتاز ضد الكشافين السريعين ومعالجي الظل.',
      buildCost: 60,
      primaryColor: Color(0xFF22C55E),
      accentColor: Color(0xFF86EFAC),
      icon: Icons.gps_fixed_rounded,
      levels: [
        TowerLevelStats(
          damage: 16,
          range: 2.8,
          fireRate: 1.5,
          upgradeCost: 55,
          critChance: 0.10,
        ),
        TowerLevelStats(
          damage: 28,
          range: 3.1,
          fireRate: 1.85,
          upgradeCost: 95,
          critChance: 0.20,
        ),
        TowerLevelStats(
          damage: 46,
          range: 3.5,
          fireRate: 2.25,
          upgradeCost: 0,
          critChance: 0.32,
        ),
      ],
    ),
    TowerType.cannon: TowerBlueprint(
      type: TowerType.cannon,
      name: 'برج المدفع',
      shortName: 'مدفع',
      description: 'قذائف ثقيلة تحدث انفجارًا واسعًا يضرب جميع الأعداء القريبين.',
      tip: 'ضعْه عند المنعطفات لضرب أكبر عدد من الأعداء دفعة واحدة.',
      buildCost: 90,
      primaryColor: Color(0xFFFB923C),
      accentColor: Color(0xFFFED7AA),
      icon: Icons.local_fire_department_rounded,
      levels: [
        TowerLevelStats(
          damage: 34,
          range: 2.3,
          fireRate: 0.65,
          upgradeCost: 85,
          splashRadius: 1.15,
        ),
        TowerLevelStats(
          damage: 60,
          range: 2.55,
          fireRate: 0.78,
          upgradeCost: 135,
          splashRadius: 1.4,
        ),
        TowerLevelStats(
          damage: 102,
          range: 2.85,
          fireRate: 0.92,
          upgradeCost: 0,
          splashRadius: 1.7,
        ),
      ],
    ),
    TowerType.frost: TowerBlueprint(
      type: TowerType.frost,
      name: 'برج الصقيع',
      shortName: 'صقيع',
      description: 'بلورات جليدية تبطئ حركة الأعداء وتمنح أبراجك وقتًا مضاعفًا للهجوم.',
      tip: 'ضروري جدًا بجانب برج المدفع لإيقاف الفرسان وعربات الدكّ.',
      buildCost: 75,
      primaryColor: Color(0xFF38BDF8),
      accentColor: Color(0xFFBAE6FD),
      icon: Icons.ac_unit_rounded,
      levels: [
        TowerLevelStats(
          damage: 11,
          range: 2.4,
          fireRate: 1.0,
          upgradeCost: 70,
          splashRadius: 0.75,
          slowFactor: 0.35,
          slowDuration: 2.2,
        ),
        TowerLevelStats(
          damage: 20,
          range: 2.7,
          fireRate: 1.15,
          upgradeCost: 115,
          splashRadius: 0.95,
          slowFactor: 0.45,
          slowDuration: 2.8,
        ),
        TowerLevelStats(
          damage: 34,
          range: 3.0,
          fireRate: 1.35,
          upgradeCost: 0,
          splashRadius: 1.2,
          slowFactor: 0.56,
          slowDuration: 3.4,
        ),
      ],
    ),
    TowerType.lightning: TowerBlueprint(
      type: TowerType.lightning,
      name: 'برج البرق',
      shortName: 'برق',
      description: 'صاعقة سحرية تتنقل بين عدة أعداء وتخترق الدروع الثقيلة بالكامل.',
      tip: 'أقوى سلاح ضد الفرسان المدرعين والزعماء.',
      buildCost: 115,
      primaryColor: Color(0xFFA78BFA),
      accentColor: Color(0xFFDDD6FE),
      icon: Icons.bolt_rounded,
      ignoresArmor: true,
      levels: [
        TowerLevelStats(
          damage: 28,
          range: 2.6,
          fireRate: 0.95,
          upgradeCost: 105,
          chainCount: 2,
        ),
        TowerLevelStats(
          damage: 50,
          range: 2.9,
          fireRate: 1.1,
          upgradeCost: 165,
          chainCount: 3,
        ),
        TowerLevelStats(
          damage: 86,
          range: 3.25,
          fireRate: 1.3,
          upgradeCost: 0,
          chainCount: 4,
        ),
      ],
    ),
  };

  static TowerBlueprint of(TowerType type) => blueprints[type]!;
  static List<TowerBlueprint> get all => TowerType.values.map(of).toList();
}

class PlacedTower {
  PlacedTower({
    required this.id,
    required this.type,
    required this.col,
    required this.row,
    this.level = 1,
    this.priority = TargetPriority.first,
    this.totalInvested = 0,
  });

  final String id;
  final TowerType type;
  final int col;
  final int row;
  int level;
  TargetPriority priority;
  int totalInvested;

  double cooldown = 0.0;
  double angle = 0.0; // radians, rotates toward target
  double recoil = 0.0; // 0..1 visual recoil after shot

  TowerBlueprint get blueprint => TowerCatalog.of(type);
  TowerLevelStats get stats => blueprint.statsForLevel(level);
  bool get canUpgrade => level < blueprint.levels.length;
  int get upgradeCost => canUpgrade ? stats.upgradeCost : 0;
  int get sellValue => (totalInvested * 0.70).round();

  Offset get gridCenter => Offset(col + 0.5, row + 0.5);
}
