import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../../../shared/widgets/main_shell.dart';
import '../../auth/providers/auth_provider.dart';
import '../../body_metrics/data/metrics_repository.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../workouts/presentation/today_workout_screen.dart';
import '../../workouts/presentation/workout_catalog_screen.dart';
import '../../workouts/providers/workout_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    await Future.wait([
      ref.read(workoutOverviewProvider.notifier).refresh(),
      ref.read(bodyMetricsProvider.notifier).refresh(),
      ref.read(nutritionProvider.notifier).refresh(),
      ref.refresh(announcementsProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final username = (ref.watch(authProvider).username ?? 'MEMBER').toUpperCase();
    final workoutAsync = ref.watch(workoutOverviewProvider);
    final metricsAsync = ref.watch(bodyMetricsProvider);
    final nutAsync = ref.watch(nutritionProvider);
    final goals = ref.watch(nutritionGoalsProvider);
    final announcementsAsync = ref.watch(announcementsProvider);

    final todayWorkout = workoutAsync.value?.today;
    final metrics = metricsAsync.value ?? [];
    final nutState = nutAsync.value;

    final calConsumed = (nutState?.totalCalories ?? 0).round();
    final calRemaining = math.max(goals.cal - calConsumed, 0);
    final pctCalories = goals.cal > 0
        ? (calConsumed / goals.cal).clamp(0.0, 1.0)
        : 0.0;

    final latestWeight = metrics.isNotEmpty ? metrics.last.bodyWeightKg : null;
    final prevWeight =
        metrics.length > 1 ? metrics[metrics.length - 2].bodyWeightKg : null;
    final weightDelta = (latestWeight != null && prevWeight != null)
        ? (latestWeight - prevWeight)
        : null;
    final avgWeight = metrics.isNotEmpty
        ? metrics
                .where((m) => m.bodyWeightKg != null)
                .fold<double>(0, (s, m) => s + m.bodyWeightKg!) /
            math.max(metrics.where((m) => m.bodyWeightKg != null).length, 1)
        : null;

    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface,
      onRefresh: () => _refreshAll(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          // ── Hero Greeting ──
          Text(
            'WELCOME BACK,',
            style: AppText.display(
              size: 38,
              weight: FontWeight.w800,
              letterSpacing: 0.03,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.red, AppColors.redBright],
            ).createShader(bounds),
            child: Text(
              username,
              style: AppText.display(
                size: 44,
                weight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.03,
                height: 1.02,
              ).copyWith(
                shadows: [
                  Shadow(
                    color: AppColors.red.withValues(alpha: 0.4),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your fitness overview for today.',
            style: AppText.body(size: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),

          // ── Today's Workout Card (Set by Admin) ──
          IndustrialCard(
            crimsonAccentBar: todayWorkout?.hasWorkout == true,
            backgroundGradient: todayWorkout?.hasWorkout == true
                ? const RadialGradient(
                    center: Alignment.bottomRight,
                    radius: 1.2,
                    colors: [Color(0x1EE8001D), AppColors.surface],
                  )
                : null,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("TODAY'S WORKOUT", style: AppText.label),
                    if (todayWorkout?.hasWorkout == true)
                      StatusBadge(
                        text: todayWorkout!.isAssignedLegacyPlan
                            ? 'ASSIGNED BY COACH'
                            : 'DAY ${todayWorkout.dayNumber ?? 1} OF ${todayWorkout.totalDays ?? 1}',
                        color: AppColors.red,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (workoutAsync.isLoading && todayWorkout == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Loading workout...',
                      style: AppText.body(color: AppColors.textMuted),
                    ),
                  )
                else if (todayWorkout?.hasWorkout == true) ...[
                  Text(
                    (todayWorkout!.dayLabel ?? '').toUpperCase(),
                    style: AppText.display(
                      size: 32,
                      weight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: (todayWorkout.programName ?? '').toUpperCase(),
                          style: AppText.mono(
                            size: 13,
                            weight: FontWeight.w600,
                            color: AppColors.red,
                          ),
                        ),
                        if (todayWorkout.focus != null &&
                            todayWorkout.focus!.isNotEmpty)
                          TextSpan(
                            text: '  •  ${todayWorkout.focus!.toUpperCase()}',
                            style: AppText.mono(
                              size: 12,
                              color: AppColors.textDim,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (todayWorkout.exercises.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      '${todayWorkout.exercises.length} EXERCISES SCHEDULED',
                      style: AppText.mono(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TodayWorkoutScreen(),
                        ),
                      );
                    },
                    child: const Text('VIEW & LOG WORKOUT'),
                  ),
                ] else ...[
                  Text(
                    'REST DAY',
                    style: AppText.display(
                      size: 34,
                      weight: FontWeight.w800,
                      color: AppColors.textDim,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'No active training session scheduled today.',
                    style: AppText.body(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WorkoutCatalogScreen(),
                        ),
                      );
                    },
                    child: const Text('FIND A PROGRAM'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Body Metrics Summary Card ──
          IndustrialCard(
            onTap: () => ref.read(selectedTabProvider.notifier).select(3),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('BODY METRICS', style: AppText.label),
                    Text(
                      'TRACK →',
                      style: AppText.mono(
                        size: 11,
                        weight: FontWeight.w600,
                        color: AppColors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _MetricRow(
                  label: 'CURRENT WEIGHT',
                  value: latestWeight != null
                      ? '${_fmtNum(latestWeight)} KG'
                      : '--',
                  delta: weightDelta != null
                      ? '${weightDelta > 0 ? '+' : ''}${weightDelta.toStringAsFixed(1)} KG'
                      : null,
                  positive: weightDelta != null && weightDelta <= 0,
                ),
                const Divider(height: 24, color: AppColors.border),
                _MetricRow(
                  label: 'AVERAGE WEIGHT',
                  value:
                      avgWeight != null ? '${avgWeight.toStringAsFixed(1)} KG' : '--',
                ),
                const Divider(height: 24, color: AppColors.border),
                _MetricRow(
                  label: 'GOAL TARGET',
                  value: '${goals.cal} KCAL / DAY',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Today's Calories Card ──
          IndustrialCard(
            backgroundGradient: const RadialGradient(
              center: Alignment.topRight,
              radius: 1.3,
              colors: [Color(0x1422C55E), AppColors.surface],
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("TODAY'S CALORIES", style: AppText.label),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        side: const BorderSide(color: AppColors.red),
                        foregroundColor: AppColors.red,
                      ),
                      onPressed: () =>
                          ref.read(selectedTabProvider.notifier).select(2),
                      child: Text(
                        'LOG FOOD',
                        style: AppText.display(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONSUMED',
                          style: AppText.label.copyWith(color: AppColors.red),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$calConsumed',
                              style: AppText.display(
                                size: 46,
                                weight: FontWeight.w800,
                                color: AppColors.red,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '/ ${goals.cal} KCAL',
                              style: AppText.mono(
                                size: 13,
                                color: AppColors.textDim,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$calRemaining',
                          style: AppText.mono(
                            size: 20,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'REMAINING',
                          style: AppText.label.copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Stack(
                      children: [
                        Container(color: AppColors.elevated),
                        FractionallySizedBox(
                          widthFactor: pctCalories,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.redDim, AppColors.red],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Announcements ──
          IndustrialCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0x06FFFFFF),
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Text('ANNOUNCEMENTS', style: AppText.label),
                ),
                announcementsAsync.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'Loading announcements...',
                        style: AppText.body(color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  error: (_, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'Could not load announcements.',
                        style: AppText.body(color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No recent announcements.',
                            style: AppText.body(color: AppColors.textMuted),
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              border: i < items.length - 1
                                  ? const Border(
                                      bottom:
                                          BorderSide(color: AppColors.border),
                                    )
                                  : null,
                            ),
                            child: Container(
                              padding: const EdgeInsets.only(left: 14),
                              decoration: const BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: AppColors.red,
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    items[i].title,
                                    style: AppText.display(
                                      size: 18,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    items[i].body,
                                    style: AppText.body(
                                      size: 13,
                                      color: AppColors.textSecondary,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final bool positive;

  const _MetricRow({
    required this.label,
    required this.value,
    this.delta,
    this.positive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppText.body(
            size: 13,
            weight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        Row(
          children: [
            Text(
              value,
              style: AppText.mono(size: 15, weight: FontWeight.w600),
            ),
            if (delta != null) ...[
              const SizedBox(width: 10),
              Text(
                delta!,
                style: AppText.mono(
                  size: 12,
                  weight: FontWeight.w600,
                  color: positive ? AppColors.success : AppColors.warning,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
