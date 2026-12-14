import 'package:uuid/uuid.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/order_model.dart';

class OrderService {
  final ApiClient _api;
  final _uuid = const Uuid();

  OrderService(this._api);

  Future<List<OrderModel>> getOrders({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _api.get(
      ApiConstants.orders,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null && status != 'All') 'status': status,
      },
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(OrderModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<OrderModel> getOrderById(int id) async {
    final res = await _api.get(ApiConstants.orderById(id));
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> createOrder({
    required int customerId,
    int? beatId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final res = await _api.post(
      ApiConstants.orders,
      data: {
        'customer_id': customerId,
        'retailer_id': customerId,
        if (beatId != null) 'beat_id': beatId,
        'items': items,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'idempotency_key': _uuid.v4(),
      },
    );
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> cancelOrder(int id, String reason) async {
    final res = await _api.post(
      ApiConstants.cancelOrder(id),
      data: {'reason': reason.trim()},
    );
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}
