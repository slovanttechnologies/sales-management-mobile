import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class AuthResult {
  final UserModel user;
  final EmployeeModel? employee;

  const AuthResult({required this.user, this.employee});
}

class AuthService {
  final ApiClient _api;
  final StorageService _storage;

  AuthService(this._api, this._storage);

  Future<AuthResult> login({
    required String identifier,
    required String password,
    String? tenantCode,
  }) async {
    final res = await _api.post(
      ApiConstants.login,
      data: {
        'username': identifier.trim(),
        'password': password,
        if (tenantCode != null && tenantCode.trim().isNotEmpty)
          'tenant_code': tenantCode.trim(),
        'device_model': 'Android',
        'os_version': 'Android',
        'app_version': '1.0.0',
      },
    );

    final data = res['data'] as Map<String, dynamic>;
    final token = (data['token'] ?? data['accessToken'])?.toString() ?? '';
    final refreshToken = data['refreshToken']?.toString();

    await _storage.saveTokens(
      accessToken: token,
      refreshToken: refreshToken,
    );

    final userMap = (data['user'] as Map<String, dynamic>?) ?? {};
    final empMap = data['employee'] as Map<String, dynamic>?;

    await _storage.saveUserProfile(user: userMap, employee: empMap);

    return AuthResult(
      user: UserModel.fromJson(userMap),
      employee: empMap != null ? EmployeeModel.fromJson(empMap) : null,
    );
  }

  Future<EmployeeModel> getProfile() async {
    final res = await _api.get(ApiConstants.me);
    final data = res['data'] as Map<String, dynamic>;
    final empMap = (data['employee'] as Map<String, dynamic>?) ?? data;
    await _storage.saveUserProfile(employee: empMap);
    return EmployeeModel.fromJson(empMap);
  }

  Future<EmployeeModel> updateProfile(Map<String, dynamic> payload) async {
    final res = await _api.put(ApiConstants.profile, data: payload);
    final data = res['data'] as Map<String, dynamic>;
    final empMap = (data['employee'] as Map<String, dynamic>?) ?? data;
    await _storage.saveUserProfile(employee: empMap);
    return EmployeeModel.fromJson(empMap);
  }

  Future<EmployeeModel> uploadProfilePhoto(String filePath) async {
    await _api.uploadFile(
      ApiConstants.profileAvatar,
      filePath,
      fieldName: 'avatar',
    );
    return getProfile();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.put(
      ApiConstants.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<Map<String, dynamic>?> getMySubscription() async {
    try {
      final res = await _api.get('/saas/my/subscription');
      return res['data'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiConstants.logout);
    } catch (_) {
      // Clear local session regardless of network errors
    } finally {
      await _storage.clearAuth();
    }
  }
}
