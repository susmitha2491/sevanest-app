import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage {
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<String?> getWorkerId();
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  });
  Future<void> clearTokens();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _keyAccessToken = 'sevanest_access_token';
  static const String _keyRefreshToken = 'sevanest_refresh_token';
  static const String _keyWorkerId = 'sevanest_worker_id';

  @override
  Future<String?> getAccessToken() => _safeRead(_keyAccessToken);

  @override
  Future<String?> getRefreshToken() => _safeRead(_keyRefreshToken);

  @override
  Future<String?> getWorkerId() => _safeRead(_keyWorkerId);

  Future<String?> _safeRead(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException catch (e) {
      debugPrint(
        '[SECURITY] Clearing unreadable secure storage key "$key": $e',
      );
      await clearTokens();
      return null;
    } catch (e) {
      debugPrint('[SECURITY] Unexpected secure storage read error for "$key": $e');
      return null;
    }
  }

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {
    await _storage.write(key: _keyAccessToken, value: accessToken);
    await _storage.write(key: _keyRefreshToken, value: refreshToken);
    if (workerId != null) {
      await _storage.write(key: _keyWorkerId, value: workerId);
    }
  }

  @override
  Future<void> clearTokens() async {
    for (final key in [_keyAccessToken, _keyRefreshToken, _keyWorkerId]) {
      try {
        await _storage.delete(key: key);
      } catch (e) {
        debugPrint('[SECURITY] Notice clearing token key "$key": $e');
      }
    }
  }
}
