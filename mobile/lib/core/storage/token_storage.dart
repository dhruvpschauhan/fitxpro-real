import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  final String token;
  final String username;
  final String role;

  const StoredSession({
    required this.token,
    required this.username,
    required this.role,
  });
}

class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'fitxpro_access_token';
  static const _usernameKey = 'fitxpro_username';
  static const _roleKey = 'fitxpro_role';

  static Map<String, dynamic> decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return {};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      return map is Map<String, dynamic> ? map : {};
    } catch (_) {
      return {};
    }
  }

  static bool isTokenExpired(String token) {
    final payload = decodeJwtPayload(token);
    final exp = payload['exp'];
    if (exp is! num) return false;
    final expTime = DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
    return DateTime.now().toUtc().isAfter(expTime);
  }

  Future<void> saveSession(StoredSession session) async {
    await Future.wait([
      _storage.write(key: _tokenKey, value: session.token),
      _storage.write(key: _usernameKey, value: session.username),
      _storage.write(key: _roleKey, value: session.role),
    ]);
  }

  Future<StoredSession?> readSession() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) return null;
    if (isTokenExpired(token)) {
      await clear();
      return null;
    }
    final payload = decodeJwtPayload(token);
    final username = (await _storage.read(key: _usernameKey)) ??
        (payload['sub']?.toString() ?? '');
    final role = (await _storage.read(key: _roleKey)) ??
        (payload['role']?.toString() ?? '');
    if (username.isEmpty || role.isEmpty) return null;
    return StoredSession(token: token, username: username, role: role);
  }

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _usernameKey),
      _storage.delete(key: _roleKey),
    ]);
  }
}
