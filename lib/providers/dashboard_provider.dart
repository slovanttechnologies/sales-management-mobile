import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../models/dashboard_model.dart';
import '../services/dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardService _service;

  DashboardModel? _data;
  bool _isLoading = false;
  String? _error;

  DashboardProvider(this._service);

  DashboardModel? get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _data = await _service.getDashboard();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load dashboard metrics.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _data = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
