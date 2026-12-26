import 'package:flutter/material.dart';
import '../models/game_progress.dart';
import '../models/map_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class StatsSettingsScreen extends StatelessWidget {
  const StatsSettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Text('إعادة ضبط التقدم'),
        content: const Text(
          'هل أنت متأكد من حذف جميع النجوم والإحصائيات والعودة للبداية؟ لا يمكن التراجع عن هذه الخطوة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف التقدم'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageService.resetAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت إعادة ضبط التقدم بنجاح')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإحصائيات والإعدادات'),
      ),
      body: ValueListenableBuilder<GameProgress>(
        valueListenable: StorageService.progressNotifier,
        builder: (context, progress, _) {
          final maxStars = MapCatalog.maps.length * 3;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'سجل الإنجازات',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _StatTile(
                    icon: Icons.star_rounded,
                    color: AppColors.gold,
                    value: '${progress.totalStars} / $maxStars',
                    label: 'النجوم المكتسبة',
                  ),
                  _StatTile(
                    icon: Icons.emoji_events_rounded,
                    color: AppColors.emerald,
                    value: '${progress.totalVictories}',
                    label: 'الانتصارات',
                  ),
                  _StatTile(
                    icon: Icons.dangerous_rounded,
                    color: AppColors.crimson,
                    value: '${progress.totalEnemiesDefeated}',
                    label: 'الأعداء المهزومون',
                  ),
                  _StatTile(
                    icon: Icons.monetization_on_rounded,
                    color: AppColors.amber,
                    value: '${progress.totalGoldEarned}',
                    label: 'إجمالي الذهب',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'تفضيلات اللعب',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      activeThumbColor: AppColors.gold,
                      title: const Text('الاهتزاز اللمسي (Haptic)'),
                      subtitle: const Text(
                        'اهتزاز خفيف عند بناء الأبراج وضربات النيازك',
                      ),
                      value: progress.hapticsEnabled,
                      onChanged: (v) =>
                          StorageService.updateSettings(hapticsEnabled: v),
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    SwitchListTile(
                      activeThumbColor: AppColors.gold,
                      title: const Text('إظهار أرقام الضرر'),
                      subtitle: const Text(
                        'عرض قيمة الضرر والضربات الحرجة فوق الأعداء',
                      ),
                      value: progress.showDamageNumbers,
                      onChanged: (v) =>
                          StorageService.updateSettings(showDamageNumbers: v),
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    SwitchListTile(
                      activeThumbColor: AppColors.gold,
                      title: const Text('بدء الموجات تلقائيًا'),
                      subtitle: const Text(
                        'إطلاق الموجة التالية تلقائيًا بعد 3 ثوانٍ من انتهاء السابقة',
                      ),
                      value: progress.autoStartWaves,
                      onChanged: (v) =>
                          StorageService.updateSettings(autoStartWaves: v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.crimson,
                  side: BorderSide(
                    color: AppColors.crimson.withValues(alpha: 0.6),
                  ),
                ),
                onPressed: () => _confirmReset(context),
                icon: const Icon(Icons.delete_forever_rounded),
                label: const Text('إعادة ضبط التقدم والإحصائيات'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
