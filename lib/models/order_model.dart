class OrderItemModel {
  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double taxAmount;
  final double discountAmount;
  final double totalAmount;

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.taxAmount,
    required this.discountAmount,
    required this.totalAmount,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final prod = json['Product'] ?? json['product'];
    return OrderItemModel(
      id: _toInt(json['id']),
      productId: _toInt(json['product_id']),
      productName: prod is Map
          ? (prod['name'] ?? '').toString()
          : (json['product_name'] ?? 'Product #${json['product_id']}').toString(),
      quantity: _toInt(json['quantity'] ?? json['ordered_quantity']),
      unitPrice: _toDouble(json['unit_price'] ?? json['price']),
      taxAmount: _toDouble(json['tax_amount']),
      discountAmount: _toDouble(json['discount_amount']),
      totalAmount: _toDouble(
        json['total_amount'] ??
            json['total_price'] ??
            json['total'] ??
            json['line_total'],
      ),
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final int customerId;
  final String customerName;
  final String orderDate;
  final double subtotal;
  final double taxTotal;
  final double discountTotal;
  final double grandTotal;
  final String status;
  final String? notes;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.orderDate,
    required this.subtotal,
    required this.taxTotal,
    required this.discountTotal,
    required this.grandTotal,
    required this.status,
    this.notes,
    this.items = const [],
  });

  bool get canCancel =>
      ['draft', 'submitted', 'pending', 'processing'].contains(status.toLowerCase());

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final cust = json['Customer'] ?? json['customer'] ?? json['retailer'];
    final rawItems = json['OrderItems'] ?? json['items'] ?? json['orderItems'];
    return OrderModel(
      id: _toInt(json['id']),
      orderNumber: (json['order_number'] ?? json['orderNumber'] ?? '#${json['id']}').toString(),
      customerId: _toInt(json['customer_id'] ?? json['retailer_id']),
      customerName: cust is Map
          ? (cust['customer_name'] ?? cust['name'] ?? '').toString()
          : (json['customer_name'] ?? 'Retailer').toString(),
      orderDate: (json['order_date'] ?? json['created_at'] ?? '').toString(),
      subtotal: _toDouble(json['subtotal']),
      taxTotal: _toDouble(json['tax_amount'] ?? json['tax_total']),
      discountTotal: _toDouble(json['discount_amount'] ?? json['discount_total']),
      grandTotal: _toDouble(json['grand_total'] ?? json['total_amount']),
      status: (json['status'] ?? 'Submitted').toString(),
      notes: (json['notes'] ?? json['remarks'])?.toString(),
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OrderItemModel.fromJson)
              .toList()
          : const [],
    );
  }
}

int _toInt(dynamic v) => v is int
    ? v
    : (v is num
        ? v.round()
        : int.tryParse('$v') ?? double.tryParse('$v')?.round() ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
