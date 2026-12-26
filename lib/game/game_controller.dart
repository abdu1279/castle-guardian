import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/enemy_model.dart';
import '../models/map_data.dart';
import '../models/tower_model.dart';

enum GamePhase {
  playing,
  victory,
  defeat,
}

class Projectile {
  Projectile({
    required this.type,
    required this.position,
    required this.target,
    required this.damage,
    required this.speed,
    required this.color,
    this.splashRadius = 0.0,
    this.slowFactor = 0.0,
    this.slowDuration = 0.0,
    this.isCrit = false,
    this.ignoresArmor = false,
  }) : lastTargetPosition = target.position;

  final TowerType type;
  Offset position;
  final ActiveEnemy target;
  Offset lastTargetPosition;
  final double damage;
  final double speed; // grid tiles per second
  final Color color;
  final double splashRadius;
  final double slowFactor;
  final double slowDuration;
  final bool isCrit;
  final bool ignoresArmor;
  bool done = false;
}

class LightningArc {
  LightningArc({
    required this.points,
    required this.color,
    this.ttl = 0.22,
  }) : maxTtl = ttl;

  final List<Offset> points;
  final Color color;
  double ttl;
  final double maxTtl;
}

class ShockwaveEffect {
  ShockwaveEffect({
    required this.center,
    required this.maxRadius,
    required this.color,
    this.ttl = 0.35,
  }) : maxTtl = ttl;

  final Offset center;
  final double maxRadius;
  final Color color;
  double ttl;
  final double maxTtl;
}

class Particle {
  Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.size,
    required this.ttl,
  }) : maxTtl = ttl;

  Offset position;
  Offset velocity;
  final Color color;
  final double size;
  double ttl;
  final double maxTtl;
}

class FloatingText {
  FloatingText({
    required this.text,
    required this.position,
    required this.color,
    this.isLarge = false,
    this.ttl = 0.85,
  }) : maxTtl = ttl;

  final String text;
  Offset position;
  final Color color;
  final bool isLarge;
  double ttl;
  final double maxTtl;
}

class _QueuedSpawn {
  _QueuedSpawn({
    required this.type,
    required this.spawnAt,
    required this.hpMultiplier,
  });

  final EnemyType type;
  final double spawnAt;
  final double hpMultiplier;
}

class GameController extends ChangeNotifier {
  GameController({
    required this.mapData,
    this.showDamageNumbers = true,
    this.autoStartWaves = false,
    this.onHapticEvent,
  })  : _pathCells = mapData.computePathCells(),
        _blockedCells = mapData.computeBlockedSet(),
        gold = mapData.startingGold,
        castleHp = mapData.castleHp,
        maxCastleHp = mapData.castleHp;

  final GameMapData mapData;
  final Set<String> _pathCells;
  final Set<String> _blockedCells;
  bool showDamageNumbers;
  bool autoStartWaves;
  final void Function(String event)? onHapticEvent;

  final math.Random _rng = math.Random();

  // Game state
  GamePhase phase = GamePhase.playing;
  int gold;
  int totalGoldEarned = 0;
  int castleHp;
  final int maxCastleHp;
  int score = 0;
  int enemiesDefeated = 0;
  int currentWave = 0; // 1-indexed once started, 0 before wave 1
  bool isWaveActive = false;
  bool isPaused = false;
  double speedMultiplier = 1.0;

  // Auto-wave countdown
  double autoWaveCountdown = 0.0;

  // Special ability: Meteor Strike
  static const double meteorCooldownDuration = 22.0;
  static const double meteorRadius = 1.85;
  double meteorCooldown = 0.0;
  bool isTargetingMeteor = false;

  // Selection state
  ({int col, int row})? selectedEmptyCell;
  PlacedTower? selectedTower;

  // Visual timers
  double elapsedTime = 0.0;
  double screenShake = 0.0;
  double _waveTimer = 0.0;
  int _idCounter = 0;

  // Entities
  final List<PlacedTower> towers = [];
  final List<ActiveEnemy> enemies = [];
  final List<Projectile> projectiles = [];
  final List<LightningArc> lightningArcs = [];
  final List<ShockwaveEffect> shockwaves = [];
  final List<Particle> particles = [];
  final List<FloatingText> floatingTexts = [];
  final List<_QueuedSpawn> _spawnQueue = [];

