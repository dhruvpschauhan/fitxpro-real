import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../data/workout_models.dart';
import '../providers/workout_provider.dart';
import 'program_detail_screen.dart';
import 'strength_history_screen.dart';
import 'workout_catalog_screen.dart';

class _EditableSet {
  final TextEditingController weightCtrl;
  final TextEditingController repsCtrl;
  bool completed = false;

  _EditableSet({
    required String initialReps,
  })  : weightCtrl = TextEditingController(text: '20'),
        repsCtrl = TextEditingController(text: initialReps);

  void dispose() {
    weightCtrl.dispose();
    repsCtrl.dispose();
  }
}

class TodayWorkoutScreen extends ConsumerStatefulWidget {
  const TodayWorkoutScreen({super.key});

  @override
  ConsumerState<TodayWorkoutScreen> createState() => _TodayWorkoutScreenState();
}

class _TodayWorkoutScreenState extends ConsumerState<TodayWorkoutScreen> {
  bool _sessionActive = false;
  bool _saving = false;
  final Map<String, List<_EditableSet>> _setLogs = {};
  final Map<String, TextEditingController> _noteCtrls = {};

  // Rest timer state
  Timer? _restTimer;
  int _restSecondsLeft = 0;
  String? _restExerciseName;

  @override
  void dispose() {
    _restTimer?.cancel();
    for (final list in _setLogs.values) {
      for (final s in list) {
        s.dispose();
      }
    }
    for (final c in _noteCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _initSessionSets(List<WorkoutExerciseModel> exercises) {
    for (final ex in exercises) {
      if (!_setLogs.containsKey(ex.id)) {
        final count = ex.parsedSetCount;
        final targetReps = ex.parsedTargetReps.toString();
        _setLogs[ex.id] = List.generate(
          count,
          (_) => _EditableSet(initialReps: targetReps),
        );
      }
      _noteCtrls.putIfAbsent(ex.id, () => TextEditingController());
    }
  }

  void _startRestTimer(int seconds, String exerciseName) {
    _restTimer?.cancel();
    setState(() {
      _restSecondsLeft = seconds;
      _restExerciseName = exerciseName;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_restSecondsLeft <= 1) {
        t.cancel();
        setState(() {
          _restSecondsLeft = 0;
          _restExerciseName = null;
        });
      } else {
        setState(() => _restSecondsLeft--);
      }
    });
  }

  void _stopRestTimer() {
    _restTimer?.cancel();
    setState(() {
      _restSecondsLeft = 0;
      _restExerciseName = null;
    });
  }

  Future<void> _finishAndSaveSession(List<WorkoutExerciseModel> exercises) async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final toSave = <({
      String exerciseName,
      List<StrengthSetData> sets,
      String? notes,
    })>[];

    for (final ex in exercises) {
      final rows = _setLogs[ex.id] ?? [];
      final completedRows = <StrengthSetData>[];
      for (var i = 0; i < rows.length; i++) {
        if (rows[i].completed) {
          final w = double.tryParse(rows[i].weightCtrl.text.trim()) ?? 0;
          final r = int.tryParse(rows[i].repsCtrl.text.trim()) ??
              ex.parsedTargetReps;
          completedRows.add(
            StrengthSetData(setNumber: i + 1, weightKg: w, reps: r),
          );
        }
      }
      if (completedRows.isNotEmpty) {
        toSave.add((
          exerciseName: ex.name,
          sets: completedRows,
          notes: _noteCtrls[ex.id]?.text,
        ));
      }
    }

    if (toSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check off at least one set before saving the workout.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final notifier = ref.read(strengthLogsProvider.notifier);
      for (final item in toSave) {
        await notifier.addLog(
          exerciseName: item.exerciseName,
          logDate: todayStr,
          setsData: item.sets,
          notes: item.notes,
        );
      }
      if (!mounted) return;
      _stopRestTimer();
      setState(() {
        _sessionActive = false;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Workout logged! Saved ${toSave.length} exercise(s) to Strength Logs.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractApiError(e, fallback: 'Failed to save workout log')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(workoutOverviewProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text("TODAY'S WORKOUT"),
        actions: [
          IconButton(
            tooltip: 'Strength Log History',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StrengthHistoryScreen(),
                ),
              );
            },
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: overviewAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.red),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ErrorBanner(message: 'Failed to load today workout.'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      ref.read(workoutOverviewProvider.notifier).refresh(),
                  child: const Text('RETRY'),
                ),
              ],
            ),
          ),
        ),
        data: (data) {
          final today = data.today;
          if (!today.hasWorkout) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: IndustrialCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No program selected.',
                        style: AppText.body(
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => const WorkoutCatalogScreen(),
                            ),
                          );
                        },
                        child: const Text('CHOOSE A PROGRAM'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final exercises = today.exercises;
          if (_sessionActive) {
            _initSessionSets(exercises);
          }

          return Column(
            children: [
              if (_restSecondsLeft > 0)
                Container(
                  width: double.infinity,
                  color: AppColors.redBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, color: AppColors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'REST: ${_restSecondsLeft}s  •  ${_restExerciseName ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.mono(
                            size: 13,
                            weight: FontWeight.w600,
                            color: AppColors.red,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _stopRestTimer,
                        child: Text(
                          'SKIP',
                          style: AppText.display(
                            size: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                  children: [
                    Text(
                      (today.programName ?? '').toUpperCase(),
                      style: AppText.mono(size: 11, color: AppColors.textDim),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (today.dayLabel ?? '').toUpperCase(),
                      style: AppText.display(
                        size: 34,
                        weight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    if (today.focus != null && today.focus!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        today.focus!,
                        style: AppText.body(
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'DAY ${today.dayNumber ?? 1} OF ${today.totalDays ?? 1}',
                      style: AppText.mono(size: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 16),

                    // Session toggle bar
                    if (!_sessionActive)
                      ElevatedButton.icon(
                        onPressed: () {
                          _initSessionSets(exercises);
                          setState(() => _sessionActive = true);
                        },
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('START WORKOUT LOGGING'),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () {
                                      _stopRestTimer();
                                      setState(() => _sessionActive = false);
                                    },
                              child: const Text('CANCEL'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _finishAndSaveSession(exercises),
                              child: Text(
                                _saving ? 'SAVING...' : 'FINISH & SAVE LOG',
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 20),

                    if (exercises.isEmpty)
                      IndustrialCard(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No exercises for this day.',
                            style: AppText.body(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < exercises.length; i++) ...[
                        _ExerciseCard(
                          exercise: exercises[i],
                          sessionActive: _sessionActive,
                          editableSets: _setLogs[exercises[i].id] ?? const [],
                          noteCtrl: _noteCtrls[exercises[i].id],
                          onToggleSet: (setIdx) {
                            final rows = _setLogs[exercises[i].id];
                            if (rows == null) return;
                            setState(() {
                              rows[setIdx].completed = !rows[setIdx].completed;
                            });
                            if (rows[setIdx].completed &&
                                (exercises[i].restSeconds ?? 0) > 0) {
                              _startRestTimer(
                                exercises[i].restSeconds!,
                                exercises[i].name,
                              );
                            }
                          },
                          onAddSet: () {
                            final rows = _setLogs[exercises[i].id];
                            if (rows == null) return;
                            setState(() {
                              rows.add(
                                _EditableSet(
                                  initialReps: exercises[i]
                                      .parsedTargetReps
                                      .toString(),
                                ),
                              );
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                      ],

                    if (today.programId != null && !today.isAssignedLegacyPlan)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProgramDetailScreen(
                                  programId: today.programId!,
                                ),
                              ),
                            );
                          },
                          child: Text(
                            'VIEW FULL PROGRAM',
                            style: AppText.body(
                              size: 13,
                              weight: FontWeight.w600,
                              color: AppColors.textSecondary,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final WorkoutExerciseModel exercise;
  final bool sessionActive;
  final List<_EditableSet> editableSets;
  final TextEditingController? noteCtrl;
  final ValueChanged<int> onToggleSet;
  final VoidCallback onAddSet;

  const _ExerciseCard({
    required this.exercise,
    required this.sessionActive,
    required this.editableSets,
    required this.noteCtrl,
    required this.onToggleSet,
    required this.onAddSet,
  });

  @override
  Widget build(BuildContext context) {
    final completedCount = editableSets.where((s) => s.completed).length;
    final allDone =
        editableSets.isNotEmpty && completedCount == editableSets.length;

    return IndustrialCard(
      crimsonAccentBar: sessionActive && completedCount > 0,
      accentBarColor: allDone ? AppColors.success : AppColors.red,
      padding: const EdgeInsets.all(16),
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
                      exercise.name,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: allDone
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (exercise.notes != null &&
                        exercise.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        exercise.notes!,
                        style: AppText.body(
                          size: 12,
                          color: AppColors.textDim,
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
                    '${exercise.sets} x ${exercise.reps}',
                    style: AppText.mono(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.red,
                    ),
                  ),
                  if (exercise.restSeconds != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'REST ${exercise.restSeconds}s',
                      style: AppText.mono(size: 11, color: AppColors.textDim),
                    ),
                  ],
                ],
              ),
            ],
          ),
          if (sessionActive) ...[
            const Divider(height: 22, color: AppColors.border),
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text('SET', style: AppText.label),
                ),
                Expanded(
                  child: Text('KG', style: AppText.label),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('REPS', style: AppText.label),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  child: Text('DONE', textAlign: TextAlign.center, style: AppText.label),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < editableSets.length; i++) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${i + 1}',
                        style: AppText.mono(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: editableSets[i].weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppText.mono(size: 13),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: editableSets[i].repsCtrl,
                        keyboardType: TextInputType.number,
                        style: AppText.mono(size: 13),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 44,
                      height: 38,
                      child: InkWell(
                        onTap: () => onToggleSet(i),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          decoration: BoxDecoration(
                            color: editableSets[i].completed
                                ? AppColors.success
                                : AppColors.elevated,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: editableSets[i].completed
                                  ? AppColors.success
                                  : AppColors.borderStrong,
                            ),
                          ),
                          child: Icon(
                            Icons.check,
                            size: 18,
                            color: editableSets[i].completed
                                ? AppColors.bg
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onAddSet,
                  icon: const Icon(Icons.add, size: 15, color: AppColors.red),
                  label: Text(
                    'ADD SET',
                    style: AppText.display(
                      size: 13,
                      color: AppColors.red,
                    ),
                  ),
                ),
                if (noteCtrl != null)
                  Expanded(
                    child: TextField(
                      controller: noteCtrl,
                      style: AppText.body(size: 12),
                      decoration: const InputDecoration(
                        hintText: 'Optional note...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
