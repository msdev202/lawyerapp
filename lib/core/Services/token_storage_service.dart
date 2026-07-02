import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the backend-issued session token for users who log in with
/// phone + password (no Firebase session in that flow — see auth_repository.dart).
///
/// Firebase-OTP users never touch this; they keep using a fresh Firebase
/// ID token on every request (handled in ApiClient._headers).
class TokenStorageService {
  static const _storage = FlutterSecureStorage();

  static const _kToken = 'session_token';
  static const _kUid = 'session_uid';
  static const _kRole = 'session_role'; // 'client' | 'lawyer'

  /// Call right after a successful password login.
  static Future<void> saveSession({
    required String token,
    required String uid,
    required String role,
  }) async {
    await _storage.write(key: _kToken, value: token);
    await _storage.write(key: _kUid, value: uid);
    await _storage.write(key: _kRole, value: role);
  }

  static Future<String?> getToken() => _storage.read(key: _kToken);
  static Future<String?> getUid() => _storage.read(key: _kUid);
  static Future<String?> getRole() => _storage.read(key: _kRole);

  /// True if a password-login session is stored (does not validate expiry —
  /// the backend will reject an expired/invalid token with 401/403).
  static Future<bool> hasSession() async => (await getToken()) != null;

  static Future<void> clear() async {
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kUid);
    await _storage.delete(key: _kRole);
  }
}
