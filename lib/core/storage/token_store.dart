import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the session tokens.
///
/// The refresh token is persisted in the platform keystore (Android Keystore /
/// iOS Keychain). The access token lives in memory only: it is short-lived and
/// can always be re-issued from the refresh token.
abstract class TokenStore {
  String? get accessToken;
  Future<String?> readRefreshToken();
  Future<void> save({required String accessToken, required String refreshToken});
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _refreshKey = 'sj_refresh_token';
  final FlutterSecureStorage _storage;
  String? _access;

  @override
  String? get accessToken => _access;

  /// The refresh token most recently saved, so a keystore hiccup on a later
  /// read does not lose a session that is still valid.
  String? _refresh;

  @override
  Future<String?> readRefreshToken() async {
    if (_refresh case final known?) return known;
    try {
      return _refresh = await _storage.read(key: _refreshKey);
    } catch (_) {
      // Unreadable (for example restored from a backup onto another phone, whose
      // keystore cannot decrypt it). It can never be used: drop it, so the app
      // shows sign-in instead of failing every request.
      try {
        await _storage.delete(key: _refreshKey);
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
    try {
      await _storage.write(key: _refreshKey, value: refreshToken);
    } catch (_) {
      // One retry after clearing the entry: a corrupt value can block the write.
      try {
        await _storage.delete(key: _refreshKey);
        await _storage.write(key: _refreshKey, value: refreshToken);
      } catch (_) {
        // Kept in memory for this run; the next sign-in stores it again.
      }
    }
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
    try {
      await _storage.delete(key: _refreshKey);
    } catch (_) {}
  }
}

/// For tests.
class MemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  String? get accessToken => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}
