class CategoryModel {
  final int id;
  final String name;

  const CategoryModel({required this.id, required this.name});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? json['category_name'] ?? '').toString(),
    );
  }
}

class ProductModel {
  final int id;
  final String name;
  final String sku;
  final String? brand;
  final String? unit;
  final int? categoryId;
  final String? categoryName;
  final double mrp;
  final double sellingPrice;
  final double taxRate;
  final int currentStock;
  final int minimumStock;
  final String status;

  const ProductModel({
    required this.id,
    required this.name,
    required this.sku,
    this.brand,
    this.unit,
    this.categoryId,
    this.categoryName,
    required this.mrp,
    required this.sellingPrice,
    required this.taxRate,
    required this.currentStock,
    required this.minimumStock,
    required this.status,
  });

  String get stockStatusLabel {
    if (currentStock <= 0) return 'Out of Stock';
    if (currentStock <= minimumStock) return 'Low Stock';
    return 'In Stock';
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final cat = json['Category'] ?? json['category'];
    return ProductModel(
      id: _toInt(json['id']),
      name: (json['productName'] ??
              json['name'] ??
              json['product_name'] ??
              '')
          .toString(),
      sku: (json['sku'] ?? json['productCode'] ?? '').toString(),
      brand: json['brand']?.toString(),
      unit: json['unit']?.toString(),
      categoryId: json['category_id'] != null
          ? _toInt(json['category_id'])
          : (cat is Map && cat['id'] != null ? _toInt(cat['id']) : null),
      categoryName: cat is Map
          ? cat['name']?.toString()
          : json['category_name']?.toString(),
      mrp: _toDouble(
          json['mrp'] ?? json['sellingPrice'] ?? json['selling_price']),
      sellingPrice: _toDouble(
          json['sellingPrice'] ?? json['selling_price'] ?? json['price']),
      taxRate: _toDouble(json['taxRate'] ?? json['tax_rate']),
      currentStock: _toInt(json['availableStock'] ??
          json['totalStock'] ??
          json['current_stock'] ??
          json['stock_quantity']),
      minimumStock:
          _toInt(json['minimumStock'] ?? json['minimum_stock'] ?? 5),
      status: (json['status'] ?? 'active').toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
