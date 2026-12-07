import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../data/food_database.dart';
import '../data/nutrition_models.dart';
import '../providers/nutrition_provider.dart';
import 'fitness_goal_sheet.dart';
import 'food_picker_sheet.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  String? _expandedMeal = 'BREAKFAST';
  bool _promptedGoalSetup = false;

  void _openGoalSheet(FitnessProfileModel? profile) {
    showFitnessGoalSheet(
      context: context,
      currentProfile: profile,
      onSave: (updated) =>
          ref.read(nutritionProvider.notifier).saveProfile(updated),
    );
  }

  void _openFoodPicker() {
    showFoodPickerSheet(
      context: context,
      onAdd: (entries) =>
          ref.read(nutritionProvider.notifier).addFoods(entries),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutAsync = ref.watch(nutritionProvider);
    final goals = ref.watch(nutritionGoalsProvider);

    ref.listen<AsyncValue<NutritionState>>(nutritionProvider, (_, next) {
      final fp = next.value?.profile;
      if (!_promptedGoalSetup && next.hasValue && fp?.goalType == null) {
        _promptedGoalSetup = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openGoalSheet(fp);
        });
      }
    });

    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(nutritionProvider.notifier).refresh(),
      child: nutAsync.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: CircularProgressIndicator(color: AppColors.red)),
          ],
        ),
        error: (_, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ErrorBanner(message: 'Failed to load nutrition data.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.read(nutritionProvider.notifier).refresh(),
              child: const Text('RETRY'),
            ),
          ],
        ),
        data: (state) {
          final calIn = state.totalCalories.round();
          final calPct = goals.cal > 0
              ? (state.totalCalories / goals.cal).clamp(0.0, 1.0)
              : 0.0;
          final remaining = math.max(0, goals.cal - calIn);

          final targetColor = goals.goalType == 'weight_loss'
              ? AppColors.success
              : goals.goalType == 'maintenance'
                  ? AppColors.textPrimary
                  : AppColors.warning;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              Text('NUTRITION', style: AppText.pageTitle),
              const SizedBox(height: 4),
              Text(
                'Calorie targets based on your body metrics and goal',
                style: AppText.body(size: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.success,
                        side: const BorderSide(color: AppColors.success),
                      ),
                      onPressed: () => _openGoalSheet(state.profile),
                      icon: const Icon(Icons.tune, size: 16),
                      label: const Text('GOAL'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _openFoodPicker,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('LOG FOOD'),
                    ),
                  ),
                ],
              ),
              if (state.syncError != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: state.syncError!),
              ],
              const SizedBox(height: 18),

              // ── Goal Banner ──
              IndustrialCard(
                borderColor: AppColors.borderRed,
                backgroundGradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.surface, AppColors.redBg],
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('DAILY TARGET SUMMARY', style: AppText.label),
                        StatusBadge(
                          text: goals.goalType == 'weight_loss'
                              ? '-500 DEFICIT'
                              : goals.goalType == 'weight_gain'
                                  ? '+400 SURPLUS'
                                  : goals.goalType == 'lean_bulk'
                                      ? '+250 SURPLUS'
                                      : 'MAINTENANCE',
                          color: AppColors.red,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 2.7,
                      children: [
                        _GoalStat(
                          label: 'GOAL',
                          value: NutritionGoals.goalLabels[goals.goalType] ??
                              'MAINTENANCE',
                          valueColor: AppColors.red,
                          isDisplay: true,
                        ),
                        _GoalStat(
                          label: 'WEIGHT',
                          value:
                              '${goals.weight == goals.weight.roundToDouble() ? goals.weight.toInt() : goals.weight.toStringAsFixed(1)} KG',
                        ),
                        _GoalStat(
                          label: 'TDEE',
                          value: '${goals.tdee} KCAL',
                        ),
                        _GoalStat(
                          label: 'TARGET',
                          value: '${goals.cal} KCAL',
                          valueColor: targetColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Calories In Card ──
              IndustrialCard(
                backgroundGradient: const RadialGradient(
                  center: Alignment.topRight,
                  radius: 1.3,
                  colors: [Color(0x16E8001D), AppColors.surface],
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    Text(
                      'CALORIES IN',
                      style: AppText.label.copyWith(
                        color: AppColors.red,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$calIn',
                      style: AppText.display(
                        size: 56,
                        weight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '/ ${goals.cal} KCAL',
                      style: AppText.mono(
                        size: 13,
                        color: AppColors.textDim,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: SizedBox(
                          height: 4,
                          child: Stack(
                            children: [
                              Container(color: AppColors.elevated),
                              FractionallySizedBox(
                                widthFactor: calPct,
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
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$remaining REMAINING',
                      style: AppText.mono(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Macros 3-Col Card ──
              IndustrialCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MacroCol(
                        label: 'PROTEIN',
                        val: state.totalProtein,
                        goal: goals.protein,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MacroCol(
                        label: 'CARBS',
                        val: state.totalCarbs,
                        goal: goals.carbs,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MacroCol(
                        label: 'FAT',
                        val: state.totalFat,
                        goal: goals.fat,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Water Tracker ──
              IndustrialCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.water_drop,
                              color: AppColors.water,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'WATER INTAKE',
                              style: AppText.display(
                                size: 17,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${state.waterGlasses} / 8',
                          style: AppText.mono(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AppColors.water,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (var i = 0; i < 8; i++) ...[
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                final nextVal =
                                    i < state.waterGlasses ? i : i + 1;
                                ref
                                    .read(nutritionProvider.notifier)
                                    .setWaterGlasses(nextVal);
                              },
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                height: 42,
                                decoration: BoxDecoration(
                                  gradient: i < state.waterGlasses
                                      ? LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            AppColors.water
                                                .withValues(alpha: 0.12),
                                            AppColors.water
                                                .withValues(alpha: 0.3),
                                          ],
                                        )
                                      : null,
                                  color: i < state.waterGlasses
                                      ? null
                                      : AppColors.surfaceDark,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: i < state.waterGlasses
                                        ? AppColors.water.withValues(alpha: 0.6)
                                        : AppColors.border,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (i < 7) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Meal Accordions ──
              for (final meal in FoodDatabase.meals) ...[
                _MealAccordion(
                  meal: meal,
                  items: state.loggedFood
                      .asMap()
                      .entries
                      .where((e) => e.value.meal == meal)
                      .toList(),
                  isOpen: _expandedMeal == meal,
                  onToggle: () => setState(
                    () => _expandedMeal = (_expandedMeal == meal ? null : meal),
                  ),
                  onRemove: (globalIdx) => ref
                      .read(nutritionProvider.notifier)
                      .removeFoodAt(globalIdx),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _GoalStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool isDisplay;

  const _GoalStat({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
    this.isDisplay = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: AppText.label.copyWith(fontSize: 10)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: isDisplay
              ? AppText.display(
                  size: 20,
                  weight: FontWeight.w800,
                  color: valueColor,
                )
              : AppText.mono(
                  size: 16,
                  weight: FontWeight.w600,
                  color: valueColor,
                ),
        ),
      ],
    );
  }
}

class _MacroCol extends StatelessWidget {
  final String label;
  final double val;
  final int goal;

  const _MacroCol({
    required this.label,
    required this.val,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final pct = goal > 0 ? (val / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      children: [
        Text(
          label,
          style: AppText.label.copyWith(color: AppColors.red, fontSize: 10),
        ),
        const SizedBox(height: 8),
        Text(
          '${val.round()}',
          style: AppText.mono(size: 24, weight: FontWeight.w600, height: 1.0),
        ),
        const SizedBox(height: 4),
        Text(
          '/ ${goal}G',
          style: AppText.mono(size: 11, color: AppColors.textDim),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 3,
            child: Stack(
              children: [
                Container(color: AppColors.elevated),
                FractionallySizedBox(
                  widthFactor: pct,
                  child: Container(color: AppColors.red),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MealAccordion extends StatelessWidget {
  final String meal;
  final List<MapEntry<int, LoggedFoodEntry>> items;
  final bool isOpen;
  final VoidCallback onToggle;
  final ValueChanged<int> onRemove;

  const _MealAccordion({
    required this.meal,
    required this.items,
    required this.isOpen,
    required this.onToggle,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final mealCalories =
        items.fold<double>(0, (sum, entry) => sum + entry.value.calories);

    return IndustrialCard(
      borderColor: isOpen ? AppColors.borderStrong : AppColors.border,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Text(
                    meal,
                    style: AppText.display(
                      size: 18,
                      weight: FontWeight.w800,
                      color: isOpen ? AppColors.red : AppColors.textPrimary,
                    ),
                  ),
                  if (items.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${items.length}',
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '${mealCalories.round()} KCAL',
                    style: AppText.mono(
                      size: 13,
                      weight: FontWeight.w600,
                      color: items.isNotEmpty
                          ? AppColors.textPrimary
                          : AppColors.textDim,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOpen ? AppColors.redBg : AppColors.elevated,
                    ),
                    child: Icon(
                      isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 16,
                      color: isOpen ? AppColors.red : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen && items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0x33000000),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Text(
                'Nothing logged for ${meal.toLowerCase()} yet.\nTap LOG FOOD to add items.',
                textAlign: TextAlign.center,
                style: AppText.body(size: 13, color: AppColors.textDim),
              ),
            ),
          if (isOpen && items.isNotEmpty)
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                children: [
                  for (final entry in items)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: AppColors.surfaceDark),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.value.food.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${_fmtQty(entry.value.qty)}${entry.value.food.isDirectServing ? ' SRV' : 'G'} | P:${entry.value.protein.round()} C:${entry.value.carbs.round()} F:${entry.value.fat.round()}',
                                  style: AppText.mono(
                                    size: 11,
                                    color: AppColors.textDim,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${entry.value.calories.round()} KCAL',
                            style: AppText.mono(
                              size: 13,
                              weight: FontWeight.w600,
                              color: AppColors.red,
                            ),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: EdgeInsets.zero,
                            onPressed: () => onRemove(entry.key),
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: AppColors.textDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _fmtQty(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);
}
