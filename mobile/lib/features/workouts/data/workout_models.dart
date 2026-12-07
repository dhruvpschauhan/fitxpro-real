class WorkoutExerciseModel {
  final String id;
  final String name;
  final String sets;
  final String reps;
  final int? restSeconds;
  final String? notes;
  final int sortOrder;

  const WorkoutExerciseModel({
    required this.id,
    required this.name,
    required this.sets,
    required this.reps,
    this.restSeconds,
    this.notes,
    this.sortOrder = 0,
  });

  int get parsedSetCount {
    final match = RegExp(r'\d+').firstMatch(sets);
    final val = match != null ? int.tryParse(match.group(0)!) : null;
    return (val != null && val > 0 && val <= 15) ? val : 3;
  }

  int get parsedTargetReps {
    final match = RegExp(r'\d+').firstMatch(reps);
    final val = match != null ? int.tryParse(match.group(0)!) : null;
    return (val != null && val > 0) ? val : 10;
  }

  factory WorkoutExerciseModel.fromJson(Map<String, dynamic> json) {
    return WorkoutExerciseModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      sets: json['sets']?.toString() ?? '3',
      reps: json['reps']?.toString() ?? '10',
      restSeconds: (json['rest_seconds'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class WorkoutDayModel {
  final String id;
  final String dayLabel;
  final String? focus;
  final int sortOrder;
  final String? weekDay;
  final List<WorkoutExerciseModel> exercises;

  const WorkoutDayModel({
    required this.id,
    required this.dayLabel,
    this.focus,
    this.sortOrder = 0,
    this.weekDay,
    this.exercises = const [],
  });

  factory WorkoutDayModel.fromJson(Map<String, dynamic> json) {
    final rawEx = json['exercises'] as List<dynamic>? ?? [];
    final exercises = rawEx
        .whereType<Map>()
        .map((e) => WorkoutExerciseModel.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return WorkoutDayModel(
      id: json['id']?.toString() ?? '',
      dayLabel: json['day_label']?.toString() ?? '',
      focus: json['focus']?.toString(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      weekDay: json['week_day']?.toString(),
      exercises: exercises,
    );
  }
}

class WorkoutProgramSummaryModel {
  final String id;
  final String name;
  final String? description;
  final String difficulty;
  final String goalTag;
  final bool isPublished;
  final DateTime? createdAt;
  final int dayCount;
  final int exerciseCount;

  const WorkoutProgramSummaryModel({
    required this.id,
    required this.name,
    this.description,
    required this.difficulty,
    required this.goalTag,
    required this.isPublished,
    this.createdAt,
    required this.dayCount,
    required this.exerciseCount,
  });

  factory WorkoutProgramSummaryModel.fromJson(Map<String, dynamic> json) {
    return WorkoutProgramSummaryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      difficulty: json['difficulty']?.toString() ?? 'beginner',
      goalTag: json['goal_tag']?.toString() ?? 'general_fitness',
      isPublished: json['is_published'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      dayCount: (json['day_count'] as num?)?.toInt() ?? 0,
      exerciseCount: (json['exercise_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class WorkoutProgramDetailModel {
  final String id;
  final String name;
  final String? description;
  final String difficulty;
  final String goalTag;
  final bool isPublished;
  final DateTime? createdAt;
  final List<WorkoutDayModel> days;

  const WorkoutProgramDetailModel({
    required this.id,
    required this.name,
    this.description,
    required this.difficulty,
    required this.goalTag,
    required this.isPublished,
    this.createdAt,
    required this.days,
  });

  factory WorkoutProgramDetailModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? [];
    final days = rawDays
        .whereType<Map>()
        .map((e) => WorkoutDayModel.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return WorkoutProgramDetailModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      difficulty: json['difficulty']?.toString() ?? 'beginner',
      goalTag: json['goal_tag']?.toString() ?? 'general_fitness',
      isPublished: json['is_published'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      days: days,
    );
  }
}

class TodayWorkoutModel {
  final String status; // "ok" or "no_program"
  final String? programId;
  final String? programName;
  final String? dayLabel;
  final String? focus;
  final int? dayNumber;
  final int? totalDays;
  final List<WorkoutExerciseModel> exercises;
  final bool isAssignedLegacyPlan;

  const TodayWorkoutModel({
    required this.status,
    this.programId,
    this.programName,
    this.dayLabel,
    this.focus,
    this.dayNumber,
    this.totalDays,
    this.exercises = const [],
    this.isAssignedLegacyPlan = false,
  });

  bool get hasWorkout => status == 'ok';

  factory TodayWorkoutModel.fromJson(Map<String, dynamic> json) {
    final rawEx = json['exercises'] as List<dynamic>? ?? [];
    final exercises = rawEx
        .whereType<Map>()
        .map((e) => WorkoutExerciseModel.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return TodayWorkoutModel(
      status: json['status']?.toString() ?? 'no_program',
      programId: json['program_id']?.toString(),
      programName: json['program_name']?.toString(),
      dayLabel: json['day_label']?.toString(),
      focus: json['focus']?.toString(),
      dayNumber: (json['day_number'] as num?)?.toInt(),
      totalDays: (json['total_days'] as num?)?.toInt(),
      exercises: exercises,
    );
  }
}

class StrengthSetData {
  final int setNumber;
  final double weightKg;
  final int reps;

  const StrengthSetData({
    required this.setNumber,
    required this.weightKg,
    required this.reps,
  });

  Map<String, dynamic> toJson() => {
        'set_number': setNumber,
        'weight_kg': weightKg,
        'reps': reps,
      };

  factory StrengthSetData.fromJson(Map<String, dynamic> json) {
    return StrengthSetData(
      setNumber: (json['set_number'] as num?)?.toInt() ?? 1,
      weightKg: (json['weight_kg'] as num?)?.toDouble() ?? 0,
      reps: (json['reps'] as num?)?.toInt() ?? 0,
    );
  }
}

class StrengthLogEntry {
  final String id;
  final String exerciseName;
  final String logDate;
  final List<StrengthSetData> setsData;
  final String? notes;
  final DateTime? createdAt;

  const StrengthLogEntry({
    required this.id,
    required this.exerciseName,
    required this.logDate,
    required this.setsData,
    this.notes,
    this.createdAt,
  });

  factory StrengthLogEntry.fromJson(Map<String, dynamic> json) {
    final rawSets = json['sets_data'] as List<dynamic>? ?? [];
    return StrengthLogEntry(
      id: json['id']?.toString() ?? '',
      exerciseName: json['exercise_name']?.toString() ?? '',
      logDate: json['log_date']?.toString() ?? '',
      setsData: rawSets
          .whereType<Map>()
          .map((e) => StrengthSetData.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      notes: json['notes']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
