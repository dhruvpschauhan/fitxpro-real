import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class MemberOnlyAccessException implements Exception {
  final String message;
  const MemberOnlyAccessException([
    this.message =
        'This app is exclusively for FitX Pro members. Admin accounts must use the web portal.',
  ]);
  @override
  String toString() => message;
}

class AuthRepository {
  final Dio _dio;
  final TokenStorage _storage;

  AuthRepository(this._dio, this._storage);

  Future<StoredSession> login({
    required String username,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'username': username.trim(),
        'password': password,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );

    final token = response.data?['access_token']?.toString() ?? '';
    if (token.isEmpty) {
      throw Exception('Missing access token in server response');
    }

    final payload = TokenStorage.decodeJwtPayload(token);
    final role = payload['role']?.toString() ?? '';
    final sub = payload['sub']?.toString() ?? username.trim();

    if (role != 'member') {
      await _storage.clear();
      throw const MemberOnlyAccessException();
    }

    final session = StoredSession(token: token, username: sub, role: role);
    await _storage.saveSession(session);
    return session;
  }

  Future<StoredSession?> restoreSession() async {
    final session = await _storage.readSession();
    if (session == null) return null;
    if (session.role != 'member') {
      await _storage.clear();
      return null;
    }
    return session;
  }

  Future<void> logout() => _storage.clear();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(dioProvider),
    ref.watch(tokenStorageProvider),
  );
});
