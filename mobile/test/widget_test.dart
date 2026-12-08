import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:fitxpro_member/core/config/api_config.dart';
import 'package:fitxpro_member/core/network/api_client.dart';
import 'package:fitxpro_member/core/storage/token_storage.dart';
import 'package:fitxpro_member/core/theme/app_theme.dart';
import 'package:fitxpro_member/features/auth/data/auth_repository.dart';
import 'package:fitxpro_member/features/auth/presentation/login_screen.dart';
import 'package:fitxpro_member/features/auth/providers/auth_provider.dart';
import 'package:fitxpro_member/features/body_metrics/data/metrics_repository.dart';
import 'package:fitxpro_member/features/nutrition/data/food_database.dart';
import 'package:fitxpro_member/features/nutrition/data/nutrition_models.dart';
import 'package:fitxpro_member/features/nutrition/data/nutrition_repository.dart';
import 'package:fitxpro_member/features/nutrition/providers/nutrition_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

String _makeJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.signature';
}

class _FakeTokenStorage extends TokenStorage {
  StoredSession? saved;

  @override
  Future<void> saveSession(StoredSession session) async {
    saved = session;
  }

  @override
  Future<void> clear() async {
    saved = null;
  }

  @override
  Future<StoredSession?> readSession() async => saved;

  @override
  Future<String?> readToken() async => saved?.token;
}

