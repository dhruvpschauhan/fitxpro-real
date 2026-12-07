import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../providers/workout_provider.dart';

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

class ProgramDetailScreen extends ConsumerStatefulWidget {
  final String programId;

  const ProgramDetailScreen({super.key, required this.programId});

  @override
  ConsumerState<ProgramDetailScreen> createState() =>
      _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends ConsumerState<ProgramDetailScreen> {
  bool _selecting = false;

  Future<void> _confirmAndSelect(
    String programName,
    bool hasExistingProgram,
  ) async {
    if (hasExistingProgram) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: AppColors.borderStrong),
          ),
          title: Text(
            'SWITCH PROGRAM?',
            style: AppText.display(size: 20, weight: FontWeight.w800),
          ),
          content: Text(
            'Your current program will be replaced with $programName.',
            style: AppText.body(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'CANCEL',
                style: AppText.display(
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('CONFIRM'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _selecting = true);
    try {
      await ref
          .read(workoutOverviewProvider.notifier)
          .selectProgram(widget.programId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$programName is now your active program.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractApiError(e, fallback: 'Failed to select program.')),
        ),
      );
    } finally {
      if (mounted) setState(() => _selecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(programDetailProvider(widget.programId));
    final activeId =
        ref.watch(workoutOverviewProvider).value?.activeProgram?.id;
    final isActive = activeId == widget.programId;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('PROGRAM DETAILS')),
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.red),
        ),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: ErrorBanner(message: 'Failed to load program details.'),
          ),
        ),
        data: (program) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              Wrap(
                spacing: 12,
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
                    _goalLabels[program.goalTag] ??
                        program.goalTag.toUpperCase(),
                    style: AppText.mono(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${program.days.length} DAYS',
                    style: AppText.mono(size: 11, color: AppColors.textDim),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                program.name.toUpperCase(),
                style: AppText.display(
                  size: 32,
                  weight: FontWeight.w800,
                  height: 1.05,
                ),
              ),
              if (program.description != null &&
                  program.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  program.description!,
                  style: AppText.body(
                    size: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (isActive)
                OutlinedButton(
                  onPressed: null,
                  child: const Text('CURRENTLY ACTIVE PROGRAM'),
                )
              else
                ElevatedButton(
                  onPressed: _selecting
                      ? null
                      : () => _confirmAndSelect(
                            program.name,
                            activeId != null && activeId != widget.programId,
                          ),
                  child: Text(
                    _selecting ? 'SELECTING...' : 'SELECT THIS PROGRAM',
                  ),
                ),
              const SizedBox(height: 26),
              Text('FULL PROGRAM', style: AppText.section),
              const SizedBox(height: 12),
              for (var i = 0; i < program.days.length; i++) ...[
                IndustrialCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceAlt,
                          border: Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Text(
                              'DAY ${i + 1}',
                              style: AppText.mono(
                                size: 11,
                                weight: FontWeight.w600,
                                color: AppColors.red,
                              ),
                            ),
                            Text(
                              program.days[i].dayLabel.toUpperCase(),
                              style: AppText.display(
                                size: 18,
                                weight: FontWeight.w700,
                              ),
                            ),
                            if (program.days[i].focus != null &&
                                program.days[i].focus!.isNotEmpty)
                              Text(
                                program.days[i].focus!,
                                style: AppText.body(
                                  size: 13,
                                  color: AppColors.textDim,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (program.days[i].exercises.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No exercises defined.',
                            style: AppText.body(
                              size: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        )
                      else
                        for (final ex in program.days[i].exercises)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom:
                                    BorderSide(color: AppColors.surfaceDark),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.name,
                                        style: AppText.body(
                                          size: 14,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                      if (ex.notes != null &&
                                          ex.notes!.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          ex.notes!,
                                          style: AppText.body(
                                            size: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${ex.sets} x ${ex.reps}',
                                      style: AppText.mono(
                                        size: 13,
                                        weight: FontWeight.w600,
                                        color: AppColors.red,
                                      ),
                                    ),
                                    if (ex.restSeconds != null)
                                      Text(
                                        '${ex.restSeconds}s rest',
                                        style: AppText.mono(
                                          size: 11,
                                          color: AppColors.textMuted,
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
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}