  bool get canStartNextWave =>
      phase == GamePhase.playing &&
      currentWave < mapData.totalWaves &&
      (!isWaveActive || _spawnQueue.isEmpty);

  bool get isMeteorReady => meteorCooldown <= 0.0 && phase == GamePhase.playing;

  double get meteorCooldownProgress =>
      1.0 - (meteorCooldown / meteorCooldownDuration).clamp(0.0, 1.0);

  int get earnedStars {
    if (phase != GamePhase.victory) return 0;
    final ratio = castleHp / maxCastleHp;
    if (ratio >= 0.85) return 3;
    if (ratio >= 0.50) return 2;
    return 1;
  }

  bool isPathCell(int col, int row) => _pathCells.contains('$col,$row');
  bool isBlockedCell(int col, int row) => _blockedCells.contains('$col,$row');

  PlacedTower? towerAt(int col, int row) {
    for (final t in towers) {
      if (t.col == col && t.row == row) return t;
    }
    return null;
  }

  bool canBuildAt(int col, int row) {
    if (col < 0 || col >= mapData.cols || row < 0 || row >= mapData.rows) {
      return false;
    }
    if (isPathCell(col, row) || isBlockedCell(col, row)) return false;
    if (towerAt(col, row) != null) return false;
    return true;
  }

  void clearSelection() {
    selectedEmptyCell = null;
    selectedTower = null;
    isTargetingMeteor = false;
    notifyListeners();
  }

  void togglePause() {
    if (phase != GamePhase.playing) return;
    isPaused = !isPaused;
    notifyListeners();
  }

  void cycleSpeed() {
    if (speedMultiplier < 1.5) {
      speedMultiplier = 2.0;
    } else if (speedMultiplier < 2.5) {
      speedMultiplier = 3.0;
    } else {
      speedMultiplier = 1.0;
    }
    onHapticEvent?.call('light');
    notifyListeners();
  }

  void toggleMeteorTargeting() {
    if (!isMeteorReady) return;
    isTargetingMeteor = !isTargetingMeteor;
    if (isTargetingMeteor) {
      selectedEmptyCell = null;
      selectedTower = null;
    }
    onHapticEvent?.call('light');
    notifyListeners();
  }

  void handleBoardTap(Offset gridPos) {
    if (phase != GamePhase.playing || isPaused) return;

    if (isTargetingMeteor) {
      castMeteorAt(gridPos);
      return;
    }

    final col = gridPos.dx.floor();
    final row = gridPos.dy.floor();
    if (col < 0 || col >= mapData.cols || row < 0 || row >= mapData.rows) {
      clearSelection();
      return;
    }

    final existing = towerAt(col, row);
    if (existing != null) {
      selectedTower = existing;
      selectedEmptyCell = null;
      onHapticEvent?.call('light');
      notifyListeners();
      return;
    }

    if (canBuildAt(col, row)) {
      selectedEmptyCell = (col: col, row: row);
      selectedTower = null;
      onHapticEvent?.call('light');
      notifyListeners();
      return;
    }

    clearSelection();
  }

  bool buildTower(TowerType type, {int? col, int? row}) {
    final targetCol = col ?? selectedEmptyCell?.col;
    final targetRow = row ?? selectedEmptyCell?.row;
    if (targetCol == null || targetRow == null) return false;
    if (!canBuildAt(targetCol, targetRow)) return false;

    final blueprint = TowerCatalog.of(type);
    if (gold < blueprint.buildCost) return false;

    gold -= blueprint.buildCost;
    final tower = PlacedTower(
      id: 't_${++_idCounter}',
      type: type,
      col: targetCol,
      row: targetRow,
      level: 1,
      totalInvested: blueprint.buildCost,
    );
    towers.add(tower);
    selectedEmptyCell = null;
    selectedTower = tower;

    _spawnBurst(tower.gridCenter, blueprint.primaryColor, count: 10);
    onHapticEvent?.call('medium');
    notifyListeners();
    return true;
  }

  bool upgradeSelectedTower() {
    final tower = selectedTower;
    if (tower == null || !tower.canUpgrade) return false;
    final cost = tower.upgradeCost;
    if (gold < cost) return false;

    gold -= cost;
    tower.totalInvested += cost;
    tower.level += 1;

    _spawnBurst(tower.gridCenter, const Color(0xFFF5B942), count: 14);
    floatingTexts.add(FloatingText(
      text: 'ترقية Lv.${tower.level}',
      position: tower.gridCenter + const Offset(0, -0.35),
      color: const Color(0xFFF5B942),
      isLarge: true,
    ));
    onHapticEvent?.call('medium');
    notifyListeners();
    return true;
  }

