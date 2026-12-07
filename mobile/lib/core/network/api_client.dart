import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/api_config.dart';
import '../storage/token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

class UnauthorizedCallbackNotifier extends Notifier<VoidCallback?> {
  @override
  VoidCallback? build() => null;

  void setCallback(VoidCallback? callback) {
    state = callback;
  }
}

final unauthorizedCallbackProvider =
    NotifierProvider<UnauthorizedCallbackNotifier, VoidCallback?>(
  UnauthorizedCallbackNotifier.new,
);

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final storage = ref.watch(tokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401 &&
            !error.requestOptions.path.contains('/auth/login')) {
          await storage.clear();
          ref.read(unauthorizedCallbackProvider)?.call();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});

String extractApiError(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['detail'] != null) {
      return data['detail'].toString();
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      final host = error.requestOptions.uri.host;
      return 'Cannot reach FitX Pro server ($host). Check your server URL & connection.';
    }
    if (error.response?.statusCode == 429) {
      return 'Too many login attempts. Please wait a minute and try again.';
    }
  }
  return fallback;
}
