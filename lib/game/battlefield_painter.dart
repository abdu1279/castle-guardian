import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/enemy_model.dart';
import '../models/tower_model.dart';
import 'game_controller.dart';

class BattlefieldPainter extends CustomPainter {
  BattlefieldPainter({required this.controller}) : super(repaint: controller);

  final GameController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final map = controller.mapData;
    final tileW = size.width / map.cols;
    final tileH = size.height / map.rows;
    final tile = math.min(tileW, tileH);

    // Subtle screen shake offset
    if (controller.screenShake > 0) {
      final mag = controller.screenShake * 10.0;
      final dx = math.sin(controller.elapsedTime * 55) * mag;
      final dy = math.cos(controller.elapsedTime * 48) * mag;
      canvas.save();
      canvas.translate(dx, dy);
    }

    _drawGridAndTerrain(canvas, size, tileW, tileH);
    _drawPath(canvas, tileW, tileH, tile);
    _drawDecorations(canvas, tileW, tileH, tile);
    _drawPortalAndCastle(canvas, tileW, tileH, tile);
    _drawSelectionHints(canvas, tileW, tileH, tile);
    _drawTowers(canvas, tileW, tileH, tile);
    _drawEnemies(canvas, tileW, tileH, tile);
    _drawProjectilesAndLightning(canvas, tileW, tileH, tile);
    _drawShockwavesAndParticles(canvas, tileW, tileH, tile);
    _drawFloatingTexts(canvas, tileW, tileH);

    if (controller.isTargetingMeteor) {
      _drawMeteorTargetingOverlay(canvas, size);
    }

