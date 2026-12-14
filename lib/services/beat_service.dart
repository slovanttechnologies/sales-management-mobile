import 'package:uuid/uuid.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/beat_model.dart';
import '../models/retailer_model.dart';
import '../models/visit_model.dart';

class BeatService {
  final ApiClient _api;
  final _uuid = const Uuid();

  BeatService(this._api);

  Future<List<BeatModel>> getBeats() async {
    final res = await _api.get(ApiConstants.beats);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(BeatModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<BeatModel?> getTodayBeat() async {
    final res = await _api.get(ApiConstants.beatsToday);
    final raw = res['data'];
    if (raw is Map<String, dynamic>) {
      return BeatModel.fromJson(raw);
    }
    return null;
  }

  Future<List<RetailerModel>> getBeatRetailers(int beatId) async {
    try {
      final res = await _api.get(ApiConstants.beatRetailers(beatId));
      final raw = res['data'];
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(RetailerModel.fromJson)
            .toList();
      }
      if (raw is Map<String, dynamic> && raw['retailers'] is List) {
        return (raw['retailers'] as List)
            .whereType<Map<String, dynamic>>()
            .map(RetailerModel.fromJson)
            .toList();
      }
      return [];
    } catch (_) {
      return getRetailers();
    }
  }

  Future<List<RetailerModel>> getRetailers({String? search, int page = 1}) async {
    final res = await _api.get(
      ApiConstants.retailers,
      queryParameters: {
        'page': page,
        'limit': 30,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(RetailerModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<RetailerModel> createRetailer(Map<String, dynamic> payload) async {
    final res = await _api.post(ApiConstants.retailers, data: payload);
    return RetailerModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<VisitModel> visitCheckIn({
    required int retailerId,
    int? beatId,
    required double latitude,
    required double longitude,
    String? purpose,
  }) async {
    final res = await _api.post(
      ApiConstants.visitsCheckIn,
      data: {
        'retailer_id': retailerId,
        if (beatId != null) 'beat_id': beatId,
        'latitude': latitude,
        'longitude': longitude,
        'purpose': purpose ?? 'Routine Visit',
        'idempotency_key': _uuid.v4(),
      },
    );
    return VisitModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<VisitModel> visitCheckOut({
    required int visitId,
    required String summary,
    String? outcome,
    double? latitude,
    double? longitude,
    double collectionAmount = 0,
    List<String> photos = const [],
  }) async {
    final res = await _api.post(
      ApiConstants.visitsCheckOut,
      data: {
        'visit_id': visitId,
        'summary': summary,
        'outcome': outcome ?? 'Completed',
        'collection_amount': collectionAmount,
        if (photos.isNotEmpty) 'photos': photos,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return VisitModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<VisitModel>> getTodayVisits() async {
    final res = await _api.get(ApiConstants.visitsToday);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(VisitModel.fromJson)
          .toList();
    }
    return [];
  }
}