  int sellSelectedTower() {
    final tower = selectedTower;
    if (tower == null) return 0;
    final refund = tower.sellValue;
    gold += refund;
    towers.remove(tower);
    selectedTower = null;

    _spawnBurst(tower.gridCenter, const Color(0xFFF5B942), count: 8);
    floatingTexts.add(FloatingText(
      text: '+$refund',
      position: tower.gridCenter,
      color: const Color(0xFFF5B942),
    ));
    onHapticEvent?.call('light');
    notifyListeners();
    return refund;
  }

  void cycleSelectedTowerPriority() {
    final tower = selectedTower;
    if (tower == null) return;
    tower.priority = tower.priority.next;
    onHapticEvent?.call('light');
    notifyListeners();
  }

  bool castMeteorAt(Offset gridPos) {
    if (!isMeteorReady) return false;
    isTargetingMeteor = false;
    meteorCooldown = meteorCooldownDuration;
    screenShake = 0.35;

    final meteorDamage = 135.0 + currentWave * 28.0;
    shockwaves.add(ShockwaveEffect(
      center: gridPos,
      maxRadius: meteorRadius,
      color: const Color(0xFFFB923C),
      ttl: 0.45,
    ));
    _spawnBurst(gridPos, const Color(0xFFFB923C), count: 24);
    _spawnBurst(gridPos, const Color(0xFFFEF08A), count: 12);

    for (final enemy in List<ActiveEnemy>.from(enemies)) {
      final dist = (enemy.position - gridPos).distance;
      if (dist <= meteorRadius) {
        enemy.stunTimer = math.max(enemy.stunTimer, 1.35);
        _applyDamage(enemy, meteorDamage, ignoresArmor: true, isCrit: true);
      }
    }

    onHapticEvent?.call('heavy');
    notifyListeners();
    return true;
  }

  bool startNextWave() {
    if (!canStartNextWave) return false;

    // Early-call gold bonus if previous wave still has enemies alive
    if (isWaveActive && enemies.isNotEmpty) {
      final bonus = 15 + currentWave * 2;
      gold += bonus;
      totalGoldEarned += bonus;
      score += bonus * 2;
      final startWp = mapData.waypoints.first;
      floatingTexts.add(FloatingText(
        text: 'مكافأة +$bonus',
        position: Offset(startWp.col + 0.5, startWp.row + 0.5),
        color: const Color(0xFFF5B942),
        isLarge: true,
      ));
    }

    currentWave += 1;
    isWaveActive = true;
    autoWaveCountdown = 0.0;
    _waveTimer = 0.0;

    final waveDef = mapData.waves[currentWave - 1];
    double cursor = 0.15;
    for (final group in waveDef.groups) {
      cursor += group.delayBefore;
      for (int i = 0; i < group.count; i++) {
        _spawnQueue.add(_QueuedSpawn(
          type: group.type,
          spawnAt: cursor,
          hpMultiplier: waveDef.hpMultiplier,
        ));
        cursor += group.interval;
      }
    }

    if (waveDef.isBossWave) {
      onHapticEvent?.call('heavy');
    } else {
      onHapticEvent?.call('light');
    }
    notifyListeners();
    return true;
  }

