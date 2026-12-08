import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../body_metrics/data/metrics_repository.dart';
import '../data/nutrition_models.dart';
import '../data/nutrition_repository.dart';

class NutritionState {
  final FitnessProfileModel? profile;
  final List<LoggedFoodEntry> loggedFood;
  final int waterGlasses;
  final bool isSyncing;
  final String? syncError;

  const NutritionState({
    this.profile,
    this.loggedFood = const [],
    this.waterGlasses = 0,
    this.isSyncing = false,
    this.syncError,
  });

  double get totalCalories =>
      loggedFood.fold(0.0, (sum, e) => sum + e.calories);
  double get totalProtein =>
      loggedFood.fold(0.0, (sum, e) => sum + e.protein);
  double get totalCarbs =>
      loggedFood.fold(0.0, (sum, e) => sum + e.carbs);
  double get totalFat =>
      loggedFood.fold(0.0, (sum, e) => sum + e.fat);

  NutritionState copyWith({
    FitnessProfileModel? profile,
    List<LoggedFoodEntry>? loggedFood,
    int? waterGlasses,
    bool? isSyncing,
    String? syncError,
    bool clearSyncError = false,
  }) {
    return NutritionState(
      profile: profile ?? this.profile,
      loggedFood: loggedFood ?? this.loggedFood,
      waterGlasses: waterGlasses ?? this.waterGlasses,
      isSyncing: isSyncing ?? this.isSyncing,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
    );
  }
}

class NutritionNotifier extends AsyncNotifier<NutritionState> {
  @override
  Future<NutritionState> build() async {
    final username = ref.watch(
      authProvider.select((s) => s.isAuthenticated ? s.username : null),
    );
    if (username == null) {
      return const NutritionState();
    }
    return _fetchAll();
  }

  Future<NutritionState> _fetchAll() async {
    final repo = ref.read(nutritionRepositoryProvider);
    final fpFuture =
        repo.getFitnessProfile().catchError((_) => const FitnessProfileModel());
    final logFuture = repo.getTodayLog();
    final results = await Future.wait([fpFuture, logFuture]);
    final fp = results[0] as FitnessProfileModel;
    final log = results[1] as NutritionLogTodayModel;
    return NutritionState(
      profile: fp,
      loggedFood: log.loggedFood,
      waterGlasses: log.waterGlasses,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchAll);
  }

  Future<void> addFoods(List<LoggedFoodEntry> entries) async {
    final cur = state.value;
    if (cur == null || entries.isEmpty) return;
    final updated = [...cur.loggedFood, ...entries];
    state = AsyncData(cur.copyWith(loggedFood: updated, clearSyncError: true));
    await _syncNow();
  }

  Future<void> removeFoodAt(int index) async {
    final cur = state.value;
    if (cur == null || index < 0 || index >= cur.loggedFood.length) return;
    final updated = [...cur.loggedFood]..removeAt(index);
    state = AsyncData(cur.copyWith(loggedFood: updated, clearSyncError: true));
    await _syncNow();
  }

  Future<void> setWaterGlasses(int value) async {
    final cur = state.value;
    if (cur == null) return;
    final clamped = value.clamp(0, 8);
    state = AsyncData(cur.copyWith(waterGlasses: clamped, clearSyncError: true));
    await _syncNow();
  }

  Future<void> saveProfile(FitnessProfileModel profile) async {
    final saved =
        await ref.read(nutritionRepositoryProvider).updateFitnessProfile(profile);
    final cur = state.value ?? const NutritionState();
    state = AsyncData(cur.copyWith(profile: saved));
  }

  Future<void> _syncNow() async {
    final cur = state.value;
    if (cur == null) return;
    state = AsyncData(cur.copyWith(isSyncing: true, clearSyncError: true));
    try {
      final saved = await ref.read(nutritionRepositoryProvider).updateTodayLog(
            loggedFood: cur.loggedFood,
            waterGlasses: cur.waterGlasses,
          );
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            loggedFood: saved.loggedFood,
            waterGlasses: saved.waterGlasses,
            isSyncing: false,
            clearSyncError: true,
          ),
        );
      }
    } catch (e) {
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            isSyncing: false,
            syncError: extractApiError(
              e,
              fallback: 'Cloud sync failed. Check connection and try again.',
            ),
          ),
        );
      }
    }
  }
}

final nutritionProvider =
    AsyncNotifierProvider<NutritionNotifier, NutritionState>(
  NutritionNotifier.new,
);

final nutritionGoalsProvider = Provider<NutritionGoals>((ref) {
  final nutState = ref.watch(nutritionProvider).value;
  final metrics = ref.watch(bodyMetricsProvider).value;
  final latestWeight = (metrics != null && metrics.isNotEmpty)
      ? metrics.last.bodyWeightKg
      : null;
  return NutritionGoals.compute(nutState?.profile, latestWeight);
});
