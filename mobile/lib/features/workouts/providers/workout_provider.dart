import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/workout_models.dart';
import '../data/workout_repository.dart';

class WorkoutOverviewState {
  final TodayWorkoutModel today;
  final WorkoutProgramDetailModel? activeProgram;

  const WorkoutOverviewState({
    required this.today,
    this.activeProgram,
  });
}

class WorkoutOverviewNotifier extends AsyncNotifier<WorkoutOverviewState> {
  @override
  Future<WorkoutOverviewState> build() async => _load();

  Future<WorkoutOverviewState> _load() async {
    final repo = ref.read(workoutRepositoryProvider);
    final results = await Future.wait([
      repo.getTodayWorkout(),
      repo.getMyProgram(),
    ]);
    return WorkoutOverviewState(
      today: results[0] as TodayWorkoutModel,
      activeProgram: results[1] as WorkoutProgramDetailModel?,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> selectProgram(String programId) async {
    await ref.read(workoutRepositoryProvider).selectProgram(programId);
    await refresh();
  }
}

final workoutOverviewProvider =
    AsyncNotifierProvider<WorkoutOverviewNotifier, WorkoutOverviewState>(
  WorkoutOverviewNotifier.new,
);

final workoutCatalogProvider =
    FutureProvider<List<WorkoutProgramSummaryModel>>((ref) async {
  return ref.read(workoutRepositoryProvider).getPrograms();
});

final programDetailProvider =
    FutureProvider.family<WorkoutProgramDetailModel, String>((ref, id) async {
  return ref.read(workoutRepositoryProvider).getProgramDetail(id);
});

class StrengthLogsNotifier extends AsyncNotifier<List<StrengthLogEntry>> {
  @override
  Future<List<StrengthLogEntry>> build() async {
    return ref.read(workoutRepositoryProvider).getStrengthLogs();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(workoutRepositoryProvider).getStrengthLogs(),
    );
  }

  Future<void> addLog({
    required String exerciseName,
    required String logDate,
    required List<StrengthSetData> setsData,
    String? notes,
  }) async {
    await ref.read(workoutRepositoryProvider).logStrength(
          exerciseName: exerciseName,
          logDate: logDate,
          setsData: setsData,
          notes: notes,
        );
    await refresh();
  }
}

final strengthLogsProvider =
    AsyncNotifierProvider<StrengthLogsNotifier, List<StrengthLogEntry>>(
  StrengthLogsNotifier.new,
);
