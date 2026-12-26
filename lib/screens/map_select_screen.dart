import 'package:flutter/material.dart';
import '../models/game_progress.dart';
import '../models/map_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';

class MapSelectScreen extends StatelessWidget {
  const MapSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mapIds = MapCatalog.maps.map((m) => m.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الخرائط والمراحل'),
      ),
      body: ValueListenableBuilder<GameProgress>(
        valueListenable: StorageService.progressNotifier,
        builder: (context, progress, _) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: MapCatalog.maps.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final map = MapCatalog.maps[index];
              final unlocked = progress.isMapUnlocked(index, mapIds);
              final record = progress.recordFor(map.id);

              return _MapCard(
                map: map,
                unlocked: unlocked,
                record: record,
                onPlay: () {
                  if (!unlocked) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('أكمل المرحلة السابقة لفتح هذه الخريطة!'),
                      ),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GameScreen(mapData: map),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({
    required this.map,
    required this.unlocked,
    required this.record,
    required this.onPlay,
  });

  final GameMapData map;
  final bool unlocked;
  final MapRecord record;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final badgeColor = map.theme.badgeColor;
    return Opacity(
      opacity: unlocked ? 1.0 : 0.62,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPlay,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Theme colored header band
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      map.theme.groundPrimary,
                      map.theme.pathColor.withValues(alpha: 0.75),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: badgeColor),
                      ),
                      child: Text(
                        map.difficultyLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${map.index + 1}. ${map.name}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (!unlocked)
                      const Icon(
                        Icons.lock_rounded,
                        color: AppColors.textSecondary,
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) {
                          final filled = i < record.stars;
                          return Icon(
                            filled
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: filled
                                ? AppColors.gold
                                : AppColors.textSecondary,
                            size: 22,
                          );
                        }),
                      ),
                  ],
                ),
              ),

              // Body details
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      map.subtitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _MiniChip(
                          icon: Icons.waves_rounded,
                          label: '${map.totalWaves} موجة',
                        ),
                        const SizedBox(width: 8),
                        _MiniChip(
                          icon: Icons.monetization_on_rounded,
                          label: '${map.startingGold} ذهب',
                        ),
                        const SizedBox(width: 8),
                        if (record.bestScore > 0)
                          _MiniChip(
                            icon: Icons.emoji_events_rounded,
                            label: 'أفضل: ${record.bestScore}',
                          ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? AppColors.gold
                                : AppColors.bgElevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            unlocked ? 'العب' : 'مقفلة',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: unlocked
                                  ? const Color(0xFF1A1204)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
