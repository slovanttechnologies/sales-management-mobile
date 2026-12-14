import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_constants.dart';

class StorageService {
  static const _accessTokenKey = 'nexsales_access_token';
  static const _refreshTokenKey = 'nexsales_refresh_token';
  static const _userJsonKey = 'nexsales_user_json';
  static const _employeeJsonKey = 'nexsales_employee_json';
  static const _baseUrlKey = 'nexsales_base_url';
  static const _themeModeKey = 'nexsales_theme_mode';
  static const _biometricKey = 'nexsales_biometric_enabled';
  static const _offlineQueueKey = 'nexsales_offline_queue';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<String?> getAccessToken() => _secureStorage.read(key: _accessTokenKey);

  Future<String?> getRefreshToken() =>
      _secureStorage.read(key: _refreshTokenKey);

  Future<void> clearAuth() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userJsonKey);
    await prefs.remove(_employeeJsonKey);
  }

  Future<void> saveUserProfile({
    Map<String, dynamic>? user,
    Map<String, dynamic>? employee,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (user != null) {
      await prefs.setString(_userJsonKey, jsonEncode(user));
    }
    if (employee != null) {
      await prefs.setString(_employeeJsonKey, jsonEncode(employee));
    }
  }

  Future<Map<String, dynamic>?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userJsonKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>?> getSavedEmployee() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_employeeJsonKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_baseUrlKey) ?? ApiConstants.defaultBaseUrl;
  }

  Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url.trim());
  }

  Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeModeKey) ?? true;
  }

  Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeModeKey, isDark);
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricKey) ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricKey, enabled);
  }

  Future<Map<String, List<Map<String, dynamic>>>> getOfflineQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_offlineQueueKey);
    if (raw == null) {
      return {'attendance': [], 'visits': [], 'orders': []};
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return {
      'attendance': List<Map<String, dynamic>>.from(
        (decoded['attendance'] as List? ?? []),
      ),
      'visits': List<Map<String, dynamic>>.from(
        (decoded['visits'] as List? ?? []),
      ),
      'orders': List<Map<String, dynamic>>.from(
        (decoded['orders'] as List? ?? []),
      ),
    };
  }

  Future<void> saveOfflineQueue(
      Map<String, List<Map<String, dynamic>>> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_offlineQueueKey, jsonEncode(queue));
  }
}
