import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/product_model.dart';

class ProductService {
  final ApiClient _api;

  ProductService(this._api);

  Future<List<CategoryModel>> getCategories() async {
    final res = await _api.get(ApiConstants.categories);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CategoryModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<List<ProductModel>> getProducts({
    String? search,
    int? categoryId,
    int page = 1,
    int limit = 30,
  }) async {
    final res = await _api.get(
      ApiConstants.products,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'category_id': categoryId,
      },
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(ProductModel.fromJson)
          .toList();
    }
    return [];
  }
}