void main() {
  group('FoodDatabase & Scaling', () {
    test('contains all 50 items from MemberNutrition', () {
      expect(FoodDatabase.items.length, 50);
    });

    test('scales direct-serving items by serving count', () {
      final roti = FoodDatabase.items.firstWhere(
        (f) => f.name == 'Roti / Chapati (1 medium)',
      );
      expect(roti.isDirectServing, isTrue);
      expect(roti.caloriesFor(2), closeTo(170, 0.01));
      expect(roti.proteinFor(2), closeTo(6, 0.01));
    });

    test('scales gram-based items per 100g', () {
      final chicken = FoodDatabase.items.firstWhere(
        (f) => f.name == 'Chicken Breast (100g)',
      );
      expect(chicken.isDirectServing, isFalse);
      expect(chicken.caloriesFor(200), closeTo(330, 0.01));
      expect(chicken.proteinFor(150), closeTo(46.5, 0.01));
    });
  });

  group('NutritionGoals (Mifflin-St Jeor)', () {
    test('computes weight loss target with -500 kcal deficit and 35/35/30 split', () {
      const profile = FitnessProfileModel(
        age: 25,
        heightCm: 175,
        weightKg: 80,
        gender: 'male',
        activityLevel: 'moderate',
        goalType: 'weight_loss',
      );
      final goals = NutritionGoals.compute(profile, 78);
      // BMR = 10*78 + 6.25*175 - 5*25 + 5 = 780 + 1093.75 - 125 + 5 = 1753.75
      // TDEE = round(1753.75 * 1.55) = 2718
      // Target = 2718 - 500 = 2218
      expect(goals.bmr, 1754);
      expect(goals.tdee, 2718);
      expect(goals.cal, 2218);
      expect(goals.protein, ((2218 * 0.35) / 4).round());
      expect(goals.carbs, ((2218 * 0.35) / 4).round());
      expect(goals.fat, ((2218 * 0.30) / 9).round());
    });
  });

  group('Auth Role Enforcement (Members-Only)', () {
    test('rejects admin tokens with MemberOnlyAccessException', () async {
      final adminToken = _makeJwt({'sub': 'admin', 'role': 'admin'});
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'access_token': adminToken, 'token_type': 'bearer'},
                ),
              );
            },
          ),
        );
      final storage = _FakeTokenStorage();
      final repo = AuthRepository(dio, storage);

      expect(
        () => repo.login(username: 'admin', password: 'secret'),
        throwsA(isA<MemberOnlyAccessException>()),
      );
      expect(storage.saved, isNull);
    });

    test('accepts member tokens and persists session', () async {
      final memberToken = _makeJwt({'sub': 'rahul', 'role': 'member'});
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'access_token': memberToken, 'token_type': 'bearer'},
                ),
              );
            },
          ),
        );
      final storage = _FakeTokenStorage();
      final repo = AuthRepository(dio, storage);

      final session = await repo.login(username: 'rahul', password: 'secret');
      expect(session.username, 'rahul');
      expect(session.role, 'member');
      expect(storage.saved?.token, memberToken);
    });
  });

  group('ApiConfig URL normalization', () {
    test('defaults to Render backend and normalizes missing scheme/path', () {
      expect(
        ApiConfig.defaultBaseUrl,
        'https://fitxpro-real-backend.onrender.com/api/v1',
      );
      expect(
        ApiConfig.normalizeBaseUrl('fitxpro-real-backend.onrender.com/'),
        'https://fitxpro-real-backend.onrender.com/api/v1',
      );
    });
  });

  group('Session Persistence & Re-login', () {
    test('BodyMetricEntry parses both numeric and string weights', () {
      final numEntry = BodyMetricEntry.fromJson({
        'id': '1',
        'log_date': '2026-12-08',
        'body_weight_kg': 72.5,
      });
      final strEntry = BodyMetricEntry.fromJson({
        'id': '2',
        'log_date': '2026-12-08',
        'body_weight_kg': '73.2',
      });
      expect(numEntry.bodyWeightKg, 72.5);
      expect(strEntry.bodyWeightKg, 73.2);
    });

    test('NutritionNotifier & BodyMetricsNotifier refetch on re-login', () async {
      final memberToken = _makeJwt({'sub': 'Dhruv', 'role': 'member'});
      final fakeStorage = _FakeTokenStorage();
      final serverFoods = <Map<String, dynamic>>[];
      final serverMetrics = <Map<String, dynamic>>[
        {'id': 'm1', 'log_date': '2026-12-08', 'body_weight_kg': 70.5},
      ];

      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/auth/login') {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {'access_token': memberToken, 'token_type': 'bearer'},
                  ),
                );
              } else if (options.path == '/user/fitness-profile') {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {'goal_type': 'maintenance'},
                  ),
                );
              } else if (options.path == '/user/nutrition-log/today' &&
                  options.method == 'GET') {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'id': 'n1',
                      'log_date': '2026-12-08',
                      'logged_food': List<Map<String, dynamic>>.from(serverFoods),
                      'water_glasses': 3,
                    },
                  ),
                );
              } else if (options.path == '/user/nutrition-log/today' &&
                  options.method == 'PUT') {
                final body = options.data as Map<String, dynamic>;
                serverFoods
                  ..clear()
                  ..addAll((body['logged_food'] as List).cast<Map<String, dynamic>>());
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'id': 'n1',
                      'log_date': '2026-12-08',
                      'logged_food': List<Map<String, dynamic>>.from(serverFoods),
                      'water_glasses': body['water_glasses'],
                    },
                  ),
                );
              } else if (options.path == '/admin/finances/body-metrics') {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: List<Map<String, dynamic>>.from(serverMetrics),
                  ),
                );
              } else {
                handler.resolve(
                  Response(requestOptions: options, statusCode: 200, data: {}),
                );
              }
            },
          ),
        );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(fakeStorage),
          dioProvider.overrideWithValue(dio),
          nutritionRepositoryProvider.overrideWithValue(NutritionRepository(dio)),
          metricsRepositoryProvider.overrideWithValue(MetricsRepository(dio)),
        ],
      );
      addTearDown(container.dispose);

      // Login 1
      await container.read(authProvider.notifier).login('Dhruv', 'pass');
      await container.read(nutritionProvider.future);
      final metrics1 = await container.read(bodyMetricsProvider.future);
      expect(metrics1.length, 1);

      // Log a food item -> saved immediately to server
      final roti = FoodDatabase.items.firstWhere(
        (f) => f.name == 'Roti / Chapati (1 medium)',
      );
      await container.read(nutritionProvider.notifier).addFoods([
        LoggedFoodEntry(food: roti, meal: 'LUNCH', qty: 2),
      ]);
      expect(serverFoods.length, 1);

      // Logout -> clears state
      await container.read(authProvider.notifier).logout();
      final clearedNut = await container.read(nutritionProvider.future);
      final clearedMetrics = await container.read(bodyMetricsProvider.future);
      expect(clearedNut.loggedFood, isEmpty);
      expect(clearedMetrics, isEmpty);

      // Login 2 -> refetches Dhruv's saved food and weight metrics
      await container.read(authProvider.notifier).login('Dhruv', 'pass');
      final restoredNut = await container.read(nutritionProvider.future);
      final restoredMetrics = await container.read(bodyMetricsProvider.future);
      expect(restoredNut.loggedFood.length, 1);
      expect(restoredNut.loggedFood.first.food.name, 'Roti / Chapati (1 medium)');
      expect(restoredMetrics.length, 1);
      expect(restoredMetrics.first.bodyWeightKg, 70.5);
    });
  });

  group('LoginScreen UI', () {
    testWidgets('renders FITX PRO member login fields', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('FITX PRO'), findsOneWidget);
      expect(find.text('MEMBER APP'), findsOneWidget);
      expect(find.text('USERNAME'), findsOneWidget);
      expect(find.text('PASSWORD'), findsOneWidget);
      expect(find.text('SIGN IN'), findsOneWidget);
    });
  });
}