    if (controller.screenShake > 0) {
      canvas.restore();
    }
  }

  void _drawGridAndTerrain(
      Canvas canvas, Size size, double tileW, double tileH) {
    final map = controller.mapData;
    final theme = map.theme;

    final p1 = Paint()..color = theme.groundPrimary;
    final p2 = Paint()..color = theme.groundSecondary;
    final gridLine = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int r = 0; r < map.rows; r++) {
      for (int c = 0; c < map.cols; c++) {
        final rect = Rect.fromLTWH(c * tileW, r * tileH, tileW, tileH);
        canvas.drawRect(rect, (r + c).isEven ? p1 : p2);
        canvas.drawRect(rect, gridLine);
      }
    }
  }

  void _drawPath(Canvas canvas, double tileW, double tileH, double tile) {
    final map = controller.mapData;
    final theme = map.theme;
    final waypoints = map.waypoints;

    final path = Path();
    for (int i = 0; i < waypoints.length; i++) {
      final wp = waypoints[i];
      final x = (wp.col + 0.5) * tileW;
      final y = (wp.row + 0.5) * tileH;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final borderPaint = Paint()
      ..color = theme.pathBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = tile * 0.78
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = theme.pathColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = tile * 0.62
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final centerDashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = tile * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, borderPaint);
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, centerDashPaint);

    // Animated directional chevrons along path segments
    final arrowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final phase = (controller.elapsedTime * 0.6) % 1.0;
    for (int i = 0; i < waypoints.length - 1; i++) {
      final a = Offset(
        (waypoints[i].col + 0.5) * tileW,
        (waypoints[i].row + 0.5) * tileH,
      );
      final b = Offset(
        (waypoints[i + 1].col + 0.5) * tileW,
        (waypoints[i + 1].row + 0.5) * tileH,
      );
      final delta = b - a;
      final len = delta.distance;
      if (len < tile * 1.4) continue;
      final dir = delta / len;
      final angle = math.atan2(dir.dy, dir.dx);
      final pos = a + dir * (len * (0.2 + phase * 0.6));

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      final s = tile * 0.12;
      final chevron = Path()
        ..moveTo(-s, -s)
        ..lineTo(s * 0.6, 0)
        ..lineTo(-s, s);
      canvas.drawPath(chevron, arrowPaint);
      canvas.restore();
    }
  }

  void _drawDecorations(
      Canvas canvas, double tileW, double tileH, double tile) {
    final map = controller.mapData;
    final decorColor = map.theme.decorColor;

    for (final cell in map.blockedCells) {
      final cx = (cell.col + 0.5) * tileW;
      final cy = (cell.row + 0.5) * tileH;

      // Shadow
      canvas.drawCircle(
        Offset(cx, cy + tile * 0.08),
        tile * 0.30,
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      // Outer rock/foliage cluster
      canvas.drawCircle(
        Offset(cx, cy),
        tile * 0.28,
        Paint()..color = decorColor.withValues(alpha: 0.75),
      );
      canvas.drawCircle(
        Offset(cx - tile * 0.08, cy - tile * 0.06),
        tile * 0.16,
        Paint()..color = decorColor.withValues(alpha: 0.95),
      );
    }
  }

  void _drawPortalAndCastle(
      Canvas canvas, double tileW, double tileH, double tile) {
    final waypoints = controller.mapData.waypoints;
    final start = waypoints.first;
    final end = waypoints.last;

    // Enemy spawn portal
    final sx = (start.col + 0.5) * tileW;
    final sy = (start.row + 0.5) * tileH;
    final pulse = 0.85 + 0.15 * math.sin(controller.elapsedTime * 4.0);
    canvas.drawCircle(
      Offset(sx, sy),
      tile * 0.38 * pulse,
      Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      Offset(sx, sy),
      tile * 0.24,
      Paint()..color = const Color(0xFF991B1B),
    );
    canvas.drawCircle(
      Offset(sx, sy),
      tile * 0.14 * pulse,
      Paint()..color = const Color(0xFFFCA5A5),
    );

    // Player Castle at final waypoint
    final ex = (end.col + 0.5) * tileW;
    final ey = (end.row + 0.5) * tileH;
    final hpRatio = controller.castleHp / controller.maxCastleHp;
    final glowColor = hpRatio > 0.5
        ? const Color(0xFFF5B942)
        : const Color(0xFFEF4444);

    canvas.drawCircle(
      Offset(ex, ey),
      tile * 0.48,
      Paint()..color = glowColor.withValues(alpha: 0.22),
    );

    // Castle body
    final castleRect = Rect.fromCenter(
      center: Offset(ex, ey),
      width: tile * 0.68,
      height: tile * 0.62,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(castleRect, Radius.circular(tile * 0.1)),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(castleRect, Radius.circular(tile * 0.1)),
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Battlements
    final merlonW = tile * 0.14;
    final merlonH = tile * 0.12;
    final merlonPaint = Paint()..color = const Color(0xFFF5B942);
    for (int i = -1; i <= 1; i++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(ex + i * tile * 0.22, ey - tile * 0.32),
          width: merlonW,
          height: merlonH,
        ),
        merlonPaint,
      );
    }

    // Castle gate
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(ex, ey + tile * 0.12),
          width: tile * 0.22,
          height: tile * 0.28,
        ),
        topLeft: Radius.circular(tile * 0.12),
        topRight: Radius.circular(tile * 0.12),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
  }

  void _drawSelectionHints(
      Canvas canvas, double tileW, double tileH, double tile) {
    final empty = controller.selectedEmptyCell;
    if (empty != null) {
      final rect = Rect.fromLTWH(
        empty.col * tileW + 2,
        empty.row * tileH + 2,
        tileW - 4,
        tileH - 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = const Color(0xFFF5B942).withValues(alpha: 0.22),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()
          ..color = const Color(0xFFF5B942)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    final selected = controller.selectedTower;
    if (selected != null) {
      final center = Offset(
        (selected.col + 0.5) * tileW,
        (selected.row + 0.5) * tileH,
      );
      final radiusPx = selected.stats.range * tile;
      canvas.drawCircle(
        center,
        radiusPx,
        Paint()
          ..color = selected.blueprint.primaryColor.withValues(alpha: 0.13),
      );
      canvas.drawCircle(
        center,
        radiusPx,
        Paint()
          ..color = selected.blueprint.primaryColor.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawTowers(Canvas canvas, double tileW, double tileH, double tile) {
    for (final tower in controller.towers) {
      final cx = (tower.col + 0.5) * tileW;
      final cy = (tower.row + 0.5) * tileH;
      final bp = tower.blueprint;
      final isSelected = controller.selectedTower == tower;

      // Shadow
      canvas.drawCircle(
        Offset(cx, cy + tile * 0.08),
        tile * 0.36,
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );

      // Base pedestal
      final baseRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: tile * 0.72,
        height: tile * 0.72,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(baseRect, Radius.circular(tile * 0.16)),
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(baseRect, Radius.circular(tile * 0.16)),
        Paint()
          ..color = isSelected ? const Color(0xFFF5B942) : bp.primaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.4 : 1.5,
      );

      // Rotating turret
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(tower.angle);
      final kick = -tower.recoil * tile * 0.07;

      switch (tower.type) {
        case TowerType.archer:
          canvas.drawCircle(
            Offset.zero,
            tile * 0.21,
            Paint()..color = bp.primaryColor,
          );
          // Bow / barrel
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(kick, -tile * 0.06, tile * 0.34, tile * 0.12),
              Radius.circular(tile * 0.04),
            ),
            Paint()..color = bp.accentColor,
          );
          break;
        case TowerType.cannon:
          canvas.drawCircle(
            Offset.zero,
            tile * 0.24,
            Paint()..color = const Color(0xFF475569),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(kick - tile * 0.04, -tile * 0.11, tile * 0.38,
                  tile * 0.22),
              Radius.circular(tile * 0.06),
            ),
            Paint()..color = bp.primaryColor,
          );
          break;
        case TowerType.frost:
          final diamond = Path()
            ..moveTo(tile * 0.28 + kick, 0)
            ..lineTo(0, tile * 0.22)
            ..lineTo(-tile * 0.22, 0)
            ..lineTo(0, -tile * 0.22)
            ..close();
          canvas.drawPath(diamond, Paint()..color = bp.primaryColor);
          canvas.drawCircle(
            Offset.zero,
            tile * 0.10,
            Paint()..color = Colors.white,
          );
          break;
        case TowerType.lightning:
          canvas.drawCircle(
            Offset.zero,
            tile * 0.23,
            Paint()..color = bp.primaryColor,
          );
          canvas.drawCircle(
            Offset(tile * 0.16 + kick, 0),
            tile * 0.11,
            Paint()..color = const Color(0xFFF5F3FF),
          );
          break;
      }
      canvas.restore();

      // Level stars at bottom of pedestal
      for (int i = 0; i < tower.level; i++) {
        final offset = (i - (tower.level - 1) / 2.0) * tile * 0.16;
        canvas.drawCircle(
          Offset(cx + offset, cy + tile * 0.27),
          tile * 0.055,
          Paint()..color = const Color(0xFFF5B942),
        );
      }
    }
  }

  void _drawEnemies(Canvas canvas, double tileW, double tileH, double tile) {
    for (final enemy in controller.enemies) {
      if (enemy.isDead) continue;
      final bp = enemy.blueprint;
      final x = enemy.position.dx * tileW;
      final y = enemy.position.dy * tileH;
      final r = tile * bp.radius;

      // Shadow
      canvas.drawCircle(
        Offset(x, y + r * 0.3),
        r * 0.9,
        Paint()..color = Colors.black.withValues(alpha: 0.32),
      );

      // Slow / Frost ring
      if (enemy.slowTimer > 0) {
        canvas.drawCircle(
          Offset(x, y),
          r * 1.22,
          Paint()
            ..color = const Color(0xFF38BDF8).withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      // Stun ring
      if (enemy.stunTimer > 0) {
        canvas.drawCircle(
          Offset(x, y),
          r * 1.28,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      final bodyColor = enemy.hitFlash > 0.25
          ? Colors.white
          : (enemy.slowTimer > 0
              ? Color.lerp(bp.color, const Color(0xFF38BDF8), 0.38)!
              : bp.color);

      if (enemy.type == EnemyType.siegeRam) {
        final rect = Rect.fromCenter(
          center: Offset(x, y),
          width: r * 2.0,
          height: r * 1.45,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(r * 0.3)),
          Paint()..color = bodyColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(r * 0.3)),
          Paint()
            ..color = bp.accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      } else {
        canvas.drawCircle(Offset(x, y), r, Paint()..color = bodyColor);
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = bp.accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = enemy.type == EnemyType.boss ? 2.8 : 1.5,
        );
      }

      // Boss crown / Healer cross / Knight shield mark
      if (enemy.type == EnemyType.boss) {
        canvas.drawCircle(
          Offset(x, y),
          r * 0.42,
          Paint()..color = const Color(0xFFF5B942),
        );
      } else if (enemy.type == EnemyType.healer) {
        final crossPaint = Paint()
          ..color = Colors.white
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            Offset(x - r * 0.4, y), Offset(x + r * 0.4, y), crossPaint);
        canvas.drawLine(
            Offset(x, y - r * 0.4), Offset(x, y + r * 0.4), crossPaint);
      } else if (enemy.type == EnemyType.knight) {
        canvas.drawCircle(
          Offset(x, y),
          r * 0.45,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }

      // Health bar
      final barW = math.max(tile * 0.56, r * 2.1);
      final barH = enemy.type == EnemyType.boss ? 5.5 : 4.0;
      final barRect = Rect.fromLTWH(
        x - barW / 2,
        y - r - barH - 4,
        barW,
        barH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(3)),
        Paint()..color = Colors.black.withValues(alpha: 0.65),
      );
      final hpColor = enemy.hpRatio > 0.5
          ? const Color(0xFF22C55E)
          : (enemy.hpRatio > 0.25
              ? const Color(0xFFF59E0B)
              : const Color(0xFFEF4444));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barRect.left, barRect.top, barW * enemy.hpRatio, barH),
          const Radius.circular(3),
        ),
        Paint()..color = hpColor,
      );
    }
  }

  void _drawProjectilesAndLightning(
      Canvas canvas, double tileW, double tileH, double tile) {
    for (final proj in controller.projectiles) {
      final px = proj.position.dx * tileW;
      final py = proj.position.dy * tileH;
      final r = proj.type == TowerType.cannon ? tile * 0.13 : tile * 0.085;
      canvas.drawCircle(
        Offset(px, py),
        r * 1.7,
        Paint()..color = proj.color.withValues(alpha: 0.30),
      );
      canvas.drawCircle(Offset(px, py), r, Paint()..color = proj.color);
    }

    for (final arc in controller.lightningArcs) {
      if (arc.points.length < 2) continue;
      final alpha = (arc.ttl / arc.maxTtl).clamp(0.0, 1.0);
      final glow = Paint()
        ..color = arc.color.withValues(alpha: alpha * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final core = Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      for (int i = 0; i < arc.points.length; i++) {
        final pt = Offset(arc.points[i].dx * tileW, arc.points[i].dy * tileH);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          final prev = Offset(
            arc.points[i - 1].dx * tileW,
            arc.points[i - 1].dy * tileH,
          );
          final mid = Offset(
            (prev.dx + pt.dx) / 2 + ((i.isEven ? 1 : -1) * tile * 0.12),
            (prev.dy + pt.dy) / 2 + ((i.isOdd ? 1 : -1) * tile * 0.12),
          );
          path.lineTo(mid.dx, mid.dy);
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, glow);
      canvas.drawPath(path, core);
    }
  }

  void _drawShockwavesAndParticles(
      Canvas canvas, double tileW, double tileH, double tile) {
    for (final sw in controller.shockwaves) {
      final progress = 1.0 - (sw.ttl / sw.maxTtl).clamp(0.0, 1.0);
      final alpha = (1.0 - progress).clamp(0.0, 1.0);
      final center = Offset(sw.center.dx * tileW, sw.center.dy * tileH);
      final radius = sw.maxRadius * tile * (0.25 + 0.75 * progress);

      canvas.drawCircle(
        center,
        radius,
        Paint()..color = sw.color.withValues(alpha: alpha * 0.18),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = sw.color.withValues(alpha: alpha * 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    for (final p in controller.particles) {
      final alpha = (p.ttl / p.maxTtl).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.position.dx * tileW, p.position.dy * tileH),
        p.size * alpha,
        Paint()..color = p.color.withValues(alpha: alpha),
      );
    }
  }

  void _drawFloatingTexts(Canvas canvas, double tileW, double tileH) {
    for (final ft in controller.floatingTexts) {
      final alpha = (ft.ttl / ft.maxTtl).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: alpha),
            fontSize: ft.isLarge ? 13 : 11,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: alpha * 0.8),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();

      final pos = Offset(
        ft.position.dx * tileW - tp.width / 2,
        ft.position.dy * tileH - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }
  }

  void _drawMeteorTargetingOverlay(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFB923C).withValues(alpha: 0.10),
    );
    canvas.drawRect(
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      Paint()
        ..color = const Color(0xFFFB923C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
  }

  @override
  bool shouldRepaint(covariant BattlefieldPainter oldDelegate) => true;
}
