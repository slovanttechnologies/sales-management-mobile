import 'package:flutter/services.dart';
import '../core/network/api_client.dart';
import 'storage_service.dart';

class SalesFlowService {
  final ApiClient _api;
  final StorageService _storage;
  static const MethodChannel _mapsChannel =
      MethodChannel('com.nexsales.nexsales_mobile/maps');

  SalesFlowService(this._api, this._storage);

  Future<String> _url(String path) async {
    final base = await _storage.getBaseUrl();
    final sfBase = base.replaceFirst(RegExp(r'/(mobile|v1/employee)/?$'), '/sales-flow');
    return '$sfBase$path';
  }

  Future<void> openMaps(double lat, double lng, String label) async {
    await _mapsChannel.invokeMethod('openMap', {
      'lat': lat,
      'lng': lng,
      'label': label,
    });
  }

  Future<List<Map<String, dynamic>>> getMyAssignments() async {
    final res = await _api.get(await _url('/my-assignments'));
    final data = res['data'];
    return data is List ? List<Map<String, dynamic>>.from(data) : [];
  }

  Future<List<Map<String, dynamic>>> getMyRequests({
    String? status,
    String? month,
  }) async {
    final params = <String, dynamic>{};
    if (status != null && status != 'All') params['status'] = status;
    if (month != null && month.trim().isNotEmpty) params['month'] = month.trim();

    final res = await _api.get(
      await _url('/requests/mine'),
      queryParameters: params.isEmpty ? null : params,
    );
    final data = res['data'];
    return data is List ? List<Map<String, dynamic>>.from(data) : [];
  }

  Future<Map<String, dynamic>> createRequest({
    required int distributorId,
    required int beatId,
    required String visitDate,
    String? notes,
  }) async {
    final res = await _api.post(
      await _url('/requests'),
      data: {
        'distributor_id': distributorId,
        'beat_id': beatId,
        'requested_visit_date': visitDate,
        if (notes != null && notes.trim().isNotEmpty) 'request_notes': notes.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> cancelRequest(int requestId, String reason) async {
    final res = await _api.post(
      await _url('/requests/$requestId/cancel'),
      data: {'reason': reason.trim()},
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> startBeatVisit(
    int requestId, {
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.post(
      await _url('/requests/$requestId/start'),
      data: {
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> getBeatRetailers(
    int requestId, {
    double? lat,
    double? lng,
    String? search,
    String? statusFilter,
    String sortBy = 'nearby',
  }) async {
    final params = <String, dynamic>{'sortBy': sortBy};
    if (lat != null && lng != null) {
      params['lat'] = lat;
      params['lng'] = lng;
    }
    if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();
    if (statusFilter != null && statusFilter != 'All') params['statusFilter'] = statusFilter;

    final res = await _api.get(
      await _url('/visits/$requestId/retailers'),
      queryParameters: params,
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> getRetailerVisitDetail(
    int requestId,
    int retailerId,
  ) async {
    final res = await _api.get(
      await _url('/visits/$requestId/retailers/$retailerId'),
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> recordStoreVisitOutcome(
    int requestId,
    int retailerId, {
    required String outcome,
    String? notes,
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.post(
      await _url('/visits/$requestId/retailers/$retailerId/visit'),
      data: {
        'outcome': outcome,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> createBeatVisitOrder(
    int requestId,
    int retailerId, {
    required List<Map<String, dynamic>> items,
    required String idempotencyKey,
    int? distributorId,
    String? notes,
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.post(
      await _url('/visits/$requestId/retailers/$retailerId/order'),
      data: {
        'items': items,
        'idempotency_key': idempotencyKey,
        if (distributorId != null) 'distributor_id': distributorId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> getVisitSummary(int requestId) async {
    final res = await _api.get(await _url('/visits/$requestId/summary'));
    return Map<String, dynamic>.from(res['data'] ?? {});
  }

  Future<Map<String, dynamic>> completeBeatVisit(
    int requestId, {
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.post(
      await _url('/visits/$requestId/complete'),
      data: {
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from(res['data'] ?? {});
  }
}
