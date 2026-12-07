import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../providers/workout_provider.dart';
import 'program_detail_screen.dart';

const Map<String, String> _goalLabels = {
  'strength': 'STRENGTH',
  'fat_loss': 'FAT LOSS',
  'endurance': 'ENDURANCE',
  'hypertrophy': 'HYPERTROPHY',
  'general_fitness': 'GENERAL FITNESS',
};

Color _difficultyColor(String diff) {
  switch (diff) {
    case 'beginner':
      return AppColors.success;
    case 'intermediate':
      return AppColors.warning;
    case 'advanced':
      return AppColors.red;
    default:
      return AppColors.textSecondary;
  }
}

class WorkoutCatalogScreen extends ConsumerWidget {
  const WorkoutCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(workoutCatalogProvider);
    final activeId =
        ref.watch(workoutOverviewProvider).value?.activeProgram?.id;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('PROGRAMS')),
      body: catalogAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.red),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ErrorBanner(message: 'Failed to load workout programs.'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.invalidate(workoutCatalogProvider),
                  child: const Text('RETRY'),
                ),
              ],
            ),
          ),
        ),
        data: (programs) {
          if (programs.isEmpty) {
            return Center(
              child: Text(
                'No programs available yet.',
                style: AppText.body(color: AppColors.textMuted),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            itemCount: programs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final p = programs[i];
              final isActive = p.id == activeId;
              return IndustrialCard(
                crimsonAccentBar: isActive,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProgramDetailScreen(programId: p.id),
                    ),
                  );
                },
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isActive) ...[
                      const StatusBadge(text: 'ACTIVE', color: AppColors.success),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      p.name.toUpperCase(),
                      style: AppText.display(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (p.description != null && p.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        p.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          p.difficulty.toUpperCase(),
                          style: AppText.mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color: _difficultyColor(p.difficulty),
                          ),
                        ),
                        Text(
                          _goalLabels[p.goalTag] ?? p.goalTag.toUpperCase(),
                          style: AppText.mono(
                            size: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${p.dayCount}D / ${p.exerciseCount}EX',
                          style: AppText.mono(
                            size: 11,
                            color: AppColors.textDim,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
