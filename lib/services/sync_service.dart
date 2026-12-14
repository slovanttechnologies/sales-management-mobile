import 'package:uuid/uuid.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import 'storage_service.dart';

class SyncService {
  final ApiClient _api;
  final StorageService _storage;
  final _uuid = const Uuid();

  SyncService(this._api, this._storage);

  Future<int> getPendingCount() async {
    final q = await _storage.getOfflineQueue();
    return (q['attendance']?.length ?? 0) +
        (q['visits']?.length ?? 0) +
        (q['orders']?.length ?? 0);
  }

  Future<void> queueOfflineOrder({
    required int customerId,
    int? beatId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final q = await _storage.getOfflineQueue();
    q['orders']!.add({
      'idempotency_key': _uuid.v4(),
      'customer_id': customerId,
      if (beatId != null) 'beat_id': beatId,
      'order_date': DateTime.now().toIso8601String(),
      'items': items,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    await _storage.saveOfflineQueue(q);
  }

  Future<void> queueOfflineVisit({
    required int retailerId,
    int? beatId,
    required double latitude,
    required double longitude,
    String? purpose,
    String? summary,
  }) async {
    final q = await _storage.getOfflineQueue();
    final now = DateTime.now().toIso8601String();
    q['visits']!.add({
      'idempotency_key': _uuid.v4(),
      'retailer_id': retailerId,
      if (beatId != null) 'beat_id': beatId,
      'check_in_time': now,
      'check_out_time': now,
      'latitude': latitude,
      'longitude': longitude,
      'purpose': purpose ?? 'Offline Field Visit',
      'summary': summary ?? 'Logged offline',
      'outcome': 'Completed',
    });
    await _storage.saveOfflineQueue(q);
  }

  Future<Map<String, dynamic>> syncNow() async {
    final q = await _storage.getOfflineQueue();
    final res = await _api.post(
      ApiConstants.sync,
      data: {
        'last_sync_at': DateTime.now().toIso8601String(),
        'attendance': q['attendance'] ?? [],
        'visits': q['visits'] ?? [],
        'orders': q['orders'] ?? [],
        'locations': [],
      },
    );

    // Clear queue on successful batch sync
    await _storage.saveOfflineQueue({
      'attendance': [],
      'visits': [],
      'orders': [],
    });
    return (res['data'] as Map<String, dynamic>?) ?? {};
  }
}
