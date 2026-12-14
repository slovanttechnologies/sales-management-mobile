import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import 'storage_service.dart';

class TravelExpenseService {
  final ApiClient _api;
  final StorageService _storage;

  TravelExpenseService(this._api, this._storage);

  Future<String> _url(String path) async {
    final base = await _storage.getBaseUrl();
    final teBase = base.replaceFirst(RegExp(r'/(mobile|v1/employee)/?$'), '/travel-expenses');
    return '$teBase$path';
  }

  // Local Travel
  Future<Map<String, dynamic>> getMyLocalSummary({String? date}) async {
    final res = await _api.get(
      await _url('/local/my-summary'),
      queryParameters: date != null ? {'date': date} : null,
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> syncMyLocalTravel({String? date}) async {
    final res = await _api.post(
      await _url('/local/sync'),
      data: {if (date != null) 'date': date},
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<List<Map<String, dynamic>>> getMyLocalHistory() async {
    final res = await _api.get(await _url('/local/my-history'));
    final data = res['data'];
    return data is List ? List<Map<String, dynamic>>.from(data) : [];
  }

  // Business Travel Requests
  Future<List<Map<String, dynamic>>> getMyBusinessRequests({String? status}) async {
    final res = await _api.get(
      await _url('/business/requests/mine'),
      queryParameters: status != null && status != 'All' ? {'status': status} : null,
    );
    final data = res['data'];
    return data is List ? List<Map<String, dynamic>>.from(data) : [];
  }

  Future<Map<String, dynamic>> createBusinessRequest(Map<String, dynamic> payload) async {
    final res = await _api.post(await _url('/business/requests'), data: payload);
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> getBusinessRequestDetail(int id) async {
    final res = await _api.get(await _url('/business/requests/$id'));
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> cancelBusinessRequest(int id, String reason) async {
    final res = await _api.post(
      await _url('/business/requests/$id/cancel'),
      data: {'reason': reason},
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  // Business Travel Expenses (with optional receipt upload)
  Future<Map<String, dynamic>> addBusinessExpense(
    int travelRequestId,
    Map<String, dynamic> fields, {
    String? receiptFilePath,
  }) async {
    final url = await _url('/business/requests/$travelRequestId/expenses');
    if (receiptFilePath != null && receiptFilePath.isNotEmpty) {
      final form = FormData.fromMap({
        ...fields,
        'receipt': await MultipartFile.fromFile(receiptFilePath),
      });
      final res = await _api.post(url, data: form);
      return Map<String, dynamic>.from(res['data'] ?? {});
    }
    final res = await _api.post(url, data: fields);
    return Map<String, dynamic>.from(res['data'] ?? {});
  }
}
