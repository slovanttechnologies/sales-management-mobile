class RetailerModel {
  final int id;
  final String customerCode;
  final String customerName;
  final String? companyName;
  final String phone;
  final String? email;
  final String address;
  final String? city;
  final String? state;
  final double creditLimit;
  final double outstandingAmount;
  final double? latitude;
  final double? longitude;
  final String status;
  final bool isVisitedToday;
  final int? todayVisitId;

  const RetailerModel({
    required this.id,
    required this.customerCode,
    required this.customerName,
    this.companyName,
    required this.phone,
    this.email,
    required this.address,
    this.city,
    this.state,
    required this.creditLimit,
    required this.outstandingAmount,
    this.latitude,
    this.longitude,
    required this.status,
    this.isVisitedToday = false,
    this.todayVisitId,
  });

  double get availableCredit =>
      (creditLimit - outstandingAmount).clamp(0, double.infinity);

  factory RetailerModel.fromJson(Map<String, dynamic> json) {
    return RetailerModel(
      id: _toInt(json['id']),
      customerCode: (json['customerCode'] ??
              json['customer_code'] ??
              json['code'] ??
              '')
          .toString(),
      customerName: (json['customerName'] ??
              json['customer_name'] ??
              json['name'] ??
              '')
          .toString(),
      companyName:
          (json['companyName'] ?? json['company_name'])?.toString(),
      phone: (json['phone'] ?? '').toString(),
      email: json['email']?.toString(),
      address: (json['address'] ?? '').toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      creditLimit: _toDouble(json['creditLimit'] ?? json['credit_limit']),
      outstandingAmount:
          _toDouble(json['outstandingAmount'] ?? json['outstanding_amount']),
      latitude: json['latitude'] != null ? _toDouble(json['latitude']) : null,
      longitude:
          json['longitude'] != null ? _toDouble(json['longitude']) : null,
      status: (json['status'] ?? 'active').toString(),
      isVisitedToday:
          json['isVisitedToday'] == true || json['is_visited_today'] == true,
      todayVisitId: json['todayVisitId'] != null
          ? _toInt(json['todayVisitId'])
          : (json['today_visit_id'] != null
              ? _toInt(json['today_visit_id'])
              : null),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
