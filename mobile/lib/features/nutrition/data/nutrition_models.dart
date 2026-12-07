import 'dart:math' as math;
import 'food_database.dart';

class FitnessProfileModel {
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final String? gender;
  final String? activityLevel;
  final String? goalType;
  final String? dietPreference;

  const FitnessProfileModel({
    this.age,
    this.heightCm,
    this.weightKg,
    this.gender,
    this.activityLevel,
    this.goalType,
    this.dietPreference,
  });

  factory FitnessProfileModel.fromJson(Map<String, dynamic> json) {
    return FitnessProfileModel(
      age: (json['age'] as num?)?.toInt(),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      gender: json['gender']?.toString(),
      activityLevel: json['activity_level']?.toString(),
      goalType: json['goal_type']?.toString(),
      dietPreference: json['diet_preference']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (age != null) 'age': age,
        if (heightCm != null) 'height_cm': heightCm,
        if (weightKg != null) 'weight_kg': weightKg,
        if (gender != null) 'gender': gender,
        if (activityLevel != null) 'activity_level': activityLevel,
        if (goalType != null) 'goal_type': goalType,
        if (dietPreference != null) 'diet_preference': dietPreference,
      };
}

class NutritionGoals {
  final int cal;
  final int protein;
  final int carbs;
  final int fat;
  final int tdee;
  final int bmr;
  final double weight;
  final String goalType;

  const NutritionGoals({
    required this.cal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.tdee,
    required this.bmr,
    required this.weight,
    required this.goalType,
  });

  static const Map<String, double> activityMultipliers = {
    'sedentary': 1.2,
    'light': 1.375,
    'moderate': 1.55,
    'active': 1.725,
    'very_active': 1.9,
  };

  static const Map<String, String> goalLabels = {
    'weight_loss': 'WEIGHT LOSS',
    'maintenance': 'MAINTENANCE',
    'weight_gain': 'WEIGHT GAIN',
    'lean_bulk': 'LEAN BULK',
  };

  static NutritionGoals compute(
    FitnessProfileModel? profile,
    double? latestWeight,
  ) {
    final w = latestWeight ?? profile?.weightKg ?? 70.0;
    final h = profile?.heightCm ?? 170.0;
    final a = profile?.age ?? 25;
    final g = profile?.gender ?? 'male';
    final act = profile?.activityLevel ?? 'moderate';
    final goal = profile?.goalType ?? 'maintenance';

    final bmrRaw = g == 'female'
        ? (10 * w + 6.25 * h - 5 * a - 161)
        : (10 * w + 6.25 * h - 5 * a + 5);
    final mult = activityMultipliers[act] ?? 1.55;
    final tdee = (bmrRaw * mult).round();

    var cal = tdee;
    if (goal == 'weight_loss') {
      cal = tdee - 500;
    } else if (goal == 'weight_gain') {
      cal = tdee + 400;
    } else if (goal == 'lean_bulk') {
      cal = tdee + 250;
    }
    cal = math.max(cal, 1200);

    var pPct = 0.30;
    var cPct = 0.40;
    var fPct = 0.30;
    if (goal == 'weight_loss') {
      pPct = 0.35;
      cPct = 0.35;
      fPct = 0.30;
    } else if (goal == 'weight_gain' || goal == 'lean_bulk') {
      pPct = 0.25;
      cPct = 0.45;
      fPct = 0.30;
    }

    return NutritionGoals(
      cal: cal,
      protein: ((cal * pPct) / 4).round(),
      carbs: ((cal * cPct) / 4).round(),
      fat: ((cal * fPct) / 9).round(),
      tdee: tdee,
      bmr: bmrRaw.round(),
      weight: w,
      goalType: goal,
    );
  }
}

class LoggedFoodEntry {
  final FoodItem food;
  final String meal;
  final double qty;

  const LoggedFoodEntry({
    required this.food,
    required this.meal,
    required this.qty,
  });

  double get calories => food.caloriesFor(qty);
  double get protein => food.proteinFor(qty);
  double get carbs => food.carbsFor(qty);
  double get fat => food.fatFor(qty);

  Map<String, dynamic> toJson() => {
        'food': food.toJson(),
        'meal': meal,
        'qty': qty,
      };

  factory LoggedFoodEntry.fromJson(Map<String, dynamic> json) {
    final foodMap = json['food'] is Map
        ? Map<String, dynamic>.from(json['food'] as Map)
        : <String, dynamic>{};
    return LoggedFoodEntry(
      food: FoodItem.fromJson(foodMap),
      meal: json['meal']?.toString() ?? 'BREAKFAST',
      qty: (json['qty'] as num?)?.toDouble() ?? 1,
    );
  }
}

class NutritionLogTodayModel {
  final String id;
  final String logDate;
  final List<LoggedFoodEntry> loggedFood;
  final int waterGlasses;

  const NutritionLogTodayModel({
    required this.id,
    required this.logDate,
    required this.loggedFood,
    required this.waterGlasses,
  });

  factory NutritionLogTodayModel.fromJson(Map<String, dynamic> json) {
    final rawFoods = json['logged_food'] as List<dynamic>? ?? [];
    return NutritionLogTodayModel(
      id: json['id']?.toString() ?? '',
      logDate: json['log_date']?.toString() ?? '',
      loggedFood: rawFoods
          .whereType<Map>()
          .map((e) => LoggedFoodEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      waterGlasses: (json['water_glasses'] as num?)?.toInt() ?? 0,
    );
  }
}