  void tick(double rawDt) {
    if (phase != GamePhase.playing || isPaused) return;

    // Clamp dt to prevent huge simulation jumps after app backgrounding
    final clampedDt = rawDt.clamp(0.0, 0.05);
    final dt = clampedDt * speedMultiplier;
    elapsedTime += dt;

    if (screenShake > 0) {
      screenShake = math.max(0.0, screenShake - clampedDt * 1.4);
    }

    if (meteorCooldown > 0) {
      meteorCooldown = math.max(0.0, meteorCooldown - dt);
    }

    // 1. Spawn queued enemies
    if (_spawnQueue.isNotEmpty) {
      _waveTimer += dt;
      while (_spawnQueue.isNotEmpty && _spawnQueue.first.spawnAt <= _waveTimer) {
        final next = _spawnQueue.removeAt(0);
        _spawnEnemy(next.type, next.hpMultiplier);
      }
    }

    // 2. Update enemies (movement, status effects, healer aura)
    _updateEnemies(dt);

    // 3. Update towers (targeting & firing)
    _updateTowers(dt);

    // 4. Update projectiles
    _updateProjectiles(dt);

    // 5. Update visual effects
    _updateEffects(clampedDt);

    // 6. Check wave completion & victory
    if (isWaveActive && _spawnQueue.isEmpty && enemies.isEmpty) {
      isWaveActive = false;
      final waveClearBonus = 20 + currentWave * 5;
      gold += waveClearBonus;
      totalGoldEarned += waveClearBonus;
      score += waveClearBonus * 3;

      if (currentWave >= mapData.totalWaves && castleHp > 0) {
        phase = GamePhase.victory;
        score += castleHp * 50;
        onHapticEvent?.call('heavy');
      } else if (autoStartWaves) {
        autoWaveCountdown = 3.0;
      }
    }

    if (!isWaveActive &&
        autoStartWaves &&
        phase == GamePhase.playing &&
        currentWave > 0 &&
        currentWave < mapData.totalWaves) {
      autoWaveCountdown -= clampedDt;
      if (autoWaveCountdown <= 0) {
        startNextWave();
      }
    }

    notifyListeners();
  }

  void _spawnEnemy(EnemyType type, double hpMultiplier) {
    final bp = EnemyCatalog.of(type);
    final start = mapData.waypoints.first;
    final enemy = ActiveEnemy(
      id: 'e_${++_idCounter}',
      type: type,
      maxHp: bp.baseHp * hpMultiplier,
      position: Offset(start.col + 0.5, start.row + 0.5),
    );
    enemies.add(enemy);
  }

  void _updateEnemies(double dt) {
    final waypoints = mapData.waypoints;
    final toRemove = <ActiveEnemy>[];

    for (final enemy in enemies) {
      if (enemy.isDead) {
        toRemove.add(enemy);
        continue;
      }

      if (enemy.hitFlash > 0) {
        enemy.hitFlash = math.max(0.0, enemy.hitFlash - dt * 5.0);
      }
      if (enemy.slowTimer > 0) {
        enemy.slowTimer -= dt;
        if (enemy.slowTimer <= 0) {
          enemy.slowFactor = 0.0;
        }
      }
      if (enemy.stunTimer > 0) {
        enemy.stunTimer = math.max(0.0, enemy.stunTimer - dt);
      }

      // Shadow Healer aura
      final bp = enemy.blueprint;
      if (bp.healAmount > 0 && enemy.stunTimer <= 0) {
        enemy.healTimer -= dt;
        if (enemy.healTimer <= 0) {
          enemy.healTimer = bp.healInterval;
          _triggerHealerAura(enemy);
        }
      }

      // Move along path
      double moveBudget = enemy.effectiveSpeed * dt;
      while (moveBudget > 0 && enemy.waypointIndex < waypoints.length) {
        final wp = waypoints[enemy.waypointIndex];
        final target = Offset(wp.col + 0.5, wp.row + 0.5);
        final delta = target - enemy.position;
        final dist = delta.distance;
        if (dist <= moveBudget) {
          enemy.position = target;
          enemy.distanceTraveled += dist;
          moveBudget -= dist;
          enemy.waypointIndex += 1;
        } else {
          enemy.position += (delta / dist) * moveBudget;
          enemy.distanceTraveled += moveBudget;
          moveBudget = 0;
        }
      }

      // Reached the castle!
      if (enemy.waypointIndex >= waypoints.length) {
        toRemove.add(enemy);
        castleHp = math.max(0, castleHp - bp.castleDamage);
        screenShake = 0.28;
        _spawnBurst(enemy.position, const Color(0xFFEF4444), count: 12);
        floatingTexts.add(FloatingText(
          text: '-${bp.castleDamage} ❤',
          position: enemy.position + const Offset(0, -0.3),
          color: const Color(0xFFEF4444),
          isLarge: true,
        ));
        onHapticEvent?.call('heavy');

        if (castleHp <= 0) {
          phase = GamePhase.defeat;
          break;
        }
      }
    }

    enemies.removeWhere(toRemove.contains);
  }

