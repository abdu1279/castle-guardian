import 'package:flutter/material.dart';
import '../models/enemy_model.dart';
import '../models/tower_model.dart';
import '../theme/app_theme.dart';

class EncyclopediaScreen extends StatelessWidget {
  const EncyclopediaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('موسوعة الأبراج والأعداء'),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            labelColor: AppColors.gold,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            tabs: [
              Tab(text: 'الأبراج (4)'),
              Tab(text: 'الأعداء (6)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTowersList(),
            _buildEnemiesList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTowersList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: TowerCatalog.all.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bp = TowerCatalog.all[index];
        final lvl1 = bp.levels.first;
        final lvl3 = bp.levels.last;
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: bp.primaryColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: bp.primaryColor.withValues(alpha: 0.5)),
                      ),
                      child: Icon(bp.icon, color: bp.primaryColor, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bp.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'تكلفة البناء: ${bp.buildCost} ذهب',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  bp.description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _StatPill(
                      label:
                          'الضرر: ${lvl1.damage.round()} ← ${lvl3.damage.round()}',
                    ),
                    _StatPill(
                      label:
                          'المدى: ${lvl1.range.toStringAsFixed(1)} ← ${lvl3.range.toStringAsFixed(1)}',
                    ),
                    if (bp.ignoresArmor)
                      const _StatPill(
                        label: 'يخترق الدروع',
                        highlight: true,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'نصيحة: ${bp.tip}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEnemiesList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: EnemyCatalog.all.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bp = EnemyCatalog.all[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: bp.color.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: bp.color, width: 2),
                      ),
                      child: Center(
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: bp.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bp.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'المكافأة: +${bp.reward} ذهب • ضرر القلعة: ${bp.castleDamage}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.gold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  bp.description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _StatPill(label: 'الصحة الأساسية: ${bp.baseHp.round()}'),
                    _StatPill(label: 'السرعة: ${bp.speed.toStringAsFixed(2)}'),
                    if (bp.armor > 0)
                      _StatPill(
                        label: 'الدرع: ${(bp.armor * 100).round()}%',
                        highlight: true,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'نقطة الضعف: ${bp.weakness}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.frost,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.lightning.withValues(alpha: 0.18)
            : AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: highlight
            ? Border.all(color: AppColors.lightning.withValues(alpha: 0.5))
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: highlight ? AppColors.lightning : AppColors.textSecondary,
        ),
      ),
    );
  }
}
