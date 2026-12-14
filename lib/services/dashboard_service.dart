import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/dashboard_model.dart';

class DashboardService {
  final ApiClient _api;

  DashboardService(this._api);

  Future<DashboardModel> getDashboard() async {
    final res = await _api.get(ApiConstants.dashboard);
    return DashboardModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}