  void _triggerHealerAura(ActiveEnemy healer) {
    final bp = healer.blueprint;
    bool healedAny = false;
    for (final ally in enemies) {
      if (ally.isDead) continue;
      if ((ally.position - healer.position).distance <= bp.healRadius) {
        if (ally.hp < ally.maxHp) {
          ally.hp = math.min(ally.maxHp, ally.hp + bp.healAmount);
          healedAny = true;
        }
      }
    }
    if (healedAny) {
      shockwaves.add(ShockwaveEffect(
        center: healer.position,
        maxRadius: bp.healRadius,
        color: const Color(0xFF10B981),
        ttl: 0.4,
      ));
    }
  }

  void _updateTowers(double dt) {
    for (final tower in towers) {
      if (tower.recoil > 0) {
        tower.recoil = math.max(0.0, tower.recoil - dt * 5.0);
      }
      if (tower.cooldown > 0) {
        tower.cooldown -= dt;
      }

      final target = _selectTarget(tower);
      if (target == null) continue;

      final dir = target.position - tower.gridCenter;
      tower.angle = math.atan2(dir.dy, dir.dx);

      if (tower.cooldown <= 0) {
        _fireTower(tower, target);
      }
    }
  }

  ActiveEnemy? _selectTarget(PlacedTower tower) {
    final range = tower.stats.range;
    final origin = tower.gridCenter;
    ActiveEnemy? best;

    for (final enemy in enemies) {
      if (enemy.isDead) continue;
      final dist = (enemy.position - origin).distance;
      if (dist > range) continue;

      if (best == null) {
        best = enemy;
        continue;
      }

      switch (tower.priority) {
        case TargetPriority.first:
          if (enemy.distanceTraveled > best.distanceTraveled) best = enemy;
          break;
        case TargetPriority.strongest:
          if (enemy.hp > best.hp) best = enemy;
          break;
        case TargetPriority.weakest:
          if (enemy.hp < best.hp) best = enemy;
          break;
      }
    }
    return best;
  }

  void _fireTower(PlacedTower tower, ActiveEnemy target) {
    final stats = tower.stats;
    final bp = tower.blueprint;
    tower.cooldown = 1.0 / stats.fireRate;
    tower.recoil = 1.0;

    if (tower.type == TowerType.lightning) {
      _fireLightningChain(tower, target);
      return;
    }

    bool isCrit = false;
    double dmg = stats.damage;
    if (stats.critChance > 0 && _rng.nextDouble() < stats.critChance) {
      isCrit = true;
      dmg *= 1.75;
    }

    final projSpeed = switch (tower.type) {
      TowerType.archer => 10.5,
      TowerType.cannon => 6.2,
      TowerType.frost => 7.6,
      TowerType.lightning => 14.0,
    };

    projectiles.add(Projectile(
      type: tower.type,
      position: tower.gridCenter,
      target: target,
      damage: dmg,
      speed: projSpeed,
      color: bp.accentColor,
      splashRadius: stats.splashRadius,
      slowFactor: stats.slowFactor,
      slowDuration: stats.slowDuration,
      isCrit: isCrit,
      ignoresArmor: bp.ignoresArmor,
    ));
  }

  void _fireLightningChain(PlacedTower tower, ActiveEnemy primary) {
    final stats = tower.stats;
    final hitSet = <ActiveEnemy>{primary};
    final points = <Offset>[tower.gridCenter, primary.position];

    double currentDamage = stats.damage;
    _applyDamage(primary, currentDamage, ignoresArmor: true);

    ActiveEnemy current = primary;
    for (int i = 1; i < stats.chainCount; i++) {
      ActiveEnemy? nextTarget;
      double bestDist = 2.1;
      for (final candidate in enemies) {
        if (candidate.isDead || hitSet.contains(candidate)) continue;
        final d = (candidate.position - current.position).distance;
        if (d < bestDist) {
          bestDist = d;
          nextTarget = candidate;
        }
      }
      if (nextTarget == null) break;
      hitSet.add(nextTarget);
      points.add(nextTarget.position);
      currentDamage *= 0.80;
      _applyDamage(nextTarget, currentDamage, ignoresArmor: true);
      current = nextTarget;
    }

    lightningArcs.add(LightningArc(
      points: points,
      color: const Color(0xFFC4B5FD),
    ));
  }

