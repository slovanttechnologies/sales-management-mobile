import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../services/storage_service.dart';

class ThemeProvider extends ChangeNotifier {
  final StorageService _storage;
  bool _isDark = true;
  RemoteThemeColors? _remoteColors;

  ThemeProvider(this._storage);

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
  RemoteThemeColors? get remoteColors => _remoteColors;

  Future<void> initialize() async {
    _isDark = await _storage.isDarkMode();
    notifyListeners();
  }

  Future<void> loadRemoteTheme(ApiClient api) async {
    try {
      final res = await api.get('/config');
      final themeJson = res['data']?['theme'];
      if (themeJson is Map<String, dynamic>) {
        _remoteColors = RemoteThemeColors.fromJson(themeJson);
        final preset = (themeJson['themePreset'] ?? '').toString().toLowerCase();
        final bgHex = (themeJson['bgPrimary'] ?? '').toString().toLowerCase();
        // Honor admin theme configuration for light vs dark preset
        final shouldBeLight = preset == 'light' ||
            bgHex == '#ffffff' ||
            bgHex == '#f8fafc' ||
            bgHex == '#f1f5f9';
        _isDark = !shouldBeLight;
        await _storage.setDarkMode(_isDark);
        notifyListeners();
      }
    } catch (_) {
      // Keep default/cached theme when offline
    }
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    await _storage.setDarkMode(_isDark);
    notifyListeners();
  }
}
