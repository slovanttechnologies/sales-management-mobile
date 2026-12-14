class VisitModel {
  final int id;
  final int retailerId;
  final String retailerName;
  final String? visitDate;
  final String? checkInTime;
  final String? checkOutTime;
  final String? purpose;
  final String? summary;
  final String? outcome;
  final bool orderCreated;
  final double orderAmount;
  final double collectionAmount;
  final String status;

  const VisitModel({
    required this.id,
    required this.retailerId,
    required this.retailerName,
    this.visitDate,
    this.checkInTime,
    this.checkOutTime,
    this.purpose,
    this.summary,
    this.outcome,
    this.orderCreated = false,
    this.orderAmount = 0,
    this.collectionAmount = 0,
    required this.status,
  });

  bool get isCompleted => checkOutTime != null && checkOutTime!.isNotEmpty;

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    final customer = json['Customer'] ?? json['customer'] ?? json['retailer'];
    final name = customer is Map
        ? (customer['customer_name'] ?? customer['name'] ?? '').toString()
        : (json['retailer_name'] ?? 'Retailer #${json['retailer_id'] ?? json['customer_id'] ?? ''}').toString();

    return VisitModel(
      id: _toInt(json['id']),
      retailerId: _toInt(json['retailer_id'] ?? json['customer_id']),
      retailerName: name,
      visitDate: (json['visit_date'] ?? json['visitDate'])?.toString(),
      checkInTime: (json['check_in_time'] ?? json['checkInTime'])?.toString(),
      checkOutTime:
          (json['check_out_time'] ?? json['checkOutTime'])?.toString(),
      purpose: json['purpose']?.toString(),
      summary: json['summary']?.toString(),
      outcome: json['outcome']?.toString(),
      orderCreated: json['order_created'] == true,
      orderAmount: _toDouble(json['order_amount']),
      collectionAmount: _toDouble(json['collection_amount']),
      status: (json['status'] ?? (json['check_out_time'] != null ? 'completed' : 'in_progress')).toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
