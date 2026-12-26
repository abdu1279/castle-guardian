import 'package:flutter/material.dart';

enum EnemyType {
  infantry,
  raider,
  knight,
  siegeRam,
  healer,
  boss,
}

class EnemyBlueprint {
  const EnemyBlueprint({
    required this.type,
    required this.name,
    required this.description,
    required this.weakness,
    required this.baseHp,
    required this.speed, // grid tiles per second
    required this.armor, // 0..0.6 physical damage reduction
    required this.reward,
    required this.castleDamage,
    required this.radius, // relative to tile size
    required this.color,
    required this.accentColor,
    this.healAmount = 0.0,
    this.healInterval = 0.0,
    this.healRadius = 0.0,
  });

  final EnemyType type;
  final String name;
  final String description;
  final String weakness;
  final double baseHp;
  final double speed;
  final double armor;
  final int reward;
  final int castleDamage;
  final double radius;
  final Color color;
  final Color accentColor;
  final double healAmount;
  final double healInterval;
  final double healRadius;
}

class EnemyCatalog {
  EnemyCatalog._();

  static const Map<EnemyType, EnemyBlueprint> blueprints = {
    EnemyType.infantry: EnemyBlueprint(
      type: EnemyType.infantry,
      name: 'جندي مشاة',
      description: 'مقاتل متوازن يتقدم ضمن مجموعات منتظمة نحو القلعة.',
      weakness: 'ضعيف أمام جميع الأبراج وخاصة برج المدفع.',
      baseHp: 58,
      speed: 1.15,
      armor: 0.0,
      reward: 10,
      castleDamage: 1,
      radius: 0.28,
      color: Color(0xFFEF4444),
      accentColor: Color(0xFFFCA5A5),
    ),
    EnemyType.raider: EnemyBlueprint(
      type: EnemyType.raider,
      name: 'كشاف سريع',
      description: 'يندفع بسرعة عالية لمحاولة اختراق الدفاعات قبل تدميره.',
      weakness: 'برج الصقيع وبرج الرماة السريع.',
      baseHp: 42,
      speed: 2.05,
      armor: 0.0,
      reward: 12,
      castleDamage: 1,
      radius: 0.24,
      color: Color(0xFFFACC15),
      accentColor: Color(0xFFFEF08A),
    ),
    EnemyType.knight: EnemyBlueprint(
      type: EnemyType.knight,
      name: 'فارس مدرع',
      description: 'يرتدي درعًا فولاذيًا يمتص 40% من الضرر العادي.',
      weakness: 'برج البرق الذي يخترق الدروع بالكامل.',
      baseHp: 155,
      speed: 0.85,
      armor: 0.40,
      reward: 20,
      castleDamage: 2,
      radius: 0.33,
      color: Color(0xFF94A3B8),
      accentColor: Color(0xFFE2E8F0),
    ),
    EnemyType.siegeRam: EnemyBlueprint(
      type: EnemyType.siegeRam,
      name: 'عربة دكّ',
      description: 'آلة حصار بطيئة لكنها شديدة التحمل وتلحق 3 أضرار بالقلعة.',
      weakness: 'تبطيئها ببرج الصقيع مع قصف مكثف بالمدفع والبرق.',
      baseHp: 320,
      speed: 0.62,
      armor: 0.25,
      reward: 35,
      castleDamage: 3,
      radius: 0.38,
      color: Color(0xFFB45309),
      accentColor: Color(0xFFF59E0B),
    ),
    EnemyType.healer: EnemyBlueprint(
      type: EnemyType.healer,
      name: 'معالج الظل',
      description: 'يطلق هالة خضراء تعالج الأعداء القريبين منه كل بضع ثوانٍ.',
      weakness: 'استهدفه مبكرًا ببرج الرماة أو البرق المتسلسل.',
      baseHp: 105,
      speed: 1.0,
      armor: 0.10,
      reward: 22,
      castleDamage: 1,
      radius: 0.29,
      color: Color(0xFF10B981),
      accentColor: Color(0xFF6EE7B7),
      healAmount: 24,
      healInterval: 3.0,
      healRadius: 1.7,
    ),
    EnemyType.boss: EnemyBlueprint(
      type: EnemyType.boss,
      name: 'زعيم الموجة',
      description: 'قائد جيش الغزاة بصحة هائلة ودرع قوي يهدد القلعة بـ 5 أضرار.',
      weakness: 'اجمع بين الصقيع للتبطيء والبرق والنيازك للقضاء عليه.',
      baseHp: 820,
      speed: 0.58,
      armor: 0.30,
      reward: 95,
      castleDamage: 5,
      radius: 0.44,
      color: Color(0xFFDC2626),
      accentColor: Color(0xFFF5B942),
    ),
  };

  static EnemyBlueprint of(EnemyType type) => blueprints[type]!;
  static List<EnemyBlueprint> get all => EnemyType.values.map(of).toList();
}

class ActiveEnemy {
  ActiveEnemy({
    required this.id,
    required this.type,
    required this.maxHp,
    required this.position,
  }) : hp = maxHp;

  final String id;
  final EnemyType type;
  final double maxHp;
  double hp;
  Offset position; // in grid coordinates (e.g., 1.5, 2.5)
  int waypointIndex = 1;
  double distanceTraveled = 0.0;

  double slowFactor = 0.0; // 0..0.6
  double slowTimer = 0.0;
  double stunTimer = 0.0;
  double hitFlash = 0.0;
  double healTimer = 1.5;

  EnemyBlueprint get blueprint => EnemyCatalog.of(type);
  bool get isDead => hp <= 0;
  double get hpRatio => (hp / maxHp).clamp(0.0, 1.0);
  double get effectiveSpeed {
    if (stunTimer > 0) return 0.0;
    return blueprint.speed * (1.0 - slowFactor);
  }
}