  void _updateProjectiles(double dt) {
    for (final proj in projectiles) {
      if (proj.done) continue;
      if (!proj.target.isDead) {
        proj.lastTargetPosition = proj.target.position;
      }

      final delta = proj.lastTargetPosition - proj.position;
      final dist = delta.distance;
      final step = proj.speed * dt;

      if (dist <= step || dist < 0.12) {
        proj.position = proj.lastTargetPosition;
        proj.done = true;
        _resolveProjectileImpact(proj);
      } else {
        proj.position += (delta / dist) * step;
      }
    }
    projectiles.removeWhere((p) => p.done);
  }

  void _resolveProjectileImpact(Projectile proj) {
    if (proj.splashRadius > 0) {
      shockwaves.add(ShockwaveEffect(
        center: proj.position,
        maxRadius: proj.splashRadius,
        color: proj.type == TowerType.frost
            ? const Color(0xFF38BDF8)
            : const Color(0xFFFB923C),
        ttl: 0.3,
      ));
      _spawnBurst(proj.position, proj.color, count: 8);

      for (final enemy in List<ActiveEnemy>.from(enemies)) {
        if (enemy.isDead) continue;
        if ((enemy.position - proj.position).distance <= proj.splashRadius) {
          if (proj.slowFactor > 0) {
            enemy.slowFactor = math.max(enemy.slowFactor, proj.slowFactor);
            enemy.slowTimer = math.max(enemy.slowTimer, proj.slowDuration);
          }
          _applyDamage(
            enemy,
            proj.damage,
            ignoresArmor: proj.ignoresArmor,
            isCrit: proj.isCrit,
          );
        }
      }
    } else {
      if (!proj.target.isDead) {
        if (proj.slowFactor > 0) {
          proj.target.slowFactor =
              math.max(proj.target.slowFactor, proj.slowFactor);
          proj.target.slowTimer =
              math.max(proj.target.slowTimer, proj.slowDuration);
        }
        _applyDamage(
          proj.target,
          proj.damage,
          ignoresArmor: proj.ignoresArmor,
          isCrit: proj.isCrit,
        );
      }
    }
  }

  void _applyDamage(
    ActiveEnemy enemy,
    double rawDamage, {
    bool ignoresArmor = false,
    bool isCrit = false,
  }) {
    if (enemy.isDead) return;
    final armor = ignoresArmor ? 0.0 : enemy.blueprint.armor;
    final actualDamage = math.max(1.0, rawDamage * (1.0 - armor));
    enemy.hp -= actualDamage;
    enemy.hitFlash = 1.0;

    if (showDamageNumbers) {
      floatingTexts.add(FloatingText(
        text: isCrit ? '${actualDamage.round()}!' : '${actualDamage.round()}',
        position: enemy.position +
            Offset((_rng.nextDouble() - 0.5) * 0.25, -0.25),
        color: isCrit ? const Color(0xFFFACC15) : Colors.white,
        isLarge: isCrit,
        ttl: 0.55,
      ));
    }

    if (enemy.isDead) {
      final reward = enemy.blueprint.reward;
      gold += reward;
      totalGoldEarned += reward;
      enemiesDefeated += 1;
      score += reward * 10;
      _spawnBurst(enemy.position, enemy.blueprint.color, count: 10);
      floatingTexts.add(FloatingText(
        text: '+$reward',
        position: enemy.position + const Offset(0, -0.4),
        color: const Color(0xFFF5B942),
        ttl: 0.85,
      ));
    }
  }

  void _spawnBurst(Offset center, Color color, {int count = 8}) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 0.8 + _rng.nextDouble() * 2.2;
      particles.add(Particle(
        position: center,
        velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
        color: color,
        size: 2.2 + _rng.nextDouble() * 2.6,
        ttl: 0.25 + _rng.nextDouble() * 0.3,
      ));
    }
  }

  void _updateEffects(double dt) {
    for (final arc in lightningArcs) {
      arc.ttl -= dt;
    }
    lightningArcs.removeWhere((a) => a.ttl <= 0);

    for (final sw in shockwaves) {
      sw.ttl -= dt;
    }
    shockwaves.removeWhere((s) => s.ttl <= 0);

    for (final p in particles) {
      p.ttl -= dt;
      p.position += p.velocity * dt;
      p.velocity *= 0.92;
    }
    particles.removeWhere((p) => p.ttl <= 0);

    for (final ft in floatingTexts) {
      ft.ttl -= dt;
      ft.position += Offset(0, -0.75 * dt);
    }
    floatingTexts.removeWhere((f) => f.ttl <= 0);
  }
}
