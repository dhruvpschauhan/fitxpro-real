import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';

class BodyMetricEntry {
  final String id;
  final String logDate;
  final double? bodyWeightKg;
  final String? goalType;
  final String? notes;
  final DateTime? createdAt;

  const BodyMetricEntry({
    required this.id,
    required this.logDate,
    this.bodyWeightKg,
    this.goalType,
    this.notes,
    this.createdAt,
  });

  static double? _parseWeight(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  factory BodyMetricEntry.fromJson(Map<String, dynamic> json) {
    return BodyMetricEntry(
      id: json['id']?.toString() ?? '',
      logDate: json['log_date']?.toString() ?? '',
      bodyWeightKg: _parseWeight(json['body_weight_kg']),
      goalType: json['goal_type']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class MetricsRepository {
  final Dio _dio;
  MetricsRepository(this._dio);

  Future<List<BodyMetricEntry>> getLogs() async {
    final res = await _dio.get<List<dynamic>>('/admin/finances/body-metrics');
    final list = res.data ?? [];
    return list
        .map((e) => BodyMetricEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<BodyMetricEntry> addLog({
    required double bodyWeightKg,
    required String logDate,
    String? notes,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/admin/finances/body-metrics',
      data: {
        'body_weight_kg': bodyWeightKg,
        'log_date': logDate,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return BodyMetricEntry.fromJson(res.data ?? {});
  }

  Future<void> deleteLog(String id) async {
    await _dio.delete<void>('/admin/finances/body-metrics/$id');
  }
}

final metricsRepositoryProvider = Provider<MetricsRepository>((ref) {
  return MetricsRepository(ref.watch(dioProvider));
});

class BodyMetricsNotifier extends AsyncNotifier<List<BodyMetricEntry>> {
  @override
  Future<List<BodyMetricEntry>> build() async {
    final username = ref.watch(
      authProvider.select((s) => s.isAuthenticated ? s.username : null),
    );
    if (username == null) {
      return [];
    }
    return ref.read(metricsRepositoryProvider).getLogs();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(metricsRepositoryProvider).getLogs(),
    );
  }

  Future<void> addLog({
    required double bodyWeightKg,
    required String logDate,
    String? notes,
  }) async {
    await ref.read(metricsRepositoryProvider).addLog(
          bodyWeightKg: bodyWeightKg,
          logDate: logDate,
          notes: notes,
        );
    await refresh();
  }

  Future<void> deleteLog(String id) async {
    await ref.read(metricsRepositoryProvider).deleteLog(id);
    await refresh();
  }
}

final bodyMetricsProvider =
    AsyncNotifierProvider<BodyMetricsNotifier, List<BodyMetricEntry>>(
  BodyMetricsNotifier.new,
);
