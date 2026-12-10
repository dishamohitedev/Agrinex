import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessKey = 'bb_access_token';
  static const _refreshKey = 'bb_refresh_token';
  static const _userJsonKey = 'bb_user_json';
  static const _localeKey = 'bb_locale_code';

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userJson,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
    await _storage.write(key: _userJsonKey, value: userJson);
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);
  Future<String?> getUserJson() => _storage.read(key: _userJsonKey);

  Future<void> saveLocale(String code) =>
      _storage.write(key: _localeKey, value: code);
  Future<String?> getLocale() => _storage.read(key: _localeKey);

  Future<void> clearAll() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _userJsonKey);
  }
}
