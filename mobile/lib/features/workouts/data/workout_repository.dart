import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import 'workout_models.dart';

class WorkoutRepository {
  final Dio _dio;
  WorkoutRepository(this._dio);

  Future<TodayWorkoutModel> getTodayWorkout() async {
    final res = await _dio.get<Map<String, dynamic>>('/user/workout/today');
    final today = TodayWorkoutModel.fromJson(res.data ?? {});
    if (today.hasWorkout) {
      return today;
    }

    // Fallback: check legacy admin-assigned plan (/workouts/my-plan)
    try {
      final legacyRes = await _dio.get<dynamic>('/workouts/my-plan');
      if (legacyRes.data is Map) {
        final plan = WorkoutProgramDetailModel.fromJson(
          Map<String, dynamic>.from(legacyRes.data as Map),
        );
        if (plan.days.isNotEmpty) {
          final days = [...plan.days]
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          final index = DateTime.now().weekday % days.length;
          final day = days[index];
          return TodayWorkoutModel(
            status: 'ok',
            programId: plan.id,
            programName: plan.name,
            dayLabel: day.dayLabel,
            focus: day.focus,
            dayNumber: index + 1,
            totalDays: days.length,
            exercises: day.exercises,
            isAssignedLegacyPlan: true,
          );
        }
      }
    } catch (_) {
      // No assigned legacy plan; keep no_program status
    }

    return today;
  }

  Future<WorkoutProgramDetailModel?> getMyProgram() async {
    final res = await _dio.get<dynamic>('/user/workout/my-program');
    if (res.data is Map) {
      return WorkoutProgramDetailModel.fromJson(
        Map<String, dynamic>.from(res.data as Map),
      );
    }
    try {
      final legacyRes = await _dio.get<dynamic>('/workouts/my-plan');
      if (legacyRes.data is Map) {
        return WorkoutProgramDetailModel.fromJson(
          Map<String, dynamic>.from(legacyRes.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<List<WorkoutProgramSummaryModel>> getPrograms() async {
    final res = await _dio.get<List<dynamic>>('/user/workout/programs');
    final list = res.data ?? [];
    return list
        .whereType<Map>()
        .map(
          (e) => WorkoutProgramSummaryModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  Future<WorkoutProgramDetailModel> getProgramDetail(String programId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/user/workout/programs/$programId',
    );
    return WorkoutProgramDetailModel.fromJson(res.data ?? {});
  }

  Future<void> selectProgram(String programId) async {
    await _dio.post<void>(
      '/user/workout/my-program',
      data: {'program_id': programId},
    );
  }

  Future<StrengthLogEntry> logStrength({
    required String exerciseName,
    required String logDate,
    required List<StrengthSetData> setsData,
    String? notes,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/workouts/strength-log',
      data: {
        'exercise_name': exerciseName,
        'log_date': logDate,
        'sets_data': setsData.map((s) => s.toJson()).toList(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return StrengthLogEntry.fromJson(res.data ?? {});
  }

  Future<List<StrengthLogEntry>> getStrengthLogs() async {
    final res = await _dio.get<List<dynamic>>('/workouts/strength-log');
    final list = res.data ?? [];
    return list
        .whereType<Map>()
        .map((e) => StrengthLogEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepository(ref.watch(dioProvider));
});
