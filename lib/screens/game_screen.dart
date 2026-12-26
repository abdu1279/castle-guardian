import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../game/battlefield_painter.dart';
import '../game/game_controller.dart';
import '../models/map_data.dart';
import '../models/tower_model.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.mapData});

  final GameMapData mapData;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late GameController _controller;
  late Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  bool _resultRecorded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initController();
    _ticker = createTicker(_onTick)..start();
  }

  void _initController() {
    final settings = StorageService.current;
    _resultRecorded = false;
    _lastElapsed = Duration.zero;
    _controller = GameController(
      mapData: widget.mapData,
      showDamageNumbers: settings.showDamageNumbers,
      autoStartWaves: settings.autoStartWaves,
      onHapticEvent: _handleHaptic,
    );
    _controller.addListener(_onControllerChanged);
  }

  void _restartGame() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    setState(() {
      _initController();
    });
  }

  void _handleHaptic(String event) {
    if (!StorageService.current.hapticsEnabled) return;
    switch (event) {
      case 'heavy':
        HapticFeedback.heavyImpact();
        break;
      case 'medium':
        HapticFeedback.mediumImpact();
        break;
      default:
        HapticFeedback.selectionClick();
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    _controller.tick(dt);
  }

  void _onControllerChanged() {
    if (!_resultRecorded && _controller.phase != GamePhase.playing) {
      _resultRecorded = true;
      StorageService.recordBattleResult(
        mapId: widget.mapData.id,
        victory: _controller.phase == GamePhase.victory,
        starsEarned: _controller.earnedStars,
        score: _controller.score,
        waveReached: _controller.currentWave,
        enemiesDefeated: _controller.enemiesDefeated,
        goldEarned: _controller.totalGoldEarned,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_controller.phase == GamePhase.playing && !_controller.isPaused) {
        _controller.togglePause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_controller.phase != GamePhase.playing) {
          Navigator.of(context).pop();
          return;
        }
        if (!_controller.isPaused) {
          _controller.togglePause();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Stack(
                children: [
                  Column(
                    children: [
                      _buildTopHud(),
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: _buildBoard(),
                          ),
                        ),
                      ),
                      _buildBottomDock(),
                    ],
                  ),
                  if (_controller.isPaused &&
                      _controller.phase == GamePhase.playing)
                    _buildPauseOverlay(),
                  if (_controller.phase != GamePhase.playing)
                    _buildEndGameOverlay(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    final map = widget.mapData;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: Row(
        children: [
          _HudIconButton(
            icon: Icons.pause_rounded,
            tooltip: 'إيقاف مؤقت',
            onTap: _controller.togglePause,
          ),
          const SizedBox(width: 6),
          _HudBadge(
            icon: Icons.favorite_rounded,
            color: _controller.castleHp > map.castleHp * 0.4
                ? AppColors.crimson
                : Colors.redAccent,
            value: '${_controller.castleHp}',
          ),
          const SizedBox(width: 6),
          _HudBadge(
            icon: Icons.monetization_on_rounded,
            color: AppColors.gold,
            value: '${_controller.gold}',
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _HudBadge(
              icon: Icons.waves_rounded,
              color: AppColors.frost,
              value: 'الموجة ${_controller.currentWave}/${map.totalWaves}',
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _controller.cycleSpeed,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _controller.speedMultiplier > 1.0
                    ? AppColors.gold.withValues(alpha: 0.2)
                    : AppColors.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _controller.speedMultiplier > 1.0
                      ? AppColors.gold
                      : AppColors.borderSubtle,
                ),
              ),
              child: Text(
                '${_controller.speedMultiplier.toInt()}x',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: _controller.speedMultiplier > 1.0
                      ? AppColors.gold
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoard() {
    final map = widget.mapData;
    return AspectRatio(
      aspectRatio: map.cols / map.rows,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.borderSubtle, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final local = details.localPosition;
                  final gridX = (local.dx / constraints.maxWidth) * map.cols;
                  final gridY = (local.dy / constraints.maxHeight) * map.rows;
                  _controller.handleBoardTap(Offset(gridX, gridY));
                },
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: BattlefieldPainter(controller: _controller),
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomDock() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: _controller.isTargetingMeteor
          ? _buildMeteorTargetingBar()
          : (_controller.selectedTower != null
              ? _buildTowerInspector(_controller.selectedTower!)
              : (_controller.selectedEmptyCell != null
                  ? _buildTowerShop()
                  : _buildActionControls())),
    );
  }

  Widget _buildMeteorTargetingBar() {
    return Row(
      children: [
        const Icon(Icons.whatshot_rounded, color: AppColors.amber, size: 28),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'اضغط على أي مكان في المسار لإسقاط مطر النيازك!',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: AppColors.amber,
            ),
          ),
        ),
        TextButton(
          onPressed: _controller.toggleMeteorTargeting,
          child: const Text('إلغاء'),
        ),
      ],
    );
  }

  Widget _buildTowerShop() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'اختر برجًا للبناء في الخانة المحددة',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            InkWell(
              onTap: _controller.clearSelection,
              child: const Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: TowerCatalog.all.map((bp) {
            final canAfford = _controller.gold >= bp.buildCost;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: canAfford ? () => _controller.buildTower(bp.type) : null,
                  child: Opacity(
                    opacity: canAfford ? 1.0 : 0.45,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: canAfford
                              ? bp.primaryColor.withValues(alpha: 0.7)
                              : AppColors.borderSubtle,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(bp.icon, color: bp.primaryColor, size: 22),
                          const SizedBox(height: 3),
                          Text(
                            bp.shortName,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${bp.buildCost} ذهب',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: canAfford
                                  ? AppColors.gold
                                  : AppColors.crimson,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTowerInspector(PlacedTower tower) {
    final bp = tower.blueprint;
    final stats = tower.stats;
    final canUpgrade =
        tower.canUpgrade && _controller.gold >= tower.upgradeCost;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(bp.icon, color: bp.primaryColor, size: 22),
            const SizedBox(width: 8),
            Text(
              '${bp.name} (مستوى ${tower.level})',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              'ضرر ${stats.damage.round()} • مدى ${stats.range.toStringAsFixed(1)}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: _controller.clearSelection,
              child: const Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Target priority toggle
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                ),
                onPressed: _controller.cycleSelectedTowerPriority,
                icon: const Icon(Icons.track_changes_rounded, size: 16),
                label: Text(
                  tower.priority.arabicLabel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Upgrade button
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  backgroundColor:
                      canUpgrade ? AppColors.gold : AppColors.bgElevated,
                  foregroundColor: canUpgrade
                      ? const Color(0xFF1A1204)
                      : AppColors.textSecondary,
                ),
                onPressed:
                    canUpgrade ? _controller.upgradeSelectedTower : null,
                icon: const Icon(Icons.upgrade_rounded, size: 17),
                label: Text(
                  tower.canUpgrade ? 'ترقية (${tower.upgradeCost})' : 'الحد الأقصى',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Sell button
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.crimson,
                side: BorderSide(
                  color: AppColors.crimson.withValues(alpha: 0.55),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onPressed: _controller.sellSelectedTower,
              child: Text(
                'بيع +${tower.sellValue}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionControls() {
    final canCallWave = _controller.canStartNextWave;
    final meteorReady = _controller.isMeteorReady;
    final nextWaveNum = _controller.currentWave + 1;
    final isNextBoss = nextWaveNum <= widget.mapData.totalWaves &&
        widget.mapData.waves[nextWaveNum - 1].isBossWave;

    String waveLabel;
    if (_controller.currentWave >= widget.mapData.totalWaves) {
      waveLabel = 'الموجة الأخيرة جارية...';
    } else if (_controller.currentWave == 0) {
      waveLabel = 'ابدأ الموجة 1';
    } else if (_controller.isWaveActive) {
      waveLabel = canCallWave
          ? 'استدعاء الموجة $nextWaveNum (+مكافأة)'
          : 'الموجة ${_controller.currentWave} جارية...';
    } else if (_controller.autoStartWaves && _controller.autoWaveCountdown > 0) {
      waveLabel =
          'الموجة $nextWaveNum خلال ${_controller.autoWaveCountdown.ceil()}ث';
    } else {
      waveLabel = isNextBoss
          ? 'ابدأ موجة الزعيم ($nextWaveNum)!'
          : 'ابدأ الموجة $nextWaveNum';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            // Start / Call next wave button
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: canCallWave
                      ? (isNextBoss ? AppColors.crimson : AppColors.gold)
                      : AppColors.bgElevated,
                  foregroundColor: canCallWave
                      ? (isNextBoss ? Colors.white : const Color(0xFF1A1204))
                      : AppColors.textSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: canCallWave ? _controller.startNextWave : null,
                icon: Icon(
                  isNextBoss ? Icons.warning_amber_rounded : Icons.play_arrow_rounded,
                  size: 20,
                ),
                label: Text(
                  waveLabel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Meteor Strike Special Skill
            Expanded(
              flex: 2,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: meteorReady ? _controller.toggleMeteorTargeting : null,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  decoration: BoxDecoration(
                    color: meteorReady
                        ? AppColors.amber.withValues(alpha: 0.22)
                        : AppColors.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: meteorReady
                          ? AppColors.amber
                          : AppColors.borderSubtle,
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.whatshot_rounded,
                        size: 20,
                        color: meteorReady
                            ? AppColors.amber
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          meteorReady
                              ? 'نيازك!'
                              : '${_controller.meteorCooldown.ceil()}ث',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: meteorReady
                                ? AppColors.amber
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'اضغط على أي خانة فارغة لبناء برج، أو على برج قائم لترقيته',
          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      alignment: Alignment.center,
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderSubtle, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'المعركة متوقفة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.mapData.name,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _controller.togglePause,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('استئناف اللعب'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _restartGame,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المرحلة'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.crimson,
                side: BorderSide(
                  color: AppColors.crimson.withValues(alpha: 0.5),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.exit_to_app_rounded),
              label: const Text('الخروج للقائمة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEndGameOverlay() {
    final isVictory = _controller.phase == GamePhase.victory;
    final stars = _controller.earnedStars;
    final nextIndex = widget.mapData.index + 1;
    final hasNextMap = isVictory && nextIndex < MapCatalog.maps.length;

    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      alignment: Alignment.center,
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isVictory ? AppColors.gold : AppColors.crimson,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              isVictory
                  ? Icons.emoji_events_rounded
                  : Icons.shield_outlined,
              size: 56,
              color: isVictory ? AppColors.gold : AppColors.crimson,
            ),
            const SizedBox(height: 10),
            Text(
              isVictory ? 'انتصار ساحق!' : 'سقطت القلعة!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: isVictory ? AppColors.gold : AppColors.crimson,
              ),
            ),
            const SizedBox(height: 10),
            if (isVictory)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      i < stars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.gold,
                      size: 36,
                    ),
                  );
                }),
              ),
            const SizedBox(height: 14),
            _ResultStatRow(label: 'النقاط', value: '${_controller.score}'),
            _ResultStatRow(
              label: 'الأعداء المهزومون',
              value: '${_controller.enemiesDefeated}',
            ),
            _ResultStatRow(
              label: 'الموجة التي وصلت لها',
              value: '${_controller.currentWave}/${widget.mapData.totalWaves}',
            ),
            const SizedBox(height: 20),
            if (hasNextMap) ...[
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) =>
                          GameScreen(mapData: MapCatalog.maps[nextIndex]),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text('المرحلة التالية: ${MapCatalog.maps[nextIndex].name}'),
              ),
              const SizedBox(height: 10),
            ],
            ElevatedButton.icon(
              style: hasNextMap
                  ? ElevatedButton.styleFrom(
                      backgroundColor: AppColors.bgElevated,
                      foregroundColor: AppColors.textPrimary,
                    )
                  : null,
              onPressed: _restartGame,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة اللعب'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('العودة للخرائط'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _HudBadge extends StatelessWidget {
  const _HudBadge({
    required this.icon,
    required this.color,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultStatRow extends StatelessWidget {
  const _ResultStatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
