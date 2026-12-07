import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../providers/workout_provider.dart';

class StrengthHistoryScreen extends ConsumerWidget {
  const StrengthHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(strengthLogsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('STRENGTH LOGS')),
      body: RefreshIndicator(
        color: AppColors.red,
        backgroundColor: AppColors.surface,
        onRefresh: () => ref.read(strengthLogsProvider.notifier).refresh(),
        child: logsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.red),
          ),
          error: (_, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: const [
              ErrorBanner(message: 'Failed to load strength logs.'),
            ],
          ),
          data: (logs) {
            if (logs.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  IndustrialCard(
                    padding: const EdgeInsets.all(28),
                    child: Center(
                      child: Text(
                        'No workouts logged yet. Start a session from Today\'s Workout to record sets & weights.',
                        textAlign: TextAlign.center,
                        style: AppText.body(color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              itemCount: logs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final entry = logs[i];
                return IndustrialCard(
                  crimsonAccentBar: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              entry.exerciseName.toUpperCase(),
                              style: AppText.display(
                                size: 19,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            entry.logDate,
                            style: AppText.mono(
                              size: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final s in entry.setsData)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.elevated,
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(color: AppColors.borderStrong),
                              ),
                              child: Text(
                                'S${s.setNumber}: ${s.weightKg == s.weightKg.roundToDouble() ? s.weightKg.toInt() : s.weightKg}KG × ${s.reps}',
                                style: AppText.mono(
                                  size: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (entry.notes != null && entry.notes!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          entry.notes!,
                          style: AppText.body(
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
