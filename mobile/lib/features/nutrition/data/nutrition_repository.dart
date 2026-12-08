import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import 'nutrition_models.dart';

class NutritionRepository {
  final Dio _dio;
  NutritionRepository(this._dio);

  Future<FitnessProfileModel> getFitnessProfile() async {
    final res = await _dio.get<Map<String, dynamic>>('/user/fitness-profile');
    return FitnessProfileModel.fromJson(res.data ?? {});
  }

  Future<FitnessProfileModel> updateFitnessProfile(
    FitnessProfileModel profile,
  ) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/user/fitness-profile',
      data: profile.toJson(),
    );
    return FitnessProfileModel.fromJson(res.data ?? {});
  }

  String get _localToday => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<NutritionLogTodayModel> getTodayLog() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/user/nutrition-log/today',
      queryParameters: {'log_date': _localToday},
    );
    return NutritionLogTodayModel.fromJson(res.data ?? {});
  }

  Future<NutritionLogTodayModel> updateTodayLog({
    required List<LoggedFoodEntry> loggedFood,
    required int waterGlasses,
  }) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/user/nutrition-log/today',
      queryParameters: {'log_date': _localToday},
      data: {
        'logged_food': loggedFood.map((e) => e.toJson()).toList(),
        'water_glasses': waterGlasses,
      },
    );
    return NutritionLogTodayModel.fromJson(res.data ?? {});
  }
}

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepository(ref.watch(dioProvider));
});
