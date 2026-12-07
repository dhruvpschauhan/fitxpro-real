import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../data/workout_models.dart';
import '../providers/workout_provider.dart';
import 'program_detail_screen.dart';
import 'strength_history_screen.dart';
import 'today_workout_screen.dart';
import 'workout_catalog_screen.dart';

const Map<String, String> _goalLabels = {
  'strength': 'STRENGTH',
  'fat_loss': 'FAT LOSS',
  'endurance': 'ENDURANCE',
  'hypertrophy': 'HYPERTROPHY',
  'general_fitness': 'GENERAL FITNESS',
};

Color _difficultyColor(String? diff) {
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

class WorkoutOverviewScreen extends ConsumerWidget {
  const WorkoutOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(workoutOverviewProvider);

    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(workoutOverviewProvider.notifier).refresh(),
      child: overviewAsync.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: CircularProgressIndicator(color: AppColors.red)),
          ],
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ErrorBanner(message: 'Could not load workout data.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  ref.read(workoutOverviewProvider.notifier).refresh(),
              child: const Text('RETRY'),
            ),
          ],
        ),
        data: (data) {
          final today = data.today;
          final activeProgram = data.activeProgram;
          final days = activeProgram?.days ?? [];
          final todayIndex = today.hasWorkout && today.dayNumber != null
              ? today.dayNumber! - 1
              : -1;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MY WORKOUT', style: AppText.pageTitle),
                        const SizedBox(height: 4),
                        Text(
                          "Your current training program and today's session",
                          style: AppText.body(
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const StrengthHistoryScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history, size: 15),
                    label: Text(
                      'LOGS',
                      style: AppText.display(size: 13, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Today's Session ──
              Text("TODAY'S SESSION", style: AppText.section),
              const SizedBox(height: 10),
              if (!today.hasWorkout)
                IndustrialCard(
                  crimsonAccentBar: true,
                  accentBarColor: AppColors.borderStrong,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        'No program selected. Choose a program to get started.',
                        textAlign: TextAlign.center,
                        style: AppText.body(
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const WorkoutCatalogScreen(),
                            ),
                          );
                        },
                        child: const Text('BROWSE PROGRAMS'),
                      ),
                    ],
                  ),
                )
              else
                IndustrialCard(
                  crimsonAccentBar: true,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (today.programName ?? '').toUpperCase(),
                                    style: AppText.mono(
                                      size: 11,
                                      color: AppColors.textDim,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (today.dayLabel ?? '').toUpperCase(),
                                    style: AppText.display(
                                      size: 22,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  if (today.focus != null &&
                                      today.focus!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      today.focus!,
                                      style: AppText.body(
                                        size: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              'DAY ${today.dayNumber ?? 1} OF ${today.totalDays ?? 1}',
                              style: AppText.mono(
                                size: 11,
                                color: AppColors.textDim,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final ex in today.exercises.take(3))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.surfaceDark),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  ex.name,
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${ex.sets} x ${ex.reps}',
                                style: AppText.mono(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: AppColors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (today.exercises.length > 3)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.surfaceDark),
                            ),
                          ),
                          child: Text(
                            '+ ${today.exercises.length - 3} more exercises',
                            style: AppText.body(
                              size: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const TodayWorkoutScreen(),
                                    ),
                                  );
                                },
                                child: const Text('START / LOG SESSION'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 26),

              // ── Active Program Overview ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ACTIVE PROGRAM', style: AppText.section),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WorkoutCatalogScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'CHANGE PROGRAM',
                      style: AppText.display(size: 12, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (activeProgram == null)
                IndustrialCard(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No active program.',
                      style: AppText.body(color: AppColors.textMuted),
                    ),
                  ),
                )
              else
                _ActiveProgramCard(
                  program: activeProgram,
                  days: days,
                  todayIndex: todayIndex,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ActiveProgramCard extends StatelessWidget {
  final WorkoutProgramDetailModel program;
  final List<WorkoutDayModel> days;
  final int todayIndex;

  const _ActiveProgramCard({
    required this.program,
    required this.days,
    required this.todayIndex,
  });

  @override
  Widget build(BuildContext context) {
    return IndustrialCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      program.name.toUpperCase(),
                      style: AppText.display(
                        size: 21,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (program.description != null &&
                        program.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        program.description!,
                        style: AppText.body(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                program.difficulty.toUpperCase(),
                style: AppText.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: _difficultyColor(program.difficulty),
                ),
              ),
              Text(
                _goalLabels[program.goalTag] ?? program.goalTag.toUpperCase(),
                style: AppText.mono(
                  size: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final day = days[i];
                final isToday = i == todayIndex;
                return Container(
                  width: 112,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isToday
                        ? AppColors.red.withValues(alpha: 0.12)
                        : AppColors.elevated,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: isToday ? AppColors.red : AppColors.subtle,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'DAY ${i + 1}',
                        style: AppText.mono(
                          size: 10,
                          color: isToday ? AppColors.red : AppColors.textDim,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        day.focus ?? day.dayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: isToday
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProgramDetailScreen(programId: program.id),
                  ),
                );
              },
              child: const Text('VIEW FULL PROGRAM'),
            ),
          ),
        ],
      ),
    );
  }
}
