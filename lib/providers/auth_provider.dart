import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final StorageService _storage;

  UserModel? _user;
  EmployeeModel? _employee;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._authService, this._storage);

  UserModel? get user => _user;
  EmployeeModel? get employee => _employee;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get error => _error;

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();
    try {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        final savedUser = await _storage.getSavedUser();
        final savedEmp = await _storage.getSavedEmployee();
        if (savedUser != null) {
          _user = UserModel.fromJson(savedUser);
        }
        if (savedEmp != null) {
          _employee = EmployeeModel.fromJson(savedEmp);
        }
        // Refresh profile silently if possible
        try {
          _employee = await _authService.getProfile();
        } catch (e) {
          if (e is ApiException && e.isUnauthorized) {
            await _storage.clearAuth();
            _user = null;
            _employee = null;
          }
        }
      }
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> login(String identifier, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _authService.login(
        identifier: identifier,
        password: password,
      );
      _user = res.user;
      _employee = res.employee;
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Unable to sign in. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    try {
      _employee = await _authService.getProfile();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateProfile(Map<String, dynamic> payload) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _employee = await _authService.updateProfile(payload);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadAvatar(String filePath) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _employee = await _authService.uploadProfilePhoto(filePath);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Failed to upload profile photo';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _employee = null;
    notifyListeners();
  }

  void handleSessionExpired() {
    _user = null;
    _employee = null;
    _error = 'Session expired. Please sign in again.';
    notifyListeners();
  }
}
